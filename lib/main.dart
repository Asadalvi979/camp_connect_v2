import 'local/session.dart';
import 'local/store.dart' show DraftRepository;
import 'design/auth_brand_panel.dart';
import 'design/member_home_style.dart';
import 'features/ui_components.dart';

import 'dart:async';

import 'backend/session_identity.dart';
import 'features/identity_gate.dart';

import 'features/campus_workspace.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'backend/campus_backend.dart';
import 'backend/campus_environment.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const environment = CampusEnvironment.fromBuild();
  final problem = environment.problem();
  if (problem != null) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'CampConnect setup required. $problem See the README.',
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }
  await initializeCampus(environment);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CampConnect',
    debugShowCheckedModeBanner: false,
    theme: campusTheme(),
    home: const AccountFlow(),
  );
}

class AccountFlow extends StatefulWidget {
  const AccountFlow({super.key});
  @override
  State<AccountFlow> createState() => _AccountFlowState();
}

class _AccountFlowState extends State<AccountFlow> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final cms = TextEditingController();
  final cmsNumber = TextEditingController();
  final degree = TextEditingController();
  final year = TextEditingController();
  final code = TextEditingController();
  String page = 'login';
  String category = 'Student';
  int semester = 1;
  String? selectedSession;
  String? selectedCourse;
  static const courses = <String, String>{
    'BSSE': 'BS Software Engineering',
    'BSCS': 'BS Computer Science',
    'BSAI': 'BS Artificial Intelligence',
    'BSIT': 'BS Information Technology',
    'BBA': 'Business Administration',
    'PHARMD': 'Pharm-D',
    'DPT': 'Doctor of Physical Therapy',
  };
  String get completeCmsId =>
      '${selectedSession ?? ''}-${selectedCourse ?? ''}-${cmsNumber.text.trim()}';
  bool terms = false;
  bool busy = false;
  Stream<Map<String, dynamic>?>? identityUpdates;
  StreamSubscription<dynamic>? authChanges;
  String? sessionUid, localSession;
  bool showPassword = false;
  bool feedbackSuccess = false;
  String? feedback;
  Map<String, dynamic>? account;

  @override
  void initState() {
    super.initState();
    if (campusInitialized) {
      authChanges = campusAuth.onAuthStateChange.listen((event) {
        if (sessionUid != null &&
            (event.session?.user.id != sessionUid ||
                DeviceSession.session != localSession) &&
            mounted) {
          final previous = localSession;
          localSession = null;
          unawaited(DeviceSession.logout(previous).catchError((Object _) {}));
          account = null;
          sessionUid = null;
          identityUpdates = null;
          Navigator.of(
            context,
            rootNavigator: true,
          ).popUntil((route) => route.isFirst);
          go('login');
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        perform(() async {
          final user = campusAuth.currentUser;
          if (user != null) {
            email.text = user.email ?? '';
            await refreshAccount();
          }
        });
      });
    }
  }

  @override
  void dispose() {
    authChanges?.cancel();
    for (final controller in [
      email,
      password,
      name,
      cms,
      cmsNumber,
      degree,
      year,
      code,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void go(String next) => setState(() {
    page = next;
    feedback = null;
  });

  Future<void> perform(Future<void> Function() action) async {
    setState(() {
      busy = true;
      feedback = null;
      feedbackSuccess = false;
    });
    try {
      await action();
    } on CampusException catch (error) {
      if (mounted) setState(() => feedback = error.message);
    } on AuthException catch (error) {
      if (mounted) setState(() => feedback = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => feedback =
              'Unable to connect. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool recoveryVerified = false;

  Future<void> voluntaryLogout() async {
    if (!mounted) return;
    bool hasDrafts = false;
    try {
      hasDrafts = (await DeviceSession.current.drafts()).isNotEmpty;
    } catch (_) {}
    if (hasDrafts && mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Sign out and remove device drafts?'),
          content: const Text(
            'Your unpublished drafts, bookmarks and managed files on this device will be removed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Stay signed in'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Sign out'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }
    await logout();
  }

  Future<void> logout() async {
    final sid = DeviceSession.session;
    try {
      await DeviceSession.logout(sid);
    } finally {
      if (campusAuth.currentSession != null) await campusAuth.signOut();
    }
    if (!mounted) return;
    for (final controller in [
      email,
      password,
      code,
      name,
      cms,
      cmsNumber,
      degree,
      year,
    ]) {
      controller.clear();
    }
    account = null;
    sessionUid = null;
    identityUpdates = null;
    showPassword = false;
    terms = false;
    recoveryVerified = false;
    selectedCourse = null;
    selectedSession = null;
    category = 'Student';
    semester = 1;
    go('login');
  }

  Future<void> refreshAccount() async {
    final user = campusAuth.currentUser!;
    final ref = campusStore.doc('accounts/${user.id}');
    var snapshot = await ref.get();
    if (!snapshot.exists) {
      final decision = await campusClient.rpc('campus_session_access');
      if (decision == 'reauthenticate' || decision == 'held') {
        await logout();
        throw CampusException(
          'restricted',
          decision == 'held'
              ? 'Your identity requires administrator review.'
              : 'Sign in again to renew account access.',
        );
      }
    }
    final saved = user.userMetadata?['registration'];
    if (!snapshot.exists && saved is Map) {
      if (mounted) go('register');
      await campusAction('registerAccount', Map<String, dynamic>.from(saved));
      snapshot = await ref.get();
    }
    if (!mounted || campusAuth.currentUser?.id != user.id) return;
    sessionUid = user.id;
    final sid = localSession = DeviceSession.session;
    identityUpdates = ref.snapshots().asyncMap((r) async {
      if (campusAuth.currentUser?.id != user.id ||
          DeviceSession.session != sid) {
        return null;
      }
      await DeviceSession.observe(user.id, sid, r.data());
      return campusAuth.currentUser?.id == user.id &&
              DeviceSession.session == sid
          ? r.data()
          : null;
    });
    setState(() {
      account = snapshot.data();
      if (account != null) {
        name.text = account!['name'] ?? '';
        cms.text = account!['cmsId'] ?? '';
        degree.text = account!['degree'] ?? '';
        year.text = account!['graduationYear'] ?? '';
        semester = account!['semester'] ?? 1;
        category = account!['category'] == 'Alumni' ? 'Alumni' : 'Student';
      }
      page = account == null
          ? 'register'
          : account!['status'] == 'Pending Email Verification'
          ? 'otp'
          : 'campus';
    });
  }

  Future<void> register() async {
    if (!form.currentState!.validate()) {
      setState(
        () => feedback = category == 'Alumni'
            ? 'Please correct the highlighted fields above.'
            : 'Please correct the highlighted fields above. Use an email ending in @student.riphahsahiwal.edu.pk.',
      );
      return;
    }
    if (!terms) {
      setState(
        () => feedback = 'Please accept the Terms and Community Guidelines.',
      );
      return;
    }
    await perform(() async {
      final address = email.text.trim();
      final fields = {
        'name': name.text.trim(),
        'acceptPolicies': terms,
        'cmsId': completeCmsId,
        'category': category,
        'semester': semester,
        'degree': degree.text.trim(),
        'graduationYear': year.text.trim(),
      };
      if (campusAuth.currentUser == null) {
        final result = await campusAuth.signUp(
          email: address,
          password: password.text,
          data: {'registration': fields},
        );
        if (result.session == null) {
          if (mounted) go('otp');
          return;
        }
      }
      if (campusAuth.currentUser!.email?.toLowerCase() !=
          address.toLowerCase()) {
        throw const CampusException(
          'email-mismatch',
          'Sign out before registering another email.',
        );
      }
      await campusAction('registerAccount', fields);
      await refreshAccount();
    });
  }

  Widget field(
    String label,
    TextEditingController controller, {
    bool secret = false,
    TextInputType? keyboard,
    String? Function(String)? check,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey(label),
          controller: controller,
          obscureText: secret && !showPassword,
          autocorrect: !secret,
          enableSuggestions: !secret,
          keyboardType: keyboard,
          decoration: InputDecoration(
            hintText: secret
                ? 'Enter your password'
                : label == 'Email address'
                ? 'you@example.com'
                : label,
            suffixIcon: secret
                ? IconButton(
                    tooltip: showPassword ? 'Hide password' : 'Show password',
                    onPressed: () =>
                        setState(() => showPassword = !showPassword),
                    icon: Icon(
                      showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  )
                : null,
          ),
          validator: (value) =>
              check?.call(value?.trim() ?? '') ??
              ((value ?? '').trim().isEmpty ? 'This field is required.' : null),
        ),
      ],
    ),
  );

  Widget action(String label, VoidCallback onPressed) =>
      FilledButton(onPressed: busy ? null : onPressed, child: Text(label));

  Widget content() {
    switch (page) {
      case 'register':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Create your account to learn, connect and collaborate.',
            ),
            const SizedBox(height: 24),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'Student', label: Text('Student')),
                  ButtonSegment(value: 'Alumni', label: Text('Alumni')),
                ],
                selected: {category},
                onSelectionChanged: busy
                    ? null
                    : (value) => setState(() {
                        category = value.first;
                        semester = 1;
                      }),
              ),
            ),
            const SizedBox(height: 24),
            field('Full name', name),
            DropdownButtonFormField<String>(
              key: const ValueKey('Session'),
              initialValue: selectedSession,
              decoration: const InputDecoration(labelText: 'Session'),
              items: [
                for (
                  var year = DateTime.now().year + 1;
                  year >= (category == 'Alumni' ? 1950 : 2022);
                  year--
                )
                  for (final term in ['F', 'S'])
                    DropdownMenuItem(
                      value: '$term${(year % 100).toString().padLeft(2, '0')}',
                      child: Text(
                        '$term${(year % 100).toString().padLeft(2, '0')}',
                      ),
                    ),
              ],
              onChanged: (value) => setState(() => selectedSession = value),
              validator: (value) =>
                  value == null ? 'Select your session.' : null,
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              key: const ValueKey('Course'),
              isExpanded: true,
              initialValue: selectedCourse,
              decoration: const InputDecoration(labelText: 'Course'),
              items: [
                for (final entry in courses.entries)
                  DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.key == 'PHARMD' ? 'Pharm-D' : entry.key),
                  ),
              ],
              onChanged: (value) => setState(() => selectedCourse = value),
              validator: (value) =>
                  value == null ? 'Select your course.' : null,
            ),
            const SizedBox(height: 18),
            TextFormField(
              key: const ValueKey('CMS number'),
              controller: cmsNumber,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: InputDecoration(
                labelText: 'CMS number',
                prefixText: selectedSession == null || selectedCourse == null
                    ? null
                    : '$selectedSession-$selectedCourse-',
              ),
              onChanged: (_) => setState(() {}),
              validator: (value) => RegExp(r'^\d{4}$').hasMatch(value ?? '')
                  ? null
                  : 'Enter your four-digit CMS number.',
            ),
            Text(
              'Complete CMS ID: ${selectedSession ?? '___'}-${selectedCourse ?? '____'}-${cmsNumber.text.isEmpty ? '____' : cmsNumber.text}',
            ),
            const SizedBox(height: 18),
            field(
              category == 'Alumni' ? 'Personal email' : 'University email',
              email,
              keyboard: TextInputType.emailAddress,
              check: (value) =>
                  (category == 'Alumni'
                      ? RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value) &&
                            !value.toLowerCase().endsWith(
                              '@student.riphahsahiwal.edu.pk',
                            )
                      : isStudentAddress(value))
                  ? null
                  : 'Enter a valid ${category == 'Alumni' ? 'personal' : 'university'} email.',
            ),
            field(
              'Password',
              password,
              secret: true,
              check: (value) =>
                  value.length >= 8 ? null : 'Use at least 8 characters.',
            ),
            if (category != 'Alumni') ...[
              DropdownButtonFormField<int>(
                key: ValueKey(category),
                isExpanded: true,
                initialValue: semester,
                decoration: const InputDecoration(labelText: 'Semester'),
                items: List.generate(
                  8,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text('Semester ${index + 1}'),
                  ),
                ),
                onChanged: (value) => setState(() {
                  semester = value!;
                }),
              ),
            ] else ...[
              field('Degree', degree),
              field(
                'Graduation year',
                year,
                keyboard: TextInputType.number,
                check: (value) => RegExp(r'^\d{4}$').hasMatch(value)
                    ? null
                    : 'Enter a four-digit year.',
              ),
            ],
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: terms,
              onChanged: (value) => setState(() => terms = value!),
              title: const Text(
                'I agree to the Terms and Community Guidelines',
              ),
            ),
            action('Continue', register),
            TextButton(
              onPressed: busy ? null : () => perform(voluntaryLogout),
              child: const Text('Back to login'),
            ),
          ],
        );
      case 'otp':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Enter your six-digit email verification code.'),
            const SizedBox(height: 24),
            field(
              'Verification code',
              code,
              keyboard: TextInputType.number,
              check: (value) => RegExp(r'^\d{6}$').hasMatch(value)
                  ? null
                  : 'Enter six digits.',
            ),
            action('Verify email', () {
              if (form.currentState!.validate()) {
                perform(() async {
                  await campusAuth.verifyOTP(
                    email: email.text.trim(),
                    token: code.text.trim(),
                    type: OtpType.signup,
                  );
                  code.clear();
                  await refreshAccount();
                });
              }
            }),
            TextButton(
              onPressed: busy
                  ? null
                  : () => perform(() async {
                      await campusAuth.resend(
                        type: OtpType.signup,
                        email: email.text.trim(),
                      );
                      if (mounted) {
                        setState(() {
                          feedbackSuccess = true;
                          feedback =
                              'A new verification code has been requested.';
                        });
                      }
                    }),
              child: const Text('Resend code'),
            ),
            TextButton(
              onPressed: busy ? null : () => perform(voluntaryLogout),
              child: const Text('Back to login'),
            ),
          ],
        );
      case 'recover':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            field(
              'Recovery code',
              code,
              keyboard: TextInputType.number,
              check: (value) => RegExp(r'^\d{6}$').hasMatch(value)
                  ? null
                  : 'Enter the six-digit recovery code.',
            ),
            field(
              'New password',
              password,
              secret: true,
              check: (value) =>
                  value.length >= 8 ? null : 'Use at least 8 characters.',
            ),
            action('Update password', () {
              if (!form.currentState!.validate()) return;
              perform(() async {
                if (!recoveryVerified) {
                  await campusAuth.verifyOTP(
                    email: email.text.trim(),
                    token: code.text.trim(),
                    type: OtpType.recovery,
                  );
                  recoveryVerified = true;
                }
                await campusAuth.updateUser(
                  UserAttributes(password: password.text),
                );
                await logout();
                if (mounted) {
                  setState(() {
                    feedbackSuccess = true;
                    feedback =
                        'Password updated. Sign in with your new password.';
                  });
                }
              });
            }),
            TextButton(
              onPressed: busy ? null : () => perform(voluntaryLogout),
              child: const Text('Back to login'),
            ),
          ],
        );
      case 'reset':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter your account email. We will send a recovery code.',
            ),
            const SizedBox(height: 24),
            field('Email address', email, keyboard: TextInputType.emailAddress),
            action('Send recovery code', () {
              if (form.currentState!.validate()) {
                perform(() async {
                  await campusAuth.resetPasswordForEmail(email.text.trim());
                  code.clear();
                  password.clear();
                  if (mounted) go('recover');
                  if (mounted) {
                    setState(() {
                      feedbackSuccess = true;
                      feedback = 'If this email has an account, a recovery code has been requested.';
                    });
                  }
                });
              }
            }),
            TextButton(
              onPressed: busy ? null : () => go('login'),
              child: const Text('Back to login'),
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Your campus community is waiting.'),
            const SizedBox(height: 28),
            field('Email address', email, keyboard: TextInputType.emailAddress),
            field('Password', password, secret: true),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: busy ? null : () => go('reset'),
                child: const Text('Forgot password?'),
              ),
            ),
            action('Log in', () {
              if (form.currentState!.validate()) {
                perform(() async {
                  try {
                    await campusAuth.signInWithPassword(
                      email: email.text.trim(),
                      password: password.text,
                    );
                  } on AuthException catch (e) {
                    if (e.code != 'email_not_confirmed') rethrow;
                    if (mounted) go('otp');
                    return;
                  }
                  await refreshAccount();
                });
              }
            }),
            TextButton(
              onPressed: busy ? null : () => go('register'),
              child: const Text('New here? Create an account'),
            ),
            const SizedBox(height: 20),
            const Card(
              color: CampusColors.tint,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Campus members only\nRiphah International University, Sahiwal',
                ),
              ),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (page == 'campus') {
      return IdentityGate(
        key: ValueKey(sessionUid),
        accounts: identityUpdates!,
        onLogout: () => perform(voluntaryLogout),
        workspace: (admin, account) => CampusWorkspace(
          admin: admin,
          onLogout: () => perform(voluntaryLogout),
        ),
      );
    }
    final title = {
      'login': 'Welcome back',
      'register': 'Join your campus',
      'otp': 'Check your inbox',
      'reset': 'Forgot your password?',
      'recover': 'Reset your password',
      'status': account?['status'] == 'Active'
          ? 'Your campus account'
          : 'Your review is underway',
    }[page]!;
    final formWidget = Align(
      alignment: MediaQuery.sizeOf(context).width < 900
          ? Alignment.topCenter
          : Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: HomeStyle.heading(36)),
                const SizedBox(height: 14),
                content(),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: LinearProgressIndicator(),
                  ),
                if (feedback != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: CampusNotice(
                      feedback!,
                      tone: feedbackSuccess
                          ? NoticeTone.success
                          : NoticeTone.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 900) {
              return Column(
                children: [
                  const Material(
                    color: Colors.white,
                    child: SizedBox(
                      height: 64,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: CampusBrand(),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: formWidget,
                    ),
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(flex: 43, child: const AuthBrandPanel()),
                Expanded(
                  flex: 57,
                  child: Material(color: Colors.white, child: formWidget),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

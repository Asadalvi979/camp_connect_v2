import 'design/journal_tokens.dart';
import 'local/session.dart';
import 'local/store.dart' show DraftRepository;
import 'backend/academic_catalog.dart';
import 'features/cms_registration.dart';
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
              padding: const EdgeInsets.all(JournalTokens.sectionGap),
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
  final cmsNumber = TextEditingController();
  CatalogItem? admissionSession;
  final department = TextEditingController();
  final confirmation = TextEditingController();
  AcademicSelection academic = const AcademicSelection();
  bool historical = false;
  final degree = TextEditingController();
  final year = TextEditingController();
  final code = TextEditingController();
  String page = 'login';
  String category = 'Student';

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
        if (!mounted) return;
        if (event.event == AuthChangeEvent.passwordRecovery &&
            event.session != null) {
          final user = event.session!.user;
          recoveryUid = user.id;
          email.text = user.email ?? '';
          password.clear();
          confirmation.clear();
          Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
          go('recover');
          return;
        }
        if (recoveryUid != null && recoveryUid != event.session?.user.id) {
          recoveryUid = null;
        }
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
          if (user != null && page != 'recover') {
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
    resendTimer?.cancel();
    for (final controller in [
      email,
      password,
      name,
      cmsNumber,
      department,
      confirmation,
      degree,
      year,
      code,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void go(String next) => setState(() {
    if (next != 'recover') recoveryUid = null;
    if (page != next) {
      confirmation.clear();
      password.clear();
      code.clear();
      showPassword = false;
    }
    page = next;
    feedback = null;
  });

  Future<void> perform(Future<void> Function() action) async {
    if (busy || !mounted) return;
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
      if (!mounted) return;
      setState(
        () => feedback = switch (error.code) {
          'over_email_send_rate_limit' || 'over_request_rate_limit' =>
            'Too many requests. Wait a minute and retry.',
          'otp_expired' =>
            'This code is invalid or has expired. Request a new code.',
          _ when page == 'register' &&
                  (error.code == 'unexpected_failure' ||
                      error.statusCode == '500') =>
            'Registration could not be saved. The CMS ID may already be reserved or the catalog may have changed. Check your details before retrying.',
          'weak_password' =>
            'Choose a stronger password of at least eight characters.',
          _ =>
            page == 'login' ? 'Sign-in failed. Check your email and password.' : 'The request could not be completed. Check your details and try again.',
        },
      );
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

  String? recoveryUid;
  Timer? resendTimer;
  int resendSeconds = 0;
  void startResendTimer() {
    resendTimer?.cancel();
    final until = DateTime.now().add(const Duration(seconds: 60));
    setState(() => resendSeconds = 60);
    resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final seconds = (until.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil()
          .clamp(0, 60);
      setState(() => resendSeconds = seconds);
      if (seconds == 0) timer.cancel();
    });
  }

  String get maskedAddress {
    final parts = email.text.trim().split('@');
    return parts.length == 2 && parts.first.isNotEmpty
        ? '${parts.first[0]}•••@${parts.last}'
        : 'your mailbox';
  }

  Widget confirmPassword() => field(
    'Confirm password',
    confirmation,
    secret: true,
    check: (value) => value == password.text && value.isNotEmpty
        ? null
        : 'Passwords must match.',
  );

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
      cmsNumber,
      department,
      confirmation,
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
    recoveryUid = null;
    resendTimer?.cancel();
    resendSeconds = 0;
    category = 'Student';
    academic = const AcademicSelection();
    admissionSession = null;
    historical = false;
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
    if (!mounted ||
        campusAuth.currentUser?.id != user.id ||
        page == 'recover' && recoveryUid == user.id) {
      return;
    }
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
        department.text = account!['department'] ?? '';
        degree.text = account!['degree'] ?? '';
        year.text = account!['graduationYear'] ?? '';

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
        'cmsId': generatedCms(
          admissionSession,
          academic.program,
          cmsNumber.text,
        ),
        'registrationNumber': cmsNumber.text,
        'admissionSessionId': admissionSession!.id.value,
        ...academic.ids,
        'category': category,
        if (category == 'Alumni' && historical) ...{
          'historicalAcademic': true,
          'department': department.text.trim(),
          'degree': degree.text.trim(),
        },
        'graduationYear': year.text.trim(),
      };
      if (campusAuth.currentUser == null) {
        final result = await campusAuth.signUp(
          email: address,
          password: password.text,
          data: {'registration': fields},
        );
        if (result.session == null) {
          if (mounted) {
            go('otp');
            startResendTimer();
          }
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
    padding: const EdgeInsets.only(bottom: JournalTokens.inset),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: ValueKey(label),
          controller: controller,
          obscureText: secret && !showPassword,
          enabled: !busy,
          autofillHints: [
            if (keyboard == TextInputType.emailAddress)
              AutofillHints.email
            else if (controller == code)
              AutofillHints.oneTimeCode
            else if (secret)
              page == 'login'
                  ? AutofillHints.password
                  : AutofillHints.newPassword
            else if (controller == name)
              AutofillHints.name,
          ],
          inputFormatters: controller == code
              ? [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ]
              : null,
          textInputAction: TextInputAction.next,
          autocorrect: !secret,
          enableSuggestions: !secret,
          keyboardType: keyboard,
          decoration: InputDecoration(
            labelText: label,
            hintText: secret
                ? 'Enter your password'
                : label == 'Email address'
                ? 'you@example.com'
                : label,
            suffixIcon: secret && controller != confirmation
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
              check?.call(secret ? value ?? '' : value?.trim() ?? '') ??
              ((value ?? '').trim().isEmpty ? 'This field is required.' : null),
        ),
      ],
    ),
  );

  Widget action(String label, VoidCallback onPressed) =>
      FilledButton(onPressed: busy ? null : onPressed, child: Text(label));

  Widget section(String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: JournalTokens.inset),
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );
  Widget content() {
    switch (page) {
      case 'register':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Create your account to learn, connect and collaborate.',
            ),
            const SizedBox(height: JournalTokens.sectionGap),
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
                        admissionSession = null;
                        academic = const AcademicSelection();
                        historical = false;
                      }),
              ),
            ),
            const SizedBox(height: JournalTokens.sectionGap),
            section('Personal information'),
            field('Full name', name),
            section('Academic information'),
            if (category == 'Alumni')
              CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                value: historical,
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        historical = v!;
                        academic = const AcademicSelection();
                        admissionSession = null;
                      }),
                title: const Text('Use historical admission records'),
              ),
            CmsRegistration(
              selection: academic,
              session: admissionSession,
              number: cmsNumber,
              student: category == 'Student',
              historical: historical,
              enabled: !busy,
              onSelection: (v) => setState(() => academic = v),
              onSession: (v) => setState(() => admissionSession = v),
              onNumber: (_) => setState(() {}),
            ),
            if (historical && category == 'Alumni') ...[
              field('Recorded department', department),
              field('Recorded degree program', degree),
              const Text(
                'Choose the approved code for your original program. Your recorded details go to Alumni review. An unlisted code requires catalog review before registration.',
              ),
            ],
            if (category == 'Alumni') ...[
              field(
                'Graduation year',
                year,
                keyboard: TextInputType.number,
                check: (value) => RegExp(r'^\d{4}$').hasMatch(value)
                    ? null
                    : 'Enter a four-digit year.',
              ),
            ],
            section('Account security'),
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
            confirmPassword(),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: terms,
              onChanged: (value) => setState(() => terms = value!),
              title: const Text(
                'I agree to the Terms and Community Guidelines',
              ),
            ),
            Wrap(
              children: [
                for (final title in ['Terms of Use', 'Community Guidelines'])
                  TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: Text(title),
                        content: FutureBuilder<String>(
                          future: rootBundle.loadString(
                            title == 'Terms of Use'
                                ? 'assets/policies/development_terms.txt'
                                : 'assets/policies/development_guidelines.txt',
                          ),
                          builder: (context, snapshot) => SingleChildScrollView(
                            child: snapshot.hasError
                                ? const Text(
                                    'Policy document unavailable. Close and retry.',
                                  )
                                : snapshot.hasData
                                ? SelectableText(snapshot.requireData)
                                : const LinearProgressIndicator(),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                    child: Text(title),
                  ),
              ],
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
            Text(
              'Enter the six-digit code sent to $maskedAddress. It expires after five minutes.',
            ),
            const SizedBox(height: JournalTokens.sectionGap),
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
              onPressed: busy || resendSeconds > 0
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
                        code.clear();
                        startResendTimer();
                      }
                    }),
              child: Text(
                resendSeconds > 0
                    ? 'Resend in ${resendSeconds}s'
                    : 'Resend code',
              ),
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
            if (recoveryUid == null)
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
            confirmPassword(),
            action('Update password', () {
              if (!form.currentState!.validate()) return;
              perform(() async {
                final nextPassword = password.text;
                final address = email.text.trim().toLowerCase();
                if (recoveryUid == null) {
                  final verified = await campusAuth.verifyOTP(
                    email: email.text.trim(),
                    token: code.text.trim(),
                    type: OtpType.recovery,
                  );
                  recoveryUid = verified.user?.id;
                }
                if (recoveryUid == null ||
                    campusAuth.currentUser?.id != recoveryUid ||
                    campusAuth.currentUser?.email?.toLowerCase() != address) {
                  throw const CampusException(
                    'expired',
                    'Request a new recovery code.',
                  );
                }
                await campusAuth.updateUser(
                  UserAttributes(password: nextPassword),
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
            const SizedBox(height: JournalTokens.sectionGap),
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
              onPressed: busy
                  ? null
                  : () {
                      if (form.currentState!.validate()) go('recover');
                    },
              child: const Text('I already have a recovery code'),
            ),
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
        constraints: BoxConstraints(maxWidth: page == 'register' ? 680 : 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(JournalTokens.sectionGap),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: CampusBrand(),
                ),
                const SizedBox(height: JournalTokens.sectionGap),
                Text(title, style: HomeStyle.heading(36)),
                const SizedBox(height: JournalTokens.inset),
                content(),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(JournalTokens.inset),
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
    return Scaffold(body: SafeArea(child: formWidget));
  }
}

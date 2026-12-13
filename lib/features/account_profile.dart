import '../design/journal_tokens.dart';

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../backend/campus_backend.dart';
import 'academic_correction.dart';
import 'community_photos.dart';
import 'profile_components.dart';
import 'ui_components.dart';

typedef AccountData = Map<String, dynamic>;

class IdentityPhoto extends StatefulWidget {
  const IdentityPhoto({super.key, required this.path, required this.name});
  final String? path;
  final String name;
  @override
  State<IdentityPhoto> createState() => _IdentityPhotoState();
}

class _IdentityPhotoState extends State<IdentityPhoto> {
  Future<Uint8List>? bytes;
  void load() {
    bytes = widget.path == null ? null : loadIdentityFile(widget.path!);
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(IdentityPhoto old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    key: ValueKey(widget.path),
    future: bytes,
    builder: (c, s) {
      if (s.hasData) {
        return Semantics(
          image: true,
          label: 'Profile photo of ${widget.name}',
          child: CircleAvatar(
            radius: 36,
            backgroundImage: MemoryImage(s.data!),
          ),
        );
      }
      if (s.hasError) return const Text('Photo unavailable');
      return MemberAvatar(widget.name, radius: 36);
    },
  );
}

class ProfileEditor extends StatefulWidget {
  const ProfileEditor({super.key, required this.profile});
  final AccountData profile;
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  final form = GlobalKey<FormState>();
  final controllers = <String, TextEditingController>{};
  late bool showBio, showLinks;
  bool dirty = false, leaving = false;
  late String? avatar;
  bool busy = false;
  Uint8List? preview;
  String? message;
  bool get alumni => widget.profile['category'] == 'Alumni';
  Map<String, String> get labels => {
    'name': 'Full name',
    if (alumni) ...{
      'jobTitle': 'Job title',
      'company': 'Company',
      'industry': 'Industry',
    },
    'bio': 'Biography',
    'skills': 'Skills',
    'interests': 'Interests',
    'links': 'Professional links',
  };
  @override
  void initState() {
    super.initState();
    for (final key in labels.keys) {
      controllers[key] = TextEditingController(
        text: widget.profile[key]?.toString() ?? '',
      );
    }
    showBio = widget.profile['showBio'] == true;
    showLinks = widget.profile['showLinks'] == true;
    avatar = widget.profile['avatarPath'];
  }

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await task();
    } catch (e) {
      if (mounted) {
        setState(
          () => message = e is CampusException
              ? e.message
              : 'Could not save. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> photo(bool remove) async {
    String? content;
    if (!remove) {
      final codec = await ui.instantiateImageCodec(preview!);
      try {
        final image = (await codec.getNextFrame()).image;
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        final side = image.width > image.height ? image.width : image.height;
        final w = image.width * 128 / side, h = image.height * 128 / side;
        canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          Rect.fromLTWH((128 - w) / 2, (128 - h) / 2, w, h),
          Paint()..filterQuality = FilterQuality.medium,
        );
        final picture = recorder.endRecording();
        final resized = await picture.toImage(128, 128);
        try {
          content = base64Encode(
            (await resized.toByteData(
              format: ui.ImageByteFormat.rawStraightRgba,
            ))!.buffer.asUint8List(),
          );
        } finally {
          resized.dispose();
          picture.dispose();
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    }
    final result = await campusAction('saveIdentityFile', {
      'kind': 'avatar',
      'previous': avatar,
      'remove': remove,
      'content': content,
    });
    if (mounted) {
      setState(() {
        avatar = result['path'];
        preview = null;
        message = remove ? 'Photo removed.' : 'Photo updated.';
      });
    }
  }

  String? validate(String key, String raw) {
    final v = raw.trim();
    if (key == 'name' && v.isEmpty) return 'Enter your name.';
    final max = switch (key) {
      'bio' || 'links' => 1000,
      'skills' || 'interests' => 500,
      _ => 100,
    };
    if (v.length > max) return 'Use up to $max characters.';
    if (key == 'links' &&
        v.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).any((s) {
          final uri = Uri.tryParse(s);
          return uri == null ||
              uri.scheme != 'https' ||
              !uri.host.contains('.') ||
              uri.userInfo.isNotEmpty;
        })) {
      return 'Enter complete HTTPS links, one per line.';
    }
    return null;
  }

  Widget input(String key) => Padding(
    padding: const EdgeInsets.only(bottom: JournalTokens.inset),
    child: TextFormField(
      controller: controllers[key],
      enabled: !busy,
      decoration: InputDecoration(
        labelText: labels[key],
        helperText: key == 'links' ? 'One HTTPS link per line' : null,
      ),
      maxLines: ['links', 'bio'].contains(key) ? 3 : 1,
      validator: (v) => validate(key, v ?? ''),
    ),
  );

  Future<void> confirmLeave() async {
    if (busy) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Discard changes'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      setState(() => leaving = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: leaving || (!busy && !dirty && preview == null),
    onPopInvokedWithResult: (popped, _) {
      if (!popped) confirmLeave();
    },
    child: Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Form(
              key: form,
              onChanged: () {
                if (!dirty) setState(() => dirty = true);
              },
              child: ListView(
                padding: const EdgeInsets.all(JournalTokens.sectionGap),
                children: [
                  const _SectionTitle('Profile photo'),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: preview == null
                        ? IdentityPhoto(
                            path: avatar,
                            name: widget.profile['name'],
                          )
                        : Image.memory(
                            preview!,
                            height: 96,
                            width: 96,
                            fit: BoxFit.contain,
                            semanticLabel: 'Selected photo preview',
                          ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => run(() async {
                                final files = await choosePostPhotos();
                                if (files.isEmpty) return;
                                if (files.length != 1) {
                                  throw const CampusException(
                                    'invalid',
                                    'Choose one portrait.',
                                  );
                                }
                                final photo = await PostPhoto.read(
                                  files.single,
                                );
                                if (mounted) {
                                  setState(() => preview = photo.bytes);
                                }
                              }),
                        child: const Text('Choose photo'),
                      ),
                      if (preview != null)
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => run(() => photo(false)),
                          child: const Text('Save photo'),
                        ),
                      if (avatar != null)
                        TextButton(
                          onPressed: busy ? null : () => run(() => photo(true)),
                          child: const Text('Remove photo'),
                        ),
                    ],
                  ),
                  const _SectionTitle('Personal information'),
                  input('name'),
                  input('bio'),
                  const _SectionTitle('Education'),
                  Text(
                    _education(widget.profile).isEmpty
                        ? 'No academic details recorded.'
                        : _education(widget.profile),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: busy
                          ? null
                          : () async {
                              final sent = await showDialog<bool>(
                                context: context,
                                builder: (_) =>
                                    AcademicCorrection(account: widget.profile),
                              );
                              if (sent == true && mounted) {
                                setState(
                                  () => message = 'Academic correction submitted for review.',
                                );
                              }
                            },
                      child: const Text('Request academic correction'),
                    ),
                  ),
                  if ((widget.profile['academicRequests'] as List? ?? [])
                      .isNotEmpty)
                    Text(
                      'Latest correction: ${widget.profile['academicRequests'][0]['decision'] ?? 'pending review'}',
                    ),
                  for (final key in ['skills', 'interests'])
                    _ProfileEntries(
                      label: labels[key]!,
                      controller: controllers[key]!,
                      enabled: !busy,
                      onChanged: () => setState(() => dirty = true),
                    ),
                  if (alumni) ...[
                    const _SectionTitle('Professional information'),
                    LayoutBuilder(
                      builder: (c, box) =>
                          box.maxWidth >= 540 &&
                              MediaQuery.textScalerOf(c).scale(16) <= 22
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: input('jobTitle')),
                                const SizedBox(width: 16),
                                Expanded(child: input('company')),
                              ],
                            )
                          : Column(
                              children: [input('jobTitle'), input('company')],
                            ),
                    ),
                    input('industry'),
                  ],
                  input('links'),
                  const _SectionTitle('Privacy'),
                  SwitchListTile(
                    title: const Text('Show biography to campus members'),
                    value: showBio,
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            showBio = v;
                            dirty = true;
                          }),
                  ),
                  SwitchListTile(
                    title: const Text('Show links to campus members'),
                    value: showLinks,
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            showLinks = v;
                            dirty = true;
                          }),
                  ),
                  if (message != null)
                    Semantics(liveRegion: true, child: CampusNotice(message!)),
                  if (busy) const LinearProgressIndicator(),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () {
                            if (!form.currentState!.validate()) return;
                            if (preview != null) {
                              setState(
                                () => message = 'Save the selected photo before saving the profile.',
                              );
                              return;
                            }
                            run(() async {
                              await campusAction('saveProfile', {
                                for (final e in controllers.entries)
                                  e.key: e.value.text.trim(),
                                'revision': widget.profile['revision'],
                                'showBio': showBio,
                                'showLinks': showLinks,
                              });
                              if (context.mounted) {
                                setState(() => leaving = true);
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (context.mounted) {
                                    Navigator.pop(context, true);
                                  }
                                });
                              }
                            });
                          },
                    child: const Text('Save profile'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class OwnProfile extends StatefulWidget {
  const OwnProfile({
    super.key,
    required this.account,
    required this.onSettings,
  });
  final AccountData account;
  final VoidCallback onSettings;
  @override
  State<OwnProfile> createState() => _OwnProfileState();
}

class _OwnProfileState extends State<OwnProfile> {
  late Future<dynamic> profile;
  void load() {
    profile = campusAction('personalProfile', {});
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(OwnProfile old) {
    super.didUpdateWidget(old);
    if (old.account != widget.account) load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: profile,
    builder: (context, s) {
      if (s.hasError) {
        return TextButton(
          onPressed: () => setState(load),
          child: const Text('Profile unavailable. Retry'),
        );
      }
      if (!s.hasData) return const LinearProgressIndicator();
      final p = Map<String, dynamic>.from(s.data);
      return ProfileSummary(
        profile: p,
        onSettings: widget.onSettings,
        onEdit: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProfileEditor(profile: p)),
          );
          if (mounted) setState(load);
        },
      );
    },
  );
}

String _education(AccountData p) => [
  p['department'],
  p['degree'],
  if (p['semester'] != null) 'Semester ${p['semester']}',
  if (p['graduationYear'] != null) 'Class of ${p['graduationYear']}',
].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(label, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

class _ProfileEntries extends StatefulWidget {
  const _ProfileEntries({
    required this.label,
    required this.controller,
    required this.onChanged,
    required this.enabled,
  });
  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final bool enabled;
  @override
  State<_ProfileEntries> createState() => _ProfileEntriesState();
}

class _ProfileEntriesState extends State<_ProfileEntries> {
  final entry = TextEditingController();
  String? error;
  @override
  void dispose() {
    entry.dispose();
    super.dispose();
  }

  List<String> get items => widget.controller.text
      .split(',')
      .map((v) => v.trim())
      .where((v) => v.isNotEmpty)
      .toList();
  void change(List<String> values) {
    widget.controller.text = values.join(', ');
    entry.clear();
    setState(() => error = null);
    widget.onChanged();
  }

  void add() {
    final value = entry.text.trim();
    if (value.isEmpty) return;
    final next = [...items, value];
    if (value.contains(',') ||
        items.any((v) => v.toLowerCase() == value.toLowerCase()) ||
        next.join(', ').length > 500) {
      setState(
        () => error =
            'Add a unique entry without commas, within 500 characters total.',
      );
      return;
    }
    change(next);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle(widget.label),
      Wrap(
        spacing: 6,
        children: [
          for (final (i, item) in items.indexed)
            InputChip(
              label: Text(item),
              onDeleted: widget.enabled
                  ? () => change(items..removeAt(i))
                  : null,
            ),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: entry,
              enabled: widget.enabled,
              validator: (v) => (v ?? '').trim().isEmpty
                  ? null
                  : 'Add or clear this entry before saving.',
              decoration: InputDecoration(
                labelText: 'New entry',
                errorText: error,
              ),
              onFieldSubmitted: (_) => add(),
            ),
          ),
          IconButton(
            tooltip: 'Add to ${widget.label.toLowerCase()}',
            onPressed: widget.enabled ? add : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    ],
  );
}

class ProfileSummary extends StatelessWidget {
  const ProfileSummary({
    super.key,
    required this.profile,
    this.onEdit,
    this.onSettings,
  });
  final AccountData profile;
  final VoidCallback? onEdit, onSettings;
  @override
  Widget build(BuildContext context) {
    final p = profile,
        name = p['name'] ?? 'Campus member',
        education = _education(p);
    final sections = <String, String>{
      'About': p['bio'] ?? '',
      'Education': education,
      if (p['category'] == 'Alumni')
        'Professional information': [
          p['jobTitle'],
          p['company'],
          p['industry'],
        ].whereType<String>().where((v) => v.isNotEmpty).join(' · '),
      'Skills': p['skills'] ?? '',
      'Interests': p['interests'] ?? '',
      'Professional links': p['links'] ?? '',
    };
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CampusProfileHeader(
              avatar: IdentityPhoto(path: p['avatarPath'], name: name),
              name: name,
              role: p['category'],
              department: p['department'] ?? '',
              education: p['degree'] ?? '',
            ),
            if (onEdit != null) const SizedBox(height: JournalTokens.inset),
            if (onEdit != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit profile'),
                    ),
                    TextButton.icon(
                      onPressed: onSettings,
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Settings and privacy'),
                    ),
                  ],
                ),
              ),
            if (onEdit != null && p['cmsId'] is String)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SelectableText('Private CMS ID · ${p['cmsId']}'),
              ),
            for (final section in sections.entries)
              if (section.value.isNotEmpty || onEdit != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              section.key,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (section.value.isEmpty) ...[
                            Text(
                              'No ${section.key == 'About' ? 'biography' : section.key.toLowerCase()} added.',
                            ),
                            TextButton(
                              onPressed: onEdit,
                              child: const Text('Add information'),
                            ),
                          ] else if ([
                            'Skills',
                            'Interests',
                          ].contains(section.key))
                            Wrap(
                              spacing: 6,
                              children: [
                                for (final value in section.value.split(','))
                                  if (value.trim().isNotEmpty)
                                    Chip(label: Text(value.trim())),
                              ],
                            )
                          else
                            SelectableText(section.value),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

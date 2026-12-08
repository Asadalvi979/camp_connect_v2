import 'package:file_selector/file_selector.dart' show XFile;
import 'package:flutter/material.dart';

import '../backend/campus_backend.dart';
import 'community_photos.dart';
import 'ui_components.dart';

class CommunityComposer extends StatefulWidget {
  const CommunityComposer({
    super.key,
    required this.heading,
    required this.submitLabel,
    required this.onSubmit,
    this.title,
    this.body = '',
    this.allowPrompts = false,
    this.allowPhotos = false,
    this.existingPhotos = const [],
    this.pickPhotos = choosePostPhotos,
  });

  final String heading, submitLabel, body;
  // A null title means this is a reply, which has no title field.
  final String? title;
  final bool allowPrompts, allowPhotos;
  final List<String> existingPhotos;
  final Future<List<XFile>> Function() pickPhotos;
  final Future<void> Function(
    String title,
    String body,
    List<PostPhoto> photos,
    ValueChanged<String> onProgress,
  )
  onSubmit;

  @override
  State<CommunityComposer> createState() => _CommunityComposerState();
}

class _CommunityComposerState extends State<CommunityComposer> {
  late final title = TextEditingController(text: widget.title);
  late final body = TextEditingController(text: widget.body);
  final form = GlobalKey<FormState>();
  final bodyFocus = FocusNode();
  bool busy = false;
  bool showValidation = false;
  final photos = <PostPhoto>[];
  String? error, progress;

  Future<void> addPhotos() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final files = await widget.pickPhotos();
      final added = <PostPhoto>[];
      String? notice;
      for (final file in files) {
        if (photos.length + added.length == maxPostPhotos) {
          notice = 'A post can have five photos. Remove one to choose another.';
          break;
        }
        try {
          final photo = await PostPhoto.read(file);
          if ([...photos, ...added].any((p) => p.hash == photo.hash)) {
            notice = 'That photo is already in your post.';
          } else {
            added.add(photo);
          }
        } on CampusException catch (e) {
          notice = e.message;
        }
      }
      if (mounted) {
        setState(() {
          photos.addAll(added);
          error = notice;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not open the photos. Try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    bodyFocus.dispose();
    super.dispose();
  }

  void usePrompt(String prompt) {
    final draft = body.text.trimRight();
    final value = draft.isEmpty ? prompt : '$draft\n\n$prompt';
    if (value.characters.length > 3000) {
      setState(() => error = 'There is not enough space to add this prompt.');
      return;
    }
    body.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    setState(() => error = null);
    bodyFocus.requestFocus();
  }

  Future<void> submit() async {
    if (busy) return;
    if (!form.currentState!.validate()) {
      setState(() => showValidation = true);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.onSubmit(
        title.text.trim(),
        body.text.trim(),
        List.unmodifiable(photos),
        (value) {
          if (mounted) setState(() => progress = value);
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          progress = null;
          error = e is CampusException
              ? e.message
              : 'Could not save. Your draft is here. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      scrollable: true,
      title: Text(widget.heading),
      content: SizedBox(
        width: 460,
        child: Form(
          key: form,
          autovalidateMode: showValidation
              ? AutovalidateMode.always
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.title != null) ...[
                TextFormField(
                  controller: title,
                  enabled: !busy,
                  maxLength: 150,
                  decoration: const InputDecoration(
                    labelText: 'Title (optional)',
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (widget.allowPrompts)
                Align(
                  alignment: Alignment.centerLeft,
                  child: PopupMenuButton<String>(
                    enabled: !busy,
                    tooltip: 'Start with a prompt',
                    onSelected: usePrompt,
                    itemBuilder: (_) => [
                      for (final question in [
                        'What topic would you like help with this week?',
                        'Which resource helped you understand a tricky idea?',
                        'What are you working on, and where would you like feedback?',
                      ])
                        PopupMenuItem(value: question, child: Text(question)),
                    ],
                    child: const ExcludeSemantics(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Icon(
                              Icons.lightbulb_outline,
                              size: 18,
                              color: campusPrimary,
                            ),
                            Text(
                              'Start with a prompt',
                              style: TextStyle(
                                color: campusPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Icon(
                              Icons.expand_more,
                              size: 16,
                              color: campusPrimary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              TextFormField(
                controller: body,
                focusNode: bodyFocus,
                enabled: !busy,
                minLines: 3,
                maxLines: 6,
                maxLength: widget.title == null ? 1500 : 3000,
                decoration: InputDecoration(
                  alignLabelWithHint: true,
                  labelText: widget.title == null ? 'Your reply' : 'Post text',
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty &&
                        photos.isEmpty &&
                        widget.existingPhotos.isEmpty
                    ? (widget.allowPhotos
                          ? 'Add a photo or write something first.'
                          : 'Write something first.')
                    : null,
              ),
              if (widget.allowPhotos) ...[
                if (photos.isNotEmpty)
                  PostPhotoCarousel(
                    count: photos.length,
                    itemBuilder: (_, i) =>
                        PostPhotoImage(bytes: photos[i].bytes),
                    onRemove: busy
                        ? null
                        : (i) => setState(() {
                            photos.removeAt(i);
                            error = null;
                          }),
                    onMoveEarlier: busy
                        ? null
                        : (i) => setState(
                            () => photos.insert(i - 1, photos.removeAt(i)),
                          ),
                  ),
                OutlinedButton.icon(
                  onPressed: busy || photos.length >= maxPostPhotos
                      ? null
                      : addPhotos,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text('Add photos (${photos.length}/$maxPostPhotos)'),
                ),
                Text(
                  'JPG, PNG or WebP · Up to 5 MB each',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (widget.existingPhotos.isNotEmpty)
                StoredPostGallery(paths: widget.existingPhotos),
              if (progress != null)
                Semantics(liveRegion: true, child: Text(progress!)),
              if (error != null) CampusNotice(error!, tone: NoticeTone.error),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : submit,
          child: Text(busy ? 'Saving…' : widget.submitLabel),
        ),
      ],
    ),
  );
}

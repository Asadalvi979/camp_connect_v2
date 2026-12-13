import 'dart:typed_data';

import '../local/draft_editor.dart';
import '../local/store.dart';
import '../local/session.dart';

import 'package:file_selector/file_selector.dart' show XFile;
import 'package:flutter/material.dart';

import '../backend/campus_backend.dart';
import 'community_photos.dart';
import 'academic_selectors.dart';
import '../backend/academic_catalog.dart';
import '../design/post_card.dart';
import '../design/journal_tokens.dart';
import 'ui_components.dart';

Future<bool?> openPostDraft(
  BuildContext context,
  String communityId, {
  bool offline = false,
  bool startWithPhotos = false,
  String? communityName,
  CampusRow? editing,
  String? localDraftId,
}) async {
  DraftEditor? editor;
  try {
    editor = await DraftEditor.open(
      'post',
      localDraftId ??
          (editing == null
              ? 'post:$communityId'
              : 'edit:$communityId:${editing.id}'),
    );
    final draft = editor;
    final recovered = await draft.account.photos(draft.id);
    final photos = <PostPhoto>[];
    for (final bytes in recovered.whereType<Uint8List>()) {
      photos.add(await PostPhoto.read(XFile.fromData(bytes)));
    }
    final published = postPhotoPaths(editing?['photoPaths']).toSet();
    if (editing != null && draft.data == null) {
      for (final path in published) {
        photos.add(
          await PostPhoto.read(XFile.fromData(await loadPostPhoto(path))),
        );
      }
    }
    final expected =
        draft.data?.fields['expectedUpdate'] ??
        (editing?['updatedAt'] as DateTime?)?.millisecondsSinceEpoch;
    final fields = draft.data?.fields;
    final editId = editing?.id ?? fields?['editPostId'] as String?;
    final hasDraftCategory = fields?.containsKey('categoryId') == true;
    final categoryId = hasDraftCategory
        ? fields!['categoryId']
        : (editing?['categoryId']);
    final categoryName = hasDraftCategory
        ? fields!['categoryName']
        : (editing?['categoryName']);
    await draft.account.verify();
    draft.guard();
    if (!context.mounted) return null;
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: false,
      builder: (_) => CommunityComposer(
        heading: editId == null ? 'New post' : 'Edit post',
        submitLabel: editId == null ? 'Publish' : 'Save changes',
        title: draft.data?.fields['title'] ?? editing?['title'] ?? '',
        body: draft.data?.fields['content'] ?? editing?['content'] ?? '',
        allowPhotos: true,
        allowPrompts: true,
        startWithPhotos: startWithPhotos,
        editor: draft,
        communityId: communityId,
        communityName: communityName,
        offline: offline,
        recovered: photos,
        missing: draft.data == null ? 0 : recovered.length - photos.length,
        expectedUpdate: expected as int?,
        editId: editId,
        originalCategoryId: editing?['categoryId'],
        initialCategory: categoryId is String && categoryName is String
            ? CatalogItem.fromJson({
                'id': categoryId,
                'name': categoryName,
                'kind': 'category',
                'domain': 'community',
              })
            : null,
        onSubmit: (title, body, images, progress) async {
          CommunityPostDraft uploader(String op) => CommunityPostDraft(
            communityId,
            draft.account.uid,
            op,
            editId: editId,
            published: published,
          );
          await draft.submit(
            (op) => {
              'communityId': communityId,
              'title': title,
              'content': body,
              if (editId != null) ...{
                'editPostId': editId,
                'expectedUpdate': expected,
              },
              if (draft.data?.fields.containsKey('categoryId') == true)
                'categoryId': draft.data!.fields['categoryId'],
              if (images.isNotEmpty || editId != null)
                'photoPaths': images.map(uploader(op).path).toList(),
            },
            prepare: (op) => uploader(op).upload(images, progress, () async {
              if (!identical(DeviceSession.current, draft.account)) {
                throw fenced;
              }
              await draft.account.verify();
            }),
          );
        },
      ),
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(localFailure(e).message)));
    }
    return null;
  } finally {
    editor?.dispose();
  }
}

class CommunityComposer extends StatefulWidget {
  const CommunityComposer({
    super.key,
    required this.heading,
    required this.submitLabel,
    required this.onSubmit,
    this.editor,
    this.communityId,
    this.communityName,
    this.recovered = const [],
    this.offline = false,
    this.missing = 0,
    this.title,
    this.body = '',
    this.allowPrompts = false,
    this.allowPhotos = false,
    this.existingPhotos = const [],
    this.expectedUpdate,
    this.editId,
    this.originalCategoryId,
    this.initialCategory,
    this.startWithPhotos = false,
    this.pickPhotos = choosePostPhotos,
  });

  final DraftEditor? editor;
  final String? communityId, communityName;
  final List<PostPhoto> recovered;
  final int missing;
  final bool offline;
  final String heading, submitLabel, body;
  // A null title means this is a reply, which has no title field.
  final String? title;
  final bool allowPrompts, allowPhotos;
  final List<String> existingPhotos;
  final int? expectedUpdate;
  final String? editId, originalCategoryId;
  final CatalogItem? initialCategory;
  final bool startWithPhotos;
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
  bool reviewing = false;
  late CatalogItem? category = widget.initialCategory;
  late final photos = [...widget.recovered];
  late int missing = widget.missing;
  @override
  void initState() {
    super.initState();
    if (widget.startWithPhotos) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) addPhotos();
      });
    }
    title.addListener(changed);
    body.addListener(changed);
  }

  void changed() {
    widget.editor?.change({
      'communityId': widget.communityId,
      'title': title.text,
      'content': body.text,
      if (widget.expectedUpdate != null)
        'expectedUpdate': widget.expectedUpdate,
      if (widget.editId != null) 'editPostId': widget.editId,
      if (category != null ||
          widget.originalCategoryId != null ||
          widget.editor?.data?.fields.containsKey('categoryId') == true)
        'categoryId': category?.id.value,
      if (category != null) 'categoryName': category!.name,
    }, missing > 0 ? null : photos.map((p) => p.bytes).toList());
  }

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
          changed();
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
    if (!reviewing && !form.currentState!.validate()) {
      setState(() => showValidation = true);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.editor != null) {
        changed();
        await widget.editor!.flush();
      }
      await widget.onSubmit(
        title.text.trim(),
        body.text.trim(),
        List.unmodifiable(photos),
        (value) {
          if (mounted) setState(() => progress = value);
        },
      );
      if (mounted) {
        if (widget.editor?.notice == 'Published') {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Post published')));
        }
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          progress = null;
          error = e is CampusException
              ? e.message
              : e is LocalFailure
              ? e.message
              : 'Could not save. Your draft is here. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => DraftExitGuard(
    editor: widget.editor,
    busy: busy,
    child: _ComposerFrame(
      fullScreen:
          widget.allowPhotos &&
          MediaQuery.sizeOf(context).width < JournalTokens.compact,
      heading: reviewing ? 'Post preview' : widget.heading,
      content: reviewing
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CommunityPostCard(
                  author: 'You',
                  community: widget.communityName ?? 'Selected community',
                  category: category?.name,
                  body: body.text.trim(),
                  title: title.text.trim(),
                  media: photos.isEmpty
                      ? null
                      : PostPhotoCarousel(
                          count: photos.length,
                          singleAspectRatio: photos.first.aspectRatio,
                          itemBuilder: (_, i) =>
                              PostPhotoImage(bytes: photos[i].bytes),
                        ),
                ),
                if (widget.editor != null)
                  ListenableBuilder(
                    listenable: widget.editor!,
                    builder: (_, _) => Semantics(
                      liveRegion: true,
                      child: Text(widget.editor!.notice ?? ''),
                    ),
                  ),
                if (progress != null) Text(progress!),
                if (error != null) CampusNotice(error!, tone: NoticeTone.error),
              ],
            )
          : SizedBox(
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
                    if (widget.communityName != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.groups_outlined),
                        title: Text(widget.communityName!),
                        subtitle: const Text('Selected community'),
                      ),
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
                              PopupMenuItem(
                                value: question,
                                child: Text(question),
                              ),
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
                        labelText: widget.title == null
                            ? 'Your reply'
                            : 'Post text',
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
                    if (widget.editor != null) ...[
                      Text(
                        'Post category (optional)',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      OutlinedButton(
                        onPressed: busy || widget.offline
                            ? null
                            : () async {
                                final choice = await showDialog<CatalogItem>(
                                  context: context,
                                  builder: (_) => const CatalogSearch(
                                    kind: CatalogKind.category,
                                    domain: 'community',
                                    repository: CatalogRepository(),
                                  ),
                                );
                                if (mounted && choice != null) {
                                  setState(() {
                                    category = choice;
                                    changed();
                                  });
                                }
                              },
                        child: Text(category?.name ?? 'Select post category'),
                      ),
                      if (category != null)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() {
                                    category = null;
                                    changed();
                                  }),
                            child: const Text('Clear post category'),
                          ),
                        ),
                    ],
                    if (widget.allowPhotos) ...[
                      if (photos.isNotEmpty)
                        PostPhotoCarousel(
                          count: photos.length,
                          singleAspectRatio: photos.first.aspectRatio,
                          itemBuilder: (_, i) =>
                              PostPhotoImage(bytes: photos[i].bytes),
                          onRemove: busy
                              ? null
                              : (i) => setState(() {
                                  photos.removeAt(i);
                                  changed();
                                  error = null;
                                }),
                          onMoveEarlier: busy
                              ? null
                              : (i) => setState(() {
                                  photos.insert(i - 1, photos.removeAt(i));
                                  changed();
                                }),
                        ),
                      if (photos.length > 1)
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (var i = 0; i < photos.length; i++)
                              Tooltip(
                                message: 'Photo ${i + 1} in upload order',
                                child: Semantics(
                                  image: true,
                                  label: 'Photo ${i + 1}',
                                  child: SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: PostPhotoImage(
                                      bytes: photos[i].bytes,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      OutlinedButton.icon(
                        onPressed: busy || photos.length >= maxPostPhotos
                            ? null
                            : addPhotos,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(
                          'Add photos (${photos.length}/$maxPostPhotos)',
                        ),
                      ),
                      Text(
                        'JPG, PNG or WebP · Up to 5 MB each',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (widget.existingPhotos.isNotEmpty)
                      StoredPostGallery(paths: widget.existingPhotos),
                    if (missing > 0)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () {
                                setState(() => missing = 0);
                                changed();
                              },
                        child: Text(
                          '$missing missing photo(s). Remove missing references to continue.',
                        ),
                      ),
                    if (widget.editor != null)
                      DraftControls(
                        widget.editor!,
                        disabled: busy,
                        offline: widget.offline,
                        close: () => Navigator.pop(context),
                      ),
                    if (widget.offline)
                      const Text(
                        'Offline editing · publication requires verified access.',
                      ),
                    if (progress != null)
                      Semantics(liveRegion: true, child: Text(progress!)),
                    if (error != null)
                      CampusNotice(error!, tone: NoticeTone.error),
                  ],
                ),
              ),
            ),
      actions: [
        if (reviewing)
          TextButton(
            onPressed: busy ? null : () => setState(() => reviewing = false),
            child: const Text('Keep editing'),
          ),
        if (!reviewing)
          TextButton(
            onPressed: busy
                ? null
                : () async {
                    try {
                      await widget.editor?.flush();
                      if (context.mounted) Navigator.pop(context);
                    } catch (e) {
                      if (mounted) {
                        setState(() => error = localFailure(e).message);
                      }
                    }
                  },
            child: Text(widget.editor == null ? 'Cancel' : 'Save and exit'),
          ),
        FilledButton(
          onPressed: busy || missing > 0 || (widget.offline && reviewing)
              ? null
              : () {
                  if (widget.editor != null && !reviewing) {
                    if (form.currentState!.validate()) {
                      setState(() {
                        reviewing = true;
                        error = null;
                      });
                    } else {
                      setState(() => showValidation = true);
                    }
                  } else {
                    submit();
                  }
                },
          child: Text(
            busy
                ? 'Submitting…'
                : widget.editor != null && !reviewing
                ? 'Preview post'
                : widget.submitLabel,
          ),
        ),
      ],
    ),
  );
}

class _ComposerFrame extends StatelessWidget {
  const _ComposerFrame({
    required this.fullScreen,
    required this.heading,
    required this.content,
    required this.actions,
  });
  final bool fullScreen;
  final String heading;
  final Widget content;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    if (!fullScreen) {
      return Dialog(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  heading,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(child: SingleChildScrollView(child: content)),
              const SizedBox(height: 8),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                children: actions,
              ),
            ],
          ),
        ),
      );
    }
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(automaticallyImplyLeading: false, title: Text(heading)),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [content],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  children: actions,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

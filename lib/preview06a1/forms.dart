import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../preview06a/system.dart';
import '../features/campus_links.dart' show campusHttpsLink;
import '../features/project_presentation.dart' show projectCategories;
import 'media.dart';
import 'posts.dart';

class ProjectDraft {
  String title = '',
      category = '',
      description = '',
      outcome = '',
      difficulty = '',
      duration = '',
      links = '';
  int size = 1;
  DateTime? deadline;
  List<String> skills = [], roles = [];
  ProjectDraft copy() => ProjectDraft()
    ..title = title
    ..category = category
    ..description = description
    ..outcome = outcome
    ..difficulty = difficulty
    ..duration = duration
    ..links = links
    ..size = size
    ..deadline = deadline
    ..skills = [...skills]
    ..roles = [...roles];
  static ProjectDraft example() => ProjectDraft()
    ..title = 'Step-free campus map'
    ..category = 'Design'
    ..description = 'Document routes from the courtyard to the library with students who use them.'
    ..outcome = 'A tested route guide the campus community can use.'
    ..skills = ['Field research', 'Flutter']
    ..roles = ['Researcher', 'Developer']
    ..size = 4
    ..difficulty = 'Intermediate'
    ..duration = 'Six weeks';
  Map<String, String> errors(DateTime now) {
    final values = <String, String>{
      'Project title': title,
      'Category': category,
      'Description': description,
      'Expected outcome': outcome,
      'Required skills': skills.join(),
      'Available team roles': roles.join(),
      'Difficulty': difficulty,
    };
    final result = {
      for (final e in values.entries)
        if (e.value.trim().isEmpty)
          e.key: 'Enter or select ${e.key.toLowerCase()}.',
    };
    if (deadline != null &&
        !DateUtils.dateOnly(deadline!).isAfter(DateUtils.dateOnly(now))) {
      result['Deadline'] = 'Choose a future date.';
    }
    for (final value
        in links.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty)) {
      if (campusHttpsLink(value) == null) {
        result['Supporting links'] =
            'Use an HTTPS link without embedded credentials.';
        break;
      }
    }
    return result;
  }
}

class PostDraft {
  String group = '', body = '', category = '';
  List<SampleImage> images = [];
  PostDraft copy() => PostDraft()
    ..group = group
    ..body = body
    ..category = category
    ..images = [...images];
  static PostDraft example() => PostDraft()
    ..group = joinedGroups.first
    ..body = 'Sharing our first route sketch and a photo from the workshop.'
    ..images = [SampleImage.sketch, SampleImage.workshop];
}

class ReviewDrafts {
  ProjectDraft? project;
  PostDraft? post;
}

Future<void> openEditor(
  BuildContext context,
  ReviewDrafts drafts, {
  required bool project,
  bool attach = false,
}) {
  final page = DraftEditor(drafts: drafts, project: project, attach: attach);
  if (!project && MediaQuery.sizeOf(context).width >= 680) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 610, maxHeight: 740),
          child: page,
        ),
      ),
    );
  }
  return Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
}

class DraftEditor extends StatefulWidget {
  const DraftEditor({
    super.key,
    required this.drafts,
    required this.project,
    this.example = false,
    this.review = false,
    this.attach = false,
  });
  final ReviewDrafts drafts;
  final bool project, example, review, attach;
  @override
  State<DraftEditor> createState() => _DraftEditorState();
}

class _DraftEditorState extends State<DraftEditor> {
  late final ProjectDraft p =
      widget.drafts.project?.copy() ??
      (widget.example ? ProjectDraft.example() : ProjectDraft());
  late final PostDraft post =
      widget.drafts.post?.copy() ??
      (widget.example ? PostDraft.example() : PostDraft());
  late bool reviewing = widget.review;
  bool attempted = false, changed = false, canLeave = false;
  bool confirmingDiscard = false;
  final scroll = ScrollController();
  final anchors = <String, GlobalKey>{};
  final skills = TextEditingController(), roles = TextEditingController();
  @override
  void initState() {
    super.initState();
    if (widget.attach && post.images.isEmpty) {
      post.images.add(SampleImage.sketch);
      changed = true;
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    skills.dispose();
    roles.dispose();
    super.dispose();
  }

  void update(VoidCallback f) => setState(() {
    f();
    changed = true;
  });
  Map<String, String> get errors => widget.project
      ? p.errors(DateTime.now())
      : {
          if (post.group.isEmpty)
            'Community': 'Select a community you can post in.',
          if (post.body.trim().isEmpty && post.images.isEmpty)
            'Post text': 'Write something or add an image.',
        };
  Widget field(
    String label,
    String initial,
    ValueChanged<String> change, {
    int lines = 1,
    String? hint,
    bool optional = false,
    TextInputType? keyboard,
  }) => TextFormField(
    key: ValueKey(label),
    initialValue: initial,
    minLines: lines,
    maxLines: lines == 1 ? 1 : lines + 2,
    keyboardType: keyboard ?? (lines > 1 ? TextInputType.multiline : null),
    decoration: InputDecoration(
      labelText: '$label${optional ? ' (optional)' : ''}',
      hintText: hint,
      errorText: attempted ? errors[label] : null,
      errorMaxLines: 4,
    ),
    onChanged: (v) => update(() => change(v)),
  );
  Widget choice(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> change, {
    bool optional = false,
  }) {
    final labelText = '$label${optional ? ' (optional)' : ''}';
    if (MediaQuery.textScalerOf(context).scale(14) > 21) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(labelText, style: Journal.type(14, weight: FontWeight.w600)),
          OutlinedButton(
            onPressed: () async {
              final selected = await showDialog<String>(
                context: context,
                builder: (c) => SimpleDialog(
                  title: Text(labelText),
                  children: [
                    for (final v in [if (optional) '', ...options])
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(c, v),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(v.isEmpty ? 'None' : v),
                          ),
                        ),
                      ),
                  ],
                ),
              );
              if (selected != null && mounted) update(() => change(selected));
            },
            child: Row(
              children: [
                Expanded(child: Text(value.isEmpty ? 'Select $label' : value)),
                const Icon(Icons.expand_more),
              ],
            ),
          ),
          if (attempted && errors[label] != null)
            Text(errors[label]!, style: Journal.type(14, color: Journal.error)),
        ],
      );
    }
    return DropdownButtonFormField<String>(
      initialValue: value.isEmpty ? null : value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: labelText,
        errorText: attempted ? errors[label] : null,
        errorMaxLines: 4,
      ),
      items: [
        if (optional) const DropdownMenuItem(value: '', child: Text('None')),
        for (final v in options) DropdownMenuItem(value: v, child: Text(v)),
      ],
      onChanged: (v) => update(() => change(v ?? '')),
    );
  }

  Widget anchor(String name, Widget child) => Padding(
    key: anchors.putIfAbsent(name, GlobalKey.new),
    padding: const EdgeInsets.only(top: 14),
    child: child,
  );
  Widget pair(Widget first, Widget second) => LayoutBuilder(
    builder: (c, box) {
      if (box.maxWidth < 570 || MediaQuery.textScalerOf(c).scale(14) > 21) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, second],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 16),
          Expanded(child: second),
        ],
      );
    },
  );
  Widget group(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Panel(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: Journal.serif(24))),
          ...children,
        ],
      ),
    ),
  );
  void addEntry(List<String> entries, TextEditingController input) {
    final val = input.text.trim();
    if (val.isEmpty) return;
    update(() {
      if (!entries.any((e) => e.toLowerCase() == val.toLowerCase())) {
        entries.add(val);
      }
      input.clear();
    });
  }

  Widget tags(
    String label,
    List<String> entries,
    TextEditingController input,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: input,
              decoration: InputDecoration(
                labelText: label,
                errorText: attempted ? errors[label] : null,
                errorMaxLines: 4,
              ),
              onChanged: (_) => update(() {}),
              onSubmitted: (_) => addEntry(entries, input),
            ),
          ),
          IconButton(
            tooltip: 'Add to ${label.toLowerCase()}',
            onPressed: () => addEntry(entries, input),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      if (entries.isNotEmpty)
        Wrap(
          spacing: 7,
          children: [
            for (final v in entries)
              InputChip(
                label: Text(v),
                deleteButtonTooltipMessage: 'Remove $v',
                onDeleted: () => update(() => entries.remove(v)),
              ),
          ],
        ),
    ],
  );
  void finishEntries() {
    addEntry(p.skills, skills);
    addEntry(p.roles, roles);
  }

  void toggleReview() {
    FocusScope.of(context).unfocus();
    if (widget.project) finishEntries();
    if (!reviewing && errors.isNotEmpty) {
      setState(() => attempted = true);
      scroll.jumpTo(0);
      return;
    }
    setState(() => reviewing = !reviewing);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void exit({bool save = false}) {
    if (save) {
      if (widget.project) {
        finishEntries();
        widget.drafts.project = p.copy();
      } else {
        widget.drafts.post = post.copy();
      }
    }
    setState(() => canLeave = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  Future<void> close() async {
    if (confirmingDiscard || canLeave) return;
    if (!changed) {
      exit();
      return;
    }
    confirmingDiscard = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: const Text('Discard these changes?'),
        content: const Text(
          'Changes since the last session save will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Journal.error),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Discard changes'),
          ),
        ],
      ),
    );
    confirmingDiscard = false;
    if (mounted && ok == true) exit();
  }

  Future<void> pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now()),
        first = today.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: DateTime(2100),
      initialDate: p.deadline != null && !p.deadline!.isBefore(first)
          ? p.deadline
          : first,
    );
    if (picked != null && mounted) update(() => p.deadline = picked);
  }

  Widget projectFields() => Column(
    children: [
      group('Project details', [
        anchor(
          'Project title',
          field('Project title', p.title, (v) => p.title = v),
        ),
        anchor(
          'Category',
          choice(
            'Category',
            p.category,
            projectCategories,
            (v) => p.category = v,
          ),
        ),
        anchor(
          'Description',
          field(
            'Description',
            p.description,
            (v) => p.description = v,
            lines: 3,
          ),
        ),
        anchor(
          'Expected outcome',
          field('Expected outcome', p.outcome, (v) => p.outcome = v, lines: 2),
        ),
      ]),
      group('Team requirements', [
        anchor('Required skills', tags('Required skills', p.skills, skills)),
        anchor(
          'Available team roles',
          tags('Available team roles', p.roles, roles),
        ),
        pair(
          anchor(
            'Difficulty',
            choice('Difficulty', p.difficulty, [
              'Beginner',
              'Intermediate',
              'Advanced',
            ], (v) => p.difficulty = v),
          ),
          anchor(
            'Team size',
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Team size including you',
              ),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Decrease team size',
                    onPressed: p.size > 1 ? () => update(() => p.size--) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Text('${p.size}'),
                  IconButton(
                    tooltip: 'Increase team size',
                    onPressed: () => update(() => p.size++),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
          ),
        ),
      ]),
      group('Additional information', [
        pair(
          anchor(
            'Deadline',
            InputDecorator(
              decoration: InputDecoration(
                labelText: 'Deadline (optional)',
                errorText: attempted ? errors['Deadline'] : null,
              ),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: pickDate,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                      p.deadline == null
                          ? 'Choose date'
                          : MaterialLocalizations.of(context)
                                .formatCompactDate(p.deadline!),
                    ),
                  ),
                  if (p.deadline != null)
                    IconButton(
                      tooltip: 'Clear deadline',
                      onPressed: () => update(() => p.deadline = null),
                      icon: const Icon(Icons.clear),
                    ),
                ],
              ),
            ),
          ),
          anchor(
            'Duration',
            field(
              'Duration',
              p.duration,
              (v) => p.duration = v,
              optional: true,
              hint: 'e.g. Six weeks',
            ),
          ),
        ),
        anchor(
          'Supporting links',
          field(
            'Supporting links',
            p.links,
            (v) => p.links = v,
            optional: true,
            lines: 2,
            hint: 'One URL per line',
            keyboard: TextInputType.multiline,
          ),
        ),
      ]),
    ],
  );
  Future<void> addImage() async {
    final value = await showDialog<SampleImage>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Select a sample image'),
        children: [
          for (final item in SampleImage.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, item),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(item.label),
                ),
              ),
            ),
        ],
      ),
    );
    if (value != null && mounted) update(() => post.images.add(value));
  }

  Widget postFields() => group('Community post', [
    anchor(
      'Community',
      choice('Community', post.group, [
        campusGroup,
        ...joinedGroups,
      ], (v) => post.group = v),
    ),
    anchor(
      'Post text',
      field(
        'Post text',
        post.body,
        (v) => post.body = v,
        lines: 3,
        hint: 'Share an update with your community',
      ),
    ),
    anchor(
      'Category',
      choice(
        'Category',
        post.category,
        ['Discussion', 'Campus event'],
        (v) => post.category = v,
        optional: true,
      ),
    ),
    const SizedBox(height: 16),
    Text('Images', style: Journal.type(16, weight: FontWeight.w600)),
    for (final (i, item) in post.images.indexed)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(width: 48, height: 48, child: ImageTile(item)),
            const SizedBox(width: 8),
            Expanded(child: Text('${i + 1}. ${item.label}')),
            if (i > 0)
              IconButton(
                tooltip: 'Move image ${i + 1} earlier',
                onPressed: () => update(() {
                  post.images.removeAt(i);
                  post.images.insert(i - 1, item);
                }),
                icon: const Icon(Icons.arrow_upward, size: 18),
              ),
            IconButton(
              tooltip: 'Remove image ${i + 1}',
              onPressed: () => update(() => post.images.removeAt(i)),
              icon: const Icon(Icons.close, size: 18),
            ),
          ],
        ),
      ),
    Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: post.images.length < 5 ? addImage : null,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Add image'),
      ),
    ),
  ]);
  Widget reviewBody() {
    final facts = <String, String>{
      if (widget.project) ...{
        'Category': p.category,
        'Description': p.description,
        'Expected outcome': p.outcome,
        'Required skills': p.skills.join(', '),
        'Available team roles': p.roles.join(', '),
        'Difficulty': p.difficulty,
        'Team size including you': '${p.size}',
        if (p.deadline != null)
          'Deadline': MaterialLocalizations.of(context)
              .formatCompactDate(p.deadline!),
        if (p.duration.isNotEmpty) 'Duration': p.duration,
        if (p.links.isNotEmpty) 'Supporting links': p.links,
      } else ...{
        'Community': post.group,
        if (post.body.isNotEmpty) 'Post text': post.body,
        if (post.category.isNotEmpty) 'Category': post.category,
      },
    };
    return group(widget.project ? p.title : 'Post preview', [
      for (final e in facts.entries)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.key, style: Journal.type(13, color: Journal.muted)),
              SelectableText(e.value, style: Journal.type(16)),
            ],
          ),
        ),
      if (!widget.project && post.images.isNotEmpty) ...[
        const SizedBox(height: 12),
        PostMedia(post.images),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.project
        ? (reviewing ? 'Project preview' : 'Create a project')
        : (reviewing ? 'Review post' : 'Create a post');
    final size = MediaQuery.sizeOf(context);
    final restored = widget.project
        ? widget.drafts.project != null
        : widget.drafts.post != null;
    final status = changed
        ? 'Unsaved changes'
        : restored
        ? 'Saved for this session'
        : 'Review session';
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: PopScope(
        canPop: canLeave || !changed,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && !canLeave) close();
        },
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Close editor',
              onPressed: close,
              icon: const Icon(Icons.close),
            ),
            title: Text(title, style: Journal.serif(25)),
            backgroundColor: Journal.surface,
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.all(size.width < 680 ? 12 : 22),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(
                                reviewing
                                    ? 'Review session · visible only to you'
                                    : '$status · optional fields are labelled',
                                style: Journal.type(13, color: Journal.muted),
                              ),
                            ),
                            if (!reviewing && attempted && errors.isNotEmpty)
                              Semantics(
                                liveRegion: true,
                                child: Panel(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Check ${errors.length} ${errors.length == 1 ? 'field' : 'fields'}',
                                        style: Journal.type(
                                          16,
                                          color: Journal.error,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      for (final e in errors.entries)
                                        TextButton(
                                          onPressed: () {
                                            final target =
                                                anchors[e.key]?.currentContext;
                                            if (target != null) {
                                              Scrollable.ensureVisible(
                                                target,
                                                duration: Duration.zero,
                                              );
                                            }
                                          },
                                          child: Text(e.value),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            if (reviewing)
                              reviewBody()
                            else if (widget.project)
                              projectFields()
                            else
                              postFields(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Material(
                  color: Journal.surface,
                  child: Container(
                    width: double.infinity,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: OverflowBar(
                        spacing: 8,
                        alignment: MainAxisAlignment.end,
                        overflowAlignment: OverflowBarAlignment.end,
                        children: [
                          if (size.width >= 680)
                            Text(
                              status,
                              style: Journal.type(13, color: Journal.muted),
                            ),
                          TextButton(
                            onPressed: () => exit(save: true),
                            child: const Text('Save and exit'),
                          ),
                          FilledButton(
                            onPressed: toggleReview,
                            child: Text(
                              reviewing
                                  ? 'Back to editing'
                                  : widget.project
                                  ? 'Preview project'
                                  : 'Preview post',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../backend/academic_catalog.dart';
import '../backend/authorized_refresh.dart';
import '../backend/campus_backend.dart';
import '../backend/campus_pages.dart';
import '../design/journal_tokens.dart';
import '../local/draft_editor.dart';
import '../local/store.dart';
import '../local/session.dart';
import 'academic_selectors.dart';
import 'mentorship_form.dart';
import 'messaging.dart';
import 'people_directory.dart';
import 'ui_components.dart';

String mentorshipDate(BuildContext context, num ms) =>
    MaterialLocalizations.of(context)
        .formatMediumDate(DateTime.fromMillisecondsSinceEpoch(ms.toInt()));
String _message(Object e) => e is CampusException
    ? e.message
    : 'Could not refresh mentorship. Please try again.';
Future<void> openMyMentorships(
  BuildContext context,
  CampusItem account, {
  bool incoming = false,
}) => Navigator.push<void>(
  context,
  MaterialPageRoute(
    builder: (_) => Scaffold(
      appBar: AppBar(title: const Text('My mentorships')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [Mentorship(account: account, requestsOnly: true)],
          ),
        ),
      ),
    ),
  ),
);

class Mentorship extends StatefulWidget {
  const Mentorship({
    super.key,
    required this.account,
    this.requestsOnly = false,
    this.initiallyIncoming = false,
  });
  final CampusItem account;
  final bool requestsOnly, initiallyIncoming;
  @override
  State<Mentorship> createState() => _MentorshipState();
}

class _MentorshipState extends State<Mentorship> {
  late bool workspace = widget.requestsOnly;
  bool get alumni => widget.account['category'] == 'Alumni';
  String group = 'Pending';
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 960),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.requestsOnly)
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Mentor directory'),
                  selected: !workspace,
                  onSelected: (_) => setState(() => workspace = false),
                ),
                ChoiceChip(
                  label: Text(
                    alumni ? 'Incoming mentorships' : 'My mentorships',
                  ),
                  selected: workspace,
                  onSelected: (_) => setState(() => workspace = true),
                ),
              ],
            ),
          if (workspace) ...[
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                alumni
                    ? 'Incoming requests and mentorships'
                    : 'Your mentorship requests',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            if (alumni)
              MentorPreferences(
                id: widget.account['uid'] ?? campusAuth.currentUser!.id,
              ),
            const SizedBox(height: 8),
            MentorshipCounts(alumni: alumni),
            const _SavedMentorshipWork(),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in ['Pending', 'Active', 'Completed', 'History'])
                  ChoiceChip(
                    label: Text(s),
                    selected: group == s,
                    onSelected: (_) => setState(() => group = s),
                  ),
              ],
            ),
            MentorshipList(
              key: ValueKey(group),
              command: 'mentorshipWorkspace',
              args: {'group': group},
              directory: false,
            ),
          ] else
            const MentorDirectory(),
        ],
      ),
    ),
  );
}

Stream<dynamic> _watchAction(String name, CampusItem params) =>
    authorizedSnapshots(
      read: () => campusAction(name, params),
      changes: communityAccessChanges(),
      session: () => campusReadSession,
    );

class MentorshipCounts extends StatefulWidget {
  const MentorshipCounts({super.key, required this.alumni, this.onOpen});
  final bool alumni;
  final VoidCallback? onOpen;
  @override
  State<MentorshipCounts> createState() => _MentorshipCountsState();
}

class _MentorshipCountsState extends State<MentorshipCounts> {
  late final counts = _watchAction('mentorshipSummary', {});
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: counts,
    builder: (context, s) {
      if (s.hasError) {
        return TextButton(
          onPressed: refreshCampusData,
          child: const Text('Retry mentorship summary'),
        );
      }
      if (!s.hasData) return const LinearProgressIndicator();
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          widget.alumni
              ? 'Incoming mentorship requests'
              : 'My mentorship requests',
        ),
        subtitle: Text(
          '${s.data['pending']} pending · ${s.data['active']} active',
        ),
        onTap: widget.onOpen,
        trailing: widget.onOpen == null
            ? null
            : const Icon(Icons.chevron_right),
      );
    },
  );
}

class MentorDirectory extends StatefulWidget {
  const MentorDirectory({super.key});
  @override
  State<MentorDirectory> createState() => _MentorDirectoryState();
}

class _MentorDirectoryState extends State<MentorDirectory> {
  final search = TextEditingController();
  AcademicSelection academic = const AcademicSelection();
  CatalogItem? topic;
  bool filters = false, available = false;
  String term = '';
  Timer? debounce;
  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 16),
      Text(
        'Mentor directory',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: search,
        maxLength: 100,
        decoration: const InputDecoration(
          labelText: 'Search mentors',
          hintText: 'Name, skill, company, industry or graduation year',
          counterText: '',
          prefixIcon: Icon(Icons.search),
        ),
        onChanged: (v) {
          debounce?.cancel();
          debounce = Timer(const Duration(milliseconds: 300), () {
            if (mounted) setState(() => term = v.trim());
          });
        },
      ),
      Wrap(
        spacing: 8,
        children: [
          FilterChip(
            label: const Text('Available only'),
            selected: available,
            onSelected: (v) => setState(() => available = v),
          ),
          TextButton.icon(
            icon: const Icon(Icons.tune),
            label: const Text('Filters'),
            onPressed: () => setState(() => filters = !filters),
          ),
          if (term.isNotEmpty ||
              available ||
              topic != null ||
              academic.department != null)
            TextButton(
              onPressed: () {
                debounce?.cancel();
                search.clear();
                setState(() {
                  term = '';
                  available = false;
                  topic = null;
                  academic = const AcademicSelection();
                });
              },
              child: const Text('Clear filters'),
            ),
        ],
      ),
      if (filters) ...[
        AcademicSelectors(
          value: academic,
          withSemester: false,
          onChanged: (v) => setState(() => academic = v),
        ),
        CatalogPicker(
          label: 'Mentorship category',
          kind: CatalogKind.category,
          domain: 'mentorship',
          selected: topic,
          onChanged: (v) => setState(() => topic = v),
        ),
      ],
      MentorshipList(
        key: ValueKey((
          term,
          available,
          academic.department?.id,
          academic.program?.id,
          topic?.id,
        )),
        command: 'listMentors',
        args: {
          'term': term,
          'availableOnly': available,
          'department': academic.department?.id.value,
          'program': academic.program?.id.value,
          'categoryId': topic?.id.value,
        },
        directory: true,
      ),
    ],
  );
}

class MentorshipList extends StatefulWidget {
  const MentorshipList({
    super.key,
    required this.command,
    required this.args,
    required this.directory,
  });
  final String command;
  final CampusItem args;
  final bool directory;
  @override
  State<MentorshipList> createState() => _MentorshipListState();
}

class _MentorshipListState extends State<MentorshipList> {
  late final pages = CampusPages((after, limit) async {
    final result = await campusAction(widget.command, {
      ...widget.args,
      'limit': limit,
      if (widget.directory)
        'cursor': after?['id']
      else ...{
        'afterId': after?['id'],
        'afterStamp': after?['stamp'],
      },
    });
    return (result[widget.directory ? 'mentors' : 'rows'] as List)
        .map((v) => CampusItem.from(v))
        .toList();
  });
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: pages,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            tooltip: 'Refresh results',
            onPressed: pages.busy ? null : () => pages.refresh(newest: true),
            icon: const Icon(Icons.refresh),
          ),
        ),
        if (pages.busy) const LinearProgressIndicator(),
        if (pages.error)
          CampusNotice(
            'Mentorship is unavailable. Check your connection and refresh.',
            action: TextButton(
              onPressed: () => pages.refresh(newest: true),
              child: const Text('Retry'),
            ),
          ),
        if (!pages.busy && !pages.error && pages.rows.isEmpty)
          CampusNotice(
            widget.directory
                ? 'No mentors match these filters.'
                : 'No mentorships in this group.',
          ),
        for (final row in pages.rows)
          if (widget.directory)
            MentorCard(mentor: row)
          else
            Card(
              child: ListTile(
                title: Text(row['subject'] ?? 'Historical mentorship'),
                subtitle: Text(
                  [
                    row[row['requesterId'] == campusAuth.currentUser?.id
                            ? 'mentorName'
                            : 'requesterName'] ??
                        'Campus member',
                    if (row['category'] != null) row['category'],
                    row['status'],
                    mentorshipDate(context, row['stamp']),
                  ].join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MentorshipNotificationDetail(id: row['id']),
                  ),
                ),
              ),
            ),
        if (pages.more)
          TextButton(
            onPressed: pages.busy ? null : pages.next,
            child: const Text('Load more'),
          ),
      ],
    ),
  );
}

class MentorCard extends StatelessWidget {
  const MentorCard({super.key, required this.mentor});
  final CampusItem mentor;
  @override
  Widget build(BuildContext context) {
    final name = mentor['name'] as String? ?? 'Alumni mentor';
    final profession = [
      mentor['jobTitle'],
      mentor['company'],
    ].whereType<String>().where((v) => v.isNotEmpty).join(' · ');
    final academic = [
      mentor['department'],
      mentor['degree'],
    ].whereType<String>().where((v) => v.isNotEmpty).join(' · ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JournalTokens.inset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MemberAvatar(name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (profession.isNotEmpty)
                        Text(
                          profession,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      if (academic.isNotEmpty)
                        Text(
                          academic,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _MentorStatus(available: mentor['available'] == true),
                for (final skill
                    in (mentor['skills'] ?? '')
                        .toString()
                        .split(',')
                        .map((s) => s.trim())
                        .where((s) => s.isNotEmpty))
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: JournalTokens.line),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(skill),
                    ),
                  ),
              ],
            ),
            if ((mentor['bio'] ?? '') != '')
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  mentor['bio'],
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const Divider(height: 24),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PublicMemberProfile(member: mentor),
                    ),
                  ),
                  child: const Text('View profile'),
                ),
                _MentorAction(mentor: mentor),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MentorStatus extends StatelessWidget {
  const _MentorStatus({required this.available});
  final bool available;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: JournalTokens.tint,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            available ? Icons.check_circle_outline : Icons.pause_circle_outline,
            size: 16,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              available
                  ? 'Available for mentorship'
                  : 'Unavailable for new requests',
            ),
          ),
        ],
      ),
    ),
  );
}

class _MentorAction extends StatefulWidget {
  const _MentorAction({required this.mentor});
  final CampusItem mentor;
  @override
  State<_MentorAction> createState() => _MentorActionState();
}

class _MentorActionState extends State<_MentorAction> {
  bool checking = false;
  String? receiptId;
  @override
  void didUpdateWidget(_MentorAction old) {
    super.didUpdateWidget(old);
    if (old.mentor['id'] != widget.mentor['id'] ||
        widget.mentor['relationshipId'] != null ||
        old.mentor['relationshipId'] != widget.mentor['relationshipId']) {
      receiptId = null;
    }
  }

  Future<void> request() async {
    if (checking) return;
    final session = campusReadSession, mentorId = widget.mentor['id'];
    setState(() => checking = true);
    try {
      // Returning to a cached directory may precede an invalidation. Reauthorize
      // the pair before opening an editor or creating any local operation.
      final rows =
          (await campusAction('listMentors', {'mentorId': mentorId}))['mentors']
              as List;
      if (!mounted ||
          session != campusReadSession ||
          mentorId != widget.mentor['id']) {
        return;
      }
      if (rows.isEmpty || rows.first['canRequest'] != true) {
        refreshCampusData();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Mentorship availability has changed. Refreshing this mentor.',
            ),
          ),
        );
        return;
      }
      final id = await openMentorshipForm(context, widget.mentor);
      if (mounted &&
          session == campusReadSession &&
          widget.mentor['id'] == mentorId) {
        setState(() => receiptId = id);
      }
    } catch (e) {
      if (mounted && session == campusReadSession) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_message(e))));
      }
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mentor = widget.mentor;
    final id = mentor['relationshipId'] ?? receiptId;
    final state =
        mentor['relationshipState'] ?? (receiptId == null ? null : 'Pending');
    if (id is String && (state == 'Pending' || state == 'Accepted')) {
      return OutlinedButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MentorshipNotificationDetail(id: id),
          ),
        ),
        child: Text(state == 'Pending' ? 'View my request' : 'View mentorship'),
      );
    }
    if (mentor['canRequest'] == true) {
      return FilledButton(
        onPressed: checking ? null : request,
        child: const Text('Request mentorship'),
      );
    }
    return switch (mentor['requestRestriction']) {
      'cooldown' => Text(
        mentor['restrictionMessage'] ??
            'Please wait before requesting this mentor again.',
      ),
      'pendingLimit' => Text(
        mentor['restrictionMessage'] ??
            'Resolve a pending request before sending another.',
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class MentorProfilePage extends StatelessWidget {
  const MentorProfilePage({
    super.key,
    required this.mentor,
    required this.canRequest,
  });
  final CampusItem mentor;
  final bool canRequest;
  @override
  Widget build(BuildContext context) => PublicMemberProfile(member: mentor);
}

class MentorProfileEntry extends StatefulWidget {
  const MentorProfileEntry({super.key, required this.id});
  final String id;
  @override
  State<MentorProfileEntry> createState() => _MentorProfileEntryState();
}

class _MentorProfileEntryState extends State<MentorProfileEntry> {
  late final changes = _watchAction('listMentors', {'mentorId': widget.id});
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: changes,
    builder: (context, s) {
      if (s.hasError) {
        return TextButton(
          onPressed: refreshCampusData,
          child: const Text('Retry mentorship availability'),
        );
      }
      if (!s.hasData) return const LinearProgressIndicator();
      final m = (s.data['mentors'] as List).firstOrNull;
      if (m == null) return const SizedBox.shrink();
      return ListTile(
        title: Text(
          m['available'] == true
              ? 'Available for mentorship'
              : 'Unavailable for new requests',
        ),
        subtitle: Align(
          alignment: Alignment.centerLeft,
          child: _MentorAction(mentor: CampusItem.from(m)),
        ),
      );
    },
  );
}

class MentorPreferences extends StatefulWidget {
  const MentorPreferences({super.key, required this.id});
  final String id;
  @override
  State<MentorPreferences> createState() => _MentorPreferencesState();
}

class _MentorPreferencesState extends State<MentorPreferences> {
  late final stream = _watchAction('listMentors', {'mentorId': widget.id});
  bool saving = false;
  String? notice;
  Future<void> save(bool available, List ids) async {
    setState(() {
      saving = true;
      notice = null;
    });
    try {
      await campusAction('setMentorshipAvailability', {
        'available': available,
        'topics': ids,
      });
      refreshCampusData();
    } catch (e) {
      if (mounted) setState(() => notice = _message(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: stream,
    builder: (context, s) {
      if (s.hasError) {
        return TextButton(
          onPressed: refreshCampusData,
          child: const Text('Retry availability settings'),
        );
      }
      if (!s.hasData) return const LinearProgressIndicator();
      final m = (s.data['mentors'] as List).firstOrNull;
      if (m == null) {
        return const CampusNotice('Availability settings unavailable.');
      }
      final topics = m['topics'] as List,
          ids = [for (final t in topics) t['id']];
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(JournalTokens.inset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Mentor availability',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                subtitle: const Text(
                  'Pausing requests keeps your current mentorships open.',
                ),
                title: const Text('Available for new requests'),
                value: m['available'],
                onChanged: saving ? null : (v) => save(v, ids),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final t in topics)
                    InputChip(
                      label: Text(t['name']),
                      onDeleted: saving
                          ? null
                          : () => save(
                              m['available'],
                              ids.where((id) => id != t['id']).toList(),
                            ),
                    ),
                  TextButton(
                    onPressed: saving
                        ? null
                        : () async {
                            final t = await showDialog<CatalogItem>(
                              context: context,
                              builder: (_) => const CatalogSearch(
                                repository: CatalogRepository(),
                                kind: CatalogKind.category,
                                domain: 'mentorship',
                              ),
                            );
                            if (t != null && mounted) {
                              await save(
                                m['available'],
                                {...ids, t.id.value}.toList(),
                              );
                            }
                          },
                    child: const Text('Add mentorship topic'),
                  ),
                ],
              ),
              if (notice != null)
                Semantics(liveRegion: true, child: Text(notice!)),
            ],
          ),
        ),
      );
    },
  );
}

class MentorshipNotificationDetail extends StatefulWidget {
  const MentorshipNotificationDetail({super.key, required this.id});
  final String id;
  @override
  State<MentorshipNotificationDetail> createState() =>
      _MentorshipNotificationDetailState();
}

class _MentorshipNotificationDetailState
    extends State<MentorshipNotificationDetail> {
  late final stream = campusStore
      .doc('mentorshipRequests/${widget.id}')
      .snapshots();
  bool busy = false;
  String? notice;
  static const labels = {
    'accept': 'Accept request',
    'reject': 'Reject request',
    'cancel': 'Cancel request',
    'complete': 'Complete mentorship',
    'end': 'End mentorship',
  };
  Future<void> transition(String action, int revision) async {
    if (busy) return;
    setState(() => busy = true);
    DraftEditor? editor;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('${labels[action]}?'),
          content: Text(
            ['end', 'complete'].contains(action)
                ? 'This moves the relationship to history. Existing messaging remains subject to account access and blocking.'
                : 'Both participants will see this decision.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Go back'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(labels[action]!),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      editor = await DraftEditor.open(
        'mentorshipDecision',
        'decision-${widget.id}-$revision',
      );
      final fields = {'id': widget.id, 'action': action, 'revision': revision};
      if (editor.unconfirmed && editor.data?.fields['action'] != action) {
        throw const CampusException(
          'conflict',
          'Check the previous decision before choosing another action.',
        );
      }
      if (!editor.unconfirmed) editor.change(fields);
      await editor.submit((_) => fields);
      if (mounted) setState(() => notice = 'Decision recorded.');
    } catch (e) {
      if (mounted) setState(() => notice = _message(e));
    } finally {
      editor?.dispose();
      refreshCampusData();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mentorship details'),
      actions: [
        IconButton(
          onPressed: refreshCampusData,
          tooltip: 'Refresh details',
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: StreamBuilder(
      stream: stream,
      builder: (context, s) {
        if (s.hasError || s.hasData && !s.data!.exists) {
          return const Center(
            child: Text('This mentorship is unavailable to this account.'),
          );
        }
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final d = s.data!.data()!,
            incoming = d['mentorId'] == campusAuth.currentUser?.id;
        final peer = d[incoming ? 'requesterId' : 'mentorId'],
            name =
                d[incoming ? 'requesterName' : 'mentorName'] ?? 'Campus member';
        final state = d['status'];
        final actions = state == 'Pending'
            ? (incoming ? ['accept', 'reject'] : ['cancel'])
            : state == 'Accepted'
            ? ['complete', 'end']
            : <String>[];
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  d['subject'] ?? 'Historical mentorship',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(
                  '${d['categoryName'] ?? d['topic'] ?? 'Historical request'} · $state',
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: MemberAvatar(name),
                  title: Text(name),
                  subtitle: const Text('View member profile'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PublicMemberProfile(member: {'id': peer}),
                    ),
                  ),
                ),
                for (final (title, value) in [
                  ('Purpose', d['purpose'] ?? d['goal'] ?? d['message']),
                  ('Expected guidance', d['guidance']),
                ])
                  if (value != null) ...[
                    const SizedBox(height: 12),
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    SelectableText(value),
                  ],
                const SizedBox(height: 16),
                Text('History', style: Theme.of(context).textTheme.titleMedium),
                for (final h in d['history'] ?? [])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 3),
                          child: Icon(
                            Icons.history,
                            size: 18,
                            color: JournalTokens.muted,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "${h['state']} · ${mentorshipDate(context, h['at'])}${h['actor'] == null
                                ? ''
                                : h['actor'] == campusAuth.currentUser?.id
                                ? ' · You'
                                : ' · $name'}",
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 24),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final a in actions)
                      if (a == 'accept' || a == 'complete')
                        FilledButton(
                          onPressed: busy
                              ? null
                              : () => transition(a, d['revision']),
                          child: Text(labels[a]!),
                        )
                      else
                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => transition(a, d['revision']),
                          child: Text(labels[a]!),
                        ),
                  ],
                ),
                if (d['conversationAuthorized'] == true)
                  MentorshipChatEntry(peer: peer),
                if (busy) const LinearProgressIndicator(),
                if (notice != null)
                  Semantics(liveRegion: true, child: Text(notice!)),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class MentorshipChatEntry extends StatefulWidget {
  const MentorshipChatEntry({super.key, required this.peer});
  final String peer;
  @override
  State<MentorshipChatEntry> createState() => _MentorshipChatEntryState();
}

class _MentorshipChatEntryState extends State<MentorshipChatEntry> {
  late final stream = _watchAction('mentorshipContact', {
    'peerId': widget.peer,
  });
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: stream,
    builder: (context, s) => s.data?['allowed'] == true && !s.hasError
        ? TextButton.icon(
            onPressed: () => openMemberChat(context, widget.peer),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Open conversation'),
          )
        : const SizedBox.shrink(),
  );
}

class _SavedMentorshipWork extends StatefulWidget {
  const _SavedMentorshipWork();
  @override
  State<_SavedMentorshipWork> createState() => _SavedMentorshipWorkState();
}

class _SavedMentorshipWorkState extends State<_SavedMentorshipWork> {
  late Future<List<DraftData>> rows = Future.sync(
    () => DeviceSession.current.drafts(),
  );
  bool busy = false;
  String? notice;
  Future<void> resume(DraftData d) async {
    if (busy) return;
    setState(() => busy = true);
    DraftEditor? editor;
    try {
      if (d.kind == 'mentorship') {
        await openMentorshipForm(context, {
          'id': d.fields['mentorId'],
          'name': d.fields['mentorName'],
        });
      } else {
        editor = await DraftEditor.open(d.kind, d.id);
        if (editor.unconfirmed) {
          await editor.submit((_) => d.fields);
          if (mounted) setState(() => notice = 'Decision confirmed.');
        } else if (mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MentorshipNotificationDetail(id: d.fields['id']),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) setState(() => notice = _message(e));
    } finally {
      editor?.dispose();
      refreshCampusData();
      if (mounted) {
        setState(() {
          busy = false;
          rows = Future.sync(() => DeviceSession.current.drafts());
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: rows,
    builder: (context, s) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final d in s.data ?? <DraftData>[])
          if (d.kind.startsWith('mentorship'))
            TextButton(
              onPressed: busy ? null : () => resume(d),
              child: Text(
                d.kind == 'mentorship'
                    ? "Resume request to ${d.fields['mentorName']}"
                    : 'Review previous mentorship decision',
              ),
            ),
        if (notice != null) Text(notice!),
      ],
    ),
  );
}

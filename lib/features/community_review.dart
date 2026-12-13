import 'package:flutter/material.dart';

import '../backend/academic_catalog.dart';
import '../backend/campus_backend.dart';
import '../design/journal_tokens.dart';
import '../local/store.dart' show newId;
import 'academic_selectors.dart';
import 'community_editor.dart';

class CommunityReview extends StatefulWidget {
  const CommunityReview({super.key, this.manager = false});
  final bool manager;
  @override
  State<CommunityReview> createState() => _CommunityReviewState();
}

class _CommunityReviewState extends State<CommunityReview> {
  late var records = campusAction('communityGovernance', {});
  bool saving = false;

  void refresh() =>
      setState(() => records = campusAction('communityGovernance', {}));

  Future<void> decide(
    Map row,
    String decision, {
    bool suggestion = false,
  }) async {
    final form = GlobalKey<FormState>();
    var reason = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm $decision'),
        content: Form(
          key: form,
          child: TextFormField(
            decoration: const InputDecoration(labelText: 'Review reason'),
            maxLength: 500,
            onChanged: (v) => reason = v.trim(),
            validator: (_) =>
                reason.isEmpty ? 'Enter the reason for this decision.' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(context, true);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await submit(suggestion ? 'reviewSuggestion' : 'decideMembership', {
      'decision': decision,
      'reason': reason,
      if (suggestion)
        'id': row['id']
      else ...{
        'communityId': row['communityId'],
        'memberId': row['memberId'],
        'revision': row['revision'],
      },
    });
  }

  Future<void> submit(String action, Map<String, dynamic> data) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await campusAction(action, data);
      if (mounted) refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is CampusException ? e.message : 'Could not save. Try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.manager ? 'Community reviews' : 'Requests and suggestions',
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: FutureBuilder(
          future: records,
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(
                child: TextButton(
                  onPressed: refresh,
                  child: const Text('Could not load. Retry'),
                ),
              );
            }
            if (!snap.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading community requests',
                ),
              );
            }
            final body = snap.data as Map,
                suggestions = body['suggestions'] as List,
                memberships = body['memberships'] as List;
            return ListView(
              padding: const EdgeInsets.all(JournalTokens.inset),
              children: [
                if (!widget.manager)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Suggest a community'),
                      onPressed: () async {
                        final saved = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const _SuggestionForm(),
                          ),
                        );
                        if (mounted && saved == true) refresh();
                      },
                    ),
                  ),
                Text(
                  'Memberships',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (memberships.isEmpty)
                  const Text('No memberships or requests to show.'),
                for (final Map m in memberships)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(JournalTokens.inset),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m['community'] ?? '',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            [
                              if (widget.manager) m['member'],
                              m['state'],
                            ].join(' · '),
                          ),
                          if (widget.manager && m['state'] == 'Requested')
                            Wrap(
                              children: [
                                for (final d in ['approve', 'reject'])
                                  TextButton(
                                    onPressed: saving
                                        ? null
                                        : () => decide(m, d),
                                    child: Text(
                                      d == 'approve' ? 'Approve' : 'Reject',
                                    ),
                                  ),
                              ],
                            ),
                          if (widget.manager &&
                              m['state'] == 'Joined' &&
                              m['communityId'] != 'general-campus-system')
                            TextButton(
                              onPressed: saving
                                  ? null
                                  : () => decide(m, 'remove'),
                              child: const Text('Remove membership'),
                            ),
                          if (!widget.manager && m['state'] == 'Requested')
                            TextButton(
                              onPressed: saving
                                  ? null
                                  : () => submit('setCommunityMembership', {
                                      'communityId': m['communityId'],
                                      'join': false,
                                    }),
                              child: const Text('Cancel request'),
                            ),
                          if (!widget.manager && m['state'] == 'Invited')
                            TextButton(
                              onPressed: saving
                                  ? null
                                  : () => submit('setCommunityMembership', {
                                      'communityId': m['communityId'],
                                      'join': true,
                                    }),
                              child: const Text('Accept invitation'),
                            ),
                        ],
                      ),
                    ),
                  ),
                Text(
                  'Suggestions',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (suggestions.isEmpty)
                  const Text('No community suggestions yet.'),
                for (final Map s in suggestions)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(JournalTokens.inset),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s['name'],
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(s['state']),
                          Text(s['purpose']),
                          Text(s['justification']),
                          if (widget.manager && s['state'] == 'Pending')
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: saving
                                      ? null
                                      : () async {
                                          final saved =
                                              await Navigator.push<bool>(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      CommunityEditor(
                                                        suggestion:
                                                            Map<
                                                              String,
                                                              dynamic
                                                            >.from(s),
                                                      ),
                                                ),
                                              );
                                          if (mounted && saved == true) {
                                            refresh();
                                          }
                                        },
                                  child: const Text('Review and create'),
                                ),
                                TextButton(
                                  onPressed: saving
                                      ? null
                                      : () => decide(
                                          s,
                                          'reject',
                                          suggestion: true,
                                        ),
                                  child: const Text('Reject suggestion'),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _SuggestionForm extends StatefulWidget {
  const _SuggestionForm();
  @override
  State<_SuggestionForm> createState() => _SuggestionFormState();
}

class _SuggestionFormState extends State<_SuggestionForm> {
  final form = GlobalKey<FormState>(), id = newId();
  final values = <String, String>{};
  CatalogItem? category;
  String? error;
  bool busy = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Suggest a community')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(JournalTokens.inset),
            children: [
              for (final (key, label, max) in [
                ('name', 'Proposed name', 100),
                ('purpose', 'Purpose', 1000),
                ('justification', 'Why the campus needs it', 2000),
              ])
                TextFormField(
                  decoration: InputDecoration(labelText: label),
                  maxLength: max,
                  enabled: !busy,
                  maxLines: key == 'name' ? 1 : 3,
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Enter ${label.toLowerCase()}.'
                      : null,
                  onChanged: (v) => values[key] = v.trim(),
                ),
              CatalogPicker(
                kind: CatalogKind.category,
                domain: 'community',
                selected: category,
                enabled: !busy,
                onChanged: (v) => setState(() => category = v),
              ),
              if (error != null) Text(error!),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        setState(() {
                          busy = true;
                          error = null;
                        });
                        try {
                          await campusAction('suggestCommunity', {
                            'id': id,
                            ...values,
                            'categoryId': category!.id.value,
                          });
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Suggestion submitted for review.',
                                ),
                              ),
                            );
                            Navigator.pop(context, true);
                          }
                        } catch (e) {
                          if (mounted) {
                            setState(
                              () => error = e is CampusException
                                  ? e.message
                                  : 'Could not submit. Try again.',
                            );
                          }
                        } finally {
                          if (mounted) setState(() => busy = false);
                        }
                      },
                child: Text(busy ? 'Submitting…' : 'Submit suggestion'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class CommunityInvitation extends StatefulWidget {
  const CommunityInvitation({super.key, required this.community});
  final CampusRow community;

  @override
  State<CommunityInvitation> createState() => _CommunityInvitationState();
}

class _CommunityInvitationState extends State<CommunityInvitation> {
  final search = TextEditingController();
  final reason = TextEditingController();
  List<Map>? candidates;
  String? error;
  bool busy = false;

  @override
  void dispose() {
    search.dispose();
    reason.dispose();
    super.dispose();
  }

  Future<void> perform({Map? candidate}) async {
    if (busy) return;
    final term = search.text.trim();
    if (term.length < 2 || (candidate != null && reason.text.trim().isEmpty)) {
      setState(
        () => error = candidate == null
            ? 'Enter at least two letters of the member’s name.'
            : 'Enter a reason for the invitation.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
      if (candidate == null) candidates = null;
    });
    try {
      if (candidate == null) {
        final result = await campusAction('communityInviteCandidates', {
          'communityId': widget.community.id,
          'search': term,
        });
        if (mounted) {
          setState(
            () => candidates = (result['candidates'] as List).cast<Map>(),
          );
        }
      } else {
        await campusAction('decideMembership', {
          'communityId': widget.community.id,
          'memberId': candidate['memberId'],
          'revision': candidate['revision'],
          'decision': 'invite',
          'reason': reason.text.trim(),
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Invitation sent.')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : 'Could not complete the request. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Invite member')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            padding: const EdgeInsets.all(JournalTokens.inset),
            children: [
              Text(
                widget.community['name'],
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: JournalTokens.inset),
              TextField(
                controller: search,
                enabled: !busy,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Member name'),
                onChanged: (_) => setState(() {
                  candidates = null;
                  error = null;
                }),
                onSubmitted: (_) => perform(),
              ),
              OutlinedButton(
                onPressed: busy ? null : () => perform(),
                child: const Text('Find eligible members'),
              ),
              if (busy)
                const LinearProgressIndicator(
                  semanticsLabel: 'Updating invitation',
                ),
              if (error != null)
                Semantics(liveRegion: true, child: Text(error!)),
              if (candidates?.isEmpty == true)
                const Text('No eligible members match that name.'),
              if (candidates?.isNotEmpty == true) ...[
                const SizedBox(height: JournalTokens.inset),
                TextField(
                  controller: reason,
                  maxLength: 500,
                  enabled: !busy,
                  decoration: const InputDecoration(
                    labelText: 'Invitation reason',
                  ),
                ),
                for (final person in candidates!)
                  ListTile(
                    title: Text(person['name']),
                    trailing: TextButton(
                      onPressed: busy ? null : () => perform(candidate: person),
                      child: const Text('Invite'),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

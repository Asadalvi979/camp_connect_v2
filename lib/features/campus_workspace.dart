import 'campus_feed.dart';
import 'campus_discovery.dart';
import 'academic_management.dart';
import 'academic_correction.dart';
import 'account_settings.dart';
import 'account_profile.dart';
import 'verification_case.dart';
import '../backend/campus_backend.dart';
import '../design/campus_shell.dart';
import 'people_directory.dart';
import 'member_home.dart';
import 'recommendations.dart';
import 'home_data_cache.dart';
import 'administration.dart';
import 'notifications.dart';
import 'projects.dart';
import 'resources.dart';
import 'messaging.dart';
import 'ui_components.dart';
import 'mentorship.dart';
import 'community_directory.dart';
import 'community_review.dart';
import 'community_photos.dart';
import 'community_editor.dart';

import 'package:flutter/material.dart';

class CampusWorkspace extends StatefulWidget {
  const CampusWorkspace({
    super.key,
    required this.admin,
    required this.onLogout,
  });
  final bool admin;
  final Future<void> Function() onLogout;
  @override
  State<CampusWorkspace> createState() => _CampusWorkspaceState();
}

class _CampusWorkspaceState extends State<CampusWorkspace> {
  final memberHomeKey = GlobalKey<MemberHomeState>();
  final homeCache = HomeDataCache();
  int selected = 0;
  bool showMessageRequests = false;
  String? conversation;
  LocalHistoryEntry? conversationEntry;
  late final String? ownerSession = campusReadSession;

  void openThread(String id) {
    if (widget.admin || ownerSession == null || ownerSession != campusReadSession) return;
    final route = ModalRoute.of(context);
    if (route == null) return;
    Navigator.of(context).popUntil((r) => identical(r, route));
    if (conversationEntry == null) {
      final previous = selected;
      conversationEntry = LocalHistoryEntry(impliesAppBarDismissal: false, onRemove: () {
        conversationEntry = null;
        if (mounted) { setState(() {
          conversation = null;
          if (selected == 3) selected = previous;
        }); }
      });
      route.addLocalHistoryEntry(conversationEntry!);
    }
    setState(() { conversation = id; selected = 3; });
  }
  String exploreSection = 'People';
  int pageSize = 50;
  bool busy = false;
  String? error;
  late final db = campusStore;
  late final auth = campusAuth;
  late final memberUid = auth.currentUser?.id;
  late final accountUpdates = db.doc('accounts/$memberUid').snapshots();
  List<String> get labels => widget.admin
      ? [
          'Overview',
          'Verification',
          'Communities',
          'Reports',
          'Audit activity',
          'Users',
          'Announcements',
          'Academic management',
        ]
      : ['Home', 'Communities', 'Explore', 'Messages', 'Profile'];
  List<IconData> get icons => widget.admin
      ? [
          Icons.dashboard_outlined,
          Icons.verified_user_outlined,
          Icons.groups_outlined,
          Icons.flag_outlined,
          Icons.history,
          Icons.manage_accounts_outlined,
          Icons.campaign_outlined,
          Icons.school_outlined,
        ]
      : [
          Icons.home_outlined,
          Icons.groups_outlined,
          Icons.explore_outlined,
          Icons.chat_bubble_outline,
          Icons.person_outline,
        ];

  Future<bool> call(String name, Map<String, dynamic> data) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await campusAction(name, data);
      return true;
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : 'Unable to complete the request. Please retry.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<Map<String, String>?> edit(
    String title,
    Map<String, String> values,
  ) async {
    final controllers = values.map(
      (key, value) => MapEntry(key, TextEditingController(text: value)),
    );
    final key = GlobalKey<FormState>();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in controllers.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: TextFormField(
                        controller: entry.value,
                        decoration: InputDecoration(labelText: entry.key),
                        maxLines:
                            entry.key == 'Bio' ||
                                entry.key == 'Description' ||
                                entry.key == 'Reason'
                            ? 3
                            : 1,
                        validator: (value) =>
                            [
                                  'Name',
                                  'Department',
                                  'Degree',
                                  'Graduation year',
                                  'Description',
                                  'Reason',
                                ].contains(entry.key) &&
                                (value ?? '').trim().isEmpty
                            ? 'This field is required.'
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                Navigator.pop(
                  context,
                  controllers.map(
                    (key, value) => MapEntry(key, value.text.trim()),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    // The dialog route may still animate after its result is delivered.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    for (final controller in controllers.values) {
      controller.dispose();
    }
    return result;
  }

  Widget records(CampusQuery query, Widget Function(List<CampusRow>) render) =>
      StreamBuilder<CampusRows>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Unable to load data. Check your connection and account access.',
            );
          }
          if (!snapshot.hasData) {
            return const CampusLoading();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              render(snapshot.data!.docs),
              if (snapshot.data!.docs.length == pageSize)
                TextButton(
                  onPressed: () => setState(() => pageSize += 50),
                  child: const Text('Load more'),
                ),
            ],
          );
        },
      );

  Widget communityList({bool dashboard = false}) => records(
    db
        .collection('communities')
        .where('status', isEqualTo: 'Active')
        .limit(pageSize),
    (communities) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.admin && !dashboard)
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      final created = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CommunityEditor(),
                        ),
                      );
                      if (created == true && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Community created.')),
                        );
                      }
                    },
              icon: const Icon(Icons.add),
              label: const Text('Create community'),
            ),
          ),
        if (widget.admin && !dashboard)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CommunityReview(manager: true),
                ),
              ),
              child: const Text('Memberships and suggestions'),
            ),
          ),
        if (communities.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No campus communities are available yet.'),
          ),
        CampusGrid(
          children: [
            for (final community in communities)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CommunityIdentity(data: community.data()),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              community.data()['name'],
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          StatusPill(community.data()['category'] ?? 'General'),
                          StatusPill(
                            community.data()['department'] ?? 'All Departments',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (community.data()['description'] is String)
                        Text(community.data()['description']),
                      if (widget.admin &&
                          !dashboard &&
                          community['systemDefault'] != true)
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      CommunityEditor(record: community),
                                ),
                              ),
                              child: const Text('Edit community'),
                            ),
                            if (community['privacy'] == 'Private')
                              TextButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CommunityInvitation(
                                      community: community,
                                    ),
                                  ),
                                ),
                                child: const Text('Invite member'),
                              ),
                            for (final status in [
                              'Archived',
                              'Restricted',
                              'Removed',
                            ])
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () async {
                                        final r = await edit(
                                          'Confirm ${status.toLowerCase()} community',
                                          {'Reason': ''},
                                        );
                                        if (r != null) {
                                          await call('communityStatus', {
                                            'communityId': community.id,
                                            'revision':
                                                community['revision'] ?? 1,
                                            'status': status,
                                            'reason': r['Reason'],
                                          });
                                        }
                                      },
                                child: Text(
                                  {
                                    'Archived': 'Archive',
                                    'Restricted': 'Restrict',
                                    'Removed': 'Remove',
                                  }[status]!,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );

  Widget reviewQueue() => records(
    db
        .collection('accounts')
        .where(
          'status',
          whereIn: ['Pending Admin Review', 'Needs Information', 'Rejected'],
        )
        .limit(pageSize),
    (accounts) {
      final queue = accounts.where(
        (a) => [
          'Pending Admin Review',
          'Needs Information',
          'Rejected',
        ].contains(a.data()['status']),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          records(
            db
                .collection('identityQueue')
                .where('assigned', isEqualTo: false)
                .where('status', isEqualTo: 'Pending Admin Review')
                .limit(pageSize),
            (rows) => Column(
              children: [
                for (final row in rows)
                  ListTile(
                    title: Text(row.data()['name'] ?? 'Alumni applicant'),
                    trailing: TextButton(
                      onPressed: busy
                          ? null
                          : () => call('assignReview', {
                              'uid': row.id,
                              'version': row.data()['statusVersion'],
                            }),
                      child: const Text('Take review'),
                    ),
                  ),
              ],
            ),
          ),
          const GraduationReviews(),
          if (queue.isEmpty)
            const Text('There are no alumni applications awaiting review.'),
          for (final account in queue)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.data()['name'],
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '${account.data()['cmsId']} · ${account.data()['email']}',
                    ),
                    Text(
                      '${account.data()['degree']} · ${account.data()['graduationYear']}',
                    ),
                    Text(account.data()['status']),
                    if (account.data()['createdAt'] is DateTime)
                      Text(
                        'Submitted ${(account.data()['createdAt'] as DateTime).toLocal().toString().split('.').first} · ${DateTime.now().difference(account.data()['createdAt']).inDays} days ago',
                      ),
                    if (account.data()['reviewerId'] == memberUid)
                      VerificationCase(
                        uid: account.id,
                        revision: account.data()['statusVersion'],
                        reviewer: true,
                      ),
                    if (account.data()['reviewReason'] != null)
                      Text(account.data()['reviewReason']),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (account.data()['status'] == 'Rejected' &&
                            account.data()['reviewerId'] == memberUid)
                          OutlinedButton(
                            onPressed: busy
                                ? null
                                : () async {
                                    final result = await edit('Reopen review', {
                                      'Reason': '',
                                    });
                                    if (result != null && mounted) {
                                      await call('setMemberStatus', {
                                        'uid': account.id,
                                        'version': account
                                            .data()['statusVersion'],
                                        'status': 'Pending Admin Review',
                                        'reason': result['Reason'],
                                      });
                                    }
                                  },
                            child: const Text('Reopen review'),
                          ),
                        if (account.data()['status'] ==
                                'Pending Admin Review' &&
                            account.data()['reviewerId'] == memberUid)
                          for (final entry in {
                            'approve': 'Approve',
                            'information': 'Request information',
                            'reject': 'Reject',
                          }.entries)
                            OutlinedButton(
                              onPressed: busy
                                  ? null
                                  : () async {
                                      if (entry.key == 'information') {
                                        final correction =
                                            await requestCorrections(context);
                                        if (correction != null && mounted) {
                                          await call('reviewAlumni', {
                                            'uid': account.id,
                                            'decision': 'information',
                                            'version': account
                                                .data()['statusVersion'],
                                            ...correction,
                                          });
                                        }
                                        return;
                                      }
                                      final values = await edit(
                                        '${entry.value} application',
                                        {
                                          entry.key == 'approve'
                                                  ? 'Verification reference'
                                                  : 'Reason':
                                              '',
                                        },
                                      );
                                      if (values != null && mounted) {
                                        await call('reviewAlumni', {
                                          'uid': account.id,
                                          'decision': entry.key,
                                          'version': account
                                              .data()['statusVersion'],
                                          'reason':
                                              values['Reason'] ??
                                              values['Verification reference'] ??
                                              '',
                                        });
                                      }
                                    },
                              child: Text(entry.value),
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
  );

  Widget member(Map<String, dynamic> account) {
    if (account['status'] != 'Active') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              account['status'] ?? 'Account unavailable',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: 12),
          CampusNotice(
            switch (account['status']) {
              'Pending Admin Review' => 'Your email is verified. Campus administration will review your graduation details before activating your account.',
              'Needs Information' => 'Review the requested changes below, then submit your updated details for another review.',
              'Rejected' => 'Campus administration has reviewed your application. The decision is shown below.',
              _ =>
                'Member features become available when your account is active.',
            },
            tone:
                [
                  'Suspended',
                  'Deactivated',
                  'Rejected',
                ].contains(account['status'])
                ? NoticeTone.error
                : NoticeTone.warning,
          ),
          const SizedBox(height: 16),
          Text(
            (['Suspended', 'Deactivated'].contains(account['status'])
                ? account['statusReason'] ??
                      'Contact campus administration about your access.'
                : account['reviewReason'] ??
                      (account['status'] == 'Rejected'
                          ? 'Your application was rejected. Contact campus administration for the decision details.'
                          : account['status'] == 'Needs Information'
                          ? 'Open the requested corrections before resubmitting.'
                          : 'Your graduation details are awaiting review.')),
          ),
          if ([
            'Pending Admin Review',
            'Needs Information',
            'Rejected',
          ].contains(account['status']))
            VerificationCase(
              uid: memberUid!,
              revision: account['statusVersion'],
              reviewer: false,
            ),
          if (account['status'] == 'Needs Information')
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      final values = await showDialog<Map<String, dynamic>>(
                        context: context,
                        builder: (_) => AcademicCorrection(
                          account: account,
                          applicant: true,
                        ),
                      );
                      if (values != null && mounted) {
                        await call('resubmitAlumni', values);
                      }
                    },
              child: const Text('Submit information'),
            ),
          if (account['status'] == 'Rejected')
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text(
                'An administrator must reopen your application before you can submit updated details.',
              ),
            ),
          const SizedBox(height: 24),
          const AccountUpdates(),
        ],
      );
    }
    if (selected == 1) {
      return CommunityDirectory(
        key: ValueKey(memberUid),
        uid: memberUid!,
        onChanged: () => homeCache.invalidate('overview'),
      );
    }
    if (selected == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, bounds) {
              final scopes = [
                for (final section in [
                  'For you',
                  'People',
                  'Mentorship',
                  'Resources',
                  'Projects',
                ])
                  ChoiceChip(
                    label: Text(section),
                    selected: exploreSection == section,
                    onSelected: (_) => setState(() => exploreSection = section),
                  ),
              ];
              if (bounds.maxWidth >= 600) {
                return Wrap(spacing: 8, runSpacing: 8, children: scopes);
              }
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(spacing: 8, children: scopes),
              );
            },
          ),
          const SizedBox(height: 16),
          if (exploreSection == 'For you')
            RecommendationsFeed(cache: homeCache)
          else if (exploreSection == 'People')
            const PeopleDirectory()
          else if (exploreSection == 'Projects')
            const ProjectsPage()
          else if (exploreSection == 'Resources')
            const ResourcesPage()
          else
            Mentorship(account: account),
        ],
      );
    }
    if (selected == 3) {
      return MessagingPanes(
        selectedId: conversation,
        showRequests: showMessageRequests,
        onOpen: openThread,
        onBack: () => conversationEntry?.remove(),
      );
    }
    if (selected == 4) {
      return OwnProfile(
        key: ValueKey(memberUid),
        account: account,
        onSettings: openSettings,
      );
    }
    return CampusFeed(
      account: account,
      discover: discover,
      overview: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Campus overview')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CampusContext(account: account, discover: discover),
                MemberHome(
                  contextOnly: true,
                  key: memberHomeKey,
                  account: account,
                  cache: homeCache,
                  onDiscover: (section) {
                    Navigator.pop(context);
                    discover(section);
                  },
                  onCommunities: () {
                    Navigator.pop(context);
                    setState(() => selected = 1);
                  },
                  onMessages: () {
                    Navigator.pop(context);
                    setState(() => selected = 3);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget contextPanel(Map<String, dynamic> account) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const CampusNotice(
        'Your next step\nExplore a mentor, connect with your campus or find a team to build with.',
      ),
      const SizedBox(height: 20),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Explore more',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.school_outlined),
                title: const Text('My mentorships'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openMyMentorships(context, account),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.work_outline),
                title: const Text('Project applications'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyProjectApplications(),
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.chat_bubble_outline),
                title: const Text('Conversations'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => setState(() {
                  selected = 3;
                  showMessageRequests = false;
                }),
              ),
            ],
          ),
        ),
      ),
      Text(
        'Recent mentorships',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      records(
        db
            .collection('mentorshipRequests')
            .where(
              account['category'] == 'Alumni' ? 'mentorId' : 'requesterId',
              isEqualTo: memberUid,
            )
            .limit(pageSize),
        (requests) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (requests.isEmpty)
              const EmptyPanel(
                'No mentorships yet',
                'Find someone whose experience matches your goals.',
                icon: Icons.school_outlined,
              ),
            for (final r in requests.take(3))
              Card(
                child: ListTile(
                  leading: MemberAvatar(
                    r.data()[account['category'] == 'Alumni'
                        ? 'requesterName'
                        : 'mentorName'],
                  ),
                  title: Text(
                    r.data()[account['category'] == 'Alumni'
                        ? 'requesterName'
                        : 'mentorName'],
                  ),
                  subtitle: Text(r.data()['status']),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MentorshipNotificationDetail(id: r.id),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  Widget reports() => records(
    db.collection('reports').where('status', isEqualTo: 'Open').limit(pageSize),
    (items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExpansionTile(
          title: const Text('Resource moderation history'),
          children: [
            records(
              db
                  .collection('reports')
                  .where('type', isEqualTo: 'resource')
                  .where(
                    'status',
                    whereIn: ['Actioned', 'Restored', 'Dismissed'],
                  )
                  .limit(pageSize),
              (history) => Column(
                children: [
                  for (final report in history)
                    ListTile(
                      title: Text(report.data()['snapshot'] ?? 'Resource'),
                      subtitle: Text(
                        '${report.data()['status']} · ${report.data()['reasonForDecision'] ?? ''}',
                      ),
                      trailing: report.data()['status'] != 'Actioned'
                          ? null
                          : TextButton(
                              onPressed: busy
                                  ? null
                                  : () async {
                                      final response = await edit(
                                        'Restore resource',
                                        {'Reason': ''},
                                      );
                                      if (response != null) {
                                        await call('moderateResource', {
                                          'reportId': report.id,
                                          'decision': 'restore',
                                          'reason': response['Reason'],
                                        });
                                      }
                                    },
                              child: const Text('Restore'),
                            ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (items.isEmpty) const Text('There are no open reports.'),
        for (final report in items)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${report.data()['type'] == 'message'
                        ? 'Message'
                        : report.data()['type'] == 'resource'
                        ? 'Resource'
                        : report.data()['type'] == 'project'
                        ? 'Project'
                        : 'Post'} report · ${report.data()['reason']}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(report.data()['snapshot']),
                  if (report.data()['photoPaths'] is List)
                    StoredPostGallery(
                      paths: postPhotoPaths(report.data()['photoPaths']),
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () async {
                                final communityReport =
                                    report['communityId'] != null ||
                                    report.data()['type'] == 'resource';
                                String? reason;
                                if (communityReport) {
                                  final result = await edit(
                                    'Moderation decision',
                                    {'Reason': ''},
                                  );
                                  if (result == null) return;
                                  reason = result['Reason'];
                                }
                                await call(
                                  report.data()['type'] == 'message'
                                      ? 'moderateMessage'
                                      : report.data()['type'] == 'resource'
                                      ? 'moderateResource'
                                      : report.data()['type'] == 'project'
                                      ? 'moderateProject'
                                      : 'moderatePost',
                                  {
                                    'reportId': report.id,
                                    'decision': 'dismiss',
                                    if (communityReport) 'reason': reason,
                                  },
                                );
                              },
                        child: const Text('Dismiss'),
                      ),
                      if (report.data()['type'] == 'resource' &&
                          report.data()['decision'] != 'review')
                        TextButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final response = await edit(
                                    'Review resource',
                                    {'Reason': ''},
                                  );
                                  if (response != null) {
                                    await call('moderateResource', {
                                      'reportId': report.id,
                                      'decision': 'review',
                                      'reason': response['Reason'],
                                    });
                                  }
                                },
                          child: const Text('Mark under review'),
                        ),
                      if (report.data()['type'] == 'resource')
                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final response = await edit(
                                    'Restrict resource',
                                    {'Reason': ''},
                                  );
                                  if (response != null) {
                                    await call('moderateResource', {
                                      'reportId': report.id,
                                      'decision': 'restrict',
                                      'reason': response['Reason'],
                                    });
                                  }
                                },
                          child: const Text('Restrict resource'),
                        ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(130, 44),
                        ),
                        onPressed: busy
                            ? null
                            : () async {
                                final communityReport =
                                    report['communityId'] != null ||
                                    report.data()['type'] == 'resource';
                                String? reason;
                                if (communityReport) {
                                  final result = await edit(
                                    'Moderation decision',
                                    {'Reason': ''},
                                  );
                                  if (result == null) return;
                                  reason = result['Reason'];
                                }
                                await call(
                                  report.data()['type'] == 'message'
                                      ? 'moderateMessage'
                                      : report.data()['type'] == 'resource'
                                      ? 'moderateResource'
                                      : report.data()['type'] == 'project'
                                      ? 'moderateProject'
                                      : 'moderatePost',
                                  {
                                    'reportId': report.id,
                                    'decision': 'remove',
                                    if (communityReport) 'reason': reason,
                                  },
                                );
                              },
                        child: Text(
                          report.data()['type'] == 'message'
                              ? 'Remove message'
                              : report.data()['type'] == 'resource'
                              ? 'Remove resource'
                              : report.data()['type'] == 'project'
                              ? 'Remove project'
                              : 'Remove post',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  Widget adminBody() {
    if (selected == 7) return const AcademicManagement();
    if (selected == 5) return const MembersAdminPage(embedded: true);
    if (selected == 6) {
      return const AnnouncementsPage(admin: true, embedded: true);
    }
    if (selected == 1) return reviewQueue();
    if (selected == 2) return communityList();
    if (selected == 3) return reports();
    if (selected == 4) {
      return records(
        db
            .collection('auditLog')
            .orderBy('timestamp', descending: true)
            .limit(pageSize),
        (logs) => Column(
          children: [
            if (logs.isEmpty) const Text('No administrative activity yet.'),
            for (final log in logs)
              Card(
                child: ListTile(
                  title: Text(log.data()['action']),
                  subtitle: Text(
                    'Actor ${log.data()['actor']}\nTarget ${log.data()['target']}\n${(log.data()['timestamp'] as DateTime?)?.toLocal() ?? ''}',
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Campus administration',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 24),
        const AdminOverviewMetrics(),
        const SizedBox(height: 24),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(20),
            leading: const Icon(Icons.people_outline, color: campusPrimary),
            title: const Text('Manage members'),
            subtitle: const Text('Review profiles and manage account access'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MembersAdminPage()),
            ),
          ),
        ),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(20),
            leading: const Icon(Icons.campaign_outlined, color: campusPrimary),
            title: const Text('Announcements'),
            subtitle: const Text('Draft and publish official campus updates'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AnnouncementsPage(admin: true),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        records(
          db
              .collection('identityQueue')
              .where('status', isEqualTo: 'Pending Admin Review')
              .limit(pageSize),
          (accounts) => Card(
            child: ListTile(
              title: Text(
                '${accounts.length}${accounts.length == pageSize ? '+' : ''} pending alumni applications',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => setState(() => selected = 1),
            ),
          ),
        ),
        const SizedBox(height: 24),
        communityList(dashboard: true),
      ],
    );
  }

  Widget logoutButton({VoidCallback? onPressed}) => OutlinedButton.icon(
    onPressed: onPressed ?? widget.onLogout,
    icon: const Icon(Icons.logout),
    label: const Text('Log out'),
    style: OutlinedButton.styleFrom(foregroundColor: CampusColors.danger),
  );

  void openSettings() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          AccountSettings(admin: widget.admin, onLogout: widget.onLogout),
    ),
  );
  void openProfile() {
    if (!widget.admin) {
      setState(() => selected = 4);
      return;
    }
    final user = auth.currentUser;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (profileContext) => Scaffold(
          appBar: AppBar(title: const Text('Profile')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MemberAvatar(
                            user?.userMetadata?['name'] ?? 'Campus Admin',
                            radius: 32,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            user?.userMetadata?['name'] ?? 'Campus Admin',
                            style: Theme.of(profileContext)
                                .textTheme
                                .headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          const StatusPill('Administrator'),
                          if (user?.email != null) ...[
                            const SizedBox(height: 16),
                            Text(user!.email!),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 40),
                  logoutButton(
                    onPressed: () {
                      Navigator.pop(profileContext);
                      widget.onLogout();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void discover(String section) => setState(() {
    selected = 2;
    exploreSection = section;
  });

  @override
  Widget build(BuildContext context) {
    if (!widget.admin && memberUid == null) return const SizedBox.shrink();
    return StreamBuilder<CampusRecord>(
      stream: widget.admin ? null : accountUpdates,
      builder: (context, snapshot) {
        final account = snapshot.data?.data();
        final limited = !widget.admin && account?['status'] != 'Active';
        final content = widget.admin
            ? adminBody()
            : snapshot.hasError
            ? const EmptyPanel(
                'Account unavailable',
                'Please check your connection and sign in again.',
                icon: Icons.lock_outline,
              )
            : !snapshot.hasData
            ? const CampusLoading()
            : account == null
            ? const EmptyPanel('Account unavailable', 'Please sign in again.')
            : member(account);
        final messaging = !widget.admin && !limited && selected == 3;
        return MemberChatHost(
          key: !widget.admin && !limited ? memberChatHost : null,
          onOpen: openThread,
          child: CampusShell(
          focusCompact: messaging && conversation != null,
          title: limited ? 'Account status' : labels[selected],
          name: widget.admin
              ? 'Campus Admin'
              : account?['name'] ?? 'Campus member',
          role: widget.admin ? 'Administration' : account?['category'] ?? '',
          admin: widget.admin,
          limited: limited,
          onLogout: widget.onLogout,
          onProfile: limited ? null : openProfile,
          scroll:
              limited ||
              (widget.admin ? selected != 5 && selected != 6 : selected != 0 && !messaging),
          actions: [
            if (!widget.admin && !limited) ...[
              IconButton(
                tooltip: 'Search campus',
                onPressed: () => openCampusSearch(context),
                icon: const Icon(Icons.search),
              ),
              const NotificationsBell(),
            ],
          ],
          destinations: [
            for (final i
                in widget.admin ? [0, 5, 1, 7, 2, 6, 3, 4] : [0, 1, 2, 3, 4])
              CampusDestination(
                labels[i],
                icons[i],
                () => setState(() {
                  if (selected != 3) showMessageRequests = false;
                  if (i != 3 && conversationEntry != null) conversationEntry!.remove();
                  selected = i;
                }),
                selected: selected == i,
                indicator: !widget.admin && !limited && i==3 ? MessageNavigationIcon(icons[i]) : null,
              ),
          ],
          secondary: widget.admin || limited
              ? []
              : [
                  CampusDestination(
                    'Mentorship',
                    Icons.school_outlined,
                    () => discover('Mentorship'),
                    selected: selected == 2 && exploreSection == 'Mentorship',
                  ),
                  CampusDestination(
                    'Resources',
                    Icons.menu_book_outlined,
                    () => discover('Resources'),
                    selected: selected == 2 && exploreSection == 'Resources',
                  ),
                  CampusDestination(
                    'Projects',
                    Icons.work_outline,
                    () => discover('Projects'),
                    selected: selected == 2 && exploreSection == 'Projects',
                  ),
                  CampusDestination(
                    'Notifications',
                    Icons.notifications_outlined,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsPage(),
                      ),
                    ),
                  ),
                  CampusDestination(
                    'Settings',
                    Icons.settings_outlined,
                    openSettings,
                  ),
                  CampusDestination(
                    'Announcements',
                    Icons.campaign_outlined,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AnnouncementsPage(category: account!['category']),
                      ),
                    ),
                  ),
                ],
          child:
              messaging || (!widget.admin && !limited && selected == 0) ||
                  widget.admin && (selected == 5 || selected == 6)
              ? content
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (busy) const LinearProgressIndicator(),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: CampusNotice(error!, tone: NoticeTone.error),
                      ),
                    content,
                  ],
                ),
        ));
      },
    );
  }
}

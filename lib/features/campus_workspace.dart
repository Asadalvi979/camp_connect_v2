import '../design/campus_shell.dart';
import 'people_directory.dart';
import 'administration.dart';
import 'notifications.dart';
import 'projects.dart';
import 'resources.dart';
import 'messaging.dart';
import 'ui_components.dart';
import 'mentorship.dart';
import 'community_discussion.dart';
import 'community_editor.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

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
  int selected = 0;
  String exploreSection = 'People';
  String communitySearch = '';
  int pageSize = 50;
  bool busy = false;
  String? error;
  late final db = FirebaseFirestore.instance;
  late final auth = FirebaseAuth.instance;
  late final memberUid = auth.currentUser?.uid;
  List<String> get labels => widget.admin
      ? [
          'Overview',
          'Verification',
          'Communities',
          'Reports',
          'Audit activity',
          'Users',
          'Announcements',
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
      await FirebaseFunctions.instance.httpsCallable(name).call(data);
      return true;
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FirebaseException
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

  Widget records(
    Query<Map<String, dynamic>> query,
    Widget Function(List<QueryDocumentSnapshot<Map<String, dynamic>>>) render,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: query.snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Text(
          'Unable to load data. Check your connection and account access.',
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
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
        if (communities.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No campus communities are available yet.'),
          ),
        CampusGrid(
          children: [
            for (final community in communities.where(
              (c) =>
                  dashboard ||
                  c.data()['name'].toString().toLowerCase().contains(
                    communitySearch.toLowerCase(),
                  ),
            ))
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
                      Text(community.data()['description']),

                      if (!widget.admin)
                        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          stream: db
                              .doc(
                                'accounts/$memberUid/memberships/${community.id}',
                              )
                              .snapshots(),
                          builder: (context, membership) {
                            if (membership.hasError) {
                              return const Text(
                                'Membership status is unavailable.',
                              );
                            }
                            if (!membership.hasData) {
                              return const LinearProgressIndicator();
                            }
                            final joined = membership.data!.exists;
                            final discussion = TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CommunityDiscussion(
                                    communityId: community.id,
                                    name: community.data()['name'],
                                    joined: joined,
                                  ),
                                ),
                              ),
                              child: const Text('View discussion'),
                            );
                            return Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Wrap(
                                spacing: 8,
                                children: [
                                  discussion,
                                  OutlinedButton(
                                    onPressed: busy
                                        ? null
                                        : () => call('setCommunityMembership', {
                                            'communityId': community.id,
                                            'join': !joined,
                                          }),
                                    child: Text(
                                      joined
                                          ? 'Joined · Leave community'
                                          : 'Join community',
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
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
                    if (account.data()['reviewReason'] != null)
                      Text(account.data()['reviewReason']),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in {
                          'approve': 'Approve',
                          'information': 'Request information',
                          'reject': 'Reject',
                        }.entries)
                          OutlinedButton(
                            onPressed: busy
                                ? null
                                : () async {
                                    final values = await edit(
                                      '${entry.value} application',
                                      {
                                        entry.key == 'approve'
                                                ? 'Note (optional)'
                                                : 'Reason':
                                            '',
                                      },
                                    );
                                    if (values != null && mounted) {
                                      await call('reviewAlumni', {
                                        'uid': account.id,
                                        'decision': entry.key,
                                        'reason':
                                            values['Reason'] ??
                                            values['Note (optional)'] ??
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
          CampusNotice(
            account['status'] == 'Pending Admin Review'
                ? 'Your email is verified. Campus administration will review your graduation details before activating your account.'
                : 'Review your account status below. Member features become available when your account is active.',
            tone:
                [
                  'Suspended',
                  'Deactivated',
                  'Rejected',
                ].contains(account['status'])
                ? NoticeTone.error
                : NoticeTone.warning,
          ),
          const SizedBox(height: 24),
          Text(
            account['status'] ?? 'Account unavailable',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Text(
            (['Suspended', 'Deactivated'].contains(account['status'])
                ? account['statusReason'] ??
                      'Contact campus administration about your access.'
                : account['reviewReason'] ??
                      'Your graduation details are awaiting review.'),
          ),
          if (account['status'] == 'Needs Information')
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      final values = await edit('Update graduation details', {
                        'Degree': account['degree'] ?? '',
                        'Graduation year': account['graduationYear'] ?? '',
                      });
                      if (values != null && mounted) {
                        await call('resubmitAlumni', {
                          'degree': values['Degree'],
                          'graduationYear': values['Graduation year'],
                        });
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeading(
            'Find your people',
            subtitle: 'Learn, share and build with your campus communities.',
          ),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Find a community',
            ),
            onChanged: (v) => setState(() => communitySearch = v),
          ),
          const SizedBox(height: 20),
          communityList(),
        ],
      );
    }
    if (selected == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final section in [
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
            ],
          ),
          const SizedBox(height: 16),
          if (exploreSection == 'People')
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
    if (selected == 3) return const MessagesWorkspace();
    if (selected == 4) {
      return CampusColumns(
        primary: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: CampusColors.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  MemberAvatar(account['name'], radius: 32),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account['name'],
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${account['category']}${account['semester'] == null ? '' : ' · Semester ${account['semester']}'}',
                          style: const TextStyle(color: campusMuted),
                        ),
                        const SizedBox(height: 8),
                        const StatusPill('Verified member'),
                        const SizedBox(height: 12),
                        Text(account['department'] ?? 'Add your department'),
                        if (account['category'] == 'Alumni')
                          Text(
                            '${account['degree']} · Class of ${account['graduationYear']}',
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeading('About'),
            Text(
              (account['bio'] ?? '').toString().isEmpty
                  ? 'Add a short introduction to help your campus get to know you.'
                  : account['bio'],
              style: const TextStyle(height: 1.6),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill
                    in (account['skills'] ?? '')
                        .toString()
                        .split(',')
                        .where((s) => s.trim().isNotEmpty))
                  StatusPill(skill.trim()),
              ],
            ),
            if (account['category'] == 'Alumni')
              Text('${account['jobTitle'] ?? ''} ${account['company'] ?? ''}'),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () async {
                      final values = await edit('Edit profile', {
                        'Name': account['name'],
                        'Department': account['department'] ?? '',
                        'Bio': account['bio'] ?? '',
                        'Skills': account['skills'] ?? '',
                        if (account['category'] == 'Alumni') ...{
                          'Company': account['company'] ?? '',
                          'Job title': account['jobTitle'] ?? '',
                        },
                      });
                      if (values != null && mounted) {
                        await call('saveProfile', {
                          'name': values['Name'],
                          'department': values['Department'],
                          'bio': values['Bio'],
                          'skills': values['Skills'],
                          'company': values['Company'] ?? '',
                          'jobTitle': values['Job title'] ?? '',
                        });
                      }
                    },
              child: const Text('Edit profile'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your academic details were saved during registration. Contact an administrator to correct them.',
            ),
            const Divider(height: 40),
            logoutButton(),
          ],
        ),
        aside: contextPanel(account),
      );
    }
    return CampusColumns(
      primary: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(
            'Welcome back, ${account['name'].toString().split(' ').first}',
            subtitle: 'A little connection. A lot of possibilities.',
          ),
          Row(
            children: [
              for (final entry in <(int, IconData, String)>[
                (2, Icons.school_outlined, 'Mentorship'),
                (2, Icons.menu_book_outlined, 'Resources'),
                (2, Icons.work_outline, 'Projects'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => discover(entry.$3),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 20,
                            horizontal: 4,
                          ),
                          child: Column(
                            children: [
                              Icon(entry.$2, color: campusTeal),
                              const SizedBox(height: 10),
                              Text(
                                entry.$3,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          AnnouncementsPreview(category: account['category']),
          const SizedBox(height: 24),
          const SectionHeading(
            'Your campus',
            subtitle: 'Find your people. Join a campus conversation.',
          ),
          communityList(dashboard: true),
        ],
      ),
      aside: contextPanel(account),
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
                onTap: () => discover('Mentorship'),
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
                onTap: () => setState(() => selected = 3),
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
                  onTap: () => discover('Mentorship'),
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
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => call(
                                report.data()['type'] == 'message'
                                    ? 'moderateMessage'
                                    : report.data()['type'] == 'resource'
                                    ? 'moderateResource'
                                    : report.data()['type'] == 'project'
                                    ? 'moderateProject'
                                    : 'moderatePost',
                                {'reportId': report.id, 'decision': 'dismiss'},
                              ),
                        child: const Text('Dismiss'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(130, 44),
                        ),
                        onPressed: busy
                            ? null
                            : () => call(
                                report.data()['type'] == 'message'
                                    ? 'moderateMessage'
                                    : report.data()['type'] == 'resource'
                                    ? 'moderateResource'
                                    : report.data()['type'] == 'project'
                                    ? 'moderateProject'
                                    : 'moderatePost',
                                {'reportId': report.id, 'decision': 'remove'},
                              ),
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
                    'Actor ${log.data()['actor']}\nTarget ${log.data()['target']}\n${(log.data()['timestamp'] as Timestamp?)?.toDate().toLocal() ?? ''}',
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
            leading: const Icon(Icons.people_outline, color: campusTeal),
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
            leading: const Icon(Icons.campaign_outlined, color: campusTeal),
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
              .collection('accounts')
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
                            user?.displayName ?? 'Campus Admin',
                            radius: 32,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            user?.displayName ?? 'Campus Admin',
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
    if (widget.admin && !kIsWeb) {
      return WebAdminNotice(onLogout: widget.onLogout);
    }
    if (!widget.admin && memberUid == null) return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: widget.admin ? null : db.doc('accounts/$memberUid').snapshots(),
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
        return CampusShell(
          title: limited ? 'Account status' : labels[selected],
          name: widget.admin
              ? 'Campus Admin'
              : account?['name'] ?? 'Campus member',
          role: widget.admin
              ? 'Web administration'
              : account?['category'] ?? '',
          admin: widget.admin,
          limited: limited,
          onLogout: widget.onLogout,
          onProfile: limited ? null : openProfile,
          scroll: !(widget.admin && selected >= 5),
          actions: [if (!widget.admin) const NotificationsBell()],
          destinations: [
            for (final i
                in widget.admin ? [0, 5, 2, 6, 3, 4, 1] : [0, 1, 2, 3, 4])
              CampusDestination(
                labels[i],
                icons[i],
                () => setState(() => selected = i),
                selected: selected == i,
              ),
          ],
          secondary: widget.admin || limited
              ? []
              : [
                  CampusDestination(
                    'Mentorship',
                    Icons.school_outlined,
                    () => discover('Mentorship'),
                  ),
                  CampusDestination(
                    'Resources',
                    Icons.menu_book_outlined,
                    () => discover('Resources'),
                  ),
                  CampusDestination(
                    'Projects',
                    Icons.work_outline,
                    () => discover('Projects'),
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
          child: widget.admin && selected >= 5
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
        );
      },
    );
  }
}

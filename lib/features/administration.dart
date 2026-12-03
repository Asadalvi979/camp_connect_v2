import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ui_components.dart';

mixin AdminActions<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? error;
  Future<bool> call(String name, Map<String, dynamic> data) async {
    if (!mounted || busy) return false;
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
              : 'Unable to save. Check your connection and retry.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget feedback() => Column(
    children: [
      if (busy) const LinearProgressIndicator(),
      if (error != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
    ],
  );
}

class AdminStatus extends StatelessWidget {
  const AdminStatus(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    return StatusPill(status);
  }
}

Widget adminPageBody(Widget child) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 940),
    child: child,
  ),
);

class MembersAdminPage extends StatefulWidget {
  const MembersAdminPage({super.key, this.embedded = false});
  final bool embedded;
  @override
  State<MembersAdminPage> createState() => _MembersAdminPageState();
}

class _MembersAdminPageState extends State<MembersAdminPage> {
  String status = 'All', search = '';
  int limit = 30;
  @override
  Widget build(BuildContext context) {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance.collection(
      'accounts',
    );
    if (status != 'All') query = query.where('status', isEqualTo: status);
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(title: const Text('Manage members')),
      body: adminPageBody(
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 64),
          children: [
            Text(
              'Campus members',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Review account details and manage campus access. Identity approvals stay in Verification.',
            ),
            const SizedBox(height: 20),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search loaded names, CMS IDs or emails',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => search = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in [
                  'All',
                  'Active',
                  'Suspended',
                  'Deactivated',
                  'Pending Admin Review',
                ])
                  ChoiceChip(
                    label: Text(
                      s == 'Pending Admin Review' ? 'Awaiting review' : s,
                    ),
                    selected: status == s,
                    onSelected: (_) => setState(() {
                      status = s;
                      limit = 30;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: query.limit(limit).snapshots(),
              builder: (context, s) {
                if (s.hasError) {
                  return const Text(
                    'Members could not be loaded. Check your connection and reopen this page.',
                  );
                }
                if (!s.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = s.data!.docs
                    .where(
                      (d) =>
                          '${d.data()['name']} ${d.data()['cmsId']} ${d.data()['email']}'
                              .toLowerCase()
                              .contains(search),
                    )
                    .toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (docs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'No matching members in the loaded results.',
                        ),
                      ),
                    LayoutBuilder(
                      builder: (context, c) {
                        if (c.maxWidth < 900) {
                          return Column(
                            children: [
                              for (final d in docs)
                                Card(
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(16),
                                    leading: MemberAvatar(
                                      d.data()['name'] ?? 'Member',
                                    ),
                                    title: Text(
                                      d.data()['name'] ?? 'Member',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 6),
                                        Text(
                                          '${d.data()['cmsId'] ?? 'No CMS ID'} · ${d.data()['category'] ?? 'Member'}',
                                        ),
                                        const SizedBox(height: 8),
                                        AdminStatus(
                                          d.data()['status'] ?? 'Unknown',
                                        ),
                                      ],
                                    ),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            MemberAdminDetail(uid: d.id),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        }
                        return Card(
                          child: DataTable(
                            columnSpacing: 16,
                            horizontalMargin: 20,
                            headingRowHeight: 48,
                            dataRowMinHeight: 72,
                            dataRowMaxHeight: 96,
                            columns: const [
                              DataColumn(label: Text('Member')),
                              DataColumn(label: Text('CMS ID')),
                              DataColumn(label: Text('Role')),
                              DataColumn(label: Text('Status')),
                              DataColumn(label: Text('Action')),
                            ],
                            rows: [
                              for (final d in docs)
                                DataRow(
                                  cells: [
                                    DataCell(
                                      SizedBox(
                                        width: 160,
                                        child: Text(
                                          d.data()['name'] ?? 'Member',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 140,
                                        child: Text(
                                          d.data()['cmsId'] ?? '—',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 120,
                                        child: Text(
                                          d.data()['category'] ?? 'Member',
                                          maxLines: 2,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 170,
                                        child: AdminStatus(
                                          d.data()['status'] ?? 'Unknown',
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      TextButton(
                                        onPressed: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                MemberAdminDetail(uid: d.id),
                                          ),
                                        ),
                                        child: const Text('View'),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                    if (s.data!.size >= limit)
                      TextButton(
                        onPressed: () => setState(() => limit += 30),
                        child: const Text('Load more members'),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class MemberAdminDetail extends StatefulWidget {
  const MemberAdminDetail({super.key, required this.uid});
  final String uid;
  @override
  State<MemberAdminDetail> createState() => _MemberAdminDetailState();
}

class _MemberAdminDetailState extends State<MemberAdminDetail>
    with AdminActions {
  Future<void> change(Map<String, dynamic> d, String next) async {
    String reason = '';
    final form = GlobalKey<FormState>();
    final action = next == 'Active'
        ? 'Reactivate'
        : next == 'Suspended'
        ? 'Suspend'
        : 'Deactivate';
    final result = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('$action ${d['name']}?'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  next == 'Active' ? 'Restore access to member features.' : 'Member features will become unavailable immediately. This does not delete their account or content.',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  maxLength: 500,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Reason shown to the member',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Add a clear reason.' : null,
                  onChanged: (v) => reason = v.trim(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(c, true);
            },
            child: Text(action),
          ),
        ],
      ),
    );
    if (result == true && mounted) {
      final ok = await call('setMemberStatus', {
        'uid': widget.uid,
        'status': next,
        'reason': reason,
        'version': d['statusVersion'] ?? 0,
        'operationId': FirebaseFirestore.instance
            .collection('auditLog')
            .doc()
            .id,
      });
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Account ${next == 'Active' ? 'reactivated' : next.toLowerCase()}.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Member details')),
    body: adminPageBody(
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .doc('accounts/${widget.uid}')
            .snapshots(),
        builder: (context, s) {
          if (s.hasError || s.hasData && !s.data!.exists) {
            return const Center(child: Text('Member unavailable.'));
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = s.data!.data()!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 64),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MemberAvatar(d['name'] ?? 'Member', radius: 30),
                      const SizedBox(height: 12),
                      Text(
                        d['name'] ?? 'Member',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      AdminStatus(d['status']),
                      const SizedBox(height: 20),
                      for (final f in {
                        'CMS ID': d['cmsId'],
                        'Email': d['email'],
                        'Category': d['category'],
                        'Department': d['department'],
                        'Semester': d['semester'],
                        'Degree': d['degree'],
                        'Graduation year': d['graduationYear'],
                      }.entries)
                        if (f.value != null && f.value.toString().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text('${f.key}: ${f.value}'),
                          ),
                      if (d['statusReason'] != null)
                        Text('Latest access reason: ${d['statusReason']}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Account access',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Every change requires a reason and is recorded in audit activity. Administrator accounts are protected.',
              ),
              feedback(),
              const SizedBox(height: 16),
              if (['Active', 'Suspended', 'Deactivated'].contains(d['status']))
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (d['status'] != 'Active')
                      FilledButton.icon(
                        onPressed: busy ? null : () => change(d, 'Active'),
                        icon: const Icon(Icons.lock_open_outlined),
                        label: const Text('Reactivate account'),
                      ),
                    if (d['status'] == 'Active')
                      OutlinedButton.icon(
                        onPressed: busy ? null : () => change(d, 'Suspended'),
                        icon: const Icon(Icons.pause_circle_outline),
                        label: const Text('Suspend access'),
                      ),
                    if (d['status'] != 'Deactivated')
                      OutlinedButton(
                        onPressed: busy ? null : () => change(d, 'Deactivated'),
                        child: const Text('Deactivate account'),
                      ),
                  ],
                )
              else
                const Text(
                  'This account must complete verification before these access controls are available.',
                ),
            ],
          );
        },
      ),
    ),
  );
}

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({
    super.key,
    this.admin = false,
    this.category,
    this.embedded = false,
  });
  final bool admin;
  final String? category;
  final bool embedded;
  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  int limit = 20;
  @override
  Widget build(BuildContext context) {
    Query<Map<String, dynamic>> q = FirebaseFirestore.instance.collection(
      'announcements',
    );
    q = widget.admin
        ? q.orderBy('updatedAt', descending: true)
        : q
              .where('status', isEqualTo: 'Published')
              .where('audience', arrayContains: widget.category)
              .orderBy('publishedAt', descending: true);
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(title: const Text('Announcements')),
      body: adminPageBody(
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 64),
          children: [
            Text(
              widget.admin ? 'Keep your campus informed' : 'Campus noticeboard',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              widget.admin
                  ? 'Prepare a draft, preview it, then publish to the right audience.'
                  : 'Official updates and opportunities for your campus community.',
            ),
            const SizedBox(height: 20),
            if (widget.admin)
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AnnouncementEditor(),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('New announcement'),
                ),
              ),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: q.limit(limit).snapshots(),
              builder: (context, s) {
                if (s.hasError) {
                  return const Text(
                    'Announcements are unavailable. Check your connection and try again.',
                  );
                }
                if (!s.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (s.data!.docs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(
                              Icons.campaign_outlined,
                              size: 48,
                              color: campusTeal,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No announcements yet. New campus updates will appear here.',
                            ),
                          ],
                        ),
                      ),
                    for (final doc in s.data!.docs)
                      AnnouncementCard(
                        data: doc.data(),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                widget.admin &&
                                    ![
                                      'Withdrawn',
                                      'Expired',
                                    ].contains(doc['status'])
                                ? AnnouncementEditor(
                                    id: doc.id,
                                    data: doc.data(),
                                  )
                                : AnnouncementDetail(id: doc.id),
                          ),
                        ),
                        admin: widget.admin,
                      ),
                    if (s.data!.size >= limit)
                      TextButton(
                        onPressed: () => setState(() => limit += 20),
                        child: const Text('Load more announcements'),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class AnnouncementCard extends StatelessWidget {
  const AnnouncementCard({
    super.key,
    required this.data,
    required this.onTap,
    this.admin = false,
    this.preview = false,
  });
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  final bool admin;
  final bool preview;
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: preview ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.campaign_outlined, color: campusTeal),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    admin
                        ? data['status']
                        : (data['priority'] == 'Urgent'
                              ? 'URGENT CAMPUS UPDATE'
                              : '${(data['type'] ?? 'General').toString().toUpperCase()} · CAMPUS UPDATE'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: campusTeal,
                    ),
                  ),
                ),
                Text(
                  campusTime(data['publishedAt'] ?? data['updatedAt']),
                  style: const TextStyle(fontSize: 11, color: campusMuted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(data['title'], style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.account_balance_outlined,
                  size: 16,
                  color: campusMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Issued by ${data['issuedBy'] ?? 'Campus Administration'}',
                    style: const TextStyle(color: campusMuted, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(data['body'], maxLines: 3, overflow: TextOverflow.ellipsis),
            if (data['priority'] == 'Urgent')
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: StatusPill('Urgent'),
              ),
            if (preview && (data['actionLabel'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.open_in_new),
                    label: Text(data['actionLabel']),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            if (!preview)
              Text(
                admin ? 'Review announcement →' : 'Read announcement →',
                style: const TextStyle(
                  color: campusTeal,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class AnnouncementsPreview extends StatelessWidget {
  const AnnouncementsPreview({super.key, required this.category});
  final String category;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 24),
      Row(
        children: [
          Expanded(
            child: Text(
              'Campus updates',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AnnouncementsPage(category: category),
              ),
            ),
            child: const Text('View all'),
          ),
        ],
      ),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('announcements')
            .where('status', isEqualTo: 'Published')
            .where('audience', arrayContains: category)
            .orderBy('publishedAt', descending: true)
            .limit(3)
            .snapshots(),
        builder: (context, s) {
          if (s.hasError) {
            return const Text('Campus updates could not be loaded.');
          }
          if (!s.hasData) return const LinearProgressIndicator();
          return Column(
            children: [
              if (s.data!.docs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No campus announcements yet.'),
                ),
              for (final doc in s.data!.docs)
                AnnouncementCard(
                  data: doc.data(),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AnnouncementDetail(id: doc.id),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class AnnouncementDetail extends StatelessWidget {
  const AnnouncementDetail({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Campus announcement')),
    body: adminPageBody(
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.doc('announcements/$id').snapshots(),
        builder: (context, s) {
          if (s.hasError || s.hasData && !s.data!.exists) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'This announcement was withdrawn or is not available to your account.',
                ),
              ),
            );
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = s.data!.data()!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 64),
            children: [
              const Icon(Icons.campaign_outlined, size: 44, color: campusTeal),
              const SizedBox(height: 20),
              Text(
                d['title'],
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                'Official campus update · ${campusTime(d['publishedAt'] ?? d['updatedAt'])}',
                style: const TextStyle(color: campusMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.account_balance_outlined,
                    size: 18,
                    color: campusTeal,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Issued by ${d['issuedBy'] ?? 'Campus Administration'}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const Divider(height: 40),
              if (d['priority'] == 'Urgent') const StatusPill('Urgent'),
              Text(
                d['body'],
                style: const TextStyle(fontSize: 16, height: 1.6),
              ),
              if ((d['actionUrl'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: () async {
                    try {
                      final uri = Uri.parse(d['actionUrl']);
                      if (uri.scheme != 'https' ||
                          !await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          )) {
                        throw Exception();
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Unable to open this link. Please try again.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.open_in_new),
                  label: Text(d['actionLabel'] ?? 'Open link'),
                ),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class AnnouncementEditor extends StatefulWidget {
  const AnnouncementEditor({super.key, this.id, this.data});
  final String? id;
  final Map<String, dynamic>? data;
  @override
  State<AnnouncementEditor> createState() => _AnnouncementEditorState();
}

class _AnnouncementEditorState extends State<AnnouncementEditor>
    with AdminActions {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.data?['title'] ?? '');
  late final body = TextEditingController(text: widget.data?['body'] ?? '');
  late final actionLabel = TextEditingController(
    text: widget.data?['actionLabel'] ?? '',
  );
  late final actionUrl = TextEditingController(
    text: widget.data?['actionUrl'] ?? '',
  );
  late String type = widget.data?['type'] ?? 'General';
  late String priority = widget.data?['priority'] ?? 'Normal';
  static const issuerOptions = [
    'Campus Administration',
    'Examination Office',
    'Student Affairs',
    'Department Office',
    'Career Services',
  ];
  late final String? storedIssuer = widget.data?['issuedBy'] as String?;
  late String issuerChoice =
      storedIssuer == null || issuerOptions.contains(storedIssuer)
      ? storedIssuer ?? 'Campus Administration'
      : 'Other';
  late final issuerOther = TextEditingController(
    text: issuerChoice == 'Other' ? storedIssuer : '',
  );
  String get issuedBy =>
      issuerChoice == 'Other' ? issuerOther.text.trim() : issuerChoice;
  late DateTime? scheduledAt = (widget.data?['scheduledAt'] as Timestamp?)
      ?.toDate();
  late DateTime? expiresAt = (widget.data?['expiresAt'] as Timestamp?)
      ?.toDate();
  String dateLabel(DateTime? value) => value == null
      ? 'Not set'
      : '${value.day}/${value.month}/${value.year} · ${TimeOfDay.fromDateTime(value).format(context)}';
  Future<void> pickDate(bool schedule) async {
    final initial =
        (schedule ? scheduledAt : expiresAt) ??
        DateTime.now().add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (schedule) {
        scheduledAt = picked;
      } else {
        expiresAt = picked;
      }
      operation = null;
    });
  }

  late final id =
      widget.id ??
      FirebaseFirestore.instance.collection('announcements').doc().id;
  late final audience = Set<String>.from(
    widget.data?['audience'] ?? ['Junior Student', 'Senior Student', 'Alumni'],
  );
  String? operation;
  String? operationStatus;
  @override
  void dispose() {
    title.dispose();
    body.dispose();
    actionLabel.dispose();
    actionUrl.dispose();
    issuerOther.dispose();
    super.dispose();
  }

  Future<void> save(String status) async {
    if (!form.currentState!.validate() ||
        audience.isEmpty ||
        issuedBy.isEmpty) {
      setState(
        () => error = 'Add the title, message and at least one audience.',
      );
      return;
    }
    if (status == 'Scheduled' &&
        (scheduledAt == null || !scheduledAt!.isAfter(DateTime.now()))) {
      setState(() => error = 'Choose a future publish date and time.');
      return;
    }
    if (status != 'Withdrawn' &&
        expiresAt != null &&
        !expiresAt!.isAfter(
          status == 'Scheduled' ? scheduledAt! : DateTime.now(),
        )) {
      setState(() => error = 'Expiry must be after publication.');
      return;
    }
    if (status != 'Draft') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(
            status == 'Withdrawn'
                ? 'Withdraw announcement?'
                : status == 'Scheduled'
                ? 'Schedule announcement?'
                : widget.data?['status'] == 'Published'
                ? 'Save published changes?'
                : 'Publish announcement?',
          ),
          content: Text(
            status == 'Withdrawn'
                ? 'Members will no longer be able to open this announcement. Existing alerts will show it as unavailable.'
                : '${title.text.trim()}\n\nIssued by: $issuedBy\n\nAudience: ${audience.join(', ')}\n\n${widget.data?['status'] == 'Published'
                      ? 'Updates are visible immediately; no repeat alert is sent.'
                      : status == 'Scheduled'
                      ? 'It will appear on Home at the selected time and eligible members will receive notifications.'
                      : 'It will appear on Home and notifications will be delivered to eligible members.'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep editing'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(
                status == 'Withdrawn'
                    ? 'Withdraw'
                    : status == 'Scheduled'
                    ? 'Schedule'
                    : widget.data?['status'] == 'Published'
                    ? 'Save changes'
                    : 'Publish',
              ),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    if (operationStatus != status) {
      operation = null;
      operationStatus = status;
    }
    operation ??= FirebaseFirestore.instance.collection('auditLog').doc().id;
    if (await call('saveAnnouncement', {
          'id': id,
          'title': title.text.trim(),
          'body': body.text.trim(),
          'audience': audience.toList(),
          'type': type,
          'priority': priority,
          'issuedBy': issuedBy,
          'actionLabel': actionLabel.text.trim(),
          'actionUrl': actionUrl.text.trim(),
          'scheduledAt': status == 'Scheduled'
              ? scheduledAt?.toUtc().toIso8601String()
              : null,
          'expiresAt': expiresAt?.toUtc().toIso8601String(),
          'status': status,
          'version': widget.data?['version'] ?? 0,
          'operationId': operation,
        }) &&
        mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.id == null ? 'New announcement' : 'Edit announcement'),
    ),
    body: adminPageBody(
      ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 64),
        children: [
          Text(
            'An update worth sharing',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Use a clear title, the details members need, and a specific audience.',
          ),
          const SizedBox(height: 20),
          Form(
            key: form,
            child: Column(
              children: [
                TextFormField(
                  controller: title,
                  enabled: !busy,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Announcement title',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Add a title.' : null,
                  onChanged: (_) => setState(() => operation = null),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: body,
                  enabled: !busy,
                  maxLength: 4000,
                  minLines: 6,
                  maxLines: 12,
                  decoration: const InputDecoration(labelText: 'Message'),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Add the announcement details.'
                      : null,
                  onChanged: (_) => setState(() => operation = null),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            initialValue: issuerChoice,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Issued by'),
            items: [
              for (final office in [...issuerOptions, 'Other'])
                DropdownMenuItem(value: office, child: Text(office)),
            ],
            onChanged: busy
                ? null
                : (value) => setState(() {
                    issuerChoice = value!;
                    operation = null;
                  }),
          ),
          if (issuerChoice == 'Other') ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: issuerOther,
              enabled: !busy,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Office or sender name',
                hintText: 'e.g. Faculty of Computing',
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Enter the sender name.'
                  : null,
              onChanged: (_) => setState(() => operation = null),
            ),
          ],
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: type,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Announcement type',
                  ),
                  items: [
                    for (final item in [
                      'Academic',
                      'Event',
                      'Deadline',
                      'Career',
                      'General',
                    ])
                      DropdownMenuItem(value: item, child: Text(item)),
                  ],
                  onChanged: busy
                      ? null
                      : (value) => setState(() {
                          type = value!;
                          operation = null;
                        }),
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: priority,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: [
                    for (final item in ['Normal', 'Urgent'])
                      DropdownMenuItem(value: item, child: Text(item)),
                  ],
                  onChanged: busy
                      ? null
                      : (value) => setState(() {
                          priority = value!;
                          operation = null;
                        }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: actionLabel,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Action button text (optional)',
              hintText: 'Register now',
            ),
            onChanged: (_) => setState(() => operation = null),
            validator: (_) =>
                actionLabel.text.trim().isEmpty == actionUrl.text.trim().isEmpty
                ? null
                : 'Add both button text and link.',
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: actionUrl,
            maxLength: 500,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Action link (HTTPS)',
              hintText: 'https://example.com/event',
            ),
            onChanged: (_) => setState(() => operation = null),
            validator: (v) =>
                (v ?? '').trim().isEmpty ||
                    (Uri.tryParse(v!.trim())?.scheme == 'https' &&
                        (Uri.tryParse(v.trim())?.host.isNotEmpty ?? false))
                ? null
                : 'Enter a valid HTTPS link.',
          ),
          const SizedBox(height: 20),
          Text('Timing', style: Theme.of(context).textTheme.titleMedium),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: busy || widget.data?['status'] == 'Published'
                    ? null
                    : () => pickDate(true),
                icon: const Icon(Icons.schedule),
                label: Text('Publish: ${dateLabel(scheduledAt)}'),
              ),
              if (scheduledAt != null && widget.data?['status'] != 'Published')
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() => scheduledAt = null),
                  child: const Text('Clear schedule'),
                ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => pickDate(false),
                icon: const Icon(Icons.event_busy_outlined),
                label: Text('Expires: ${dateLabel(expiresAt)}'),
              ),
              if (expiresAt != null)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() => expiresAt = null),
                  child: const Text('No expiry'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Who should see this?',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in ['Junior Student', 'Senior Student', 'Alumni'])
                FilterChip(
                  label: Text(a),
                  selected: audience.contains(a),
                  onSelected: busy || widget.data?['status'] == 'Published'
                      ? null
                      : (selected) => setState(() {
                          selected ? audience.add(a) : audience.remove(a);
                          operation = null;
                        }),
                ),
            ],
          ),
          if (widget.data?['status'] == 'Published')
            const Text('The audience stays fixed after publishing.'),
          const SizedBox(height: 24),
          Text('Preview', style: Theme.of(context).textTheme.titleMedium),
          AnnouncementCard(
            data: {
              'title': title.text.trim().isEmpty
                  ? 'Your announcement title'
                  : title.text.trim(),
              'body': body.text.trim().isEmpty
                  ? 'Your message preview appears here.'
                  : body.text.trim(),
              'status': widget.data?['status'] ?? 'Draft',
              'type': type,
              'priority': priority,
              'issuedBy': issuedBy,
              'actionLabel': actionLabel.text.trim(),
              'actionUrl': actionUrl.text.trim(),
              'updatedAt': widget.data?['updatedAt'],
            },
            onTap: () {},
            admin: true,
            preview: true,
          ),
          feedback(),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: busy ? null : () => save('Published'),
                icon: const Icon(Icons.campaign_outlined),
                label: Text(
                  widget.data?['status'] == 'Published'
                      ? 'Save changes'
                      : 'Publish announcement',
                ),
              ),
              if (widget.data?['status'] != 'Published' && scheduledAt != null)
                OutlinedButton.icon(
                  onPressed: busy ? null : () => save('Scheduled'),
                  icon: const Icon(Icons.schedule),
                  label: const Text('Schedule announcement'),
                ),
              if (widget.data?['status'] != 'Published')
                OutlinedButton(
                  onPressed: busy ? null : () => save('Draft'),
                  child: const Text('Save draft'),
                ),
              if (widget.data?['status'] == 'Published')
                OutlinedButton(
                  onPressed: busy ? null : () => save('Withdrawn'),
                  child: const Text('Withdraw announcement'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class AccountStatusScreen extends StatelessWidget {
  const AccountStatusScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: const Text('Account status')),
      body: adminPageBody(
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.doc('accounts/$uid').snapshots(),
          builder: (context, s) {
            if (s.hasError || s.hasData && !s.data!.exists) {
              return const Center(
                child: Text('Account status is unavailable.'),
              );
            }
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final d = s.data!.data()!;
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                AdminStatus(d['status']),
                const SizedBox(height: 20),
                Text(
                  d['name'] ?? 'Your account',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  ['Suspended', 'Deactivated'].contains(d['status'])
                      ? d['statusReason'] ??
                            'Contact campus administration about your access.'
                      : d['reviewReason'] ??
                            'Your current account status is shown above.',
                ),
                const SizedBox(height: 24),
                const AccountUpdates(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class AccountUpdates extends StatelessWidget {
  const AccountUpdates({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('accounts/$uid/notifications')
          .where('type', isEqualTo: 'account')
          .orderBy('createdAt', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, s) {
        if (s.hasError) {
          return const Text('Account updates are temporarily unavailable.');
        }
        if (!s.hasData) return const LinearProgressIndicator();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Recent account updates',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (s.data!.docs.isEmpty)
              const Text('Your review or access updates will appear here.'),
            for (final d in s.data!.docs)
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.verified_user_outlined,
                    color: campusTeal,
                  ),
                  title: Text(d['title']),
                  subtitle: Text(campusTime(d['createdAt'])),
                ),
              ),
          ],
        );
      },
    );
  }
}

class AdminOverviewMetrics extends StatefulWidget {
  const AdminOverviewMetrics({super.key});
  @override
  State<AdminOverviewMetrics> createState() => _AdminOverviewMetricsState();
}

class _AdminOverviewMetricsState extends State<AdminOverviewMetrics> {
  late final counts = Future.wait([
    FirebaseFirestore.instance
        .collection('accounts')
        .where('status', isEqualTo: 'Pending Admin Review')
        .count()
        .get(),
    FirebaseFirestore.instance
        .collection('reports')
        .where('status', isEqualTo: 'Open')
        .count()
        .get(),
    FirebaseFirestore.instance
        .collection('accounts')
        .where('status', isEqualTo: 'Active')
        .count()
        .get(),
    FirebaseFirestore.instance
        .collection('communities')
        .where('status', isEqualTo: 'Active')
        .count()
        .get(),
  ]);
  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<AggregateQuerySnapshot>>(
        future: counts,
        builder: (context, s) => LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth >= 850
                ? 4
                : c.maxWidth >= 440
                ? 2
                : 1;
            return Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                for (var i = 0; i < 4; i++)
                  SizedBox(
                    width: (c.maxWidth - (columns - 1) * 16) / columns,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              [
                                'Awaiting review',
                                'Open reports',
                                'Active members',
                                'Active communities',
                              ][i],
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              s.hasError
                                  ? 'Unavailable'
                                  : s.hasData
                                  ? '${s.data![i].count ?? 0}'
                                  : '—',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.hasError
                                  ? 'Reopen to retry'
                                  : 'Campus overview',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}

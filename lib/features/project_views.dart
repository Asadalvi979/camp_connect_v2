part of 'projects.dart';

DateTime? _projectTime(dynamic value) {
  if (value is DateTime) return value;
  final ms = int.tryParse('$value');
  return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
}

Fields _projectFields(dynamic row) {
  final fields = Map<String, dynamic>.from(row as Map);
  fields['applicationDeadline'] = _projectTime(fields['applicationDeadline']);
  return fields;
}

class _ProjectRead extends StatefulWidget {
  const _ProjectRead(
    this.command,
    this.query,
    this.builder, {
    this.private = false,
    this.accessLost,
    super.key,
  });
  final String command;
  final Fields query;
  final bool private;
  final VoidCallback? accessLost;
  final Widget Function(Fields) builder;
  @override
  State<_ProjectRead> createState() => _ProjectReadState();
}

class _ProjectReadState extends State<_ProjectRead> {
  late Stream<Fields?> stream;
  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    final command = widget.command, query = widget.query;
    stream = authorizedSnapshots<Fields?>(
      read: () async {
        try {
          return Map<String, dynamic>.from(
            await campusAction(
              command,
              query,
            ).timeout(const Duration(seconds: 18)),
          );
        } on CampusException catch (e) {
          if (mounted &&
              const {
                'permission-denied',
                'unauthenticated',
                'not-found',
              }.contains(e.code)) {
            widget.accessLost?.call();
          }
          rethrow;
        }
      },
      changes: communityAccessChanges(),
      session: () => campusReadSession,
      pendingValue: widget.private ? () => null : null,
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Fields?>(
    stream: stream,
    builder: (c, s) {
      if (s.hasError) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.error is CampusException
                  ? (s.error as CampusException).message
                  : 'Unable to load projects. Check your connection.',
            ),
            TextButton(
              onPressed: () => setState(load),
              child: const Text('Retry'),
            ),
          ],
        );
      }
      if (!s.hasData) return const CampusLoading();
      return widget.builder(s.requireData!);
    },
  );
}

class _ProjectPages extends StatefulWidget {
  const _ProjectPages(
    this.command,
    this.filters,
    this.rows, {
    this.private = false,
    super.key,
  });
  final String command;
  final Fields filters;
  final bool private;
  final Widget Function(List<Fields>) rows;
  @override
  State<_ProjectPages> createState() => _ProjectPagesState();
}

class _ProjectPagesState extends State<_ProjectPages> {
  final cursors = <dynamic>[null];
  @override
  Widget build(BuildContext context) => _ProjectRead(
    widget.command,
    {...widget.filters, 'after': cursors.last},
    (d) {
      final rows = (d['rows'] as List)
          .map((r) => Map<String, dynamic>.from(r))
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.rows(rows),
          Wrap(
            alignment: WrapAlignment.end,
            children: [
              if (cursors.length > 1)
                TextButton(
                  onPressed: () => setState(cursors.removeLast),
                  child: const Text('Previous page'),
                ),
              if (d['next'] != null)
                TextButton(
                  onPressed: () => setState(() => cursors.add(d['next'])),
                  child: const Text('Next page'),
                ),
            ],
          ),
        ],
      );
    },
    key: ValueKey((widget.command, cursors.length, campusReadSession)),
    private: widget.private,
  );
}

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key});
  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  final search = TextEditingController();
  Timer? typing;
  String term = '', scope = 'All';
  String? state, difficulty;
  CatalogItem? category;
  @override
  void dispose() {
    typing?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _projectControls(context, _content);

  Widget _content(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Project opportunities',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      Wrap(
        spacing: 12,
        children: [
          FilledButton.icon(
            onPressed: () => openProjectDraft(context),
            icon: const Icon(Icons.add),
            label: const Text('Create project'),
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyProjectApplications()),
            ),
            child: const Text('My applications'),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: search,
        maxLength: 120,
        decoration: const InputDecoration(
          labelText: 'Search projects, skills or roles',
          prefixIcon: Icon(Icons.search),
          counterText: '',
        ),
        onChanged: (v) {
          typing?.cancel();
          typing = Timer(const Duration(milliseconds: 300), () {
            if (mounted) setState(() => term = v.trim());
          });
        },
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [
            for (final s in [
              'All',
              'Recruiting',
              'Created',
              'Joined',
              'History',
            ])
              ChoiceChip(
                label: Text(s),
                selected: scope == s,
                onSelected: (_) => setState(() => scope = s),
              ),
          ],
        ),
      ),
      ExpansionTile(
        key: const PageStorageKey('project-filters'),
        title: const Text('Filters'),
        children: [
          _ProjectCategoryField(
            value: category,
            optional: true,
            onChanged: (v) => setState(() => category = v),
          ),
          ProjectChoiceField(
            label: 'Project status',
            items: const [
              'Open',
              'Team Full',
              'In Progress',
              'Completed',
              'Cancelled',
            ],
            value: state,
            optional: true,
            onChanged: (v) => setState(() => state = v),
          ),
          ProjectChoiceField(
            label: 'Difficulty',
            items: projectDifficulties,
            value: difficulty,
            optional: true,
            onChanged: (v) => setState(() => difficulty = v),
          ),
          TextButton(
            onPressed: () {
              typing?.cancel();
              search.clear();
              setState(() {
                term = '';
                category = null;
                state = null;
                difficulty = null;
                scope = 'All';
              });
            },
            child: const Text('Clear filters'),
          ),
        ],
      ),
      const SizedBox(height: 16),
      _ProjectPages(
        'listProjects',
        {
          'term': term,
          'scope': scope,
          'categoryId': category?.id.value,
          'state': state,
          'difficulty': difficulty,
        },
        (rows) => rows.isEmpty
            ? const Text('No projects match these filters.')
            : CampusGrid(
                children: [
                  for (final row in rows)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ProjectOverview(
                              data: _projectFields(row),
                              compact: true,
                            ),
                            FilledButton.tonal(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProjectDetail(id: row['id']),
                                ),
                              ),
                              child: const Text('View project'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
        key: ValueKey((
          term,
          scope,
          category?.id,
          state,
          difficulty,
          campusReadSession,
        )),
      ),
    ],
  );
}

Future<void> _projectCommand(
  BuildContext context,
  String kind,
  Fields payload,
) async {
  DraftEditor? editor;
  final messenger = ScaffoldMessenger.of(context);
  try {
    editor = await DraftEditor.open(kind, '$kind-${payload['id']}');
    if (!editor.unconfirmed) editor.change(payload);
    await editor.submit((_) => payload);
    refreshCampusData();
    if (messenger.mounted) {
      messenger.showSnackBar(const SnackBar(content: Text('Project updated.')));
    }
  } catch (e) {
    if (messenger.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is CampusException ? e.message : localFailure(e).message,
          ),
        ),
      );
    }
  } finally {
    editor?.dispose();
  }
}

class ProjectDetail extends StatelessWidget {
  const ProjectDetail({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => _projectControls(context, _content);

  Widget _content(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Project details')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _ProjectRead(
              'projectDetail',
              {'id': id},
              (raw) {
                final d = _projectFields(raw),
                    active = !['Completed', 'Cancelled'].contains(d['status']);
                final owner = d['owner'] == true,
                    member = d['member'] == true,
                    application = d['application'];
                Future<void> lifecycle(String action, String label) async {
                  if (await projectConfirm(context, '$label?') &&
                      context.mounted) {
                    await _projectCommand(context, 'projectLifecycle', {
                      'id': id,
                      'revision': d['revision'],
                      'action': action,
                    });
                  }
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProjectOverview(data: d),
                    const SizedBox(height: 20),
                    if (d['canApply'] == true)
                      FilledButton(
                        onPressed: () => openProjectApplication(context, d),
                        child: const Text('Apply to join'),
                      )
                    else if (application != null)
                      Text('Your application · ${application['state']}'),
                    if (member)
                      FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProjectDiscussion(id: id),
                          ),
                        ),
                        icon: const Icon(Icons.forum_outlined),
                        label: const Text('Open private workspace'),
                      ),
                    if (owner) ...[
                      const SectionHeading('Manage project'),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    MyProjectApplications(projectId: id),
                              ),
                            ),
                            child: const Text('Manage applicants'),
                          ),
                          if (active) ...[
                            TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProjectEditor(id: id, data: d),
                                ),
                              ),
                              child: const Text('Edit project'),
                            ),
                            if (d['admissions'] == true)
                              TextButton(
                                onPressed: () =>
                                    lifecycle('close', 'Close applications'),
                                child: const Text('Close applications'),
                              )
                            else if (d['memberCount'] < d['capacity'] &&
                                !projectDeadlinePassed(d))
                              TextButton(
                                onPressed: () =>
                                    lifecycle('reopen', 'Reopen applications'),
                                child: const Text('Reopen applications'),
                              ),
                            if (d['status'] != 'In Progress')
                              TextButton(
                                onPressed: () =>
                                    lifecycle('start', 'Start project'),
                                child: const Text('Start project'),
                              ),
                            TextButton(
                              onPressed: () =>
                                  lifecycle('complete', 'Complete project'),
                              child: const Text('Complete project'),
                            ),
                          ],
                        ],
                      ),
                    ],
                    if (member) ...[
                      const SectionHeading('Team'),
                      for (final m in d['team'])
                        ListTile(
                          title: Text(m['name']),
                          subtitle: Text(
                            m['id'] == d['ownerId']
                                ? 'Creator'
                                : m['role'] ?? 'Team member',
                          ),
                          trailing:
                              m['id'] != d['ownerId'] &&
                                  (owner ||
                                      m['id'] == campusAuth.currentUser?.id)
                              ? TextButton(
                                  onPressed: () async {
                                    if (await projectConfirm(
                                          context,
                                          owner
                                              ? 'Remove this member?'
                                              : 'Leave this team?',
                                        ) &&
                                        context.mounted) {
                                      await _projectCommand(
                                        context,
                                        'projectMembership',
                                        {
                                          'id': id,
                                          'memberId': m['id'],
                                          'revision': d['revision'],
                                        },
                                      );
                                    }
                                  },
                                  child: Text(owner ? 'Remove' : 'Leave'),
                                )
                              : null,
                        ),
                    ],
                    if (owner && active) ...[
                      const Divider(height: 24),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .error,
                          ),
                          onPressed: () =>
                              lifecycle('cancel', 'Cancel project'),
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('Cancel project'),
                        ),
                      ),
                    ],
                    TextButton(
                      onPressed: () async {
                        final reason = await projectPrompt(
                          context,
                          'Report project',
                          'Reason',
                          500,
                        );
                        if (reason != null && context.mounted) {
                          try {
                            await campusAction('reportProject', {
                              'id': id,
                              'reason': reason,
                            });
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Report submitted.'),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.toString())),
                              );
                            }
                          }
                        }
                      },
                      child: const Text('Report project'),
                    ),
                  ],
                );
              },
              private: true,
              key: ValueKey((campusReadSession, id)),
            ),
          ],
        ),
      ),
    ),
  );
}

class MyProjectApplications extends StatelessWidget {
  const MyProjectApplications({super.key, this.projectId});
  final String? projectId;
  @override
  Widget build(BuildContext context) => _projectControls(context, _content);

  Widget _content(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(projectId == null ? 'My applications' : 'Manage applicants'),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (projectId == null)
              applications(context, null)
            else
              _ProjectRead(
                'projectDetail',
                {'id': projectId},
                (data) => applications(context, _projectFields(data)),
                private: true,
                key: ValueKey((projectId, campusReadSession)),
              ),
          ],
        ),
      ),
    ),
  );
  Widget applications(BuildContext context, Fields? project) => _ProjectPages(
    'projectApplications',
    {'id': projectId},
    (rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rows.isEmpty) const Text('No applications yet.'),
        for (final pending in [true, false])
          if (rows.any((a) => (a['state'] == 'Pending') == pending)) ...[
            SectionHeading(
              pending ? 'Pending applications' : 'Application history',
            ),
            for (final a in rows.where(
              (a) => (a['state'] == 'Pending') == pending,
            ))
              ProjectApplicantCard(
                application: a,
                creator: projectId != null,
                date: _projectTime(a['createdAt']),
                openLink: (uri) => openCampusLink(
                  context,
                  uri,
                  failureMessage: 'Unable to open link.',
                ),
                actions: [
                  if (projectId == null)
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProjectDetail(id: a['projectId']),
                        ),
                      ),
                      child: const Text('View project'),
                    ),
                  if (a['state'] == 'Pending')
                    for (final entry
                        in (projectId == null
                                ? {'withdraw': 'Withdraw'}
                                : {
                                    if (project != null &&
                                        project['status'] == 'Open' &&
                                        project['admissions'] == true &&
                                        !projectDeadlinePassed(project) &&
                                        project['memberCount'] <
                                            project['capacity'] &&
                                        (project['roles'] as String)
                                            .split(',')
                                            .map((r) => r.trim())
                                            .contains(a['preferredRole']))
                                      'accept': 'Accept',
                                    if (project != null &&
                                        ![
                                          'Completed',
                                          'Cancelled',
                                        ].contains(project['status']))
                                      'reject': 'Reject',
                                  })
                            .entries)
                      OutlinedButton(
                        onPressed: () async {
                          if (await projectConfirm(
                                context,
                                '${entry.value} this application?',
                              ) &&
                              context.mounted) {
                            await _projectCommand(context, 'projectDecision', {
                              'id': a['id'],
                              'revision': a['revision'],
                              'decision': entry.key,
                            });
                          }
                        },
                        child: Text(entry.value),
                      ),
                ],
              ),
          ],
      ],
    ),
    private: true,
    key: ValueKey((projectId, campusReadSession)),
  );
}

Future<void> openProjectApplication(
  BuildContext context,
  Fields project, {
  bool offline = false,
}) async {
  final editor = await DraftEditor.open(
    'projectApplication',
    'application-${project['id']}',
  );
  if (!context.mounted) {
    editor.dispose();
    return;
  }
  try {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ApplicationForm(editor, project, offline),
      ),
    );
  } finally {
    editor.dispose();
  }
}

class _ApplicationForm extends StatefulWidget {
  const _ApplicationForm(this.editor, this.project, this.offline);
  final DraftEditor editor;
  final Fields project;
  final bool offline;
  @override
  State<_ApplicationForm> createState() => _ApplicationFormState();
}

class _ApplicationFormState extends State<_ApplicationForm> {
  final form = GlobalKey<FormState>();
  late final input = {
    for (final key in ['skills', 'experience', 'reason', 'portfolio'])
      key: TextEditingController(text: widget.editor.data?.fields[key] ?? ''),
  };
  late final roles = (widget.project['roles'] as String? ?? '')
      .split(',')
      .map((v) => v.trim())
      .where((v) => v.isNotEmpty)
      .toSet();
  late String? role =
      roles.contains(widget.editor.data?.fields['preferredRole'])
      ? widget.editor.data?.fields['preferredRole']
      : null;
  bool busy = false;
  String? error;
  Fields get payload => {
    'id': widget.project['id'],
    'preferredRole': role,
    for (final e in input.entries) e.key: e.value.text.trim(),
  };
  void save() => widget.editor.change({
    ...payload,
    'advertisedRoles': roles.join(', '),
    'title': widget.project['title'],
  });
  @override
  void dispose() {
    for (final c in input.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!widget.editor.unconfirmed && !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!widget.editor.unconfirmed) save();
      await widget.editor.submit((_) => payload);
      refreshCampusData();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Application submitted.')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : localFailure(e).message,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _projectControls(context, _content);

  Widget _content(BuildContext context) {
    final editing = !busy && !widget.editor.unconfirmed;
    return DraftExitGuard(
      editor: widget.editor,
      busy: busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Apply to join')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    widget.project['title'],
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  const SectionHeading('Role and skills'),
                  ProjectChoiceField(
                    label: 'Preferred role (required)',
                    items: roles.toList(),
                    value: role,
                    error: 'Select an advertised role.',
                    onChanged: !editing
                        ? null
                        : (v) {
                            setState(() => role = v);
                            save();
                          },
                  ),
                  const SizedBox(height: 16),
                  ProjectTermsField(
                    label: 'Relevant skills',
                    value: input['skills']!,
                    enabled: editing,
                    onChanged: save,
                  ),
                  const SectionHeading('Experience and motivation'),
                  for (final (k, label, max) in [
                    ('experience', 'Relevant experience', 2000),
                    ('reason', 'Reason for joining', 2000),
                    ('portfolio', 'Portfolio links (optional)', 1500),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: TextFormField(
                        controller: input[k],
                        enabled: editing,
                        maxLength: max,
                        maxLines: 3,
                        decoration: InputDecoration(labelText: label),
                        onChanged: (_) => save(),
                        validator: (v) {
                          final text = v?.trim() ?? '';
                          if (k == 'portfolio') {
                            return text.isNotEmpty &&
                                    text
                                        .split(RegExp(r'\s+'))
                                        .any((v) => campusHttpsLink(v) == null)
                                ? 'Enter valid HTTPS links separated by spaces.'
                                : null;
                          }
                          return text.isEmpty ? 'Required' : null;
                        },
                      ),
                    ),
                  if (error != null) Text(error!),
                  DraftControls(
                    widget.editor,
                    disabled: busy,
                    offline: widget.offline,
                    close: () => Navigator.pop(context),
                  ),
                  FilledButton(
                    onPressed: busy || widget.offline ? null : submit,
                    child: Text(
                      widget.editor.unconfirmed
                          ? 'Check submission'
                          : 'Submit application',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProjectDiscussion extends StatefulWidget {
  const ProjectDiscussion({super.key, required this.id});
  final String id;
  @override
  State<ProjectDiscussion> createState() => _ProjectDiscussionState();
}

class _ProjectDiscussionState extends State<ProjectDiscussion> {
  final input = TextEditingController();
  XFile? file;
  String? operation, upload, error;
  bool busy = false;
  String? get session => campusReadSession;
  late final openingSession = session;
  bool revoked = false;
  void clearPrivateInput() {
    if (!mounted || revoked) return;
    input.clear();
    setState(() {
      revoked = true;
      file = null;
      upload = null;
      operation = null;
      error = null;
    });
  }

  void guard() {
    if (!mounted || revoked || session != openingSession) {
      throw const CampusException('unauthenticated', 'Sign in again.');
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final result = await openFile(
      acceptedTypeGroups: [
        const XTypeGroup(
          label: 'Project attachments',
          extensions: ['pdf', 'jpg', 'jpeg', 'png'],
          mimeTypes: ['application/pdf', 'image/jpeg', 'image/png'],
          uniformTypeIdentifiers: [
            'com.adobe.pdf',
            'public.jpeg',
            'public.png',
          ],
        ),
      ],
    );
    if (result == null || !mounted || revoked || session != openingSession) {
      return;
    }
    final size = await result.length();
    if (!mounted || revoked || session != openingSession) return;
    setState(() {
      if (size <= 0 || size > 5000000) {
        error = 'Choose a nonempty file up to 5 MB.';
        return;
      }
      file = result;
      operation = null;
      upload = null;
      error = null;
    });
  }

  Future<void> send() async {
    if (busy || input.text.trim().isEmpty && file == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      guard();
      operation ??= campusStore.collection('projects').doc().id;
      if (file != null && upload == null) {
        final bytes = await file!.readAsBytes();
        guard();
        final suffix = file!.name.toLowerCase().split('.').last,
            format = suffix == 'jpeg' ? 'jpg' : suffix;
        final mime = {
          'pdf': 'application/pdf',
          'jpg': 'image/jpeg',
          'png': 'image/png',
        }[format];
        if (mime == null || bytes.isEmpty || bytes.length > 5000000) {
          throw const CampusException(
            'invalid-argument',
            'Choose one PDF, JPEG or PNG up to 5 MB.',
          );
        }
        final staged = await campusAction('stageProjectFile', {
          'id': widget.id,
          'format': format,
          'size': bytes.length,
          'digest': sha256.convert(bytes).toString(),
        });
        guard();
        await campusClient.storage
            .from('project-workspace')
            .uploadBinary(
              staged['path'],
              bytes,
              fileOptions: FileOptions(contentType: mime),
            );
        guard();
        upload = staged['uploadId'];
      }
      await campusAction('sendProjectMessage', {
        'id': widget.id,
        'operationId': operation,
        'content': input.text.trim(),
        if (upload != null) 'uploadId': upload,
      });
      guard();
      input.clear();
      setState(() {
        file = null;
        upload = null;
        operation = null;
      });
      refreshCampusData();
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : 'Message unconfirmed. Retry to check delivery.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> download(Fields message) async {
    try {
      guard();
      final bytes = await campusAction('projectFileDelivery', {
        'id': widget.id,
        'messageId': message['id'],
      });
      guard();
      final type = message['fileType'] as String,
          ext = {
            'image/jpeg': 'jpg',
            'image/png': 'png',
            'application/pdf': 'pdf',
          }[type];
      if (bytes is! Uint8List || ext == null) throw const FormatException();
      await exportDocument('project-attachment.$ext', type, bytes);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : 'File unavailable. Refresh and try again.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => _projectControls(context, _content);

  final cursors = <dynamic>[null];

  Widget _content(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Private workspace')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: _ProjectRead(
            'projectWorkspace',
            {'id': widget.id, 'after': cursors.last},
            (data) {
              if (revoked || session != openingSession) {
                if (!revoked) {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => clearPrivateInput(),
                  );
                }
                return const Text(
                  'Reopen this workspace to check your current access.',
                );
              }
              final writable = ![
                'Completed',
                'Cancelled',
              ].contains(data['status']);
              final rows = (data['rows'] as List).cast<Map>();
              final title = data['title'] as String?;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (title != null)
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                        const Text(
                          'Only the creator and current team members can read this discussion.',
                        ),
                        const Divider(height: 24),
                        if (rows.isEmpty) const Text('No team messages yet.'),
                        for (final m in rows.reversed)
                          ProjectMessageCard(
                            message: Map<String, dynamic>.from(m),
                            when: _projectTime(m['createdAt']),
                            onDownload: () =>
                                download(Map<String, dynamic>.from(m)),
                          ),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (data['next'] != null)
                              TextButton(
                                onPressed: () =>
                                    setState(() => cursors.add(data['next'])),
                                child: const Text('Older messages'),
                              ),
                            if (cursors.length > 1)
                              TextButton(
                                onPressed: () => setState(cursors.removeLast),
                                child: const Text('Newer messages'),
                              ),
                          ],
                        ),
                        if (error != null)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (writable)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.48,
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Divider(height: 8),
                            TextField(
                              controller: input,
                              enabled: !busy,
                              maxLength: 3000,
                              minLines: 1,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Message your team',
                              ),
                              onChanged: (_) => operation = null,
                            ),
                            if (file != null)
                              Row(
                                children: [
                                  const Icon(Icons.attach_file),
                                  Expanded(child: Text(file!.name)),
                                  IconButton(
                                    tooltip: 'Remove file',
                                    onPressed: busy
                                        ? null
                                        : () => setState(() {
                                            file = null;
                                            upload = null;
                                            operation = null;
                                          }),
                                    icon: const Icon(Icons.close),
                                  ),
                                ],
                              ),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 8,
                              runSpacing: 2,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: busy ? null : pick,
                                  icon: const Icon(Icons.attach_file),
                                  label: Text(
                                    file == null
                                        ? 'Attach PDF or image'
                                        : 'Replace file',
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: busy ? null : send,
                                  icon: const Icon(Icons.send_outlined),
                                  label: Text(
                                    busy ? 'Sending…' : 'Send message',
                                  ),
                                ),
                              ],
                            ),
                            if (busy)
                              const LinearProgressIndicator(
                                semanticsLabel: 'Sending message',
                              ),
                            Text(
                              'One PDF, JPG or PNG up to 5 MB.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('This project discussion is read-only.'),
                    ),
                ],
              );
            },
            private: true,
            accessLost: clearPrivateInput,
            key: ValueKey((widget.id, openingSession, cursors.length)),
          ),
        ),
      ),
    ),
  );
}

class ProfileProjects extends StatelessWidget {
  const ProfileProjects({super.key, required this.creatorId});
  final String creatorId;
  @override
  Widget build(BuildContext context) => _ProjectRead(
    'listProjects',
    {'creatorId': creatorId, 'limit': 3},
    (page) {
      final rows = page['rows'] as List;
      if (rows.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading('Created projects'),
          for (final row in rows)
            ListTile(
              title: Text(row['title']),
              subtitle: Text(row['status']),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProjectDetail(id: row['id'])),
              ),
            ),
        ],
      );
    },
    key: ValueKey((creatorId, campusReadSession)),
  );
}

class _ProjectCategoryField extends StatelessWidget {
  const _ProjectCategoryField({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.optional = false,
  });
  final CatalogItem? value;
  final ValueChanged<CatalogItem> onChanged;
  final bool enabled, optional;
  static Future<List<RegistrationChoice>> options() async {
    const catalog = CatalogRepository();
    final result = <RegistrationChoice>[];
    while (true) {
      final page = await catalog.list(
        CatalogKind.category,
        domain: 'project',
        offset: result.length,
      );
      result.addAll(page.items.map((item) => (item: item, department: null)));
      if (!page.more) return result;
      if (page.items.isEmpty) throw StateError('Catalog page did not advance');
    }
  }

  @override
  Widget build(BuildContext context) => RegistrationCatalogField(
    key: const PageStorageKey('project-category-options'),
    kind: CatalogKind.category,
    label: optional ? 'Project category' : 'Project category (required)',
    selected: value,
    onChanged: onChanged,
    enabled: enabled,
    requiredSelection: !optional,
    loadOnOpen: true,
    load: options,
  );
}

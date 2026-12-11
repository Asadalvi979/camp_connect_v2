import 'package:flutter/material.dart';

import '../preview06a/system.dart';
import '../preview06a/review.dart' show DraftVisual;
import 'forms.dart';
import 'posts.dart';

const recoveryCopy = <DraftVisual, (String, String)>{
  DraftVisual.unsaved: ('Unsaved changes', 'Save this draft before leaving.'),
  DraftVisual.saving: ('Saving draft', 'Writing your changes to this device.'),
  DraftVisual.saved: (
    'Saved locally',
    'You can reopen this draft on this device.',
  ),
  DraftVisual.failed: (
    'Draft save failed',
    'Keep the editor open, free some space and retry the save.',
  ),
  DraftVisual.waiting: (
    'Waiting for network',
    'You can edit an existing draft. Reconnect to submit.',
  ),
  DraftVisual.submitting: (
    'Submitting',
    'Keep this operation while the server checks the submission.',
  ),
  DraftVisual.checking: (
    'Checking publication',
    'The earlier request may have succeeded. Checking its receipt.',
  ),
  DraftVisual.retry: (
    'Publication unconfirmed',
    'Reconnect and check the original operation before retrying.',
  ),
  DraftVisual.blocked: (
    'Publication blocked',
    'Review your account and community access before continuing.',
  ),
  DraftVisual.confirmed: (
    'Publication confirmed',
    'The server returned a receipt for this submission.',
  ),
  DraftVisual.missing: (
    'Draft image missing',
    'Reselect the missing image or remove it from the draft.',
  ),
  DraftVisual.unavailable: (
    'Device storage unavailable',
    'Keep this editor open. Device saving is unavailable.',
  ),
};

class RecoveryTile extends StatelessWidget {
  const RecoveryTile(this.state, {super.key});
  final DraftVisual state;
  @override
  Widget build(BuildContext context) {
    final (label, help) = recoveryCopy[state]!;
    return Container(
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          state.color.withValues(alpha: .065),
          Journal.surface,
        ),
        border: Border(left: BorderSide(color: state.color, width: 3)),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(state.icon, color: state.color, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Journal.type(
                    15,
                    weight: FontWeight.w700,
                    color: state.color,
                  ),
                ),
                Text(help, style: Journal.type(14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RefinementShowcase extends StatefulWidget {
  const RefinementShowcase({
    super.key,
    required this.states,
    required this.drafts,
  });
  final bool states;
  final ReviewDrafts drafts;
  @override
  State<RefinementShowcase> createState() => _RefinementShowcaseState();
}

class _RefinementShowcaseState extends State<RefinementShowcase> {
  final focus = FocusNode();
  bool removed = false, error = true;
  final interactiveSample = FeedInteraction();
  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  Widget section(String title, List<Widget> parts) => Panel(
    child: Material(
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Journal.serif(22)),
          const SizedBox(height: 8),
          ...parts,
        ],
      ),
    ),
  );
  Future<void> confirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: const Text('Remove sample attachment?'),
        content: const Text(
          'The attachment will be removed from this session sample.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Journal.error),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Remove attachment'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) setState(() => removed = true);
  }

  Widget grid(List<Widget> cards) => LayoutBuilder(
    builder: (c, b) {
      final columns =
          b.maxWidth >= 830 && MediaQuery.textScalerOf(c).scale(14) < 21
          ? (widget.states ? 3 : 2)
          : 1;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final card in cards)
            SizedBox(
              width: (b.maxWidth - 12 * (columns - 1)) / columns,
              child: card,
            ),
        ],
      );
    },
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Design review')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SmallTitle('Academic Journal · synthetic examples'),
                Text(
                  widget.states ? 'Recovery states' : 'Component showcase',
                  style: Journal.serif(34),
                ),
                const SizedBox(height: 16),
                if (widget.states)
                  grid([
                    for (final state in DraftVisual.values) RecoveryTile(state),
                  ])
                else
                  grid([
                    section('Actions and feedback', [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          FilledButton(
                            onPressed: () => openEditor(
                              context,
                              widget.drafts,
                              project: false,
                            ),
                            child: const Text('Create a post'),
                          ),
                          OutlinedButton(
                            onPressed: () => openEditor(
                              context,
                              widget.drafts,
                              project: true,
                            ),
                            child: const Text('Create a project'),
                          ),
                          const FilledButton(
                            onPressed: null,
                            child: Text('Submitting…'),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: removed
                            ? () => setState(() => removed = false)
                            : confirm,
                        child: Text(
                          removed
                              ? 'Restore sample attachment'
                              : 'Remove sample attachment',
                        ),
                      ),
                    ]),
                    section('Required field and focus', [
                      TextField(
                        focusNode: focus,
                        decoration: InputDecoration(
                          labelText: 'Project title',
                          errorText: error ? 'Enter a project title.' : null,
                        ),
                        onChanged: (v) =>
                            setState(() => error = v.trim().isEmpty),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => focus.requestFocus(),
                          child: const Text('Focus title field'),
                        ),
                      ),
                    ]),
                    section('Structured inputs', [
                      const Text(
                        'Choose a managed category, add or remove skills, and pick an optional deadline.',
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => DraftEditor(
                                drafts: ReviewDrafts(),
                                project: true,
                                example: true,
                              ),
                            ),
                          ),
                          child: const Text('Inspect project fields'),
                        ),
                      ),
                    ]),
                    section('Media and progress', [
                      TextButton.icon(
                        onPressed: () => openEditor(
                          context,
                          widget.drafts,
                          project: false,
                          attach: true,
                        ),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Open ordered image editor'),
                      ),
                      const Text('Uploading sample image · 40%'),
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(
                        value: .4,
                        semanticsLabel: 'Sample image upload',
                        semanticsValue: '40%',
                      ),
                      const Text(
                        'Download pending · File bytes unavailable on this device.',
                      ),
                    ]),
                    section('Empty, loading and denied', [
                      const ListTile(
                        leading: Icon(Icons.inbox_outlined),
                        title: Text('No requests yet'),
                      ),
                      const ExcludeSemantics(
                        child: FractionallySizedBox(
                          widthFactor: .68,
                          alignment: Alignment.centerLeft,
                          child: ColoredBox(
                            color: Journal.line,
                            child: SizedBox(height: 8),
                          ),
                        ),
                      ),
                      const Text('Loading sample list…'),
                      const ListTile(
                        leading: Icon(Icons.lock_outline),
                        title: Text('Access unavailable'),
                        subtitle: Text('Return to a community you can access.'),
                      ),
                    ]),
                    section('Publication feedback', [
                      const RecoveryTile(DraftVisual.checking),
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/states'),
                        child: const Text('Compare all 12 states'),
                      ),
                    ]),
                    FeedCard(
                      feedItems[2],
                      member: SampleMember.alumni,
                      interaction: interactiveSample,
                      onDelete: () {},
                    ),
                  ]),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

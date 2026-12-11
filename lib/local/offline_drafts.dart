import 'dart:async';

import 'package:flutter/material.dart';

import '../features/community_composer.dart';
import '../features/projects.dart';
import 'session.dart';
import 'store.dart';

// Offered only after a live member verification in this process and an observed transport failure.
bool temporaryTransportFailure(Object? e) {
  final message = e.toString().toLowerCase();
  return e is TimeoutException ||
      [
        'socketexception',
        'clientexception',
        'failed to fetch',
        'connection refused',
        'connection reset',
        'network is unreachable',
        'timeout',
      ].any(message.contains);
}

class OfflineDrafts extends StatelessWidget {
  const OfflineDrafts({super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<List<DraftData>>(
    future: Future.sync(() => DeviceSession.current.drafts()),
    builder: (context, snapshot) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final draft in snapshot.data ?? <DraftData>[])
          TextButton(
            onPressed: () => draft.kind == 'project'
                ? openProjectDraft(context, offline: true)
                : openPostDraft(
                    context,
                    draft.fields['communityId'],
                    offline: true,
                  ),
            child: Text('Edit local ${draft.kind} draft'),
          ),
      ],
    ),
  );
}

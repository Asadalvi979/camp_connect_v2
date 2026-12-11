import '../local/offline_drafts.dart';

import 'package:flutter/material.dart';

import '../backend/session_identity.dart';

/// Replaces the complete route stack, including pushed private pages, on revocation.
class IdentityGate extends StatefulWidget {
  const IdentityGate({
    super.key,
    required this.accounts,
    required this.workspace,
    required this.onLogout,
  });
  final Stream<Map<String, dynamic>?> accounts;
  final Widget Function(bool admin, Map<String, dynamic> account) workspace;
  final VoidCallback onLogout;
  @override
  State<IdentityGate> createState() => _IdentityGateState();
}

class _IdentityGateState extends State<IdentityGate> {
  (AccountAccess, int)? previous;
  @override
  Widget build(BuildContext context) => StreamBuilder<Map<String, dynamic>?>(
    stream: widget.accounts,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final identity = SessionIdentity.fromAccount(snapshot.data);
      final next = (
        snapshot.hasError ? AccountAccess.denied : identity.access,
        identity.epoch,
      );
      if (previous != null && previous != next) {
        final root = Navigator.of(context, rootNavigator: true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) root.popUntil((route) => route.isFirst);
        });
      }
      previous = next;
      if (snapshot.hasError || identity.access == AccountAccess.denied) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  snapshot.hasError
                      ? 'Cannot verify access. Reconnecting…'
                      : 'Account access unavailable.',
                ),
                if (snapshot.hasError &&
                    temporaryTransportFailure(snapshot.error))
                  const OfflineDrafts(),
                TextButton(
                  onPressed: widget.onLogout,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        );
      }
      return Navigator(
        key: ValueKey((identity.access, identity.epoch)),
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => widget.workspace(
            identity.access == AccountAccess.administrator,
            snapshot.data!,
          ),
        ),
      );
    },
  );
}

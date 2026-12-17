import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../backend/campus_backend.dart';
import 'session.dart';
import 'store.dart';

class DraftEditor extends ChangeNotifier {
  DraftEditor._(
    this.account,
    this.id,
    this.kind,
    this.data,
    this.send,
    this.guard,
  );
  final Future<dynamic> Function(String, Fields) send;
  final void Function() guard;
  final LocalAccount account;
  final String id, kind;
  DraftData? data;
  Timer? _timer;
  Future<void> _tail = Future.value();
  ({Fields fields, List<Uint8List>? photos})? _next;
  bool _disposed = false;
  bool unconfirmed = false;
  String? confirmedId;
  String? notice;
  bool get dirty => _next != null;
  static Future<DraftEditor> open(String kind, String id) async {
    final a = DeviceSession.current;
    return restore(a, kind, id, campusAction, () {
      if (!identical(DeviceSession.current, a)) throw fenced;
    });
  }

  static Future<DraftEditor> restore(
    LocalAccount a,
    String kind,
    String id,
    Future<dynamic> Function(String, Fields) send,
    void Function() guard,
  ) async {
    final editor = DraftEditor._(a, id, kind, await a.draft(id), send, guard);
    final state = await a.operationState(id);
    editor.unconfirmed = state == 'submitting' || state == 'retry';
    editor.notice = switch (state) {
      'submitting' || 'retry' =>
        'Publication is unconfirmed. Retry to check the server receipt.',
      'blocked' => 'Publication was denied. Review the draft and your access.',
      'invalid' => 'The submission needs changes before retrying.',
      _ => null,
    };
    return editor;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void change(Fields fields, [List<Uint8List>? photos]) {
    _next = (
      fields: Map.of(fields),
      photos: photos == null ? null : List.of(photos),
    );
    notice = 'Unsaved changes';
    _notify();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 450), () {
      unawaited(flush().catchError((Object _) {}));
    });
  }

  Future<void> flush() {
    _timer?.cancel();
    final job = _tail.then((_) async {
      final next = _next;
      if (next == null) return;
      try {
        notice = 'Saving draft…';
        _notify();
        final result = await account.save(
          id,
          kind,
          data?.revision ?? 0,
          next.fields,
          next.photos,
        );
        data = result;
        if (identical(_next?.fields, next.fields)) _next = null;
        if (!dirty) notice = null;
      } catch (e) {
        notice = 'Draft save failed. ${localFailure(e).message}';
        rethrow;
      } finally {
        _notify();
      }
    });
    _tail = job.catchError((Object _) {});
    return job;
  }

  Future<void> submit(
    Fields Function(String) freeze, {
    Future<void> Function(String)? prepare,
    bool lookupOnly = false,
  }) async {
    await flush();
    final saved = data;
    if (saved == null) {
      throw const LocalFailure(LocalIssue.missing, 'Save your draft first.');
    }
    final op = await account.claim(saved, freeze, lookupOnly: lookupOnly);
    notice = 'Checking publication…';
    _notify();
    Future<dynamic> request(String command) async {
      guard();
      await account.verify();
      return send(command, {
        'owner': account.uid,
        'epoch': account.epoch,
        'kind': kind,
        'operation': op.id,
        'payload': op.payload,
      }).timeout(const Duration(seconds: 30));
    }

    Future<dynamic> resolve() async {
      try {
        return await request('resolveDraft');
      } catch (e) {
        final temporary =
            e is TimeoutException ||
            e is CampusException && e.code == 'unavailable';
        if (!temporary || (kind != 'resource' && !kind.startsWith('direct') && !kind.startsWith('mentorship') && !kind.startsWith('project'))) rethrow;
        unconfirmed = true;
        notice =
            'Publication unconfirmed. Checking the original receipt again…';
        _notify();
        await Future<void>.delayed(const Duration(milliseconds: 650));
        return request('resolveDraft');
      }
    }

    try {
      var receipt = await resolve();
      if (receipt['confirmed'] != true) {
        if (lookupOnly) {
          await account.finish(op, 'retry');
          notice = 'The server has no receipt yet. The draft remains on this device.';
          _notify();
          return;
        }
        if (op.reconcileOnly) {
          throw const LocalFailure(
            LocalIssue.limit,
            'Retry limit reached. The server has no receipt. Review or discard this local submission.',
          );
        }
        notice = 'Submitting…';
        _notify();
        await prepare?.call(op.id);
        try {
          receipt = await request('submitDraft');
        } catch (e) {
          final temporary =
              e is TimeoutException ||
              e is CampusException && e.code == 'unavailable';
          if (!temporary || (kind != 'resource' && !kind.startsWith('direct') && !kind.startsWith('mentorship') && !kind.startsWith('project'))) rethrow;
          unconfirmed = true;
          notice = 'Publication unconfirmed. Checking the original receipt…';
          _notify();
          receipt = await resolve();
          if (receipt['confirmed'] != true) rethrow;
        }
      }
      if (receipt['confirmed'] != true || receipt['id'] is! String) {
        throw const FormatException('Invalid receipt');
      }
      await account.finish(op, 'confirmed', result: receipt['id']);
      confirmedId = receipt['id'] as String;
      data = null;
      _next = null;
      unconfirmed = false;
      notice = 'Published';
      _notify();
    } catch (e) {
      final code = e is CampusException ? e.code : '';
      final state =
          ['permission-denied', 'unauthenticated', 'not-found'].contains(code)
          ? 'blocked'
          : ['invalid-argument', 'already-exists'].contains(code) ||
                ((kind.startsWith('mentorship') || kind.startsWith('direct')) && ['failed-precondition','resource-exhausted'].contains(code)) ||
                e is LocalFailure && e.issue == LocalIssue.limit
          ? 'invalid'
          : 'retry';
      await account.finish(op, state);
      unconfirmed = state == 'retry';
      notice = kind == 'resource' && unconfirmed
          ? 'Publication unconfirmed. Retry to check the original receipt.'
          : state == 'blocked'
          ? 'Publication blocked. ${e is CampusException ? e.message : 'Review your access.'}'
          : e is CampusException
          ? e.message
          : e is LocalFailure
          ? e.message
          : 'Publication is unconfirmed. Retry to check the server receipt.';
      _notify();
      throw CampusException(code.isEmpty ? 'unavailable' : code, notice!);
    }
  }

  Future<bool> confirmDiscard(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this device draft?'),
        content: const Text(
          'This removes the local copy. A submission already received by the server may still be published.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep draft'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete draft'),
          ),
        ],
      ),
    );
    if (yes != true) return false;
    _timer?.cancel();
    _next = null;
    await _tail;
    if (data != null) await account.discard(id, data!.revision);
    data = null;
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    if (dirty) unawaited(flush().catchError((Object _) {}));
    super.dispose();
  }
}

/// Flush a dirty revision before system Back, drawer navigation or Escape leaves
/// an editor. A failed write stays on screen for retry or explicit discard.
class DraftExitGuard extends StatelessWidget {
  const DraftExitGuard({
    super.key,
    required this.editor,
    required this.busy,
    required this.child,
  });
  final DraftEditor? editor;
  final bool busy;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final draft = editor;
    if (draft == null) return PopScope(canPop: !busy, child: child);
    return ListenableBuilder(
      listenable: draft,
      child: child,
      builder: (context, content) => PopScope(
        canPop: !busy && !draft.dirty,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop || busy || !draft.dirty) return;
          final route = ModalRoute.of(context);
          try {
            await draft.flush();
            if (context.mounted && route?.isCurrent == true && !draft.dirty) {
              Navigator.pop(context);
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(localFailure(e).message)));
            }
          }
        },
        child: content!,
      ),
    );
  }
}

class DraftControls extends StatelessWidget {
  const DraftControls(
    this.editor, {
    super.key,
    required this.close,
    this.disabled = false,
    this.offline = false,
    this.primaryAction,
  });
  final DraftEditor editor;
  final Widget? primaryAction;
  final VoidCallback close;
  final bool disabled, offline;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: editor,
    builder: (context, _) {
      final date = editor.data == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(editor.data!.updated);
      final text =
          editor.notice ??
          (date == null
              ? 'No changes saved yet'
              : 'Saved on this device · ${MaterialLocalizations.of(context).formatShortDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}');
      final discardButton = TextButton(
        onPressed: disabled
            ? null
            : () async {
                try {
                  if (await editor.confirmDiscard(context) && context.mounted) {
                    close();
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(localFailure(e).message)),
                    );
                  }
                }
              },
        child: const Text('Delete draft'),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(liveRegion: true, child: Text(text)),
          if (kIsWeb)
            const Text(
              'Private browsing and clearing site data can remove device drafts.',
            ),
          Wrap(
            children: [
              if (editor.unconfirmed && !offline)
                TextButton(
                  onPressed: disabled || editor.dirty
                      ? null
                      : () async {
                          try {
                            await editor.submit(
                              (_) => throw StateError(
                                'Existing operation required',
                              ),
                              lookupOnly: true,
                            );
                            if (editor.data == null && context.mounted) close();
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e is CampusException
                                        ? e.message
                                        : localFailure(e).message,
                                  ),
                                ),
                              );
                            }
                          }
                        },
                  child: const Text('Check publication'),
                ),
              TextButton(
                onPressed: disabled || !editor.dirty
                    ? null
                    : () async {
                        try {
                          await editor.flush();
                        } catch (_) {}
                      },
                child: const Text('Save draft'),
              ),
              ?primaryAction,
              if (primaryAction == null) discardButton,
            ],
          ),
          if (primaryAction != null) ...[
            const Divider(),
            Align(alignment: Alignment.centerLeft, child: discardButton),
          ],
        ],
      );
    },
  );
}

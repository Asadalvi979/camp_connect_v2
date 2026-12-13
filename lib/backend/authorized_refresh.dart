import 'dart:async';

/// Each listener owns one protected read at a time. A signal immediately
/// invalidates any in-flight result, even during the short batching window.
Stream<T> authorizedSnapshots<T>({
  required Future<T> Function() read,
  required Stream<void> changes,
  required String? Function() session,
  T Function()? pendingValue,
  Duration batch = const Duration(milliseconds: 80),
}) => Stream<T>.multi((sink) {
  final owner = session();
  var version = 0;
  var running = false;
  var disposed = false;
  Timer? timer;
  bool current() => owner != null && session() == owner;

  Future<void> fetch() async {
    if (disposed || running || !current()) return;
    running = true;
    try {
      int started;
      do {
        started = version;
        try {
          final result = await read();
          if (!disposed && current() && started == version) {
            sink.addSync(result);
          }
        } catch (error, stack) {
          if (!disposed && current() && started == version) {
            sink.addErrorSync(error, stack);
          }
        }
      } while (!disposed && current() && started != version);
    } finally {
      running = false;
    }
  }

  final sub = changes.listen((_) {
    version++;
    if (!current()) {
      sink.addErrorSync(StateError('The signed-in account has changed.'));
      return;
    }
    if (pendingValue != null) sink.addSync(pendingValue());
    if (!running) {
      timer ??= Timer(batch, () {
        timer = null;
        unawaited(fetch());
      });
    }
  });
  sink.onCancel = () {
    disposed = true;
    timer?.cancel();
    return sub.cancel();
  };
  if (current()) {
    unawaited(fetch());
  } else {
    sink.addError(StateError('Sign in to refresh.'));
  }
});

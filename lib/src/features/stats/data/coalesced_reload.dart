import 'dart:async';

/// Emits [load] once at start, then again after table changes.
///
/// Changes that arrive while a load runs are folded into one more load after
/// it, so a burst of writes (fast dhikr taps, a sync pull) costs at most two
/// loads instead of one per write. A single change still reloads at once.
Stream<T> coalescedReloads<T>(
  Stream<Object?> changes,
  Future<T> Function() load,
) {
  late StreamController<T> controller;
  StreamSubscription<Object?>? subscription;
  var loading = false;
  var dirty = false;
  var closed = false;

  Future<void> run() async {
    if (closed) return;
    loading = true;
    do {
      dirty = false;
      try {
        final value = await load();
        if (closed) return;
        controller.add(value);
      } catch (error, stackTrace) {
        if (closed) return;
        controller.addError(error, stackTrace);
      }
    } while (dirty && !closed);
    loading = false;
  }

  controller = StreamController<T>(
    onListen: () {
      unawaited(run());
      subscription = changes.listen((_) {
        if (loading) {
          dirty = true;
        } else {
          unawaited(run());
        }
      }, onError: controller.addError);
    },
    onPause: () => subscription?.pause(),
    onResume: () => subscription?.resume(),
    onCancel: () async {
      closed = true;
      await subscription?.cancel();
    },
  );
  return controller.stream;
}

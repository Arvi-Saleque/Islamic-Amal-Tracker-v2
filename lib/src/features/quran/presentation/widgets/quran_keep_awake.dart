import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/app_platform.dart';
import '../../data/quran_reader_store.dart';

/// Keeps the screen on while [child] (a Quran reading page) is shown and
/// the reader's "keep the screen on" switch is on. Android only.
///
/// Reading pages can sit on top of each other (the reader opens page
/// mode), so the screen stays on until the last of them is gone.
class QuranKeepAwake extends ConsumerStatefulWidget {
  const QuranKeepAwake({required this.child, super.key});

  final Widget child;

  /// How many reading pages want the screen on now.
  @visibleForTesting
  static int get holders => _holders;
  static int _holders = 0;

  static const _channel = MethodChannel('iam/native_alarm');

  static Future<void> _apply() async {
    if (!hasAndroidNativeFeatures) return;
    try {
      await _channel.invokeMethod<void>('setQuranKeepScreenOn', {
        'on': _holders > 0,
      });
    } on Object {
      // The screen turning off is no reason to break reading.
    }
  }

  @override
  ConsumerState<QuranKeepAwake> createState() => _QuranKeepAwakeState();
}

class _QuranKeepAwakeState extends ConsumerState<QuranKeepAwake> {
  bool _holding = false;

  void _hold(bool on) {
    if (on == _holding) return;
    _holding = on;
    QuranKeepAwake._holders += on ? 1 : -1;
    QuranKeepAwake._apply();
  }

  @override
  void dispose() {
    _hold(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on =
        ref.watch(quranReaderPrefsProvider).value?.keepScreenOn ??
        const QuranReaderPrefs().keepScreenOn;
    _hold(on);
    return widget.child;
  }
}

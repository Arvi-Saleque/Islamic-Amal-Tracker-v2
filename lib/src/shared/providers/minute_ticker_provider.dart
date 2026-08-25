import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MinuteTicker extends Notifier<DateTime> with WidgetsBindingObserver {
  Timer? _timer;

  @override
  DateTime build() {
    WidgetsBinding.instance.addObserver(this);

    final now = DateTime.now();
    _scheduleNextTick(now);

    ref.onDispose(() {
      _timer?.cancel();
      WidgetsBinding.instance.removeObserver(this);
    });

    return now;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;

    refresh();
  }

  void refresh() {
    final now = DateTime.now();
    state = now;
    _scheduleNextTick(now);
  }

  void _scheduleNextTick(DateTime now) {
    _timer?.cancel();

    final nextMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );

    _timer = Timer(nextMinute.difference(now), () {
      refresh();
    });
  }
}

final minuteTickerProvider = NotifierProvider<MinuteTicker, DateTime>(
  MinuteTicker.new,
);

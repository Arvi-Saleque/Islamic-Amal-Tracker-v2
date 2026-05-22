import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MinuteTicker extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      state = DateTime.now();
    });
    ref.onDispose(() => _timer?.cancel());
    return DateTime.now();
  }
}

final minuteTickerProvider = NotifierProvider<MinuteTicker, DateTime>(
  MinuteTicker.new,
);

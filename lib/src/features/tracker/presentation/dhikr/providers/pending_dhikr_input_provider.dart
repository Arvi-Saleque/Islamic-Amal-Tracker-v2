import 'package:flutter_riverpod/flutter_riverpod.dart';

class PendingDhikrInputNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

final pendingDhikrInputProvider =
    NotifierProvider<PendingDhikrInputNotifier, String?>(
      PendingDhikrInputNotifier.new,
    );

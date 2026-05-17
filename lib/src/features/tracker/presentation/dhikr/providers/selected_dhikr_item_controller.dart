import 'package:flutter_riverpod/flutter_riverpod.dart';

final selectedDhikrItemIdProvider =
    NotifierProvider<SelectedDhikrItemController, String?>(
      SelectedDhikrItemController.new,
    );

class SelectedDhikrItemController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String itemId) {
    state = itemId;
  }
}

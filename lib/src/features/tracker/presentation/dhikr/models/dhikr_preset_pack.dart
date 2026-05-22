import 'dhikr_preset_item.dart';

class DhikrPresetPack {
  const DhikrPresetPack({
    required this.title,
    required this.description,
    required this.items,
  });

  final String title;
  final String description;
  final List<DhikrPresetItem> items;
}

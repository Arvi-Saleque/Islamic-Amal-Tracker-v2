import 'reading_preset_item.dart';

class ReadingPresetPack {
  const ReadingPresetPack({
    required this.title,
    required this.description,
    required this.items,
  });

  final String title;
  final String description;
  final List<ReadingPresetItem> items;
}

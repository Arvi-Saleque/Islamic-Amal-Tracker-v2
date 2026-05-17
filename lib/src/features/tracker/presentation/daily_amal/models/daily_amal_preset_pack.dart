import 'daily_amal_preset_item.dart';

class DailyAmalPresetPack {
  const DailyAmalPresetPack({
    required this.title,
    required this.description,
    required this.items,
  });

  final String title;
  final String description;
  final List<DailyAmalPresetItem> items;
}

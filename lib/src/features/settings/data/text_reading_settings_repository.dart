import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import 'settings_repository.dart';

const _arabicFontSizeKey = 'arabic_font.size';
const _arabicFontIsIndopakKey = 'arabic_font.is_indopak';
const _arabicFontFamilyKey = 'arabic_font.family';

enum ArabicScriptMode { indopak, uthmani }

enum ArabicFontMode { noorehuda, notoNaskh, amiriQuran, scheherazade }

class ArabicFontSettings {
  const ArabicFontSettings({
    required this.fontSize,
    required this.scriptMode,
    required this.fontMode,
  });

  final double fontSize;
  final ArabicScriptMode scriptMode;
  final ArabicFontMode fontMode;

  ArabicFontSettings copyWith({
    double? fontSize,
    ArabicScriptMode? scriptMode,
    ArabicFontMode? fontMode,
  }) {
    return ArabicFontSettings(
      fontSize: fontSize ?? this.fontSize,
      scriptMode: scriptMode ?? this.scriptMode,
      fontMode: fontMode ?? this.fontMode,
    );
  }
}

final arabicFontSettingsRepositoryProvider =
    Provider<ArabicFontSettingsRepository>((ref) {
      return ArabicFontSettingsRepository(
        database: ref.watch(appDatabaseProvider),
        settingsRepository: ref.watch(settingsRepositoryProvider),
      );
    });

final arabicFontSettingsProvider = StreamProvider<ArabicFontSettings>((ref) {
  return ref
      .watch(arabicFontSettingsRepositoryProvider)
      .watchArabicFontSettings();
});

class ArabicFontSettingsRepository {
  ArabicFontSettingsRepository({
    required AppDatabase database,
    required SettingsRepository settingsRepository,
  }) : _database = database,
       _settingsRepository = settingsRepository;

  final AppDatabase _database;
  final SettingsRepository _settingsRepository;

  ArabicFontSettings _migrateFromLegacy(Map<String, String> map) {
    final sizeStr = map[_arabicFontSizeKey];
    final fontSize = double.tryParse(sizeStr ?? '') ?? 34.0;

    // Default to Uthmani + Noto Naskh
    var scriptMode = ArabicScriptMode.uthmani;
    var fontMode = ArabicFontMode.notoNaskh;

    final isIndopakStr = map[_arabicFontIsIndopakKey];
    final family = map[_arabicFontFamilyKey];
    final scriptModeStr = map['arabic_font.script_mode'];
    final fontModeStr = map['arabic_font.font_mode'];

    if (scriptModeStr != null && fontModeStr != null) {
      // Modern format
      scriptMode = ArabicScriptMode.values.firstWhere(
        (e) => e.name == scriptModeStr,
        orElse: () => ArabicScriptMode.uthmani,
      );
      fontMode = ArabicFontMode.values.firstWhere(
        (e) => e.name == fontModeStr,
        orElse: () => ArabicScriptMode.uthmani == scriptMode
            ? ArabicFontMode.notoNaskh
            : ArabicFontMode.noorehuda,
      );
    } else {
      // Legacy format migration
      if (isIndopakStr == 'true' || family == 'Noorehuda') {
        scriptMode = ArabicScriptMode.indopak;
        fontMode = ArabicFontMode.noorehuda;
      } else {
        scriptMode = ArabicScriptMode.uthmani;
        if (family == 'AmiriQuran')
          fontMode = ArabicFontMode.amiriQuran;
        else if (family == 'ScheherazadeNew')
          fontMode = ArabicFontMode.scheherazade;
        else
          fontMode = ArabicFontMode.notoNaskh;
      }
    }

    return ArabicFontSettings(
      fontSize: fontSize,
      scriptMode: scriptMode,
      fontMode: fontMode,
    );
  }

  Stream<ArabicFontSettings> watchArabicFontSettings() {
    final query = _database.select(_database.appSettings)
      ..where(
        (setting) =>
            setting.deletedAt.isNull() &
            (setting.key.equals(_arabicFontSizeKey) |
                setting.key.equals(_arabicFontIsIndopakKey) |
                setting.key.equals(_arabicFontFamilyKey) |
                setting.key.equals('arabic_font.script_mode') |
                setting.key.equals('arabic_font.font_mode')),
      );
    return query.watch().map((settings) {
      final map = {for (final row in settings) row.key: row.value};
      return _migrateFromLegacy(map);
    });
  }

  Future<ArabicFontSettings> getArabicFontSettings() async {
    final map = <String, String>{};
    for (final key in [
      _arabicFontSizeKey,
      _arabicFontIsIndopakKey,
      _arabicFontFamilyKey,
      'arabic_font.script_mode',
      'arabic_font.font_mode',
    ]) {
      final val = await _settingsRepository.getSettingValue(key);
      if (val != null) map[key] = val;
    }
    return _migrateFromLegacy(map);
  }

  Future<void> saveArabicFontSettings(ArabicFontSettings settings) async {
    await _settingsRepository.setSettingValuesAtomic({
      _arabicFontSizeKey: settings.fontSize.toString(),
      'arabic_font.script_mode': settings.scriptMode.name,
      'arabic_font.font_mode': settings.fontMode.name,
    });
  }
}

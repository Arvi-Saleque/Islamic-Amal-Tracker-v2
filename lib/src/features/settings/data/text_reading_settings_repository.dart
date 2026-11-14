import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import 'settings_repository.dart';

const _arabicFontSizeKey = 'arabic_font.size';
const _arabicFontIsIndopakKey = 'arabic_font.is_indopak';
const _arabicFontFamilyKey = 'arabic_font.family';
const _scriptModeKey = 'arabic_font.script_mode';
const _fontModeKey = 'arabic_font.font_mode';
const _boldKey = 'arabic_font.bold';
const _lineSpacingKey = 'reading.line_spacing';
const _banglaSizeKey = 'reading.bangla_size';
const _easyModeKey = 'reading.easy_mode';
const _showTransliterationKey = 'reading.show_transliteration';
const _appTextScaleKey = 'app.text_scale';
const _appTextFollowPhoneKey = 'app.text_follow_phone';

const _readingKeys = [
  _arabicFontSizeKey,
  _arabicFontIsIndopakKey,
  _arabicFontFamilyKey,
  _scriptModeKey,
  _fontModeKey,
  _boldKey,
  _lineSpacingKey,
  _banglaSizeKey,
  _easyModeKey,
  _showTransliterationKey,
];

enum ArabicScriptMode { indopak, uthmani }

/// The Arabic font. Stored by name, so names never change:
/// - [noorehuda]: legacy name of the IndoPak mushaf font (`QuranIndopak`).
///   It is only used for Quranic text in the IndoPak encoding now; a saved
///   `noorehuda` reads as [noorehudaText].
/// - [notoNaskh]: legacy name of the KFGQPC Hafs font ("মুসহাফ (হাফস)").
/// - [noorehudaText]: the Noorehuda font (default, South Asian style).
/// - [notoNaskhPlain]: Noto Naskh Arabic.
/// - [amiriColored]: Amiri Quran with coloured marks.
enum ArabicFontMode {
  noorehuda,
  notoNaskh,
  amiriQuran,
  scheherazade,
  noorehudaText,
  notoNaskhPlain,
  amiriColored,
}

/// The fonts offered in the pickers, in order.
const arabicFontChoices = [
  ArabicFontMode.noorehudaText,
  ArabicFontMode.notoNaskh,
  ArabicFontMode.scheherazade,
  ArabicFontMode.notoNaskhPlain,
  ArabicFontMode.amiriQuran,
  ArabicFontMode.amiriColored,
];

/// Space between lines of Arabic text (a line height multiplier).
enum ReadingLineSpacing {
  compact(1.7),
  normal(1.95),
  wide(2.4);

  const ReadingLineSpacing(this.height);
  final double height;
}

/// The app-wide text size, multiplied onto the phone's own text size.
enum AppTextScale {
  small(0.9),
  normal(1.0),
  large(1.15),
  extraLarge(1.3);

  const AppTextScale(this.factor);
  final double factor;
}

/// The app's text size: the phone's as it is ([followPhone], the
/// default), or [scale] on top of it.
class AppTextSettings {
  const AppTextSettings({
    this.followPhone = true,
    this.scale = AppTextScale.normal,
  });

  final bool followPhone;
  final AppTextScale scale;

  double get factor => followPhone ? 1 : scale.factor;

  @override
  bool operator ==(Object other) =>
      other is AppTextSettings &&
      other.followPhone == followPhone &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(followPhone, scale);
}

/// How Arabic, its meaning and pronunciation are shown (dua pages, the
/// Arabic popup). Synced app settings; defaults when nothing is saved.
class ArabicFontSettings {
  const ArabicFontSettings({
    required this.fontSize,
    required this.scriptMode,
    required this.fontMode,
    this.bold = false,
    this.lineSpacing = ReadingLineSpacing.normal,
    this.banglaSize = defaultBanglaSize,
    this.easyMode = false,
    this.showTransliteration = true,
  });

  static const defaultFontSize = 34.0;
  static const defaultBanglaSize = 16.0;
  static const minFontSize = 20.0;
  static const maxFontSize = 60.0;
  static const minBanglaSize = 12.0;
  static const maxBanglaSize = 28.0;

  /// "সহজে পড়ার মোড": at least these, bold and wide lines.
  static const easyFontSize = 40.0;
  static const easyBanglaSize = 20.0;

  static const defaults = ArabicFontSettings(
    fontSize: defaultFontSize,
    scriptMode: ArabicScriptMode.indopak,
    fontMode: ArabicFontMode.noorehudaText,
  );

  final double fontSize;
  final ArabicScriptMode scriptMode;
  final ArabicFontMode fontMode;
  final bool bold;
  final ReadingLineSpacing lineSpacing;
  final double banglaSize;
  final bool easyMode;

  /// Show a dua's pronunciation (Bangla or English letters).
  final bool showTransliteration;

  /// What the text is drawn with: easy mode raises size, Bangla size and
  /// line spacing to its minimums and makes the Arabic bold. The user's
  /// own values stay saved and come back when it is turned off.
  ArabicFontSettings get effective {
    if (!easyMode) return this;
    return copyWith(
      fontSize: fontSize < easyFontSize ? easyFontSize : fontSize,
      banglaSize: banglaSize < easyBanglaSize ? easyBanglaSize : banglaSize,
      bold: true,
      lineSpacing: ReadingLineSpacing.wide,
    );
  }

  double get lineHeight => lineSpacing.height;

  ArabicFontSettings copyWith({
    double? fontSize,
    ArabicScriptMode? scriptMode,
    ArabicFontMode? fontMode,
    bool? bold,
    ReadingLineSpacing? lineSpacing,
    double? banglaSize,
    bool? easyMode,
    bool? showTransliteration,
  }) {
    return ArabicFontSettings(
      fontSize: fontSize ?? this.fontSize,
      scriptMode: scriptMode ?? this.scriptMode,
      fontMode: fontMode ?? this.fontMode,
      bold: bold ?? this.bold,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      banglaSize: banglaSize ?? this.banglaSize,
      easyMode: easyMode ?? this.easyMode,
      showTransliteration: showTransliteration ?? this.showTransliteration,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ArabicFontSettings &&
      other.fontSize == fontSize &&
      other.scriptMode == scriptMode &&
      other.fontMode == fontMode &&
      other.bold == bold &&
      other.lineSpacing == lineSpacing &&
      other.banglaSize == banglaSize &&
      other.easyMode == easyMode &&
      other.showTransliteration == showTransliteration;

  @override
  int get hashCode => Object.hash(
    fontSize,
    scriptMode,
    fontMode,
    bold,
    lineSpacing,
    banglaSize,
    easyMode,
    showTransliteration,
  );
}

/// Reads the saved values (and the older formats) into settings.
ArabicFontSettings arabicFontSettingsFromMap(Map<String, String> map) {
  final fontSize =
      double.tryParse(map[_arabicFontSizeKey] ?? '') ??
      ArabicFontSettings.defaultFontSize;
  final isIndopakStr = map[_arabicFontIsIndopakKey];
  final family = map[_arabicFontFamilyKey];
  final scriptModeStr = map[_scriptModeKey];
  final fontModeStr = map[_fontModeKey];

  var scriptMode = ArabicFontSettings.defaults.scriptMode;
  var fontMode = ArabicFontSettings.defaults.fontMode;

  if (scriptModeStr != null && fontModeStr != null) {
    scriptMode = ArabicScriptMode.values.firstWhere(
      (e) => e.name == scriptModeStr,
      orElse: () => ArabicScriptMode.uthmani,
    );
    fontMode = ArabicFontMode.values.firstWhere(
      (e) => e.name == fontModeStr,
      orElse: () => ArabicFontSettings.defaults.fontMode,
    );
  } else if (isIndopakStr != null || family != null) {
    // The oldest format.
    if (isIndopakStr == 'true' || family == 'Noorehuda') {
      scriptMode = ArabicScriptMode.indopak;
    } else {
      scriptMode = ArabicScriptMode.uthmani;
      fontMode = switch (family) {
        'AmiriQuran' => ArabicFontMode.amiriQuran,
        'ScheherazadeNew' => ArabicFontMode.scheherazade,
        _ => ArabicFontMode.notoNaskh,
      };
    }
  }
  // "noorehuda" used to mean "IndoPak"; the IndoPak text picks its own
  // font now, the rest is shown in the Noorehuda font.
  if (fontMode == ArabicFontMode.noorehuda) {
    fontMode = ArabicFontMode.noorehudaText;
  }

  final bangla =
      double.tryParse(map[_banglaSizeKey] ?? '') ??
      ArabicFontSettings.defaultBanglaSize;
  return ArabicFontSettings(
    fontSize: fontSize
        .clamp(ArabicFontSettings.minFontSize, ArabicFontSettings.maxFontSize)
        .toDouble(),
    scriptMode: scriptMode,
    fontMode: fontMode,
    bold: map[_boldKey] == 'true',
    lineSpacing: ReadingLineSpacing.values.firstWhere(
      (e) => e.name == map[_lineSpacingKey],
      orElse: () => ReadingLineSpacing.normal,
    ),
    banglaSize: bangla
        .clamp(
          ArabicFontSettings.minBanglaSize,
          ArabicFontSettings.maxBanglaSize,
        )
        .toDouble(),
    easyMode: map[_easyModeKey] == 'true',
    showTransliteration: map[_showTransliterationKey] != 'false',
  );
}

AppTextScale appTextScaleFromValue(String? value) => AppTextScale.values
    .firstWhere((e) => e.name == value, orElse: () => AppTextScale.normal);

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

/// The app-wide text size (applied in the app root's builder).
final appTextSettingsProvider = StreamProvider<AppTextSettings>((ref) {
  return ref
      .watch(arabicFontSettingsRepositoryProvider)
      .watchAppTextSettings();
});

class ArabicFontSettingsRepository {
  ArabicFontSettingsRepository({
    required AppDatabase database,
    required SettingsRepository settingsRepository,
  }) : _database = database,
       _settingsRepository = settingsRepository;

  final AppDatabase _database;
  final SettingsRepository _settingsRepository;

  Stream<Map<String, String>> _watchKeys(List<String> keys) {
    final query = _database.select(_database.appSettings)
      ..where(
        (setting) => setting.deletedAt.isNull() & setting.key.isIn(keys),
      );
    return query.watch().map(
      (rows) => {for (final row in rows) row.key: row.value},
    );
  }

  Stream<ArabicFontSettings> watchArabicFontSettings() =>
      _watchKeys(_readingKeys).map(arabicFontSettingsFromMap);

  Future<ArabicFontSettings> getArabicFontSettings() async {
    final map = <String, String>{};
    for (final key in _readingKeys) {
      final val = await _settingsRepository.getSettingValue(key);
      if (val != null) map[key] = val;
    }
    return arabicFontSettingsFromMap(map);
  }

  Future<void> saveArabicFontSettings(ArabicFontSettings settings) async {
    await _settingsRepository.setSettingValuesAtomic({
      _arabicFontSizeKey: settings.fontSize.toString(),
      _scriptModeKey: settings.scriptMode.name,
      _fontModeKey: settings.fontMode.name,
      _boldKey: settings.bold.toString(),
      _lineSpacingKey: settings.lineSpacing.name,
      _banglaSizeKey: settings.banglaSize.toString(),
      _easyModeKey: settings.easyMode.toString(),
      _showTransliterationKey: settings.showTransliteration.toString(),
    });
  }

  Stream<AppTextSettings> watchAppTextSettings() =>
      _watchKeys(const [_appTextScaleKey, _appTextFollowPhoneKey]).map(
        (map) => AppTextSettings(
          followPhone: map[_appTextFollowPhoneKey] != 'false',
          scale: appTextScaleFromValue(map[_appTextScaleKey]),
        ),
      );

  Future<void> saveAppTextSettings(AppTextSettings settings) =>
      _settingsRepository.setSettingValuesAtomic({
        _appTextScaleKey: settings.scale.name,
        _appTextFollowPhoneKey: settings.followPhone.toString(),
      });
}

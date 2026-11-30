import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../dua/presentation/widgets/quran_arabic_text.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/reading_settings_cards.dart'
    show readingBanglaStyle;
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

// Item names the user writes in Arabic (a dua or dhikr as its name): shown
// in an Arabic font, and a tap opens them big with A-/A+ (reviewer's
// request, 2026-11-13). The size is the app's one Arabic size, the same as
// on the dua pages. Names are typed or pasted text, not mushaf text, so
// they use Noto Naskh: the mushaf fonts draw the Arabic comma as a dotted
// circle (Hafs).

final _arabicLetter = RegExp(
  '[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
);
// Bangla letters without the Bangla digits.
final _anyLetter = RegExp(
  '[A-Za-z\u0980-\u09E5\u09F0-\u09FF\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF'
  '\uFB50-\uFDFF\uFE70-\uFEFF]',
);

/// Whether [text] has Arabic letters.
bool hasArabicText(String text) => _arabicLetter.hasMatch(text);

/// Whether [text] starts (its first letter) in Arabic, so it reads right
/// to left.
bool startsInArabic(String text) {
  final first = _anyLetter.firstMatch(text);
  return first != null && _arabicLetter.hasMatch(first.group(0)!);
}

/// [text] cut where its Arabic starts: the name in front ("সাইয়্যেদুল
/// ইস্তিগফার" of "সাইয়্যেদুল ইস্তিগফার · اللَّهُمَّ…", without the joining
/// " · ") and the Arabic. Mixed in one right-to-left paragraph the Bangla
/// words land between the Arabic ones, so the big view shows them apart.
/// Text that starts in Arabic, or has none, has no name.
({String? name, String arabic}) splitArabicName(String text) {
  final first = _arabicLetter.firstMatch(text);
  if (first == null || startsInArabic(text)) return (name: null, arabic: text);
  final name = text
      .substring(0, first.start)
      .replaceAll(RegExp(r'[\s·•\-–—:|]+$'), '')
      .trim();
  return (
    name: name.isEmpty ? null : name,
    arabic: text.substring(first.start).trim(),
  );
}

const arabicPopupMinSize = 20.0;
const arabicPopupMaxSize = 60.0;
const _sizeStep = 2.0;

const _defaultArabicFont = ArabicFontSettings.defaults;

const arabicNameFont = 'NotoNaskhArabic';
const _arabicNameFallback = ['NotoNaskhArabic', 'Hafs'];

/// Key of the big text in [showArabicTextPopup] (tests).
const arabicPopupTextKey = ValueKey('arabic-popup-text');

/// An item's name. Without Arabic it is a plain [Text]; with Arabic it uses
/// the Arabic font, a little bigger, and (with [enlargeOnTap]) a tap opens
/// it big in [showArabicTextPopup] with [note] under it. Cards pass
/// [maxLines]: a long dua shows its start, the popup the whole of it.
class ArabicAwareName extends StatelessWidget {
  const ArabicAwareName(
    this.text, {
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.note,
    this.accent,
    this.enlargeOnTap = true,
    super.key,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final String? note;
  final Color? accent;
  final bool enlargeOnTap;

  @override
  Widget build(BuildContext context) {
    if (!hasArabicText(text)) {
      return Text(
        text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }
    final base = DefaultTextStyle.of(context).style.merge(style);
    final arabicStyle = base.copyWith(
      fontFamily: arabicNameFont,
      fontFamilyFallback: _arabicNameFallback,
      fontSize: (base.fontSize ?? 14) * 1.1,
      fontWeight: FontWeight.w500,
      height: 1.6,
    );
    final name = Text(
      text,
      style: arabicStyle,
      textAlign: textAlign,
      textDirection: startsInArabic(text) ? TextDirection.rtl : null,
      maxLines: maxLines,
      overflow: overflow,
    );
    if (!enlargeOnTap) return name;
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      hint: l10n.arabicEnlargeHint,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showArabicTextPopup(
          context,
          text: text,
          note: note,
          accent: accent,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: name),
            const SizedBox(width: 4),
            Icon(
              Icons.zoom_in_rounded,
              size: 16,
              color: (accent ?? context.tokens.textSecondary).withValues(
                alpha: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [text] big, in the Arabic font, with A-/A+ (saved as the app's Arabic
/// size) and [note] under it.
Future<void> showArabicTextPopup(
  BuildContext context, {
  required String text,
  String? note,
  Color? accent,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) =>
        _ArabicTextPopup(text: text, note: note, accent: accent),
  );
}

class _ArabicTextPopup extends ConsumerWidget {
  const _ArabicTextPopup({required this.text, this.note, this.accent});

  final String text;
  final String? note;
  final Color? accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final color = accent ?? tokens.primaryAccent;
    final settings =
        ref.watch(arabicFontSettingsProvider).value ?? _defaultArabicFont;
    final shown = settings.effective;
    final size = shown.fontSize
        .clamp(arabicPopupMinSize, arabicPopupMaxSize)
        .toDouble();
    void setSize(double value) => ref
        .read(arabicFontSettingsRepositoryProvider)
        .saveArabicFontSettings(
          settings.copyWith(
            fontSize: value.clamp(arabicPopupMinSize, arabicPopupMaxSize),
          ),
        );
    // Easy reading never shows less than its size: A− stops there, else it
    // saved a size that changed nothing on screen and came back bigger once
    // easy reading was off (routine review #10, 2026-11-18).
    final easyFloor =
        settings.easyMode && size <= ArabicFontSettings.easyFontSize;
    final canShrink = size > arabicPopupMinSize && !easyFloor;
    final trimmedNote = note?.trim() ?? '';
    final parts = splitArabicName(text);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: easyFloor
                      ? l10n.arabicEasyModeMinNote
                      : l10n.arabicSmaller,
                  onPressed: canShrink ? () => setSize(size - _sizeStep) : null,
                  icon: const Icon(Icons.text_decrease_rounded),
                  color: color,
                ),
                Text(
                  AppTimeFormatter.localizeDigits(
                    '${size.round()}',
                    l10n.localeName,
                  ),
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  tooltip: l10n.arabicBigger,
                  onPressed: size < arabicPopupMaxSize
                      ? () => setSize(size + _sizeStep)
                      : null,
                  icon: const Icon(Icons.text_increase_rounded),
                  color: color,
                ),
                const Spacer(),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            if (easyFloor)
              Text(
                l10n.arabicEasyModeMinNote,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (parts.name != null) ...[
                      Text(
                        parts.name!,
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    // The popup is a reading surface: the chosen Arabic
                    // font, bold and line spacing (easy mode included).
                    QuranArabicText(
                      key: arabicPopupTextKey,
                      text: parts.arabic,
                      fontSize: size,
                      fontMode: shown.fontMode,
                      bold: shown.bold,
                      lineHeight: shown.lineHeight,
                      color: tokens.textPrimary,
                    ),
                    if (trimmedNote.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        trimmedNote,
                        textAlign: TextAlign.center,
                        style: readingBanglaStyle(
                          textTheme.bodyMedium,
                          settings,
                          color: shown.easyMode
                              ? tokens.textPrimary
                              : tokens.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

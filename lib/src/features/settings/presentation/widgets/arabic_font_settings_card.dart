import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../dua/presentation/widgets/quran_arabic_text.dart';
import '../../data/text_reading_settings_repository.dart';
import 'settings_list.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

// "লেখা ও পড়া" (Settings): the Arabic card. The other cards of the page
// are in reading_settings_cards.dart.

/// The name of an Arabic font in the pickers.
String arabicFontLabel(AppLocalizations l10n, ArabicFontMode mode) =>
    switch (mode) {
      ArabicFontMode.noorehudaText => l10n.fontNoorehuda,
      ArabicFontMode.notoNaskh => l10n.fontHafs,
      ArabicFontMode.scheherazade => l10n.fontScheherazade,
      ArabicFontMode.notoNaskhPlain => l10n.fontNotoNaskh,
      ArabicFontMode.amiriQuran => l10n.fontAmiriQuran,
      ArabicFontMode.amiriColored => l10n.fontAmiriColored,
      // Legacy name of the removed IndoPak font; reads as Noorehuda.
      ArabicFontMode.noorehuda => l10n.fontNoorehuda,
    };

String _arabicFontHint(AppLocalizations l10n, ArabicFontMode mode) =>
    switch (mode) {
      ArabicFontMode.noorehudaText => l10n.fontNoorehudaHint,
      ArabicFontMode.notoNaskh => l10n.fontHafsHint,
      ArabicFontMode.scheherazade => l10n.fontScheherazadeHint,
      ArabicFontMode.notoNaskhPlain => l10n.fontNotoNaskhHint,
      ArabicFontMode.amiriQuran => l10n.fontAmiriQuranHint,
      ArabicFontMode.amiriColored => l10n.fontAmiriColoredHint,
      ArabicFontMode.noorehuda => l10n.fontNoorehudaHint,
    };

// Quran 1:1 and 1:2 exactly as the dua book stores them (Tanzil Uthmani).
// Typed by hand in plain Unicode the standing fatha and the inverted damma
// landed wrong in the mushaf fonts (user's phone test, 2026-11-20).
// reading_settings_test checks they match the seed.
const arabicSampleBismillahUthmani = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';
const arabicSampleHamdUthmani = 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ';

/// [text] without the ayah's end signs (waqf marks U+06D6-U+06ED and
/// private-use ayah circles): alone on a second line of a short preview
/// they looked like a stray symbol (phone check 2026-11-21).
String arabicSampleWithoutAyahEnd(String text) =>
    text.replaceFirst(RegExp(r'[\s\u06D6-\u06ED\uE000-\uF8FF]+$'), '');

/// The preview under the Arabic settings: Quran 1:2 in the chosen font,
/// as the dua pages show it (`DuaL10nHelper.entryArabicFontMode`).
({String text, ArabicFontMode fontMode}) arabicPreviewFor(
  ArabicFontSettings settings,
) => (
  text: arabicSampleWithoutAyahEnd(arabicSampleHamdUthmani),
  fontMode: settings.fontMode == ArabicFontMode.noorehuda
      ? ArabicFontMode.noorehudaText
      : settings.fontMode,
);

/// A font's sample in the font picker.
String arabicFontSample(ArabicFontMode mode) =>
    arabicSampleWithoutAyahEnd(arabicSampleBismillahUthmani);

Future<void> saveReadingSettings(WidgetRef ref, ArabicFontSettings settings) =>
    ref
        .read(arabicFontSettingsRepositoryProvider)
        .saveArabicFontSettings(settings);

/// The card title inside a padded settings group.
class ReadingCardTitle extends StatelessWidget {
  const ReadingCardTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: context.tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _lineSpacingLabel(AppLocalizations l10n, ReadingLineSpacing spacing) =>
    switch (spacing) {
      ReadingLineSpacing.compact => l10n.lineSpacingCompact,
      ReadingLineSpacing.normal => l10n.lineSpacingNormal,
      ReadingLineSpacing.wide => l10n.lineSpacingWide,
    };

/// "আরবি লেখা": font and line spacing open a picker; size and bold
/// are set in place; a live preview below.
class ArabicFontSettingsCard extends ConsumerWidget {
  const ArabicFontSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final settings =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final shown = settings.effective;
    final preview = arabicPreviewFor(shown);
    void save(ArabicFontSettings next) => saveReadingSettings(ref, next);

    return SettingsGroup(
      padded: true,
      children: [
        ReadingCardTitle(l10n.arabicFontSettingsTitle),
        SettingsValueLine(
          label: l10n.arabicFontTitle,
          value: arabicFontLabel(l10n, settings.fontMode),
          onTap: () => showAppBottomSheet<void>(
            context: context,
            // Above the app's bottom bar, not under it.
            useRootNavigator: true,
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: true,
            builder: (sheetContext) => _FontPickerSheet(
              selected: settings.fontMode,
              onPicked: (mode) {
                save(settings.copyWith(fontMode: mode));
                Navigator.of(sheetContext).pop();
              },
            ),
          ),
        ),
        ReadingSizeStepper(
          label: l10n.arabicSizeTitle,
          // The size on screen: in easy mode that is at least its own size.
          value: shown.fontSize,
          min: settings.fontSizeFloor,
          max: ArabicFontSettings.maxFontSize,
          step: 2,
          decreaseTooltip: l10n.arabicSmaller,
          increaseTooltip: l10n.arabicBigger,
          onChanged: (value) => save(settings.copyWith(fontSize: value)),
        ),
        // Easy mode draws bold with wide lines whatever is saved: show
        // that, and lock both until it is off (the switch showed "off"
        // over bold text, user's report 2026-11-22).
        SettingsSwitchLine(
          label: l10n.arabicBoldTitle,
          value: shown.bold,
          onChanged: settings.easyMode
              ? null
              : (value) => save(settings.copyWith(bold: value)),
        ),
        SettingsValueLine(
          label: l10n.lineSpacingTitle,
          value: _lineSpacingLabel(l10n, shown.lineSpacing),
          onTap: settings.easyMode
              ? null
              : () => _pick<ReadingLineSpacing>(
                  context,
                  title: l10n.lineSpacingTitle,
                  options: ReadingLineSpacing.values,
                  selected: settings.lineSpacing,
                  label: (s) => _lineSpacingLabel(l10n, s),
                  onPicked: (s) => save(settings.copyWith(lineSpacing: s)),
                ),
        ),
        if (settings.easyMode)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              l10n.easyReadingLocksNote,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        ReadingPreviewBox(
          child: QuranArabicText(
            text: preview.text,
            fontSize: shown.fontSize,
            fontMode: preview.fontMode,
            bold: shown.bold,
            lineHeight: shown.lineHeight,
            color: tokens.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// A bottom sheet of choices with a tick on the current one.
Future<void> _pick<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required T selected,
  required String Function(T) label,
  required ValueChanged<T> onPicked,
  String? note,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final tokens = sheetContext.tokens;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ReadingCardTitle(title),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    note,
                    style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              for (final option in options)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: 52,
                  title: Text(label(option)),
                  trailing: Icon(
                    option == selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: option == selected
                        ? tokens.primaryAccent
                        : tokens.textMuted,
                  ),
                  selected: option == selected,
                  onTap: () {
                    onPicked(option);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _FontPickerSheet extends StatelessWidget {
  const _FontPickerSheet({required this.selected, required this.onPicked});

  final ArabicFontMode selected;
  final ValueChanged<ArabicFontMode> onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        children: [
          ReadingCardTitle(l10n.arabicFontTitle),
          for (final mode in arabicFontChoices) ...[
            _FontChoiceTile(
              mode: mode,
              selected: selected == mode,
              onTap: () => onPicked(mode),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _FontChoiceTile extends StatelessWidget {
  const _FontChoiceTile({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final ArabicFontMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final radius = BorderRadius.circular(tokens.cardRadius);

    return Semantics(
      button: true,
      selected: selected,
      label: arabicFontLabel(l10n, mode),
      excludeSemantics: true,
      child: Material(
        color: selected
            ? accent.withValues(alpha: 0.08)
            : tokens.cardBackgroundSoft,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? accent : tokens.borderColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            arabicFontLabel(l10n, mode),
                            style: textTheme.titleSmall?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            _arabicFontHint(l10n, mode),
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected ? accent : tokens.textMuted,
                    ),
                  ],
                ),
                QuranArabicText(
                  text: arabicFontSample(mode),
                  fontSize: 24,
                  fontMode: mode,
                  lineHeight: 1.8,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  color: tokens.textPrimary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small heading above a control.
class ReadingFieldLabel extends StatelessWidget {
  const ReadingFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: context.tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// "− 32 +" for a text size.
class ReadingSizeStepper extends StatelessWidget {
  const ReadingSizeStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.decreaseTooltip,
    required this.increaseTooltip,
    required this.onChanged,
    super.key,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final double step;
  final String decreaseTooltip;
  final String increaseTooltip;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
          ),
        ),
        IconButton(
          tooltip: decreaseTooltip,
          onPressed: value > min
              ? () => onChanged((value - step).clamp(min, max).toDouble())
              : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
          color: tokens.primaryAccent,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 32),
          child: Text(
            AppNumberFormatter.localizeDigits(
              '${value.round()}',
              l10n.localeName,
            ),
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          tooltip: increaseTooltip,
          onPressed: value < max
              ? () => onChanged((value + step).clamp(min, max).toDouble())
              : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
          color: tokens.primaryAccent,
        ),
      ],
    );
  }
}

/// The framed area that shows a live preview.
class ReadingPreviewBox extends StatelessWidget {
  const ReadingPreviewBox({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.preview,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          child,
        ],
      ),
    );
  }
}

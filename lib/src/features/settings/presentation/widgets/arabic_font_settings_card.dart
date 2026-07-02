import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../dua/utils/dua_l10n_helper.dart';
import '../../../dua/presentation/widgets/quran_arabic_text.dart';
import '../../data/text_reading_settings_repository.dart';
import 'settings_section_card.dart';

class ArabicFontSettingsCard extends ConsumerWidget {
  const ArabicFontSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final fontSettingsAsync = ref.watch(arabicFontSettingsProvider);

    return SettingsSectionCard(
      title: l10n.arabicFontSettingsTitle,
      description: l10n.arabicFontSettingsDescription,
      child: fontSettingsAsync.when(
        data: (settings) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Font Size Adjuster
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.fontSize,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        onPressed: () {
                          if (settings.fontSize > 18) {
                            ref
                                .read(arabicFontSettingsRepositoryProvider)
                                .saveArabicFontSettings(
                                  settings.copyWith(
                                    fontSize: settings.fontSize - 2,
                                  ),
                                );
                          }
                        },
                        color: tokens.primaryAccent,
                        tooltip: DuaL10nHelper.decreaseFontSize(context),
                      ),
                      SizedBox(
                        width: 32,
                        child: Text(
                          AppNumberFormatter.localizeDigits(
                            '${settings.fontSize.toInt()}',
                            l10n.localeName,
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        onPressed: () {
                          if (settings.fontSize < 40) {
                            ref
                                .read(arabicFontSettingsRepositoryProvider)
                                .saveArabicFontSettings(
                                  settings.copyWith(
                                    fontSize: settings.fontSize + 2,
                                  ),
                                );
                          }
                        },
                        color: tokens.primaryAccent,
                        tooltip: DuaL10nHelper.increaseFontSize(context),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.md),

              // Script Mode Toggle
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reading Mode',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ArabicScriptMode>(
                      segments: [
                        ButtonSegment(
                          value: ArabicScriptMode.uthmani,
                          label: Text(l10n.arabicScriptUthmani),
                        ),
                        ButtonSegment(
                          value: ArabicScriptMode.indopak,
                          label: Text(l10n.arabicScriptIndoPak),
                        ),
                      ],
                      selected: {settings.scriptMode},
                      onSelectionChanged: (selected) {
                        final mode = selected.first;
                        ref
                            .read(arabicFontSettingsRepositoryProvider)
                            .saveArabicFontSettings(
                              settings.copyWith(
                                scriptMode: mode,
                                fontMode: mode == ArabicScriptMode.indopak
                                    ? ArabicFontMode.noorehuda
                                    : ArabicFontMode.notoNaskh,
                              ),
                            );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.md),

              // Font Family Dropdown
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.fontFamily,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                  DropdownButton<ArabicFontMode>(
                    value: settings.fontMode,
                    items: settings.scriptMode == ArabicScriptMode.indopak
                        ? [
                            DropdownMenuItem(
                              value: ArabicFontMode.noorehuda,
                              child: Text(l10n.arabicFontNooreHuda),
                            ),
                          ]
                        : [
                            DropdownMenuItem(
                              value: ArabicFontMode.notoNaskh,
                              child: Text(l10n.arabicFontNotoNaskh),
                            ),
                            DropdownMenuItem(
                              value: ArabicFontMode.amiriQuran,
                              child: Text(l10n.arabicFontAmiriQuran),
                            ),
                            DropdownMenuItem(
                              value: ArabicFontMode.scheherazade,
                              child: Text(l10n.arabicFontScheherazade),
                            ),
                          ],
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(arabicFontSettingsRepositoryProvider)
                            .saveArabicFontSettings(
                              settings.copyWith(fontMode: value),
                            );
                      }
                    },
                    dropdownColor: tokens.cardBackground,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                    underline: const SizedBox(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // Preview Box
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: tokens.cardBackground,
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  border: Border.all(color: tokens.borderColor),
                ),
                child: Column(
                  children: [
                    Text(
                      l10n.preview,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    QuranArabicText(
                      text: settings.scriptMode == ArabicScriptMode.indopak
                          ? 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ'
                          : 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                      fontSize: settings.fontSize,
                      fontMode: settings.fontMode,
                      color: tokens.textPrimary,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}

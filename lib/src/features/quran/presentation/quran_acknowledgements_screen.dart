import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_links.dart';
import '../data/quran_repository.dart';

/// "কৃতজ্ঞতা": every source of the Quran feature and its terms (quran.md,
/// rule 5). Tanzil's terms ask for its name, a link to tanzil.net and its
/// notice kept with the text; the notice is shown as it stands in the file.
class QuranAcknowledgementsScreen extends ConsumerWidget {
  const QuranAcknowledgementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final notice = ref.watch(quranDataProvider).value?.notice;

    Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: tokens.borderColor),
        ),
        child: Padding(
          padding: EdgeInsets.all(tokens.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...children,
            ],
          ),
        ),
      ),
    );

    Text body(String text) => Text(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: tokens.textSecondary,
        height: 1.5,
      ),
    );

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.quranAcknowledgements),
      ),
      body: ListView(
        padding: EdgeInsets.all(tokens.pagePadding),
        children: [
          section(l10n.quranAckTextTitle, [
            body(l10n.quranAckTextBody),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckDisplayNote),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => openAppLink(context, AppLinks.tanzil),
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(l10n.quranAckOpenTanzil),
            ),
          ]),
          if (notice != null && notice.isNotEmpty)
            section(l10n.quranAckNoticeTitle, [
              SelectableText(
                notice,
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  fontFamily: 'monospace',
                  height: 1.4,
                ),
              ),
            ]),
          section(l10n.quranAckTranslationsTitle, [
            body(l10n.quranAckTranslationZakaria),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckTranslationKhan),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckTranslationMoreBn),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckTranslationSaheeh),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckWordMeanings),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckTafsirIbnKathir),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckTafsirAhsanulBayaan),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckTafsirZakaria),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckTafsirMukhtasar),
          ]),
          section(l10n.quranAckFontsTitle, [
            body(l10n.quranAckFontHafs),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckFontOfl),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckFontNoorehuda),
            const SizedBox(height: AppSpacing.sm),
            body(l10n.quranAckFontKitab),
          ]),
        ],
      ),
    );
  }
}

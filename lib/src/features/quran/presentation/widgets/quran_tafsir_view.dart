import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/reading_settings_cards.dart'
    show readingBanglaStyle;
import '../../data/quran_download_store.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_download.dart';
import '../../domain/quran_translation.dart';
import '../quran_l10n.dart';
import '../quran_downloads_screen.dart';
import 'quran_look.dart';
import 'quran_state_views.dart';
import 'quran_translation_view.dart';

/// The tafsir of the ayah at [index], from the downloaded tafsirs; when
/// none is downloaded, a way to the downloads page.
Future<void> showQuranTafsir({
  required BuildContext context,
  required int index,
  required String title,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _TafsirSheet(index: index, title: title),
  );
}

class _TafsirSheet extends ConsumerStatefulWidget {
  const _TafsirSheet({required this.index, required this.title});

  final int index;
  final String title;

  @override
  ConsumerState<_TafsirSheet> createState() => _TafsirSheetState();
}

class _TafsirSheetState extends ConsumerState<_TafsirSheet> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final reading =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final loaded = ref.watch(quranDownloadsProvider).hasValue;
    final tafsirs = ref.watch(quranDownloadedTafsirsProvider);
    final current =
        tafsirs.where((t) => t.id == _picked).firstOrNull ??
        tafsirs.firstOrNull;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          Text(
            l10n.quranTafsir,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            widget.title,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tokens.quranInk,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (!loaded)
            const SizedBox.shrink()
          else if (current == null)
            QuranStateCard(
              icon: Icons.download_rounded,
              title: l10n.quranTafsirNoneTitle,
              body: l10n.quranTafsirNoneBody,
              actionLabel: l10n.quranDownloads,
              onAction: () {
                Navigator.of(context).pop();
                openQuranDownloads(context);
              },
            )
          else ...[
            if (tafsirs.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final t in tafsirs)
                      ChoiceChip(
                        label: Text(t.name(locale)),
                        selected: t.id == current.id,
                        onSelected: (_) => setState(() => _picked = t.id),
                      ),
                  ],
                ),
              ),
            ...switch (ref.watch(quranDownloadedTextProvider(current.id))) {
              AsyncData(value: final tafsir) => _tafsirBody(
                context,
                tafsir,
                current,
                reading,
                locale,
              ),
              AsyncError() => [
                QuranStateCard(
                  icon: Icons.error_outline_rounded,
                  title: l10n.quranTafsirLoadError,
                  actionLabel: l10n.quranDownloads,
                  onAction: () {
                    Navigator.of(context).pop();
                    openQuranDownloads(context);
                  },
                ),
              ],
              _ => const [
                Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            },
          ],
        ],
      ),
    );
  }

  List<Widget> _tafsirBody(
    BuildContext context,
    QuranTranslation tafsir,
    QuranDownloadItem item,
    ArabicFontSettings reading,
    String locale,
  ) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final group = tafsir.groupAt(widget.index);
    final data = ref.watch(quranDataProvider).value;
    final style = readingBanglaStyle(
      theme.textTheme.bodyLarge,
      reading,
      color: tokens.textPrimary,
    );
    return [
      if (group.first != group.last && data != null)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Text(
            l10n.quranTafsirGroup(
              context.qn(data.refAt(group.first).ayah),
              context.qn(data.refAt(group.last).ayah),
            ),
            style: theme.textTheme.labelLarge?.copyWith(
              color: tokens.quranInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      for (final paragraph in quranParagraphs(tafsir.textAt(widget.index)))
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Text.rich(
            quranRichText(paragraph),
            locale: Locale(item.languageCode),
            style: style,
          ),
        ),
      if (tafsir.footnoteAt(widget.index) case final note?)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Text.rich(
            quranRichText(note),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              height: 1.6,
            ),
          ),
        ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        '${item.name(locale)} · ${item.sourceName}',
        style: theme.textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
      ),
    ];
  }
}

/// A tafsir's text split into its paragraphs (`<p>`, `<br>`, blank
/// lines), so a long one is laid out a paragraph at a time.
List<String> quranParagraphs(String text) => [
  for (final part in text.split(
    RegExp(r'</p>|<p[^>]*>|<br\s*/?>|\n\s*\n', caseSensitive: false),
  ))
    if (part.trim().isNotEmpty) part.trim(),
];

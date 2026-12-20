import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/reading_settings_cards.dart'
    show readingBanglaStyle;
import '../../data/quran_download_store.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_download.dart';
import '../../domain/quran_translation.dart';
import '../quran_l10n.dart';
import '../quran_tafsir_screen.dart';
import 'quran_look.dart';
import 'quran_state_views.dart';
import 'quran_translation_view.dart';

/// Every tafsir the app offers, downloaded or not, in the downloads
/// page's order.
List<QuranDownloadItem> get quranTafsirItems => [
  for (final item in quranDownloads)
    if (item.kind == QuranDownloadKind.tafsir) item,
];

/// The tafsir to show: the one picked last if the app still has it, else
/// the first one on the phone, else the first one there is.
QuranDownloadItem quranCurrentTafsir(WidgetRef ref) {
  final prefs =
      ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
  final downloaded = ref.watch(quranDownloadedTafsirsProvider);
  final items = quranTafsirItems;
  return items.where((t) => t.id == prefs.tafsirId).firstOrNull ??
      downloaded.firstOrNull ??
      items.first;
}

/// Remembers [item] as the tafsir to open, and downloads it if it is not
/// on the phone yet.
Future<void> quranPickTafsir(WidgetRef ref, QuranDownloadItem item) async {
  final prefs =
      ref.read(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
  final store = ref.read(quranReaderStoreProvider);
  final status = ref.read(quranDownloadsProvider).value?[item.id];
  await store.savePrefs(prefs.copyWith(tafsirId: item.id));
  if (status is QuranNotDownloaded) {
    await ref.read(quranDownloadsProvider.notifier).download(item);
  }
}

/// "৪.০ MB".
String quranTafsirSize(BuildContext context, QuranDownloadItem item) {
  final l10n = AppLocalizations.of(context);
  return l10n.quranDownloadSize(
    AppNumberFormatter.localizeDigits(
      (item.bytes / (1024 * 1024)).toStringAsFixed(1),
      Localizations.localeOf(context).languageCode,
    ),
  );
}

/// The tafsir's book, author and source, as the credits page has them.
String? quranTafsirAbout(AppLocalizations l10n, String id) => switch (id) {
  'bn_tafseer_ibn_kathir' => l10n.quranAckTafsirIbnKathir,
  'bn_tafsir_ahsanul_bayaan' => l10n.quranAckTafsirAhsanulBayaan,
  'bn_tafsir_abu_bakr_zakaria' => l10n.quranAckTafsirZakaria,
  'bengali_mokhtasar' => l10n.quranAckTafsirMukhtasar,
  _ => null,
};

/// "তাফসীর মুখতাসার · সংস্করণ ১.০.০ · Source: QuranEnc.com", or the book
/// and where the file came from.
String quranTafsirCredit(
  BuildContext context,
  QuranDownloadItem item, {
  QuranTranslation? loaded,
}) {
  if (isQuranEncSource(item.info)) {
    return quranTranslationCredit(context, item.info, version: loaded?.version);
  }
  final locale = Localizations.localeOf(context).languageCode;
  return '${item.name(locale)} · ${item.sourceName}';
}

/// The box that picks the tafsir: "তাফসীর নির্বাচন" over the book's name,
/// a list with a tick for the downloaded ones and the size of the others.
class QuranTafsirPicker extends ConsumerWidget {
  const QuranTafsirPicker({this.compact = false, super.key});

  /// Only the name, no "তাফসীর নির্বাচন" over it.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final current = quranCurrentTafsir(ref);
    return Semantics(
      button: true,
      label: '${l10n.quranTafsirPick}: ${current.name(locale)}',
      excludeSemantics: true,
      child: Material(
        color: tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: tokens.quranInk.withValues(alpha: 0.5)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => _showTafsirList(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(Icons.auto_stories_outlined, color: tokens.quranInk),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!compact)
                        Text(
                          l10n.quranTafsirPick,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: tokens.quranInk,
                          ),
                        ),
                      Text(
                        current.name(locale),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.expand_more_rounded, color: tokens.quranInk),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showTafsirList(BuildContext context) {
    return showAppBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _TafsirList(),
    );
  }
}

class _TafsirList extends ConsumerWidget {
  const _TafsirList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final states = ref.watch(quranDownloadsProvider).value ?? const {};
    final current = quranCurrentTafsir(ref);
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Text(
              l10n.quranTafsirPick,
              style: theme.textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final item in quranTafsirItems)
            ListTile(
              selected: item.id == current.id,
              selectedColor: tokens.quranInk,
              leading: Icon(
                Icons.menu_book_outlined,
                color: item.id == current.id
                    ? tokens.quranInk
                    : tokens.textSecondary,
              ),
              title: Text(item.name(locale)),
              subtitle: Text(item.sourceName),
              trailing: switch (states[item.id]) {
                QuranDownloaded() => Icon(
                  Icons.check_circle_rounded,
                  color: tokens.success,
                ),
                QuranDownloading(:final progress) => SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 3,
                    color: tokens.quranAccent,
                  ),
                ),
                _ => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      quranTafsirSize(context, item),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(Icons.download_rounded, color: tokens.quranInk),
                  ],
                ),
              },
              onTap: () {
                Navigator.of(context).pop();
                quranPickTafsir(ref, item);
              },
            ),
        ],
      ),
    );
  }
}

/// What the tafsir part shows for [item] when it is not readable yet: a
/// download button, its progress, or why it failed.
class QuranTafsirNotReady extends ConsumerWidget {
  const QuranTafsirNotReady({required this.item, super.key});

  final QuranDownloadItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final status = ref.watch(quranDownloadsProvider).value?[item.id];
    if (status is QuranDownloading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.quranDownloading(
                context.qn((status.progress * 100).round()),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            LinearProgressIndicator(
              value: status.progress,
              minHeight: 4,
              color: tokens.quranAccent,
              backgroundColor: tokens.borderColor,
            ),
          ],
        ),
      );
    }
    final failure = switch (status) {
      QuranNotDownloaded(:final failure?) => switch (failure) {
        'offline' => l10n.quranDownloadFailedOffline,
        'damaged' => l10n.quranDownloadFailedDamaged,
        _ => l10n.quranDownloadFailedServer,
      },
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            item.name(locale),
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            failure ?? l10n.quranTafsirNotDownloadedBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: failure == null
                  ? tokens.textSecondary
                  : tokens.dangerColor,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: status == null ? null : () => quranPickTafsir(ref, item),
            icon: const Icon(Icons.download_rounded),
            label: Text(
              failure == null
                  ? l10n.quranTafsirDownloadAndOpen(
                      quranTafsirSize(context, item),
                    )
                  : l10n.quranTryAgain,
            ),
          ),
        ],
      ),
    );
  }
}

/// The tafsir's text style: the reader's tafsir size and line height,
/// else the app's Bangla reading style.
TextStyle? quranTafsirStyle(BuildContext context, WidgetRef ref) {
  final tokens = context.tokens;
  final theme = Theme.of(context);
  final reading =
      ref.watch(arabicFontSettingsProvider).value ??
      ArabicFontSettings.defaults;
  final prefs = ref.watch(quranReaderPrefsProvider).value;
  final base = readingBanglaStyle(
    theme.textTheme.bodyLarge,
    reading,
    color: tokens.textPrimary,
  );
  return base?.copyWith(
    fontSize: prefs?.tafsirSize,
    height: prefs?.tafsirLineHeight,
  );
}

/// Whether [text] is mostly Arabic letters (a quoted ayah or hadith).
bool quranIsMostlyArabic(String text) {
  final plain = text.replaceAll(RegExp(r'<[^>]+>'), '');
  var arabic = 0;
  var letters = 0;
  for (final c in plain.runes) {
    final isArabic = c >= 0x0600 && c <= 0x06FF;
    final isBangla = c >= 0x0980 && c <= 0x09FF;
    final isLatin = (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A);
    if (isArabic) arabic++;
    if (isArabic || isBangla || isLatin) letters++;
  }
  return letters > 0 && arabic / letters > 0.6;
}

/// One paragraph of a tafsir: a Bangla one as it is; a mostly Arabic one
/// right to left, in the Quran's font.
class QuranTafsirParagraph extends StatelessWidget {
  const QuranTafsirParagraph({
    required this.text,
    required this.languageCode,
    required this.style,
    super.key,
  });

  final String text;
  final String languageCode;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (quranIsMostlyArabic(text)) {
      return Text.rich(
        quranRichText(text),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.start,
        locale: const Locale('ar'),
        style: style?.copyWith(
          fontFamily: 'Hafs',
          fontFamilyFallback: const ['NotoNaskhArabic'],
          fontSize: (style?.fontSize ?? 16) * 1.25,
          height: 1.9,
        ),
      );
    }
    return Text.rich(
      quranRichText(text),
      locale: Locale(languageCode),
      style: style,
    );
  }
}

/// The tafsir of the ayah at [index] in a sheet: the book (pick another,
/// or download it here), the first paragraphs, and the full reader by a
/// button or by dragging the sheet up.
Future<void> showQuranTafsir({
  required BuildContext context,
  required int index,
  required String title,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _TafsirSheet(
      index: index,
      title: title,
      onOpenFull: () => navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => QuranTafsirScreen(index: index),
        ),
      ),
    ),
  );
}

/// How much of a tafsir the sheet shows before "সম্পূর্ণ তাফসীর পড়ুন".
const _previewChars = 700;

class _TafsirSheet extends ConsumerStatefulWidget {
  const _TafsirSheet({
    required this.index,
    required this.title,
    required this.onOpenFull,
  });

  final int index;
  final String title;
  final VoidCallback onOpenFull;

  @override
  ConsumerState<_TafsirSheet> createState() => _TafsirSheetState();
}

class _TafsirSheetState extends ConsumerState<_TafsirSheet> {
  bool _opening = false;

  void _openFull() {
    if (_opening) return;
    _opening = true;
    Navigator.of(context).pop();
    widget.onOpenFull();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    final loaded = ref.watch(quranDownloadsProvider).hasValue;
    final current = quranCurrentTafsir(ref);
    final status = ref.watch(quranDownloadsProvider).value?[current.id];
    final text = status is QuranDownloaded
        ? ref.watch(quranDownloadedTextProvider(current.id))
        : null;
    final style = quranTafsirStyle(context, ref);
    final subtitle = data == null
        ? widget.title
        : '${context.surahName(data.refAt(widget.index).surah)} • '
              '${l10n.quranAyahN(context.qn(data.refAt(widget.index).ayah))}';

    var hasMore = false;
    final body = <Widget>[];
    if (!loaded) {
      body.add(const SizedBox(height: AppSpacing.xl));
    } else if (text == null) {
      body.add(QuranTafsirNotReady(item: current));
    } else {
      switch (text) {
        case AsyncData(value: final tafsir):
          final group = tafsir.groupAt(widget.index);
          if (group.first != group.last && data != null) {
            body.add(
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
            );
          }
          final paragraphs = quranParagraphs(tafsir.textAt(widget.index));
          var chars = 0;
          for (final p in paragraphs) {
            if (chars > 0 && chars + p.length > _previewChars) {
              hasMore = true;
              break;
            }
            chars += p.length;
            body.add(
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: QuranTafsirParagraph(
                  text: p,
                  languageCode: current.languageCode,
                  style: style,
                ),
              ),
            );
          }
          if (tafsir.footnoteAt(widget.index) != null) hasMore = true;
          body.insert(
            0,
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                quranTafsirCredit(context, current, loaded: tafsir),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        case AsyncError():
          body.add(
            QuranStateCard(
              icon: Icons.error_outline_rounded,
              title: l10n.quranTafsirLoadError,
            ),
          );
        default:
          body.add(
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
      }
    }

    return NotificationListener<DraggableScrollableNotification>(
      onNotification: (n) {
        if (hasMore && n.extent >= n.maxExtent - 0.01) _openFull();
        return false;
      },
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.3,
        maxChildSize: 0.95,
        builder: (context, controller) => Column(
          children: [
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: tokens.quranSoft,
                          borderRadius: BorderRadius.circular(AppRadius.lg + 4),
                        ),
                        child: Icon(
                          Icons.menu_book_outlined,
                          color: tokens.quranInk,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.quranTafsir,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.close,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: tokens.quranInk),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const QuranTafsirPicker(),
                  const SizedBox(height: AppSpacing.md),
                  Divider(color: tokens.borderColor, height: 1),
                  const SizedBox(height: AppSpacing.md),
                  ...body,
                ],
              ),
            ),
            if (hasMore)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.quranAccent,
                        foregroundColor: tokens.quranOnAccent,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: _openFull,
                      icon: const Icon(Icons.open_in_full_rounded),
                      label: Text(l10n.quranTafsirReadFull),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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

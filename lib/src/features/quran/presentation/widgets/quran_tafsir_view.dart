import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_links.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/reading_settings_cards.dart'
    show readingBanglaStyle;
import '../../data/quran_download_store.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_display.dart';
import '../../domain/quran_download.dart';
import '../../domain/quran_translation.dart';
import '../quran_l10n.dart';
import '../quran_tafsir_screen.dart';
import 'quran_ayah_view.dart';
import 'quran_footnote_view.dart';
import 'quran_look.dart';
import 'quran_translation_view.dart';

/// Every tafsir the app offers, downloaded or not, in the downloads
/// page's order.
List<QuranDownloadItem> get quranTafsirItems => [
  for (final item in quranDownloads)
    if (item.kind == QuranDownloadKind.tafsir) item,
];

/// The tafsir to show: the one picked last if it is on the phone (or on
/// its way), else the first one on the phone, else the one picked, else
/// the first one there is.
QuranDownloadItem quranCurrentTafsir(WidgetRef ref) {
  final prefs =
      ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
  final downloaded = ref.watch(quranDownloadedTafsirsProvider);
  final items = quranTafsirItems;
  final states = ref.watch(quranDownloadsProvider).value ?? const {};
  final picked = items.where((t) => t.id == prefs.tafsirId).firstOrNull;
  final pickedStatus = picked == null ? null : states[picked.id];
  if (picked != null &&
      (pickedStatus is QuranDownloaded || pickedStatus is QuranDownloading)) {
    return picked;
  }
  return downloaded.firstOrNull ?? picked ?? items.first;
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

/// The box that names the tafsir being read, with a ⌄: a tap opens the
/// list of tafsirs (in the same sheet).
class QuranTafsirPicker extends ConsumerWidget {
  const QuranTafsirPicker({required this.onTap, super.key});

  final VoidCallback onTap;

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
        color: tokens.quranSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: tokens.quranAccent.withValues(alpha: 0.4)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(Icons.menu_book_outlined, color: tokens.quranInk),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      current.name(locale),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.expand_more_rounded, color: tokens.quranInk),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The text style of long reading text (a tafsir, a translator's notes):
/// the reader's own size and line spacing for it, else the app's Bangla
/// reading size with roomy lines, in regular weight ("সহজে পড়ার মোড"
/// keeps its bold).
TextStyle? quranLongTextStyle(BuildContext context, WidgetRef ref) {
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
  // The app's body text is bold; long reading reads easier in regular
  // weight, except in "সহজে পড়ার মোড", which asks for bold.
  return base?.copyWith(
    fontSize: prefs?.tafsirSize,
    height: prefs?.tafsirLineHeight ?? 1.75,
    fontWeight: reading.effective.easyMode ? FontWeight.w600 : FontWeight.w400,
  );
}

/// The old name of [quranLongTextStyle].
TextStyle? quranTafsirStyle(BuildContext context, WidgetRef ref) =>
    quranLongTextStyle(context, ref);

/// The size and line spacing of tafsirs and notes, in a sheet.
Future<void> showQuranLongTextSettings(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => const QuranLongTextSettings(),
  );
}

/// The size and line spacing of tafsirs and notes (the reader's own; the
/// app's "লেখা ও পড়া" stays as it is).
class QuranLongTextSettings extends ConsumerWidget {
  const QuranLongTextSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final store = ref.read(quranReaderStoreProvider);
    final style = quranLongTextStyle(context, ref);
    final size = (style?.fontSize ?? 16).clamp(13.0, 30.0).toDouble();
    final height = (style?.height ?? 1.75)
        .clamp(
          QuranReaderPrefs.minTafsirLineHeight,
          QuranReaderPrefs.maxTafsirLineHeight,
        )
        .toDouble();
    final labelStyle = theme.textTheme.titleSmall?.copyWith(
      color: tokens.textSecondary,
      fontWeight: FontWeight.w600,
    );
    String n(double v, int digits) =>
        AppNumberFormatter.localizeDigits(v.toStringAsFixed(digits), locale);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.quranLongTextSettings,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Text(l10n.quranTextSize, style: labelStyle),
              const Spacer(),
              Text(n(size, 0), style: labelStyle),
            ],
          ),
          Slider(
            value: size,
            min: 13,
            max: 30,
            divisions: 17,
            activeColor: tokens.quranAccent,
            inactiveColor: tokens.borderColor,
            onChanged: (v) => store.savePrefs(prefs.copyWith(tafsirSize: v)),
          ),
          Row(
            children: [
              Text(l10n.quranLineSpacing, style: labelStyle),
              const Spacer(),
              Text(n(height, 1), style: labelStyle),
            ],
          ),
          Slider(
            value: height,
            min: QuranReaderPrefs.minTafsirLineHeight,
            max: QuranReaderPrefs.maxTafsirLineHeight,
            divisions: 11,
            activeColor: tokens.quranAccent,
            inactiveColor: tokens.borderColor,
            onChanged: (v) =>
                store.savePrefs(prefs.copyWith(tafsirLineHeight: v)),
          ),
          if (prefs.tafsirSize != null || prefs.tafsirLineHeight != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => store.savePrefs(
                  prefs.without(const ['tafsir_size', 'tafsir_line_height']),
                ),
                child: Text(l10n.quranResetDefault),
              ),
            ),
        ],
      ),
    );
  }
}

/// Makes [item] the tafsir to read (it is on the phone).
Future<void> quranSelectTafsir(WidgetRef ref, QuranDownloadItem item) async {
  final prefs =
      ref.read(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
  if (prefs.tafsirId == item.id) return;
  await ref
      .read(quranReaderStoreProvider)
      .savePrefs(prefs.copyWith(tafsirId: item.id));
}

/// The list of tafsirs (screen "তাফসীর নির্বাচন"): those on the phone (a
/// tap reads it at once; ⋮ for its details or to delete it), then those to
/// download, each with its size, progress and cancel, a failure and a
/// retry, or a note that the internet is needed. The list comes from the
/// app's tafsirs; nothing here is made up.
class QuranTafsirSelectView extends ConsumerWidget {
  const QuranTafsirSelectView({
    required this.onPicked,
    required this.onInfo,
    super.key,
  });

  /// A tafsir on the phone was tapped (it is already the one to read).
  final VoidCallback onPicked;

  /// ⋮ › details of a tafsir.
  final ValueChanged<QuranDownloadItem> onInfo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final states = ref.watch(quranDownloadsProvider).value ?? const {};
    final online = ref.watch(quranOnlineProvider).value ?? true;
    final current = quranCurrentTafsir(ref);
    final downloaded = [
      for (final item in quranTafsirItems)
        if (states[item.id] is QuranDownloaded) item,
    ];
    final others = [
      for (final item in quranTafsirItems)
        if (states[item.id] is! QuranDownloaded) item,
    ];
    final heading = theme.textTheme.titleMedium?.copyWith(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w700,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.quranTafsirDownloadedSection, style: heading),
        const SizedBox(height: AppSpacing.sm),
        if (downloaded.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              l10n.quranTafsirNoneBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        for (final item in downloaded)
          _TafsirRow(
            item: item,
            selected: item.id == current.id,
            subtitle: [
              quranLanguageName(l10n, item.languageCode),
              item.id == current.id
                  ? l10n.quranTafsirSelected
                  : l10n.quranTafsirOffline,
            ].join(' • '),
            onTap: () async {
              await quranSelectTafsir(ref, item);
              onPicked();
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.id == current.id)
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: tokens.quranAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: tokens.quranOnAccent,
                    ),
                  ),
                _TafsirMenu(item: item, onInfo: () => onInfo(item)),
              ],
            ),
          ),
        if (others.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(color: tokens.dividerColor, height: 1),
          ),
          Text(l10n.quranTafsirDownloadSection, style: heading),
          const SizedBox(height: AppSpacing.sm),
          for (final item in others)
            _DownloadRow(item: item, status: states[item.id], online: online),
        ],
      ],
    );
  }
}

/// One tafsir in the list: a book, its name and a line under it.
class _TafsirRow extends StatelessWidget {
  const _TafsirRow({
    required this.item,
    required this.subtitle,
    required this.trailing,
    this.selected = false,
    this.onTap,
    this.subtitleColor,
    this.below,
  });

  final QuranDownloadItem item;
  final String subtitle;
  final Widget trailing;
  final bool selected;
  final VoidCallback? onTap;
  final Color? subtitleColor;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        color: selected
            ? tokens.quranSoft
            : tokens.quranSoft.withValues(alpha: 0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: selected
              ? BorderSide(color: tokens.quranAccent.withValues(alpha: 0.35))
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  color: tokens.quranInk,
                  size: 28,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name(locale),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: subtitleColor ?? tokens.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      if (below != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        below!,
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ⋮ on a downloaded tafsir: its details, or delete it (asked first).
class _TafsirMenu extends ConsumerWidget {
  const _TafsirMenu({required this.item, required this.onInfo});

  final QuranDownloadItem item;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final locale = Localizations.localeOf(context).languageCode;
    return PopupMenuButton<String>(
      tooltip: l10n.quranMore,
      icon: Icon(Icons.more_vert_rounded, color: tokens.quranInk),
      onSelected: (value) async {
        if (value == 'info') {
          onInfo();
          return;
        }
        final yes = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.quranDownloadDeleteTitle(item.name(locale))),
            content: Text(l10n.quranDownloadDeleteBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: TextButton.styleFrom(
                  foregroundColor: tokens.dangerColor,
                ),
                child: Text(l10n.quranDownloadDelete),
              ),
            ],
          ),
        );
        if (yes == true) {
          await ref.read(quranDownloadsProvider.notifier).delete(item);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'info',
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: tokens.quranInk),
              const SizedBox(width: AppSpacing.md),
              Flexible(child: Text(l10n.quranTafsirAboutSource)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline_rounded, color: tokens.dangerColor),
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Text(
                  l10n.quranTafsirDeleteDownload,
                  style: TextStyle(color: tokens.dangerColor),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A tafsir not on the phone: its size and a download button; while it
/// comes, its progress and a cancel; after a failure, why and a retry;
/// with no internet, that it is needed.
class _DownloadRow extends ConsumerWidget {
  const _DownloadRow({
    required this.item,
    required this.status,
    required this.online,
  });

  final QuranDownloadItem item;
  final QuranDownloadStatus? status;
  final bool online;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final language = quranLanguageName(l10n, item.languageCode);
    final downloads = ref.read(quranDownloadsProvider.notifier);
    void start() => downloads.download(item);
    final status = this.status;
    if (status is QuranDownloading) {
      return _TafsirRow(
        item: item,
        subtitle: l10n.quranTafsirDownloadingShort(
          context.qn((status.progress * 100).round()),
        ),
        below: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: status.progress,
            minHeight: 6,
            color: tokens.quranAccent,
            backgroundColor: tokens.quranSoft,
          ),
        ),
        trailing: IconButton(
          tooltip: l10n.cancel,
          onPressed: () => downloads.cancel(item),
          icon: Icon(Icons.cancel_outlined, color: tokens.quranInk),
        ),
      );
    }
    final failure = status is QuranNotDownloaded ? status.failure : null;
    if (failure != null && online) {
      return _TafsirRow(
        item: item,
        subtitle: switch (failure) {
          'offline' => l10n.quranDownloadFailedOffline,
          'damaged' => l10n.quranDownloadFailedDamaged,
          _ => l10n.quranDownloadFailedServer,
        },
        subtitleColor: tokens.dangerColor,
        onTap: start,
        trailing: TextButton(
          onPressed: start,
          style: TextButton.styleFrom(foregroundColor: tokens.quranInk),
          child: Text(l10n.quranTryAgain),
        ),
      );
    }
    if (!online) {
      return _TafsirRow(
        item: item,
        subtitle: '$language • ${l10n.quranNeedInternet}',
        trailing: Icon(Icons.cloud_off_rounded, color: tokens.textMuted),
      );
    }
    return _TafsirRow(
      item: item,
      subtitle: '$language • ${quranTafsirSize(context, item)}',
      onTap: status == null ? null : start,
      trailing: IconButton(
        tooltip: l10n.quranDownload,
        onPressed: status == null ? null : start,
        style: IconButton.styleFrom(backgroundColor: tokens.quranSoft),
        icon: Icon(Icons.download_rounded, color: tokens.quranInk),
      ),
    );
  }
}

/// A tafsir's details: the book, its author and what it is, the language,
/// version and source, and its source's page.
class QuranTafsirInfoView extends ConsumerWidget {
  const QuranTafsirInfoView({required this.item, super.key});

  final QuranDownloadItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final status = ref.watch(quranDownloadsProvider).value?[item.id];
    final loaded = status is QuranDownloaded
        ? ref.watch(quranDownloadedTextProvider(item.id)).value
        : null;
    final version = (loaded?.version ?? item.version).trim();
    final about = quranTafsirAbout(l10n, item.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuranInfoRow(
          label: l10n.quranTafsir,
          value: item.name(locale),
          stacked: true,
        ),
        if (about != null)
          QuranInfoRow(
            label: l10n.quranInfoAuthorSource,
            value: about,
            stacked: true,
          ),
        QuranInfoRow(
          label: l10n.quranInfoLanguage,
          value: quranLanguageName(l10n, item.languageCode),
        ),
        if (version.isNotEmpty)
          QuranInfoRow(
            label: l10n.quranInfoVersion,
            value: AppNumberFormatter.localizeDigits(version, locale),
          ),
        QuranInfoRow(
          label: l10n.quranInfoSource,
          value: quranSourceLabel(item.info),
        ),
      ],
    );
  }
}

/// Which part of the tafsir sheet shows.
enum _TafsirView { preview, select, info }

/// The tafsir of the ayah at [index] in a sheet (60–70% of the screen):
/// the book (tap for the list, in the same sheet), the ayah, the first
/// lines of the tafsir as its source writes them, and "সম্পূর্ণ তাফসীর
/// পড়ুন" for the whole of it on its own page (back returns here). With no
/// tafsir on the phone yet, the sheet opens at the list.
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
    builder: (_) => QuranTafsirPanel(index: index),
  );
}

/// Only the list of tafsirs, in a sheet (from the full tafsir page): a
/// tap on a downloaded one reads it and closes the sheet; the ayah stays.
Future<void> showQuranTafsirSelect({
  required BuildContext context,
  required int index,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => QuranTafsirPanel(index: index, selectOnly: true),
  );
}

/// The tafsir sheet's content: the preview, the list of tafsirs or one
/// tafsir's details, one at a time in the same sheet (no sheet opens over
/// another).
class QuranTafsirPanel extends ConsumerStatefulWidget {
  const QuranTafsirPanel({
    required this.index,
    this.selectOnly = false,
    super.key,
  });

  final int index;
  final bool selectOnly;

  @override
  ConsumerState<QuranTafsirPanel> createState() => _QuranTafsirPanelState();
}

class _QuranTafsirPanelState extends ConsumerState<QuranTafsirPanel> {
  late int _index = widget.index;
  _TafsirView? _view;
  QuranDownloadItem? _infoItem;
  bool _ayahOpen = false;
  bool _hasMore = false;
  bool _opening = false;

  _TafsirView _startView() {
    if (widget.selectOnly) return _TafsirView.select;
    final states = ref.read(quranDownloadsProvider).value;
    if (states == null) return _TafsirView.preview;
    final current = quranCurrentTafsir(ref);
    final none =
        !states.values.any((s) => s is QuranDownloaded) &&
        states[current.id] is! QuranDownloading;
    return none ? _TafsirView.select : _TafsirView.preview;
  }

  void _back() {
    setState(() {
      _view = _view == _TafsirView.info
          ? _TafsirView.select
          : _TafsirView.preview;
    });
  }

  void _picked() {
    if (widget.selectOnly) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _view = _TafsirView.preview);
  }

  Future<void> _openFull() async {
    if (_opening) return;
    _opening = true;
    final index = await Navigator.of(context, rootNavigator: true).push<int>(
      MaterialPageRoute(builder: (_) => QuranTafsirScreen(index: _index)),
    );
    _opening = false;
    if (index != null && mounted && index != _index) {
      setState(() {
        _index = index;
        _ayahOpen = false;
      });
    }
  }

  void _setHasMore(bool value) {
    if (value == _hasMore) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _hasMore != value) setState(() => _hasMore = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final loaded = ref.watch(quranDownloadsProvider).hasValue;
    final view = _view ??= loaded ? _startView() : null;
    final subtitle = quranAyahSubtitle(context, ref, _index);

    if (view == null) {
      return QuranSheetFrame(
        header: [
          QuranSheetHeader(
            icon: Icons.menu_book_outlined,
            title: l10n.quranTafsir,
            subtitle: subtitle,
          ),
        ],
        body: const [
          Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }

    if (view == _TafsirView.select) {
      return QuranSheetFrame(
        maxFraction: 0.8,
        header: [
          QuranSheetHeader(
            icon: Icons.menu_book_outlined,
            title: l10n.quranTafsirPick,
            subtitle: subtitle,
            onBack:
                widget.selectOnly ||
                    !ref.watch(quranDownloadedTafsirsProvider).isNotEmpty
                ? null
                : _back,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        body: [
          QuranTafsirSelectView(
            onPicked: _picked,
            onInfo: (item) => setState(() {
              _infoItem = item;
              _view = _TafsirView.info;
            }),
          ),
        ],
      );
    }

    if (view == _TafsirView.info && _infoItem != null) {
      final item = _infoItem!;
      return QuranSheetFrame(
        maxFraction: 0.8,
        header: [
          QuranSheetHeader(
            icon: Icons.info_outline_rounded,
            title: l10n.quranTafsirAboutSource,
            subtitle: subtitle,
            onBack: _back,
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(color: tokens.dividerColor, height: 1),
        ],
        body: [QuranTafsirInfoView(item: item)],
        footer: QuranSheetButton(
          label: l10n.quranOpenSource,
          icon: Icons.open_in_new_rounded,
          iconAfter: true,
          onPressed: () => openAppLink(context, item.sourceUrl),
        ),
      );
    }

    return QuranSheetFrame(
      maxFraction: 0.7,
      header: [
        QuranSheetHeader(
          icon: Icons.menu_book_outlined,
          title: l10n.quranTafsir,
          subtitle: subtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        QuranTafsirPicker(
          onTap: () => setState(() => _view = _TafsirView.select),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      body: [
        _PreviewAyah(
          index: _index,
          open: _ayahOpen,
          onToggle: () => setState(() => _ayahOpen = !_ayahOpen),
        ),
        const SizedBox(height: AppSpacing.md),
        Divider(color: tokens.dividerColor, height: 1),
        const SizedBox(height: AppSpacing.md),
        _PreviewText(index: _index, onHasMore: _setHasMore),
      ],
      footer: _hasMore
          ? QuranSheetButton(
              label: l10n.quranTafsirReadFull,
              icon: Icons.chevron_right_rounded,
              iconAfter: true,
              onPressed: _openFull,
            )
          : null,
    );
  }
}

/// The ayah in the preview: whole when short, else two lines and a tap
/// to open the rest.
class _PreviewAyah extends ConsumerWidget {
  const _PreviewAyah({
    required this.index,
    required this.open,
    required this.onToggle,
  });

  final int index;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final data = ref.watch(quranDataProvider).value;
    if (data == null) return const SizedBox.shrink();
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final look = QuranTextLook(
      font: prefs.effectiveFont,
      fontSize: (prefs.fontSizeOr(app) * 0.8).clamp(20.0, 34.0),
      lineHeight: prefs.lineHeightOr(app),
    );
    final text = look.display(ayahDisplayParts(data, index).body);
    final style = look.style(tokens.textPrimary);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.rtl,
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 2,
        )..layout(maxWidth: constraints.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        final body = Text(
          text,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.start,
          locale: const Locale('ar'),
          maxLines: long && !open ? 2 : null,
          overflow: long && !open ? TextOverflow.ellipsis : null,
          style: style,
        );
        if (!long) return SizedBox(width: double.infinity, child: body);
        return InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              body,
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Icon(
                  open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  color: tokens.quranInk,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// How many lines of the tafsir the preview shows.
const quranTafsirPreviewLines = 8;

/// The first lines of the tafsir as its source writes them (no summary),
/// with its source above; tells whether there is more to read.
class _PreviewText extends ConsumerWidget {
  const _PreviewText({required this.index, required this.onHasMore});

  final int index;
  final ValueChanged<bool> onHasMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    final current = quranCurrentTafsir(ref);
    final status = ref.watch(quranDownloadsProvider).value?[current.id];
    final text = status is QuranDownloaded
        ? ref.watch(quranDownloadedTextProvider(current.id))
        : null;
    if (text == null) {
      onHasMore(false);
      return QuranTafsirNotReady(item: current);
    }
    switch (text) {
      case AsyncData(value: final tafsir):
        final group = tafsir.groupAt(index);
        final paragraphs = quranParagraphs(tafsir.textAt(index));
        final style = quranLongTextStyle(context, ref);
        final source = Text(
          quranTafsirCredit(context, current, loaded: tafsir),
          style: theme.textTheme.labelMedium?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w400,
          ),
        );
        final span = TextSpan(
          children: [
            for (var i = 0; i < paragraphs.length; i++) ...[
              if (i > 0) const TextSpan(text: '\n'),
              quranRichText(paragraphs[i]),
            ],
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (group.first != group.last && data != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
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
            source,
            const SizedBox(height: AppSpacing.sm),
            LayoutBuilder(
              builder: (context, constraints) {
                final painter = TextPainter(
                  text: TextSpan(style: style, children: [span]),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                  locale: Locale(current.languageCode),
                  maxLines: quranTafsirPreviewLines,
                )..layout(maxWidth: constraints.maxWidth);
                final cut = painter.didExceedMaxLines;
                painter.dispose();
                onHasMore(cut || tafsir.footnoteAt(index) != null);
                return Text.rich(
                  span,
                  locale: Locale(current.languageCode),
                  maxLines: quranTafsirPreviewLines,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                );
              },
            ),
          ],
        );
      case AsyncError():
        onHasMore(false);
        return Text(
          l10n.quranTafsirLoadError,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
          ),
        );
      default:
        return const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        );
    }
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

/// A tafsir's text split into its paragraphs (`<p>`, `<br>`, blank
/// lines), so a long one is laid out a paragraph at a time.
List<String> quranParagraphs(String text) => [
  for (final part in text.split(
    RegExp(r'</p>|<p[^>]*>|<br\s*/?>|\n\s*\n', caseSensitive: false),
  ))
    if (part.trim().isNotEmpty) part.trim(),
];

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/feedback/premium_error_card.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import 'quran_l10n.dart';
import 'quran_reader_screen.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_sheets.dart';
import 'widgets/quran_keep_awake.dart';

/// Opens page mode at [page]. From the reader, pass [fromReader]: going
/// back to ayah-by-ayah reading then returns the page's first ayah to it
/// instead of opening a second reader.
Future<QuranRef?> openQuranPages(
  BuildContext context,
  int page, {
  bool fromReader = false,
}) {
  return Navigator.of(context, rootNavigator: true).push<QuranRef>(
    MaterialPageRoute<QuranRef>(
      builder: (_) => QuranPageScreen(page: page, fromReader: fromReader),
    ),
  );
}

/// Page mode (the owner, 2026-12-18: text first, the exact printed page
/// later as an optional download): the Madani mushaf's 604 pages, each
/// page's ayahs as one flowing block in the chosen font. The page breaks
/// are the mushaf's; the lines inside are not. Pages turn as in an Arabic
/// book: the next page comes from the left (swipe right).
class QuranPageScreen extends ConsumerStatefulWidget {
  const QuranPageScreen({
    required this.page,
    this.fromReader = false,
    super.key,
  });

  final int page;
  final bool fromReader;

  @override
  ConsumerState<QuranPageScreen> createState() => _QuranPageScreenState();
}

class _QuranPageScreenState extends ConsumerState<QuranPageScreen>
    with WidgetsBindingObserver {
  PageController? _pages;
  final _current = ValueNotifier<int>(1);
  Timer? _saveTimer;
  int? _lastSaved;
  QuranData? _data;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    _saveNow();
    _pages?.dispose();
    _current.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saveNow();
    }
  }

  void _init(QuranData data) {
    if (_pages != null) return;
    _data = data;
    final page = widget.page.clamp(1, data.pages);
    _current.value = page;
    _pages = PageController(initialPage: page - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleSave());
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 3), _saveNow);
  }

  /// A page read counts as "continue reading" at its first ayah.
  void _saveNow() {
    final data = _data;
    if (data == null) return;
    final page = _current.value;
    if (page == _lastSaved) return;
    _lastSaved = page;
    unawaited(
      ref
          .read(quranReaderStoreProvider)
          .saveLastRead(data.pageStart(page), page: page),
    );
  }

  void _jumpTo(int page) {
    final data = _data;
    if (data == null) return;
    _pages?.jumpToPage(page.clamp(1, data.pages) - 1);
  }

  void _toAyahReading(QuranData data) {
    final start = data.pageStart(_current.value);
    if (widget.fromReader) {
      Navigator.of(context).pop(start);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => QuranReaderScreen(start: start),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      QuranKeepAwake(child: _buildPage(context));

  Widget _buildPage(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final dataAsync = ref.watch(quranDataProvider);
    final data = dataAsync.value;
    if (data == null) {
      return Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(backgroundColor: tokens.pageBackground),
        body: dataAsync.hasError
            ? Padding(
                padding: EdgeInsets.all(tokens.pagePadding),
                child: PremiumErrorCard(message: l10n.quranLoadError),
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }
    _init(data);

    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final look = QuranTextLook(
      font: prefs.effectiveFont,
      fontSize: prefs.fontSizeOr(app),
      lineHeight: app.effective.lineHeight < 2.0
          ? 2.0
          : app.effective.lineHeight,
    );

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: ValueListenableBuilder<int>(
          valueListenable: _current,
          builder: (context, page, _) {
            final first = data.pageIndexes(page).first;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.quranSurahName(
                    context.surahName(data.surahAt(first).number),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.quranJuzPage(
                    context.qn(data.juzAt(first)),
                    context.qn(page),
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: l10n.quranAyahByAyah,
            icon: const Icon(Icons.view_stream_outlined),
            onPressed: () => _toAyahReading(data),
          ),
          IconButton(
            tooltip: l10n.quranGoToPage,
            icon: const Icon(Icons.find_in_page_outlined),
            onPressed: () async {
              final page = await showQuranGoToPageDialog(context);
              if (page != null) _jumpTo(page);
            },
          ),
          IconButton(
            tooltip: l10n.quranReaderSettings,
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: () => showQuranReaderSettings(context),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pages,
        reverse: true,
        itemCount: data.pages,
        onPageChanged: (i) {
          _current.value = i + 1;
          _scheduleSave();
        },
        itemBuilder: (context, i) =>
            QuranTextPage(data: data, page: i + 1, look: look),
      ),
    );
  }
}

/// One mushaf page as text: each surah's part flows as one block, with the
/// surah's heading where it begins, and the page number at the foot.
class QuranTextPage extends StatelessWidget {
  const QuranTextPage({
    required this.data,
    required this.page,
    required this.look,
    super.key,
  });

  final QuranData data;
  final int page;
  final QuranTextLook look;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final (:first, :last) = data.pageIndexes(page);

    // The page's ayahs grouped by surah, in order.
    final groups = <List<int>>[];
    for (var i = first; i <= last; i++) {
      if (groups.isEmpty ||
          data.surahAt(groups.last.first).number != data.surahAt(i).number) {
        groups.add([i]);
      } else {
        groups.last.add(i);
      }
    }

    return Semantics(
      label: l10n.quranPageNumber(context.qn(page)),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          tokens.pagePadding,
          AppSpacing.sm,
          tokens.pagePadding,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final group in groups) ...[
              if (data.refAt(group.first).ayah == 1)
                QuranSurahHeader(
                  surah: data.surahAt(group.first),
                  look: look,
                  bismillah: ayahDisplayParts(data, group.first).bismillah,
                ),
              Text.rich(
                TextSpan(
                  children: [
                    for (final index in group) ...[
                      TextSpan(
                        text: look.display(ayahDisplayParts(data, index).body),
                      ),
                      const TextSpan(text: ' '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: AyahNumberBadge(
                          number: data.refAt(index).ayah,
                          size: look.fontSize,
                        ),
                      ),
                      const TextSpan(text: ' '),
                    ],
                  ],
                ),
                textAlign: TextAlign.justify,
                textDirection: TextDirection.rtl,
                locale: const Locale('ar'),
                style: look.style(tokens.textPrimary),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Text(
                l10n.quranPageOf(context.qn(page), context.qn(data.pages)),
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: tokens.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

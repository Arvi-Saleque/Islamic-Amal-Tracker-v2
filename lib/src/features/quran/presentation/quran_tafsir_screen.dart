import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../data/quran_download_store.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import 'quran_l10n.dart';
import 'widgets/quran_ayah_menu.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_reader_parts.dart';
import 'widgets/quran_tafsir_view.dart';
import 'widgets/quran_translation_view.dart';

/// The whole tafsir of one ayah (or of the ayahs explained with it), on a
/// page of its own: the book (switch here, on the same ayah), the ayah
/// and its meaning (folds away), the text, and the next or previous
/// ayah's tafsir. Back goes to the reader where it was.
class QuranTafsirScreen extends ConsumerStatefulWidget {
  const QuranTafsirScreen({required this.index, super.key});

  /// The ayah, as an index in the Quran's order.
  final int index;

  @override
  ConsumerState<QuranTafsirScreen> createState() => _QuranTafsirScreenState();
}

class _QuranTafsirScreenState extends ConsumerState<QuranTafsirScreen> {
  late int _index = widget.index;
  bool _ayahOpen = true;
  bool _controls = true;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int index) {
    setState(() {
      _index = index;
      _controls = true;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n is! UserScrollNotification) return false;
    if (n.direction == ScrollDirection.reverse && _controls) {
      setState(() => _controls = false);
    } else if (n.direction == ScrollDirection.forward && !_controls) {
      setState(() => _controls = true);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    final current = quranCurrentTafsir(ref);
    final status = ref.watch(quranDownloadsProvider).value?[current.id];
    final text = status is QuranDownloaded
        ? ref.watch(quranDownloadedTextProvider(current.id))
        : null;
    final tafsir = text?.value;
    final group = tafsir?.groupAt(_index) ?? (first: _index, last: _index);
    final top = MediaQuery.paddingOf(context).top;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final barHeight = 64 + (scale - 1).clamp(0.0, 1.0) * 40;

    if (data == null) {
      return Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(backgroundColor: tokens.pageBackground),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final ref0 = data.refAt(_index);
    final surah = data.surah(ref0.surah);
    final firstRef = data.refAt(group.first);
    final lastRef = data.refAt(group.last);
    final ayahLabel = group.first == group.last
        ? l10n.quranAyahN(context.qn(firstRef.ayah))
        : l10n.quranFindRangeShortMany(
            context.qn(firstRef.ayah),
            context.qn(lastRef.ayah),
          );
    final subtitle = '${context.surahName(surah.number)} • $ayahLabel';
    final style = quranTafsirStyle(context, ref);

    final body = <Widget>[
      const QuranTafsirPicker(compact: true),
      const SizedBox(height: AppSpacing.md),
      _AyahCard(
        first: group.first,
        last: group.last,
        open: _ayahOpen,
        onToggle: () => setState(() => _ayahOpen = !_ayahOpen),
      ),
      const SizedBox(height: AppSpacing.lg),
    ];
    if (text == null) {
      body.add(QuranTafsirNotReady(item: current));
    } else if (tafsir != null) {
      final about = quranTafsirAbout(l10n, current.id);
      body.addAll([
        Row(
          children: [
            Icon(Icons.menu_book_outlined, color: tokens.quranInk),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                current.name(Localizations.localeOf(context).languageCode),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Text(
            quranTafsirCredit(context, current, loaded: tafsir),
            style: theme.textTheme.labelMedium?.copyWith(
              color: tokens.quranInk,
            ),
          ),
        ),
        if (about != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              about,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        for (final p in quranParagraphs(tafsir.textAt(_index)))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: QuranTafsirParagraph(
              text: p,
              languageCode: current.languageCode,
              style: style,
            ),
          ),
        if (tafsir.footnoteAt(_index) case final note?)
          Container(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
            margin: const EdgeInsets.only(bottom: AppSpacing.lg),
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: tokens.borderColor, width: 2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.quranFootnotes,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: tokens.quranInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                for (final p in quranParagraphs(note))
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: QuranTafsirParagraph(
                      text: p,
                      languageCode: current.languageCode,
                      style: style?.copyWith(
                        color: tokens.textSecondary,
                        fontSize: (style.fontSize ?? 16) * 0.9,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ]);
    } else if (text.hasError) {
      body.add(
        Text(
          l10n.quranTafsirLoadError,
          style: TextStyle(color: tokens.textSecondary),
        ),
      );
    } else {
      body.add(
        const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final previous = group.first > 0
        ? (tafsir?.groupAt(group.first - 1).first ?? group.first - 1)
        : null;
    final next = group.last + 1 < data.ayahCount ? group.last + 1 : null;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                if (!_controls) setState(() => _controls = true);
              },
              child: ListView(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(
                  context.tokens.pagePadding,
                  top + barHeight + AppSpacing.sm,
                  context.tokens.pagePadding,
                  120 + MediaQuery.paddingOf(context).bottom,
                ),
                children: body,
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              offset: _controls ? Offset.zero : const Offset(0, -1),
              child: Material(
                color: tokens.pageBackground,
                child: Padding(
                  padding: EdgeInsets.only(top: top),
                  child: SizedBox(
                    height: barHeight,
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: l10n.quranBack,
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: tokens.quranInk,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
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
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.quranTafsirTextSettings,
                          onPressed: () => _showTextSettings(context),
                          icon: Text(
                            'Aa',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: tokens.quranInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              offset: _controls ? Offset.zero : const Offset(0, 1.3),
              child: QuranAyahNavBar(
                ayah: firstRef.ayah,
                total: surah.ayahCount,
                onPrevious: previous == null ? null : () => _go(previous),
                onNext: next == null ? null : () => _go(next),
                onPick: () async {
                  final picked = await showQuranAyahNumberPicker(
                    context: context,
                    surah: surah,
                    current: firstRef.ayah,
                  );
                  if (picked != null) {
                    _go(data.indexOf(QuranRef(surah.number, picked)));
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showTextSettings(BuildContext context) {
    return showAppBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _TafsirTextSettings(),
    );
  }
}

/// "আয়াত ও অর্থ": the ayahs being explained with the reader's primary
/// translation; tap the title to fold it away.
class _AyahCard extends ConsumerWidget {
  const _AyahCard({
    required this.first,
    required this.last,
    required this.open,
    required this.onToggle,
  });

  final int first;
  final int last;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value!;
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final look = QuranTextLook(
      font: prefs.effectiveFont,
      fontSize: (prefs.fontSizeOr(app) * 0.85).clamp(22.0, 40.0),
      lineHeight: prefs.lineHeightOr(app),
    );
    final translation = quranPrimaryTranslation(ref);
    final style = quranTranslationStyle(context, ref);
    // A long group (Ibn Kathir explains up to 20 together) shows its first
    // ayahs; the rest are in the reader.
    final shownLast = (first + 4 < last) ? first + 4 : last;

    return Container(
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.quranAyahAndMeaning,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.quranInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: tokens.quranInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(
                          color: tokens.quranInk.withValues(alpha: 0.25),
                          height: 1,
                        ),
                        for (var i = first; i <= shownLast; i++) ...[
                          const SizedBox(height: AppSpacing.sm),
                          QuranAyahText(
                            text: ayahDisplayParts(data, i).body,
                            number: data.refAt(i).ayah,
                            look: look,
                            showNumber: first != last,
                          ),
                          if (translation != null)
                            Text.rich(
                              quranRichText(translation.textAt(i)),
                              locale: Locale(translation.info.languageCode),
                              style: style,
                            ),
                        ],
                        if (shownLast < last)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: Text(
                              l10n.quranFindRangeShortMany(
                                context.qn(data.refAt(shownLast + 1).ayah),
                                context.qn(data.refAt(last).ayah),
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                        if (translation != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: Text(
                              quranTranslationCredit(
                                context,
                                translation.info,
                                version: translation.version,
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The tafsir's text size and line spacing (the reader's own; the app's
/// "লেখা ও পড়া" stays as it is).
class _TafsirTextSettings extends ConsumerWidget {
  const _TafsirTextSettings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final store = ref.read(quranReaderStoreProvider);
    final style = quranTafsirStyle(context, ref);
    final size = (style?.fontSize ?? 16).clamp(13.0, 30.0).toDouble();
    final height = (style?.height ?? 1.7)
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
            l10n.quranTafsirTextSettings,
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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/platform/app_platform.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../data/quran_download_store.dart';
import '../../data/quran_fonts.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_download.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_translation.dart';
import '../quran_downloads_screen.dart';
import '../quran_l10n.dart';
import 'quran_ayah_view.dart';
import 'quran_footnote_view.dart';
import 'quran_settings_preview.dart';
import 'quran_look.dart';
import 'quran_sheets.dart' show quranFontLabel;
import 'quran_tafsir_view.dart' show quranTafsirSize;

/// The reader's "Aa" settings (Steps 04C and 04D): a screen of its own.
/// The top part is a live preview of the ayah being read and the next
/// ones, drawn by the reader's own ayah widget with the settings as they
/// stand now; the part being changed (the Arabic, the translations, the
/// line between ayahs...) is brought into view by itself. Under it, the
/// settings in five views: the quick settings first and, inside the same
/// panel, the Arabic font, the translations, word by word and more
/// settings. The preview can open full screen and come back to the same
/// view, scrolled where it was.
///
/// Changes are a draft ([quranReaderPrefsDraftProvider]) until
/// "সম্পন্ন" saves them; ✕ or the phone's back on the first view drop
/// them. In a second view "নির্বাচন করুন" keeps its changes for the
/// first view, and ← drops only that view's changes. Downloads run on
/// their own, whatever happens to the draft. The preview never saves the
/// place read or anything else.
///
/// [ayah] is the ayah being read; the preview starts there.
Future<void> showQuranReaderSettings(
  BuildContext context, {
  QuranRef? ayah,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final draft = container.read(quranReaderPrefsDraftProvider.notifier);
  draft.set(null);
  final base =
      container.read(quranReaderPrefsProvider).value ??
      const QuranReaderPrefs();
  try {
    await Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => QuranReadingSettingsSheet(
          base: base,
          ayah: ayah ?? const QuranRef(1, 2),
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  } finally {
    draft.set(null);
  }
}

enum _View { main, font, translations, words, more }

/// The settings screen (public for tests).
class QuranReadingSettingsSheet extends ConsumerStatefulWidget {
  const QuranReadingSettingsSheet({
    required this.base,
    required this.ayah,
    super.key,
  });

  /// The saved settings the screen starts from.
  final QuranReaderPrefs base;
  final QuranRef ayah;

  @override
  ConsumerState<QuranReadingSettingsSheet> createState() =>
      _QuranReadingSettingsSheetState();
}

class _QuranReadingSettingsSheetState
    extends ConsumerState<QuranReadingSettingsSheet> {
  late QuranReaderPrefs _draft = widget.base;
  _View _view = _View.main;

  /// The draft when the second view opened; its ← goes back to it.
  QuranReaderPrefs? _viewStart;

  /// A try to untick the last translation.
  bool _keepOneNote = false;

  /// The preview full screen (the settings stay as they were under it).
  bool _full = false;

  /// What the preview should bring into view after the last change.
  final _focus = ValueNotifier<QuranPreviewFocus?>(null);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _set(QuranReaderPrefs prefs, [QuranPreviewFocus? focus]) {
    setState(() => _draft = prefs);
    ref.read(quranReaderPrefsDraftProvider.notifier).set(prefs);
    if (focus != null) {
      // A new value each time, so a slider dragged on keeps it in view.
      _focus.value = null;
      _focus.value = focus;
    }
  }

  /// [change] applied to the newest draft (two quick taps both count).
  void _update(
    QuranReaderPrefs Function(QuranReaderPrefs) change, [
    QuranPreviewFocus? focus,
  ]) => _set(change(_draft), focus);

  void _open(_View view) => setState(() {
    _viewStart = _draft;
    _view = view;
    _keepOneNote = false;
  });

  /// "নির্বাচন করুন": back to the first view, the changes kept.
  void _apply() => setState(() {
    _view = _View.main;
    _viewStart = null;
  });

  /// ←: back to the first view, this view's changes dropped.
  void _back() {
    final start = _viewStart;
    setState(() {
      _view = _View.main;
      _viewStart = null;
    });
    if (start != null) _set(start, QuranPreviewFocus.arabic);
  }

  Future<void> _done() async {
    HapticFeedback.selectionClick();
    await ref.read(quranReaderStoreProvider).savePrefs(_draft);
    if (mounted) Navigator.of(context).pop();
  }

  void _close() => Navigator.of(context).pop();

  Future<void> _reset() async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.quranResetTitle),
        content: Text(l10n.quranResetBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: tokens.quranInk),
            child: Text(l10n.quranResetDefaults),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      _set(_draft.resetReading(), QuranPreviewFocus.arabic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final view = switch (_view) {
      _View.main => _mainView(context, app),
      _View.font => _fontView(context, app),
      _View.translations => _translationsView(context),
      _View.words => _wordsView(context, app),
      _View.more => _moreView(context, app),
    };
    final tokens = context.tokens;
    final media = MediaQuery.of(context);
    final previewHeight =
        media.padding.top +
        ((media.size.height - media.padding.top) * 0.35).clamp(170.0, 400.0);
    final settings = Column(
      children: [
        SizedBox(
          height: previewHeight,
          child: SafeArea(
            bottom: false,
            child: QuranSettingsPreview(
              ayah: widget.ayah,
              focus: _focus,
              onExpand: () => setState(() => _full = true),
            ),
          ),
        ),
        Expanded(
          child: Material(
            color: tokens.cardBackground,
            elevation: 2,
            shadowColor: tokens.textPrimary.withValues(alpha: 0.18),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.md,
                      bottom: AppSpacing.sm,
                    ),
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: tokens.quranAccent.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: KeyedSubtree(key: ValueKey(_view), child: view),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    return PopScope(
      canPop: !_full && _view == _View.main,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_full) {
          setState(() => _full = false);
        } else {
          _back();
        }
      },
      child: Scaffold(
        backgroundColor: tokens.pageBackground,
        body: Stack(
          children: [
            // Kept built under the full preview: the view, its scroll and
            // the draft are all there when it closes.
            Positioned.fill(
              child: Offstage(
                offstage: _full,
                child: TickerMode(enabled: !_full, child: settings),
              ),
            ),
            if (_full)
              Positioned.fill(
                child: QuranSettingsPreview(
                  ayah: widget.ayah,
                  full: true,
                  onCollapse: () => setState(() => _full = false),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── 01 quick settings ─────────────────────────────────────────────────

  Widget _mainView(BuildContext context, ArabicFontSettings app) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final prefs = _draft;
    final style = prefs.readingStyle;
    final translationShown = switch (style) {
      QuranReadingStyle.arabic => false,
      QuranReadingStyle.translation => true,
      QuranReadingStyle.wordByWord => prefs.wordByWordTranslation,
    };
    return _Frame(
      header: [
        _Header(
          title: l10n.quranReaderSettings,
          leading: _AaBadge(),
          onClose: _close,
        ),
      ],
      body: [
        _Label(l10n.quranReadingMode),
        const SizedBox(height: AppSpacing.sm),
        _ChoiceBar<QuranReadingStyle>(
          value: style,
          options: [
            (QuranReadingStyle.arabic, l10n.quranStyleArabic),
            (QuranReadingStyle.translation, l10n.quranStyleTranslation),
            (QuranReadingStyle.wordByWord, l10n.quranStyleWordByWord),
          ],
          onChanged: (s) => _update((p) => p.withReadingStyle(s), switch (s) {
            QuranReadingStyle.arabic => QuranPreviewFocus.arabic,
            QuranReadingStyle.translation => QuranPreviewFocus.translation,
            QuranReadingStyle.wordByWord => QuranPreviewFocus.words,
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        _SliderRow(
          label: l10n.quranSizeArabic,
          value: prefs.fontSizeOr(app),
          min: QuranReaderPrefs.minFontSize,
          max: QuranReaderPrefs.maxFontSize,
          onChanged: (v) =>
              _update((p) => p.copyWith(fontSize: v), QuranPreviewFocus.arabic),
        ),
        if (translationShown)
          _SliderRow(
            label: l10n.quranSizeTranslation,
            value: _translationSize(prefs, app),
            min: QuranReaderPrefs.minTranslationSize,
            max: QuranReaderPrefs.maxTranslationSize,
            onChanged: (v) => _update(
              (p) => p.copyWith(translationSize: v),
              QuranPreviewFocus.translation,
            ),
          ),
        if (style == QuranReadingStyle.wordByWord)
          _SliderRow(
            label: l10n.quranSizeWordMeaning,
            value: prefs.wordMeaningSizeOr(app),
            min: QuranReaderPrefs.minWordMeaningSize,
            max: QuranReaderPrefs.maxWordMeaningSize,
            onChanged: (v) => _update(
              (p) => p.copyWith(wordMeaningSize: v),
              QuranPreviewFocus.words,
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Divider(color: tokens.dividerColor, height: 1),
        _NavRow(
          icon: Icons.text_fields_rounded,
          title: l10n.quranArabicFont,
          value: quranFontLabel(l10n, prefs.effectiveFont),
          onTap: () => _open(_View.font),
        ),
        _NavRow(
          icon: Icons.menu_book_outlined,
          title: l10n.quranTranslationPick,
          value: l10n.quranTranslationCount(context.qn(_pickedCount(prefs))),
          onTap: () => _open(_View.translations),
        ),
        _NavRow(
          icon: Icons.layers_outlined,
          title: l10n.quranWordSettings,
          onTap: () => _open(_View.words),
        ),
        _NavRow(
          icon: Icons.settings_outlined,
          title: l10n.quranMoreSettings,
          onTap: () => _open(_View.more),
          last: true,
        ),
      ],
      footer: Row(
        children: [
          Flexible(
            child: TextButton(
              onPressed: _reset,
              style: TextButton.styleFrom(
                foregroundColor: tokens.quranInk,
                minimumSize: const Size(0, 52),
                textStyle: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              child: Text(
                l10n.quranResetDefaults,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: QuranSheetButton(
              label: l10n.quranSettingsDone,
              icon: Icons.check_rounded,
              onPressed: _done,
            ),
          ),
        ],
      ),
    );
  }

  /// How many picked translations the app has (bundled or downloaded).
  int _pickedCount(QuranReaderPrefs prefs) {
    final downloads = ref.watch(quranDownloadsProvider).value ?? const {};
    return [
      for (final id in prefs.pickedTranslationIds)
        if (QuranTranslationInfo.byId(id) != null ||
            downloads[id] is QuranDownloaded)
          id,
    ].length;
  }

  double _translationSize(QuranReaderPrefs prefs, ArabicFontSettings app) =>
      (prefs.translationSize ?? app.effective.banglaSize)
          .clamp(
            QuranReaderPrefs.minTranslationSize,
            QuranReaderPrefs.maxTranslationSize,
          )
          .toDouble();

  Widget _subFrame({
    required String title,
    required List<Widget> body,
    List<Widget> header = const [],
  }) {
    final l10n = AppLocalizations.of(context);
    return _Frame(
      header: [
        _Header(title: title, onBack: _back, onClose: _close),
        ...header,
      ],
      body: body,
      footer: QuranSheetButton(
        label: l10n.quranSettingsApply,
        icon: Icons.check_rounded,
        onPressed: _apply,
      ),
    );
  }

  // ── 02 Arabic font ────────────────────────────────────────────────────

  Widget _fontView(BuildContext context, ArabicFontSettings app) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final prefs = _draft;
    final data = ref.watch(quranDataProvider).value;
    final text = data?.text(data.clamp(widget.ayah)) ?? _fallbackSample;
    final sample = text.split(' ').take(6).join(' ');
    final current = prefs.effectiveFont;
    return _subFrame(
      title: l10n.quranArabicFont,
      body: [
        for (final font in QuranFont.choices) ...[
          _FontCard(
            font: font,
            label: quranFontLabel(l10n, font),
            sample: sample,
            selected: font == current,
            onTap: () => _update(
              (p) => p.copyWith(font: font),
              QuranPreviewFocus.arabic,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Divider(color: tokens.dividerColor, height: AppSpacing.lg),
        _Label(l10n.quranArabicTextSize),
        _SliderRow(
          value: prefs.fontSizeOr(app),
          min: QuranReaderPrefs.minFontSize,
          max: QuranReaderPrefs.maxFontSize,
          onChanged: (v) =>
              _update((p) => p.copyWith(fontSize: v), QuranPreviewFocus.arabic),
        ),
      ],
    );
  }

  // ── 03 translations ───────────────────────────────────────────────────

  Widget _translationsView(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _subFrame(
      title: l10n.quranTranslationPick,
      body: [
        _TranslationPicker(
          prefs: _draft,
          keepOneNote: _keepOneNote,
          onChanged: (prefs) {
            setState(() => _keepOneNote = false);
            _set(prefs, QuranPreviewFocus.translation);
          },
          onKeepOne: () => setState(() => _keepOneNote = true),
        ),
      ],
    );
  }

  // ── 04 word by word ───────────────────────────────────────────────────

  Widget _wordsView(BuildContext context, ArabicFontSettings app) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final prefs = _draft;
    final hint = theme.textTheme.bodySmall?.copyWith(
      color: tokens.textSecondary,
      height: 1.5,
    );
    return _subFrame(
      title: l10n.quranWordSettings,
      body: [
        if (prefs.readingStyle != QuranReadingStyle.wordByWord) ...[
          _Note(
            text: l10n.quranWordStyleHint,
            action: l10n.quranWordStyleTurnOn,
            onAction: () => _update(
              (p) => p.withReadingStyle(QuranReadingStyle.wordByWord),
              QuranPreviewFocus.words,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        _Label(l10n.quranWordShowHow),
        const SizedBox(height: AppSpacing.sm),
        _ChoiceBar<bool>(
          value: prefs.wordMeaningsOnTap,
          options: [(false, l10n.quranWordAlways), (true, l10n.quranWordOnTap)],
          onChanged: (v) => _update(
            (p) => p.copyWith(wordMeaningsOnTap: v),
            QuranPreviewFocus.words,
          ),
        ),
        if (prefs.wordMeaningsOnTap) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.quranWordOnTapHint, style: hint),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(child: _Label(l10n.quranWordLanguage)),
            // The only word-by-word data the app has is Bangla (QUL).
            _ValuePill(text: quranLanguageName(l10n, 'bn')),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.quranWordLanguageOnly, style: hint),
        Divider(color: tokens.dividerColor, height: AppSpacing.xl),
        _Label(l10n.quranWordSize),
        _SliderRow(
          value: prefs.wordMeaningSizeOr(app),
          min: QuranReaderPrefs.minWordMeaningSize,
          max: QuranReaderPrefs.maxWordMeaningSize,
          onChanged: (v) => _update(
            (p) => p.copyWith(wordMeaningSize: v),
            QuranPreviewFocus.words,
          ),
        ),
        Divider(color: tokens.dividerColor, height: AppSpacing.xl),
        _Label(l10n.quranWordSpacing),
        const SizedBox(height: AppSpacing.sm),
        _ChoiceBar<QuranSpacing>(
          value: prefs.wordSpacing ?? QuranSpacing.medium,
          options: _spacingOptions(l10n),
          onChanged: (v) => _update(
            (p) => p.copyWith(wordSpacing: v),
            QuranPreviewFocus.words,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SwitchRow(
          title: l10n.quranWordFullTranslation,
          value: prefs.wordByWordTranslation,
          onChanged: (v) => _update(
            (p) => p.copyWith(wordByWordTranslation: v),
            QuranPreviewFocus.translation,
          ),
        ),
      ],
    );
  }

  // ── 05 more settings ──────────────────────────────────────────────────

  Widget _moreView(BuildContext context, ArabicFontSettings app) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final prefs = _draft;
    return _subFrame(
      title: l10n.quranMoreSettings,
      body: [
        _Label(l10n.quranLineSpacing),
        const SizedBox(height: AppSpacing.sm),
        _ChoiceBar<QuranSpacing>(
          value: prefs.lineSpacingOr(app),
          options: _spacingOptions(l10n),
          onChanged: (v) => _update(
            (p) => p.without(const ['line_height']).copyWith(lineSpacing: v),
            QuranPreviewFocus.divider,
          ),
        ),
        _Section(l10n.quranAyahInfoSection),
        _SwitchRow(
          title: l10n.quranShowAyahNumbers,
          value: prefs.showAyahNumbers,
          onChanged: (v) => _update(
            (p) => p.copyWith(showAyahNumbers: v),
            QuranPreviewFocus.arabic,
          ),
        ),
        _SwitchRow(
          title: l10n.quranShowJuzPage,
          value: prefs.showJuzPage,
          onChanged: (v) => _update(
            (p) => p.copyWith(showJuzPage: v),
            QuranPreviewFocus.meta,
          ),
        ),
        _SwitchRow(
          title: l10n.quranAyahDividers,
          value: prefs.ayahDividers,
          onChanged: (v) => _update(
            (p) => p.copyWith(ayahDividers: v),
            QuranPreviewFocus.divider,
          ),
        ),
        _Section(l10n.quranWhileReadingSection),
        _SwitchRow(
          title: l10n.quranHideBarsOnScroll,
          subtitle: l10n.quranHideBarsOnScrollHint,
          value: prefs.hideBarsOnScroll,
          onChanged: (v) => _update((p) => p.copyWith(hideBarsOnScroll: v)),
        ),
        if (hasAndroidNativeFeatures)
          _SwitchRow(
            title: l10n.quranKeepScreenAwake,
            subtitle: l10n.quranKeepScreenAwakeHint,
            value: prefs.keepScreenOn,
            onChanged: (v) => _update((p) => p.copyWith(keepScreenOn: v)),
          ),
        _SwitchRow(
          title: l10n.quranFocusLine,
          subtitle: l10n.quranFocusLineHint,
          value: prefs.focusLine,
          onChanged: (v) => _update(
            (p) => p.copyWith(focusLine: v),
            QuranPreviewFocus.arabic,
          ),
        ),
        _Section(l10n.quranOtherSection),
        _Label(l10n.quranOpenSurahAs),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.quranReadingModeHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _ChoiceBar<QuranReadingMode>(
          value: prefs.readingMode,
          options: [
            (QuranReadingMode.list, l10n.quranReadingModeList),
            (QuranReadingMode.page, l10n.quranReadingModePage),
            (QuranReadingMode.story, l10n.quranReadingModeStory),
          ],
          onChanged: (v) => _update((p) => p.copyWith(readingMode: v)),
        ),
        const SizedBox(height: AppSpacing.sm),
        _NavRow(
          icon: Icons.download_for_offline_outlined,
          title: l10n.quranDownloads,
          subtitle: l10n.quranDownloadsSettingHint,
          onTap: () => openQuranDownloads(context),
          last: true,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${l10n.quranReaderFontNote} ${l10n.quranThemeNote}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  List<(QuranSpacing, String)> _spacingOptions(AppLocalizations l10n) => [
    (QuranSpacing.compact, l10n.quranSpacingCompact),
    (QuranSpacing.medium, l10n.quranSpacingMedium),
    (QuranSpacing.relaxed, l10n.quranSpacingRelaxed),
  ];
}

// ── translations view ────────────────────────────────────────────────────

/// "নির্বাচিত অনুবাদ" (drag to order, untick to take one off; the file
/// stays on the phone) and "অন্যান্য অনুবাদ" by language: a tick for
/// those on the phone, a download with its size for the rest, its
/// progress and cancel while it comes, a retry after a failure. The names
/// and sizes come from the app's own list of translations.
class _TranslationPicker extends ConsumerStatefulWidget {
  const _TranslationPicker({
    required this.prefs,
    required this.keepOneNote,
    required this.onChanged,
    required this.onKeepOne,
  });

  final QuranReaderPrefs prefs;
  final bool keepOneNote;
  final ValueChanged<QuranReaderPrefs> onChanged;
  final VoidCallback onKeepOne;

  @override
  ConsumerState<_TranslationPicker> createState() => _TranslationPickerState();
}

class _TranslationPickerState extends ConsumerState<_TranslationPicker> {
  /// The language filter; null = সব.
  String? _language;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final prefs = widget.prefs;
    final states = ref.watch(quranDownloadsProvider).value ?? const {};
    final online = ref.watch(quranOnlineProvider).value ?? true;
    final available = <String, QuranTranslationInfo>{
      for (final t in quranTranslations) t.id: t,
      for (final item in quranDownloadTranslations)
        if (states[item.id] is QuranDownloaded) item.id: item.info,
    };
    final picked = [
      for (final id in prefs.pickedTranslationIds)
        if (available[id] != null) available[id]!,
    ];
    final pickedIds = {for (final t in picked) t.id};
    final everything = [
      for (final t in quranTranslations) (info: t, item: null),
      for (final item in quranDownloadTranslations)
        (info: item.info, item: item),
    ];
    final languages = <String>{
      for (final e in everything) e.info.languageCode,
    }.toList();
    final others = [
      for (final e in everything)
        if (!pickedIds.contains(e.info.id) &&
            (_language == null || e.info.languageCode == _language))
          e,
    ];
    final heading = theme.textTheme.titleMedium?.copyWith(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w700,
    );

    void untick(String id) {
      if (picked.length <= 1) {
        widget.onKeepOne();
        return;
      }
      widget.onChanged(
        prefs.withTranslationOrder([
          for (final t in picked)
            if (t.id != id) t.id,
        ]),
      );
    }

    void tick(String id) => widget.onChanged(
      prefs.withTranslationOrder([for (final t in picked) t.id, id]),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.quranSelectedTranslations(context.qn(picked.length)),
                style: heading,
              ),
            ),
            if (picked.length > 1)
              Text(
                l10n.quranDragToReorder,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorder: (from, to) {
            final ids = [for (final t in picked) t.id];
            final moved = ids.removeAt(from);
            ids.insert(to > from ? to - 1 : to, moved);
            HapticFeedback.selectionClick();
            widget.onChanged(prefs.withTranslationOrder(ids));
          },
          children: [
            for (var i = 0; i < picked.length; i++)
              Padding(
                key: ValueKey('picked-${picked[i].id}'),
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _PickedTile(
                  info: picked[i],
                  index: i,
                  draggable: picked.length > 1,
                  onUntick: () => untick(picked[i].id),
                ),
              ),
          ],
        ),
        if (widget.keepOneNote)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: tokens.quranInk,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    l10n.quranKeepOneTranslation,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.quranInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Divider(color: tokens.dividerColor, height: AppSpacing.xl),
        Text(l10n.quranOtherTranslations, style: heading),
        const SizedBox(height: AppSpacing.sm),
        if (languages.length > 1)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _FilterChip(
                label: l10n.quranFilterAll,
                selected: _language == null,
                onTap: () => setState(() => _language = null),
              ),
              for (final code in languages)
                _FilterChip(
                  label: _ownLanguageName(l10n, code),
                  selected: _language == code,
                  onTap: () => setState(() => _language = code),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.sm),
        if (others.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              l10n.quranNoOtherTranslations,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ),
        for (var i = 0; i < others.length; i++) ...[
          if (i > 0) Divider(color: tokens.dividerColor, height: 1),
          _OtherTile(
            info: others[i].info,
            item: others[i].item,
            status: others[i].item == null
                ? const QuranDownloaded()
                : states[others[i].info.id],
            online: online,
            onTick: () => tick(others[i].info.id),
          ),
        ],
      ],
    );
  }
}

/// "বাংলা", "English": a language by its own name, as filters show it.
String _ownLanguageName(AppLocalizations l10n, String code) => switch (code) {
  'en' => 'English',
  _ => quranLanguageName(l10n, code),
};

/// The language, and for a QuranEnc text its version and source (its
/// terms ask for them wherever its translation shows).
String _translationLine(
  BuildContext context,
  QuranTranslationInfo info, [
  String? extra,
]) {
  final l10n = AppLocalizations.of(context);
  return [
    _ownLanguageName(l10n, info.languageCode),
    ?extra,
    if (isQuranEncSource(info) && info.version.trim().isNotEmpty)
      l10n.quranSourceVersion(context.qn(info.version.trim())),
    if (isQuranEncSource(info)) l10n.quranSourceQuranEnc,
  ].join(' · ');
}

class _PickedTile extends StatelessWidget {
  const _PickedTile({
    required this.info,
    required this.index,
    required this.draggable,
    required this.onUntick,
  });

  final QuranTranslationInfo info;
  final int index;
  final bool draggable;
  final VoidCallback onUntick;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Material(
      color: tokens.quranSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: tokens.quranAccent.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.xs,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            if (draggable)
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Icon(
                    Icons.drag_indicator_rounded,
                    color: tokens.quranInk,
                  ),
                ),
              )
            else
              const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.name(locale),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _translationLine(context, info),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Checkbox(
              value: true,
              activeColor: tokens.quranAccent,
              checkColor: tokens.quranOnAccent,
              onChanged: (_) => onUntick(),
            ),
          ],
        ),
      ),
    );
  }
}

/// A translation not picked: tick it if it is on the phone, else its
/// download (size, progress and cancel, failure and retry, or that the
/// internet is needed).
class _OtherTile extends ConsumerWidget {
  const _OtherTile({
    required this.info,
    required this.item,
    required this.status,
    required this.online,
    required this.onTick,
  });

  final QuranTranslationInfo info;

  /// Null for a translation the app carries.
  final QuranDownloadItem? item;
  final QuranDownloadStatus? status;
  final bool online;
  final VoidCallback onTick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final downloads = ref.read(quranDownloadsProvider.notifier);
    final item = this.item;
    final status = this.status;

    String line;
    Color? lineColor;
    Widget trailing;
    Widget? below;
    VoidCallback? onTap;
    if (status is QuranDownloaded) {
      line = _translationLine(
        context,
        info,
        item == null
            ? l10n.quranTranslationInApp
            : l10n.quranTranslationDownloaded,
      );
      onTap = onTick;
      trailing = Checkbox(
        value: false,
        activeColor: tokens.quranAccent,
        checkColor: tokens.quranOnAccent,
        side: BorderSide(color: tokens.quranInk, width: 2),
        onChanged: (_) => onTick(),
      );
    } else if (status is QuranDownloading) {
      line = _translationLine(
        context,
        info,
        '${context.qn((status.progress * 100).round())}%',
      );
      below = ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: LinearProgressIndicator(
          value: status.progress,
          minHeight: 5,
          color: tokens.quranAccent,
          backgroundColor: tokens.quranSoft,
        ),
      );
      trailing = IconButton(
        tooltip: l10n.cancel,
        onPressed: () => downloads.cancel(item!),
        icon: Icon(Icons.close_rounded, color: tokens.textPrimary),
      );
    } else if (status is QuranNotDownloaded &&
        status.failure != null &&
        online) {
      void retry() => downloads.download(item!);
      line = switch (status.failure) {
        'offline' => l10n.quranDownloadFailedOffline,
        'damaged' => l10n.quranDownloadFailedDamaged,
        _ => l10n.quranDownloadFailedServer,
      };
      lineColor = tokens.dangerColor;
      onTap = retry;
      trailing = TextButton(
        onPressed: retry,
        style: TextButton.styleFrom(foregroundColor: tokens.quranInk),
        child: Text(l10n.quranTryAgain),
      );
    } else if (!online) {
      line = _translationLine(context, info, l10n.quranNeedInternet);
      trailing = Icon(Icons.cloud_off_rounded, color: tokens.textMuted);
    } else {
      final start = status == null || item == null
          ? null
          : () => downloads.download(item);
      line = _translationLine(
        context,
        info,
        item == null ? null : quranTafsirSize(context, item),
      );
      onTap = start;
      trailing = IconButton(
        tooltip: l10n.quranDownload,
        onPressed: start,
        icon: Icon(Icons.download_rounded, color: tokens.quranInk),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.name(locale),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    line,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: lineColor ?? tokens.textSecondary,
                    ),
                  ),
                  if (below != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    below,
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            trailing,
          ],
        ),
      ),
    );
  }
}

// ── pieces ───────────────────────────────────────────────────────────────

/// A view of the settings panel: its head and foot stay, the middle
/// scrolls.
class _Frame extends StatelessWidget {
  const _Frame({required this.header, required this.body, this.footer});

  final List<Widget> header;
  final List<Widget> body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: header,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              20,
              AppSpacing.xs,
              20,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: body,
            ),
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              AppSpacing.xs,
              20,
              AppSpacing.md,
            ),
            child: footer,
          ),
      ],
    );
  }
}

class _AaBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        'Aa',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: tokens.quranInk,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// A view's head: the Aa badge or ←, the title, ✕.
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.onClose,
    this.leading,
    this.onBack,
  });

  final String title;
  final Widget? leading;
  final VoidCallback? onBack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              tooltip: l10n.quranBack,
              onPressed: onBack,
              icon: Icon(Icons.arrow_back_rounded, color: tokens.quranInk),
            )
          else
            ?leading,
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.close,
            onPressed: onClose,
            icon: Icon(Icons.close_rounded, color: tokens.quranInk),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      color: context.tokens.textPrimary,
      fontWeight: FontWeight.w700,
    ),
  );
}

/// "আয়াতের তথ্য ───": a section's name in the accent, a line after it.
class _Section extends StatelessWidget {
  const _Section(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.xs),
      child: Row(
        children: [
          Text(
            text,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: tokens.quranInk,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Divider(
              color: tokens.quranAccent.withValues(alpha: 0.35),
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Two or three choices side by side; the chosen one filled, with a tick.
class _ChoiceBar<T> extends StatelessWidget {
  const _ChoiceBar({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.lg);
    final strong = Color.lerp(tokens.cardBackground, tokens.quranAccent, 0.3)!;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.quranSoft.withValues(alpha: 0.6),
        borderRadius: radius,
        border: Border.all(color: tokens.quranAccent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          for (final (option, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: option == value,
                child: Material(
                  color: option == value
                      ? strong
                      : tokens.quranSoft.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () {
                      if (option == value) return;
                      HapticFeedback.selectionClick();
                      onChanged(option);
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 46),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: AppSpacing.xs,
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (option == value) ...[
                                  Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: tokens.textPrimary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                ],
                                Text(
                                  label,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: tokens.textPrimary,
                                    fontWeight: option == value
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A slider with its value in a pill; [label], if given, before it.
class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.label,
  });

  final String? label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final v = value.clamp(min, max).toDouble();
    return Row(
      children: [
        if (label != null)
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 72),
            child: Text(
              label!,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Expanded(
          child: Slider(
            value: v,
            min: min,
            max: max,
            activeColor: tokens.quranAccent,
            inactiveColor: tokens.quranAccent.withValues(alpha: 0.2),
            semanticFormatterCallback: (_) =>
                '${label ?? ''} ${context.qn(v.round())}'.trim(),
            onChanged: (n) => onChanged(n.roundToDouble()),
          ),
        ),
        _ValuePill(text: context.qn(v.round())),
      ],
    );
  }
}

class _ValuePill extends StatelessWidget {
  const _ValuePill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      constraints: const BoxConstraints(minWidth: 52, minHeight: 36),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// A row that opens another view: icon, name, its value, ›.
class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.subtitle,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String? value;
  final String? subtitle;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: tokens.dividerColor)),
      ),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Icon(icon, color: tokens.quranInk, size: 26),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                if (value != null)
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: Text(
                        value!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                Icon(Icons.chevron_right_rounded, color: tokens.quranInk),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      activeThumbColor: tokens.quranOnAccent,
      activeTrackColor: tokens.quranAccent,
      title: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? tokens.quranAccent : tokens.quranSoft,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: selected ? tokens.quranOnAccent : tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A font's card: its name, a tick or an empty ring, and the ayah in it.
class _FontCard extends StatelessWidget {
  const _FontCard({
    required this.font,
    required this.label,
    required this.sample,
    required this.selected,
    required this.onTap,
  });

  final QuranFont font;
  final String label;
  final String sample;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final look = QuranTextLook(font: font, fontSize: 26, lineHeight: 1.9);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected
            ? tokens.quranSoft
            : tokens.quranSoft.withValues(alpha: 0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(
            color: selected
                ? tokens.quranAccent.withValues(alpha: 0.6)
                : tokens.dividerColor,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    if (selected)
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
                      )
                    else
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: tokens.quranInk, width: 2),
                        ),
                      ),
                  ],
                ),
                ExcludeSemantics(
                  child: Text(
                    look.display(sample),
                    maxLines: 2,
                    overflow: TextOverflow.fade,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    locale: const Locale('ar'),
                    style: look.style(tokens.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A short note with a button under it (word by word, while it is off).
class _Note extends StatelessWidget {
  const _Note({
    required this.text,
    required this.action,
    required this.onAction,
  });

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: tokens.quranInk,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: tokens.quranInk),
              child: Text(action),
            ),
          ),
        ],
      ),
    );
  }
}

/// Al-Fatihah 1:2 for a sample before the Quran's text has loaded.
const _fallbackSample = 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ';

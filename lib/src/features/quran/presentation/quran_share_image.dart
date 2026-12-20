import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/feedback/premium_error_card.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../../settings/presentation/widgets/reading_settings_cards.dart'
    show readingBanglaStyle;
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../data/quran_translation_repository.dart';
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import '../domain/quran_translation.dart';
import 'quran_l10n.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_translation_view.dart';

/// Opens the preview of [ayah] as a picture, with a button to share it.
Future<void> openQuranAyahImage(BuildContext context, QuranRef ayah) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => QuranAyahImageScreen(ayah: ayah)),
    );

/// One ayah drawn as a card in the reader's font and the app's theme
/// colours, then shared as a PNG.
class QuranAyahImageScreen extends ConsumerStatefulWidget {
  const QuranAyahImageScreen({required this.ayah, super.key});

  final QuranRef ayah;

  @override
  ConsumerState<QuranAyahImageScreen> createState() =>
      _QuranAyahImageScreenState();
}

class _QuranAyahImageScreenState extends ConsumerState<QuranAyahImageScreen> {
  final _cardKey = GlobalKey();
  bool _busy = false;

  /// The translation on the picture: null = the first one the reader
  /// shows, '' = Arabic only.
  String? _translationId;

  Future<void> _share() async {
    final l10n = AppLocalizations.of(context);
    final label = context.surahAyahLabel(widget.ayah);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final boundary = _cardKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) throw StateError('no image bytes');
      final dir = await getTemporaryDirectory();
      final ref = widget.ayah;
      final file = File('${dir.path}/quran-${ref.surah}-${ref.ayah}.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: label,
        ),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.quranShareFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final dataAsync = ref.watch(quranDataProvider);

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.quranShareImage),
      ),
      body: dataAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Padding(
          padding: EdgeInsets.all(tokens.pagePadding),
          child: PremiumErrorCard(message: l10n.quranLoadError),
        ),
        data: (data) {
          final app =
              ref.watch(arabicFontSettingsProvider).value ??
              ArabicFontSettings.defaults;
          final prefs =
              ref.watch(quranReaderPrefsProvider).value ??
              const QuranReaderPrefs();
          final look = QuranTextLook(
            font: prefs.effectiveFont,
            fontSize: prefs.fontSizeOr(app),
            lineHeight: 2.1,
          );
          final shown = ref.watch(quranShownTranslationsProvider);
          final translation = _translationId == ''
              ? null
              : shown.where((t) => t.info.id == _translationId).firstOrNull ??
                    shown.firstOrNull;
          final locale = Localizations.localeOf(context).languageCode;
          return SingleChildScrollView(
            padding: EdgeInsets.all(tokens.pagePadding),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (shown.isNotEmpty) ...[
                      Text(
                        l10n.quranShareTranslation,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final t in shown)
                            ChoiceChip(
                              label: Text(t.info.name(locale)),
                              selected: translation?.info.id == t.info.id,
                              onSelected: (_) =>
                                  setState(() => _translationId = t.info.id),
                            ),
                          ChoiceChip(
                            label: Text(l10n.quranShareArabicOnly),
                            selected: translation == null,
                            onSelected: (_) =>
                                setState(() => _translationId = ''),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    RepaintBoundary(
                      key: _cardKey,
                      child: QuranAyahImageCard(
                        data: data,
                        ayah: widget.ayah,
                        look: look,
                        translation: translation,
                        reading: app,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            AppSpacing.sm,
            tokens.pagePadding,
            AppSpacing.md,
          ),
          child: FilledButton.icon(
            onPressed: _busy || !dataAsync.hasValue ? null : _share,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.share_rounded),
            label: Text(l10n.quranShare),
          ),
        ),
      ),
    );
  }
}

/// The card that becomes the picture: the ayah (without the bismillah
/// that opens a surah), its name and number, and the app's name.
class QuranAyahImageCard extends StatelessWidget {
  const QuranAyahImageCard({
    required this.data,
    required this.ayah,
    required this.look,
    this.translation,
    this.reading = ArabicFontSettings.defaults,
    super.key,
  });

  final QuranData data;
  final QuranRef ayah;
  final QuranTextLook look;

  /// Shown under the ayah with the translator's name, when given.
  final QuranTranslation? translation;
  final ArabicFontSettings reading;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final index = data.indexOf(ayah);
    final parts = ayahDisplayParts(data, index);
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.dua.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            QuranAyahText(text: parts.body, number: ayah.ayah, look: look),
            if (translation case final t?) ...[
              const SizedBox(height: AppSpacing.md),
              Text.rich(
                quranRichText(t.textAt(index)),
                locale: Locale(t.info.languageCode),
                style: readingBanglaStyle(
                  textTheme.bodyLarge,
                  reading,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.quranShareTranslator(
                  quranTranslationCredit(context, t.info, version: t.version),
                ),
                style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Divider(color: tokens.dua.withValues(alpha: 0.3), height: 1),
            const SizedBox(height: AppSpacing.md),
            Text(
              context.surahAyahLabel(ayah),
              textAlign: TextAlign.center,
              style: textTheme.titleSmall?.copyWith(
                color: tokens.dua,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.quranShareFooter(l10n.appTitle),
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

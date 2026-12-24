import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../data/quran_download_store.dart';
import '../../quran_journey/presentation/quran_journey_lab_screen.dart';
import '../domain/quran_download.dart';
import 'quran_audio_downloads_screen.dart';
import 'quran_audio_test_screen.dart';
import 'quran_l10n.dart';
import 'quran_playlist_test_screen.dart';
import 'widgets/quran_look.dart';

/// Opens the downloads page over the whole app.
Future<void> openQuranDownloads(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const QuranDownloadsScreen()));

/// "ডাউনলোড": tafsirs (and later translations) that are kept on the phone
/// once downloaded, so they open without internet.
class QuranDownloadsScreen extends ConsumerWidget {
  const QuranDownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final states = ref.watch(quranDownloadsProvider).value ?? const {};

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.quranDownloads),
      ),
      body: ListView(
        padding: EdgeInsets.all(tokens.pagePadding),
        children: [
          Text(
            l10n.quranDownloadsHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.quranDownloadsTafsir,
            style: theme.textTheme.titleSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final item in quranDownloads)
            if (item.kind == QuranDownloadKind.tafsir)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _DownloadCard(
                  item: item,
                  status: states[item.id] ?? const QuranNotDownloaded(),
                ),
              ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.quranDownloadsTranslations,
            style: theme.textTheme.titleSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.quranDownloadsHintTranslation,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final item in quranDownloadTranslations)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _DownloadCard(
                item: item,
                status: states[item.id] ?? const QuranNotDownloaded(),
              ),
            ),
          // Phase 0 recitation test (quran-audio-phase0.md); its words move
          // into the ARB files with the real player in Phase 1.
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: const Key('quran-audio-test'),
            onPressed: () => openQuranAudioTest(context),
            icon: const Icon(Icons.headphones_rounded),
            label: Text(
              context.isBangla ? 'তিলাওয়াত (পরীক্ষা)' : 'Recitation (test)',
            ),
          ),
          // Playlist Phase 01 developer page (quran-playlist.md); hidden in
          // normal release builds.
          if (quranPlaylistTestVisible) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const Key('quran-playlist-test'),
              onPressed: () => openQuranPlaylistTest(context),
              icon: const Icon(Icons.queue_music_rounded),
              label: Text(
                context.isBangla
                    ? 'প্লেলিস্ট (ডেভ পরীক্ষা)'
                    : 'Playlists (dev test)',
              ),
            ),
            // Daily Quran Journey developer page (quran-daily-journey.md).
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const Key('quran-journey-lab'),
              onPressed: () => openQuranJourneyLab(context),
              icon: const Icon(Icons.auto_stories_outlined),
              label: Text(
                context.isBangla
                    ? 'দৈনিক জার্নি (ডেভ পরীক্ষা)'
                    : 'Daily journey (dev test)',
              ),
            ),
          ],
          // Phase 2: downloaded recitation files (quran-audio-phase2.md).
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: const Key('quran-audio-storage'),
            onPressed: () => openQuranAudioStoragePage(context),
            icon: const Icon(Icons.sd_storage_outlined),
            label: Text(
              context.isBangla
                  ? 'তিলাওয়াত অডিওর স্টোরেজ'
                  : 'Recitation audio storage',
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadCard extends ConsumerWidget {
  const _DownloadCard({required this.item, required this.status});

  final QuranDownloadItem item;
  final QuranDownloadStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final controller = ref.read(quranDownloadsProvider.notifier);
    final size = AppNumberFormatter.localizeDigits(
      (item.bytes / (1024 * 1024)).toStringAsFixed(1),
      locale,
    );
    final source = item.version.isEmpty
        ? item.sourceName
        : '${item.sourceName} · ${l10n.quranVersion(AppNumberFormatter.localizeDigits(item.version, locale))}';

    Future<void> confirmDelete() async {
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
              child: Text(l10n.quranDownloadDelete),
            ),
          ],
        ),
      );
      if (yes == true) await controller.delete(item);
    }

    final failure = switch (status) {
      QuranNotDownloaded(:final failure?) => switch (failure) {
        'offline' => l10n.quranDownloadFailedOffline,
        'damaged' => l10n.quranDownloadFailedDamaged,
        _ => l10n.quranDownloadFailedServer,
      },
      _ => null,
    };

    return Container(
      padding: EdgeInsets.all(tokens.cardPadding),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tokens.quranSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.menu_book_rounded, color: tokens.quranInk),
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
                      '$source · ${l10n.quranDownloadSize(size)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          switch (status) {
            QuranDownloading(:final progress) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  color: tokens.quranAccent,
                  backgroundColor: tokens.quranSoft,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.quranDownloading(
                    AppNumberFormatter.localizeDigits(
                      '${(progress * 100).round()}',
                      locale,
                    ),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
            QuranDownloaded() => Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: tokens.success,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    l10n.quranDownloaded,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: confirmDelete,
                  child: Text(l10n.quranDownloadDelete),
                ),
              ],
            ),
            QuranNotDownloaded() => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (failure != null) ...[
                  Text(
                    failure,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.dangerColor,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                  ),
                  onPressed: () => controller.download(item),
                  icon: const Icon(Icons.download_rounded),
                  label: Text(
                    failure == null ? l10n.quranDownload : l10n.quranTryAgain,
                  ),
                ),
              ],
            ),
          },
        ],
      ),
    );
  }
}

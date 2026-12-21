import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import 'quran_ayah_view.dart';
import 'quran_look.dart';
import 'quran_star_badge.dart';

/// The app's mosque picture, drawn in the theme's accent and faded toward
/// the middle, as on the Quran's home cards.
class QuranMosqueArt extends StatelessWidget {
  const QuranMosqueArt({this.opacity = 0.32, this.flip = false, super.key});

  final double opacity;

  /// Fade toward the other side (for a picture on the end side).
  final bool flip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final direction = Directionality.of(context);
    final start = AlignmentDirectional.centerStart.resolve(direction);
    final end = AlignmentDirectional.centerEnd.resolve(direction);
    return ExcludeSemantics(
      child: Opacity(
        opacity: opacity,
        child: ShaderMask(
          shaderCallback: (rect) => LinearGradient(
            begin: flip ? start : end,
            end: flip ? end : start,
            colors: [
              tokens.textPrimary.withValues(alpha: 0),
              tokens.textPrimary,
            ],
            stops: const [0.0, 0.7],
          ).createShader(rect),
          blendMode: BlendMode.dstIn,
          child: ColorFiltered(
            colorFilter: ColorFilter.mode(tokens.quranAccent, BlendMode.srcIn),
            child: Image.asset(
              'assets/images/home/cover.webp',
              fit: BoxFit.cover,
              alignment: flip ? Alignment.centerRight : Alignment.centerLeft,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

/// A surah's opening in the reader: a soft banner with the mosque
/// picture, the Arabic name, where it was revealed and its ayahs; then
/// the bismillah between two small ornaments (not for 1, where it is ayah
/// 1, nor 9).
class QuranSurahIntro extends StatelessWidget {
  const QuranSurahIntro({
    required this.surah,
    required this.look,
    this.bismillah,
    super.key,
  });

  final SurahInfo surah;
  final QuranTextLook look;
  final String? bismillah;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final meta = [
      surah.isMakki ? l10n.quranMakki : l10n.quranMadani,
      l10n.quranAyahCount(context.qn(surah.ayahCount)),
    ].join(' • ');
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            label:
                '${l10n.quranSurahName(context.surahName(surah.number))}, '
                '$meta',
            excludeSemantics: true,
            child: Container(
              clipBehavior: Clip.antiAlias,
              constraints: const BoxConstraints(minHeight: 120),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tokens.quranSoft,
                    Color.lerp(tokens.quranSoft, tokens.cardBackground, 0.6)!,
                  ],
                ),
              ),
              child: Stack(
                children: [
                  const PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: 150,
                    child: QuranMosqueArt(opacity: 0.38, flip: true),
                  ),
                  const PositionedDirectional(
                    end: 0,
                    top: 0,
                    bottom: 0,
                    width: 110,
                    child: QuranMosqueArt(opacity: 0.16),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            surah.nameAr,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: 'Hafs',
                              fontFamilyFallback: const ['NotoNaskhArabic'],
                              fontSize: 34,
                              height: 1.6,
                              color: tokens.textPrimary,
                            ),
                          ),
                          Text(
                            meta,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (bismillah != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Row(
                children: [
                  const Expanded(child: _OrnamentLine(start: true)),
                  Flexible(
                    flex: 4,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Text(
                        look.display(bismillah!),
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        locale: const Locale('ar'),
                        style: look
                            .style(tokens.textPrimary)
                            .copyWith(fontSize: look.fontSize * 0.9),
                      ),
                    ),
                  ),
                  const Expanded(child: _OrnamentLine(start: false)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A thin accent line ending in a small star, beside the bismillah.
class _OrnamentLine extends StatelessWidget {
  const _OrnamentLine({required this.start});

  final bool start;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final line = Expanded(
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              tokens.quranAccent.withValues(alpha: start ? 0 : 0.7),
              tokens.quranAccent.withValues(alpha: start ? 0.7 : 0),
            ],
          ),
        ),
      ),
    );
    final star = SizedBox.square(
      dimension: 16,
      child: CustomPaint(
        painter: QuranStarPainter(
          color: tokens.quranAccent,
          strokeWidth: 1.2,
          fill: tokens.quranAccent.withValues(alpha: 0.25),
        ),
      ),
    );
    return ExcludeSemantics(
      child: Row(
        textDirection: TextDirection.ltr,
        children: start ? [line, star] : [star, line],
      ),
    );
  }
}

/// The light row under an ayah: tafsir on one side, bookmark and the
/// ayah's menu on the other.
class QuranAyahFooter extends StatelessWidget {
  const QuranAyahFooter({
    required this.bookmarked,
    required this.onTafsir,
    required this.onBookmark,
    required this.onMore,
    this.bookmarkColor,
    super.key,
  });

  final bool bookmarked;
  final Color? bookmarkColor;
  final VoidCallback onTafsir;
  final VoidCallback onBookmark;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        TextButton.icon(
          onPressed: onTafsir,
          style: TextButton.styleFrom(
            foregroundColor: tokens.textSecondary,
            minimumSize: const Size(48, 44),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
          icon: const Icon(Icons.menu_book_outlined, size: 20),
          label: Text(l10n.quranTafsir),
        ),
        const Spacer(),
        IconButton(
          tooltip: bookmarked
              ? l10n.quranBookmarkRemove
              : l10n.quranBookmarkAdd,
          onPressed: onBookmark,
          icon: Icon(
            bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            color: bookmarked
                ? (bookmarkColor ?? tokens.quranAccent)
                : tokens.textSecondary,
          ),
        ),
        IconButton(
          tooltip: l10n.quranMore,
          onPressed: onMore,
          icon: Icon(Icons.more_horiz_rounded, color: tokens.textSecondary),
        ),
      ],
    );
  }
}

/// The room the floating ayah bar takes at the reader's foot, so a bar
/// shown there (a snack bar) sits above it.
const double quranAyahNavBarRoom = 84;

/// The floating bar at the bottom: previous ayah, "আয়াত ১ / ২৮৬ ⌄" (tap
/// to pick one), next ayah.
class QuranAyahNavBar extends StatelessWidget {
  const QuranAyahNavBar({
    required this.ayah,
    required this.total,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
    super.key,
  });

  final int ayah;
  final int total;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget divider() =>
        Container(width: 1, height: 28, color: tokens.borderColor);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Material(
          color: tokens.cardBackground,
          elevation: 3,
          shadowColor: tokens.textPrimary.withValues(alpha: 0.25),
          shape: StadiumBorder(side: BorderSide(color: tokens.borderColor)),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(
              children: [
                IconButton(
                  tooltip: l10n.quranPrevAyah,
                  onPressed: onPrevious,
                  style: IconButton.styleFrom(
                    backgroundColor: onPrevious == null
                        ? null
                        : tokens.quranSoft,
                  ),
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: onPrevious == null
                        ? tokens.textMuted
                        : tokens.quranInk,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                divider(),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: l10n.quranGoToAyah,
                    child: InkWell(
                      onTap: onPick,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                l10n.quranAyahOfTotal(
                                  context.qn(ayah),
                                  context.qn(total),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.expand_more_rounded,
                              color: tokens.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                divider(),
                const SizedBox(width: AppSpacing.xs),
                IconButton.filled(
                  tooltip: l10n.quranNextAyah,
                  onPressed: onNext,
                  style: IconButton.styleFrom(
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                    disabledBackgroundColor: tokens.borderColor,
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The ayahs of [surah] as a grid of numbers; the picked one, or null.
Future<int?> showQuranAyahNumberPicker({
  required BuildContext context,
  required SurahInfo surah,
  required int current,
  int first = 1,
  int? last,
}) {
  return showAppBottomSheet<int>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) {
      final tokens = sheetContext.tokens;
      final l10n = AppLocalizations.of(sheetContext);
      final theme = Theme.of(sheetContext);
      final end = last ?? surah.ayahCount;
      final count = end - first + 1;
      return SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.6,
        child: Column(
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
                l10n.quranAyahPickerTitle(sheetContext.surahName(surah.number)),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 64,
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.sm,
                ),
                itemCount: count,
                itemBuilder: (context, i) {
                  final ayah = first + i;
                  final selected = ayah == current;
                  return Material(
                    color: selected ? tokens.quranAccent : tokens.quranSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      onTap: () => Navigator.of(context).pop(ayah),
                      child: Center(
                        child: Text(
                          context.qn(ayah),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: selected
                                ? tokens.quranOnAccent
                                : tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// The ayah number at the start of an ayah: the reader's star badge.
class QuranAyahNumberColumn extends StatelessWidget {
  const QuranAyahNumberColumn({
    required this.number,
    required this.look,
    super.key,
  });

  final int number;
  final QuranTextLook look;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: look.fontSize * 0.25),
    child: AyahNumberBadge(
      number: number,
      size: (look.fontSize * 0.9).clamp(30.0, 46.0),
    ),
  );
}

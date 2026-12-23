import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../quran_listen_screen.dart';
import 'quran_look.dart';

/// "🎧 তিলাওয়াত শুনুন / সূরা ও আয়াত বেছে নিন" under the Quran page's top
/// card (audio UI Scene 01). Opens "তিলাওয়াত শুনুন"; nothing plays from
/// here.
class QuranListenEntryCard extends StatelessWidget {
  const QuranListenEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(20);
    return Material(
      key: const Key('quran-listen-entry'),
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: tokens.quranAccent.withValues(alpha: 0.45)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: () => openQuranListen(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: tokens.quranSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.headphones_rounded,
                  size: 30,
                  color: tokens.quranInk,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                color: tokens.borderColor,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.quranListenTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.quranListenEntryHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              // A small sound wave; dropped on very narrow screens.
              if (MediaQuery.sizeOf(context).width >= 340)
                ExcludeSemantics(
                  child: CustomPaint(
                    size: const Size(64, 32),
                    painter: _WavePainter(tokens.quranAccent),
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded, color: tokens.quranInk),
            ],
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.color);

  final Color color;

  static const _heights = [
    0.3,
    0.55,
    0.8,
    0.45,
    1.0,
    0.6,
    0.35,
    0.75,
    0.5,
    0.9,
    0.4,
    0.65,
    0.3,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final step = size.width / _heights.length;
    for (var i = 0; i < _heights.length; i++) {
      final x = step * (i + 0.5);
      final h = size.height * _heights[i];
      canvas.drawLine(
        Offset(x, (size.height - h) / 2),
        Offset(x, (size.height + h) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.color != color;
}

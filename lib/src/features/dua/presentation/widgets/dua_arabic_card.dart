import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../utils/dua_l10n_helper.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../widgets/quran_arabic_text.dart';

/// An immersive card displaying the Arabic scripture.
/// Includes support for copy actions, dynamic haptic repeat counts (Tasbih counter) and tap ripple waves.
class DuaArabicCard extends StatefulWidget {
  const DuaArabicCard({
    required this.arabicText,
    required this.fontSize,
    required this.fontMode,
    required this.recommendedCount,
    required this.onCompleted,
    required this.accentColor,
    this.bold = false,
    this.lineHeight = 1.9,
    super.key,
  });

  final String arabicText;
  final double fontSize;
  final ArabicFontMode fontMode;
  final int recommendedCount;
  final VoidCallback onCompleted;
  final Color accentColor;
  final bool bold;
  final double lineHeight;

  @override
  State<DuaArabicCard> createState() => _DuaArabicCardState();
}

class _DuaArabicCardState extends State<DuaArabicCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _rippleController;
  int _tapCount = 0;
  bool _burstActive = false;

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void dispose() {
    _rippleController.dispose();
    super.dispose();
  }

  void _onTapCounter() {
    if (_burstActive) return;

    HapticFeedback.mediumImpact();
    _rippleController.forward(from: 0.0);

    setState(() {
      _tapCount++;
    });

    if (_tapCount >= widget.recommendedCount) {
      // Completed!
      setState(() {
        _burstActive = true;
      });
      HapticFeedback.heavyImpact();
      widget.onCompleted();

      // Reset count after a short delay to let user see success state
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          setState(() {
            _tapCount = 0;
            _burstActive = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final goldColor = tokens.warning;
    final onPrimary = colorScheme.onPrimary;

    final highlightColor = widget.accentColor;

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Premium Sanctuary background with radial glow
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              widget.recommendedCount > 1
                  ? 56.0
                  : AppSpacing
                        .lg, // padding at bottom for Tasbih Counter if active
            ),
            decoration: BoxDecoration(
              color: _burstActive
                  ? goldColor.withValues(alpha: 0.08)
                  : highlightColor.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              border: Border.all(
                color: _burstActive
                    ? goldColor.withValues(alpha: 0.5)
                    : highlightColor.withValues(alpha: 0.15),
                width: _burstActive ? 2.0 : 1.0,
              ),
              gradient: RadialGradient(
                colors: _burstActive
                    ? [
                        goldColor.withValues(alpha: 0.18),
                        goldColor.withValues(alpha: 0.02),
                      ]
                    : [
                        highlightColor.withValues(alpha: 0.10),
                        highlightColor.withValues(alpha: 0.01),
                      ],
                center: Alignment.center,
                radius: 1.3,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: widget.arabicText));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(DuaL10nHelper.copied(context))),
                      );
                    },
                    icon: Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: highlightColor,
                    ),
                    visualDensity: VisualDensity.compact,
                    tooltip: DuaL10nHelper.copyArabic(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                QuranArabicText(
                  text: widget.arabicText,
                  fontSize: widget.fontSize,
                  fontMode: widget.fontMode,
                  bold: widget.bold,
                  lineHeight: widget.lineHeight,
                  color: tokens.textPrimary,
                ),
              ],
            ),
          ),

          // 2. Tap Ripple overlay
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _rippleController,
                builder: (context, child) {
                  if (!_rippleController.isAnimating) {
                    return const SizedBox.shrink();
                  }
                  return Center(
                    child: FractionallySizedBox(
                      widthFactor: _rippleController.value * 2.5,
                      heightFactor: _rippleController.value * 2.5,
                      child: _RippleAnimation(
                        value: _rippleController.value,
                        color: _burstActive ? goldColor : highlightColor,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 3. Golden burst shine overlay upon completion
          if (_burstActive)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    boxShadow: [
                      BoxShadow(
                        color: goldColor.withValues(alpha: 0.12),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 4. Ripple Tasbih Counter Orb floating at bottom center
          if (widget.recommendedCount > 1)
            Positioned(
              bottom: 12,
              child: GestureDetector(
                onTap: _onTapCounter,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _burstActive ? goldColor : highlightColor,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: (_burstActive ? goldColor : highlightColor)
                            .withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _burstActive
                            ? Icons.check_circle_rounded
                            : Icons.fingerprint_rounded,
                        color: onPrimary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _burstActive
                            ? DuaL10nHelper.complete(context)
                            : DuaL10nHelper.isBangla(context)
                            ? '${AppTimeFormatter.localizeDigits(_tapCount.toString(), 'bn')} / ${AppTimeFormatter.localizeDigits(widget.recommendedCount.toString(), 'bn')}'
                            : '$_tapCount / ${widget.recommendedCount}',
                        style: TextStyle(
                          color: onPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Helper animation widget drawing expanding rings in the background on tap.
class _RippleAnimation extends StatelessWidget {
  const _RippleAnimation({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: (1.0 - value).clamp(0.0, 1.0),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: 0.35),
            width: 2.0 + (value * 8.0),
          ),
          color: color.withValues(alpha: 0.05 + (0.15 * (1.0 - value))),
        ),
      ),
    );
  }
}

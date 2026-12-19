import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import 'quran_look.dart';

/// An empty or error state: an icon in a soft circle, a title, a line
/// under it and at most one button.
class QuranStateCard extends StatelessWidget {
  const QuranStateCard({
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
    this.primary = true,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// A filled button (true) or an outlined one.
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: tokens.quranSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: tokens.quranInk),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              body!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.md),
            primary
                ? FilledButton(
                    onPressed: onAction,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      backgroundColor: tokens.quranAccent,
                      foregroundColor: tokens.quranOnAccent,
                    ),
                    child: Text(actionLabel!),
                  )
                : OutlinedButton(
                    onPressed: onAction,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor: tokens.textPrimary,
                    ),
                    child: Text(actionLabel!),
                  ),
          ],
        ],
      ),
    );
  }
}

/// Grey bars in the shape of the Quran's list rows, while it loads.
class QuranListSkeleton extends StatelessWidget {
  const QuranListSkeleton({this.rows = 6, super.key});

  final int rows;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: tokens.borderColor,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
    return ExcludeSemantics(
      child: Column(
        children: [
          for (var i = 0; i < rows; i++)
            SizedBox(
              height: 68,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tokens.cardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.borderColor),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(
                          widthFactor: const [0.5, 0.62, 0.44][i % 3],
                          child: bar(double.infinity, 14),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        bar(80, 10),
                      ],
                    ),
                  ),
                  bar(56, 18),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

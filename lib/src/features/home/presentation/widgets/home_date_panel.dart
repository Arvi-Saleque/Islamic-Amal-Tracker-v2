import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/home_date_provider.dart';

/// Premium tri-date panel showing Bangla solar, Gregorian, and Hijri dates
/// as stacked pill-rows inside a single decorated container.
class HomeDatePanel extends ConsumerWidget {
  const HomeDatePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(homeDateProvider);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        children: [
          _DatePillRow(
            label: l10n.homeDateLabelBangla,
            labelColor: tokens.successColor,
            dateText: data.bengaliBanglaFull,
            dateTextDirection: TextDirection.ltr,
            isAccented: false,
            tokens: tokens,
          ),
          Divider(height: 1, color: tokens.dividerColor),
          _DatePillRow(
            label: l10n.homeDateLabelEnglish,
            labelColor: tokens.textMuted,
            dateText: data.gregorianFull,
            dateTextDirection: TextDirection.ltr,
            isAccented: false,
            tokens: tokens,
          ),
          Divider(height: 1, color: tokens.dividerColor),
          _DatePillRow(
            label: l10n.homeDateLabelHijri,
            labelColor: tokens.prayerAccent,
            dateText: data.hijriFull,
            dateTextDirection: TextDirection.rtl,
            isAccented: true,
            tokens: tokens,
          ),
        ],
      ),
    );
  }
}

class _DatePillRow extends StatelessWidget {
  const _DatePillRow({
    required this.label,
    required this.labelColor,
    required this.dateText,
    required this.dateTextDirection,
    required this.isAccented,
    required this.tokens,
  });

  final String label;
  final Color labelColor;
  final String dateText;
  final TextDirection dateTextDirection;
  final bool isAccented;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final dateStyle = isAccented
        ? textTheme.bodyMedium?.copyWith(
            color: tokens.prayerAccent,
            fontWeight: FontWeight.w700,
            height: AppLineHeights.arabic,
          )
        : textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
          );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          // Calendar system label pill
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: labelColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: labelColor.withValues(alpha: 0.28)),
            ),
            child: Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: labelColor,
                fontWeight: FontWeight.w800,
                fontSize: 10,
                height: isAccented ? AppLineHeights.arabic : null,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),

          // Date value — right-aligned
          Expanded(
            child: Text(
              dateText,
              textDirection: dateTextDirection,
              textAlign: TextAlign.end,
              style: dateStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

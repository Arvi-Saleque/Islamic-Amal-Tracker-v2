import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../utils/dua_l10n_helper.dart';

class DuaNeedChips extends StatelessWidget {
  const DuaNeedChips({
    required this.selectedNeedId,
    required this.onNeedSelected,
    super.key,
  });

  final String? selectedNeedId;
  final ValueChanged<String?> onNeedSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final needs = [
      (
        'protection',
        DuaL10nHelper.needProtection(context),
        Icons.shield_outlined,
      ),
      (
        'forgiveness',
        DuaL10nHelper.needForgiveness(context),
        Icons.favorite_border_rounded,
      ),
      ('sadness', DuaL10nHelper.needSadness(context), Icons.cloud_outlined),
      ('rizq', DuaL10nHelper.needRizq(context), Icons.spa_outlined),
      (
        'debt',
        DuaL10nHelper.needDebt(context),
        Icons.account_balance_wallet_outlined,
      ),
      (
        'parents',
        DuaL10nHelper.needParents(context),
        Icons.family_restroom_outlined,
      ),
      ('study', DuaL10nHelper.needStudy(context), Icons.menu_book_rounded),
      ('sleep', DuaL10nHelper.needSleep(context), Icons.nights_stay_outlined),
      (
        'travel',
        DuaL10nHelper.needTravel(context),
        Icons.flight_takeoff_rounded,
      ),
      ('morning', DuaL10nHelper.needMorning(context), Icons.wb_sunny_outlined),
      (
        'evening',
        DuaL10nHelper.needEvening(context),
        Icons.brightness_3_outlined,
      ),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        scrollDirection: Axis.horizontal,
        itemCount: needs.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final need = needs[index];
          final id = '__need_${need.$1}__';
          final isSelected = selectedNeedId == id;

          final bgColor = isSelected
              ? tokens.duaAccent.withValues(alpha: 0.15)
              : tokens.cardBackground;
          final borderColor = isSelected
              ? tokens.duaAccent
              : tokens.cardBackgroundSoft;
          final textColor = isSelected ? tokens.dua : tokens.textSecondary;
          final iconColor = isSelected ? tokens.dua : tokens.textMuted;

          return Material(
            color: bgColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              side: BorderSide(color: borderColor, width: 1.0),
            ),
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                if (isSelected) {
                  onNeedSelected(null);
                } else {
                  onNeedSelected(id);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(need.$3, size: 16, color: iconColor),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      need.$2,
                      style: textTheme.labelMedium?.copyWith(
                        color: textColor,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

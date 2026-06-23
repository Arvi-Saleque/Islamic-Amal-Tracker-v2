import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

enum LocationSetupMethod { gps, manual }

Future<LocationSetupMethod?> showLocationMethodSelector(BuildContext context) {
  return showModalBottomSheet<LocationSetupMethod>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _LocationMethodSelectorSheet(),
  );
}

class _LocationMethodSelectorSheet extends StatelessWidget {
  const _LocationMethodSelectorSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    return PremiumBottomSheet(
      title: l10n.locationMethodTitle,
      icon: Icons.my_location_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
          _MethodCard(
            icon: Icons.gps_fixed_rounded,
            title: l10n.locationMethodGps,
            subtitle: l10n.locationMethodGpsSubtitle,
            onTap: () => Navigator.of(context).pop(LocationSetupMethod.gps),
          ),
          const SizedBox(height: AppSpacing.md),
          _MethodCard(
            icon: Icons.map_rounded,
            title: l10n.locationMethodManual,
            subtitle: l10n.locationMethodManualSubtitle,
            onTap: () => Navigator.of(context).pop(LocationSetupMethod.manual),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + AppSpacing.xl),
        ],
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: tokens.cardBackground,
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            border: Border.all(color: tokens.borderColor),
            borderRadius: BorderRadius.circular(tokens.cardRadius),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.primaryAccent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: tokens.primaryAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: tokens.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

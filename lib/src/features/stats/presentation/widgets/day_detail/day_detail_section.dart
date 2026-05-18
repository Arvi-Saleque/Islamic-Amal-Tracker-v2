part of '../../stats_screen.dart';

class DayDetailSection extends StatelessWidget {
  const DayDetailSection({
    required this.title,
    required this.icon,
    required this.accent,
    required this.children,
    super.key,
    this.privacyNote,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final List<Widget> children;
  final String? privacyNote;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final visibleChildren = children.isEmpty
        ? [DayDetailEmptyRow(message: l10n.statsNothingTargetedForDay)]
        : children;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: PremiumCard(
        accent: accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PremiumRoundIconBadge(
                  icon: icon,
                  accent: accent,
                  size: AppIconSizes.action,
                  iconSize: AppIconSizes.md,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            if (privacyNote != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                privacyNote!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < visibleChildren.length; i++) ...[
              if (i > 0) Divider(color: tokens.dividerColor),
              visibleChildren[i],
            ],
          ],
        ),
      ),
    );
  }
}

class DayDetailEmptyRow extends StatelessWidget {
  const DayDetailEmptyRow({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: AppIconSizes.action,
            height: AppIconSizes.action,
            decoration: BoxDecoration(
              color: tokens.cardBackgroundSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: tokens.dividerColor),
            ),
            child: Icon(
              Icons.inbox_outlined,
              size: AppIconSizes.md,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

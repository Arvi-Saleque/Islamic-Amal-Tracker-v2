part of '../../stats_screen.dart';

class DayDetailSection extends StatefulWidget {
  const DayDetailSection({
    required this.title,
    required this.icon,
    required this.accent,
    required this.children,
    super.key,
    this.privacyNote,
    this.initiallyExpanded = false,
    this.isCollapsible = true,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final List<Widget> children;
  final String? privacyNote;
  final bool initiallyExpanded;
  final bool isCollapsible;

  @override
  State<DayDetailSection> createState() => _DayDetailSectionState();
}

class _DayDetailSectionState extends State<DayDetailSection> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded || !widget.isCollapsible;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final visibleChildren = widget.children.isEmpty
        ? [DayDetailEmptyRow(message: l10n.statsNothingTargetedForDay)]
        : widget.children;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: PremiumCard(
        accent: widget.accent,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: widget.isCollapsible
                  ? () => setState(() => _isExpanded = !_isExpanded)
                  : null,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              child: Row(
                children: [
                  PremiumRoundIconBadge(
                    icon: widget.icon,
                    accent: widget.accent,
                    size: 34,
                    iconSize: AppIconSizes.md - 2,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (widget.isCollapsible) ...[
                    const SizedBox(width: AppSpacing.sm),
                    AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: tokens.textMuted,
                        size: 22,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.privacyNote != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.privacyNote!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  for (var i = 0; i < visibleChildren.length; i++) ...[
                    if (i > 0) Divider(color: tokens.dividerColor, height: 16),
                    visibleChildren[i],
                  ],
                ],
              ),
              crossFadeState: _isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 250),
            ),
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
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tokens.cardBackgroundSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: tokens.dividerColor),
            ),
            child: Icon(
              Icons.inbox_outlined,
              size: 16,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(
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

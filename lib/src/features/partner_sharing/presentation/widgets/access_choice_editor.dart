import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/partner_access_models.dart';
import '../partner_access_format.dart';

/// "সারাংশ" / "পূর্ণ": the two levels as option cards (add friend, accept).
class PartnerAccessLevelPicker extends StatelessWidget {
  const PartnerAccessLevelPicker({
    required this.level,
    required this.onChanged,
    super.key,
  });

  final PartnerAccessLevel level;
  final ValueChanged<PartnerAccessLevel> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _LevelOption(
            key: const ValueKey('partner-access-level-summary'),
            title: l10n.partnerAccessSummary,
            hint: l10n.partnerAccessSummaryHint,
            icon: Icons.insights_rounded,
            selected: level != PartnerAccessLevel.full,
            onTap: () => onChanged(PartnerAccessLevel.summary),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _LevelOption(
            key: const ValueKey('partner-access-level-full'),
            title: l10n.partnerAccessFull,
            hint: l10n.partnerAccessFullHint,
            icon: Icons.calendar_view_day_rounded,
            selected: level == PartnerAccessLevel.full,
            onTap: () => onChanged(PartnerAccessLevel.full),
          ),
        ),
      ],
    );
  }
}

class _LevelOption extends StatelessWidget {
  const _LevelOption({
    required this.title,
    required this.hint,
    required this.icon,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String title;
  final String hint;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      child: PremiumCard(
        accent: tokens.primaryAccent,
        selected: selected,
        borderWidth: selected ? 1.5 : 1,
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: AppIconSizes.md,
                  color: selected ? tokens.primaryAccent : tokens.textMuted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(icon, size: AppIconSizes.sm, color: tokens.textMuted),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              hint,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The parts, the private choice, earlier days and how long: everything a
/// full access needs. Every part starts unticked.
class PartnerAccessPartsEditor extends StatelessWidget {
  const PartnerAccessPartsEditor({
    required this.choice,
    required this.friendName,
    required this.onChanged,
    super.key,
  });

  final PartnerAccessChoice choice;
  final String friendName;
  final ValueChanged<PartnerAccessChoice> onChanged;

  Future<void> _toggleMood(BuildContext context, bool on) async {
    if (!on) {
      onChanged(
        choice.copyWith(
          scopes: {...choice.scopes}..remove(PartnerAccessScope.mood),
        ),
      );
      return;
    }
    final l10n = AppLocalizations.of(context);
    final confirmed = await showPremiumConfirmDialog(
      context: context,
      title: l10n.partnerAccessMoodConfirmTitle,
      content: l10n.partnerAccessMoodConfirmBody(friendName),
      cancelText: l10n.cancel,
      confirmText: l10n.partnerAccessMoodConfirmYes,
      isDanger: false,
    );
    if (confirmed == true) {
      onChanged(
        choice.copyWith(scopes: {...choice.scopes, PartnerAccessScope.mood}),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final allSelected =
        choice.regularScopes.length == PartnerAccessScope.regular.length;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(
        text,
        style: textTheme.titleSmall?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.partnerAccessPartsTitle,
                style: textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('partner-access-select-all'),
              onPressed: () => onChanged(choice.selectAll(!allSelected)),
              child: Text(l10n.partnerAccessSelectAll),
            ),
          ],
        ),
        PremiumCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            children: [
              for (final scope in PartnerAccessScope.regular)
                CheckboxListTile(
                  key: ValueKey('partner-access-scope-${scope.rpcValue}'),
                  value: choice.scopes.contains(scope),
                  onChanged: (_) => onChanged(choice.toggle(scope)),
                  activeColor: tokens.primaryAccent,
                  checkColor: tokens.textInverse,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  title: Text(
                    l10n.scopeLabel(scope),
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!choice.isComplete)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              l10n.partnerAccessPickParts,
              style: textTheme.bodySmall?.copyWith(color: tokens.warningColor),
            ),
          ),
        label(l10n.partnerAccessPrivateTitle),
        PremiumCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: SwitchListTile(
            key: const ValueKey('partner-access-mood'),
            value: choice.sharesMood,
            onChanged: (on) => _toggleMood(context, on),
            activeThumbColor: tokens.primaryAccent,
            title: Text(
              l10n.partnerScopeMood,
              style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
            subtitle: Text(
              l10n.partnerScopeMoodHint,
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PartnerAccessNeverNote(text: l10n.partnerAccessNever),
        label(l10n.partnerAccessOldDays),
        PremiumSegmentedControl<bool>(
          value: choice.fromToday,
          accent: tokens.primaryAccent,
          options: [
            PremiumSegmentedOption(
              value: true,
              label: l10n.partnerAccessFromToday,
            ),
            PremiumSegmentedOption(
              value: false,
              label: l10n.partnerAccessAllPast,
            ),
          ],
          onChanged: (value) => onChanged(choice.copyWith(fromToday: value)),
        ),
        label(l10n.partnerAccessHowLong),
        PremiumSegmentedControl<PartnerAccessDuration>(
          value: choice.duration,
          accent: tokens.primaryAccent,
          options: [
            PremiumSegmentedOption(
              value: PartnerAccessDuration.sevenDays,
              label: l10n.partnerAccess7Days,
            ),
            PremiumSegmentedOption(
              value: PartnerAccessDuration.thirtyDays,
              label: l10n.partnerAccess30Days,
            ),
            PremiumSegmentedOption(
              value: PartnerAccessDuration.untilStopped,
              label: l10n.partnerAccessUntilStopped,
            ),
          ],
          onChanged: (value) => onChanged(choice.copyWith(duration: value)),
        ),
        if (choice.keptExpiresAt case final until?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              l10n.partnerAccessExpiresOn(l10n.dayMonth(until)),
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ),
      ],
    );
  }
}

/// The fixed "never shared" line, with a lock.
class PartnerAccessNeverNote extends StatelessWidget {
  const PartnerAccessNeverNote({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: AppIconSizes.sm,
            color: tokens.textMuted,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

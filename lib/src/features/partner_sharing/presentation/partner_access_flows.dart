import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/partner_access_models.dart';
import '../data/partner_sharing_models.dart';
import 'access_history_screen.dart';
import 'partner_access_format.dart';
import 'providers/partner_access_providers.dart';
import 'providers/partner_sharing_controller.dart';
import 'shared_day_screen.dart';
import 'widgets/access_choice_editor.dart';

/// Where the parts sheet was opened from: it changes the titles and the
/// last button.
enum PartnerAccessFlow { send, accept, change }

/// The parts sheet, then a confirm step: returns the choice, or null when
/// the user backs out. Only for a full access (summary needs no sheet).
Future<PartnerAccessChoice?> showPartnerAccessChoiceSheet(
  BuildContext context, {
  required String friendName,
  required PartnerAccessFlow flow,
  PartnerAccessChoice? initial,
}) {
  return showAppBottomSheet<PartnerAccessChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (context) => PartnerAccessChoiceSheet(
      friendName: friendName,
      flow: flow,
      initial:
          initial ?? const PartnerAccessChoice(level: PartnerAccessLevel.full),
    ),
  );
}

class PartnerAccessChoiceSheet extends StatefulWidget {
  const PartnerAccessChoiceSheet({
    required this.friendName,
    required this.flow,
    required this.initial,
    super.key,
  });

  final String friendName;
  final PartnerAccessFlow flow;
  final PartnerAccessChoice initial;

  @override
  State<PartnerAccessChoiceSheet> createState() =>
      _PartnerAccessChoiceSheetState();
}

class _PartnerAccessChoiceSheetState extends State<PartnerAccessChoiceSheet> {
  late PartnerAccessChoice _choice = widget.initial.copyWith(
    level: PartnerAccessLevel.full,
  );
  bool _confirming = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = widget.friendName;
    if (_confirming) {
      return PremiumBottomSheet(
        title: switch (widget.flow) {
          PartnerAccessFlow.send => l10n.partnerAccessConfirmTitle(name),
          PartnerAccessFlow.accept => l10n.partnerAccessConfirmAcceptTitle(
            name,
          ),
          PartnerAccessFlow.change => l10n.partnerAccessConfirmChangeTitle(
            name,
          ),
        },
        children: [
          PartnerAccessConfirmSummary(
            choice: _choice,
            friendName: name,
            leadOnAccept: widget.flow == PartnerAccessFlow.send,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('partner-access-back'),
                  onPressed: () => setState(() => _confirming = false),
                  child: Text(l10n.partnerAccessBack),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  key: const ValueKey('partner-access-confirm'),
                  onPressed: () => Navigator.of(context).pop(_choice),
                  child: Text(switch (widget.flow) {
                    PartnerAccessFlow.send => l10n.partnerAccessSend,
                    PartnerAccessFlow.accept => l10n.partnerAccessAccept,
                    PartnerAccessFlow.change => l10n.partnerAccessSave,
                  }),
                ),
              ),
            ],
          ),
        ],
      );
    }
    return PremiumBottomSheet(
      title: switch (widget.flow) {
        PartnerAccessFlow.send => l10n.partnerAccessAddTitle(name),
        PartnerAccessFlow.accept => l10n.partnerAccessWhatYouShow(name),
        PartnerAccessFlow.change => l10n.partnerAccessSheetTitle(name),
      },
      subtitle: l10n.partnerAccessFullSubtitle,
      children: [
        PartnerAccessPartsEditor(
          choice: _choice,
          friendName: name,
          onChanged: (choice) => setState(() => _choice = choice),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.cancel),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                key: const ValueKey('partner-access-next'),
                onPressed:
                    _choice.isComplete && _choice.regularScopes.isNotEmpty
                    ? () => setState(() => _confirming = true)
                    : null,
                child: Text(l10n.onboardingNext),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// What the friend will see, in plain lines (the confirm step).
class PartnerAccessConfirmSummary extends StatelessWidget {
  const PartnerAccessConfirmSummary({
    required this.choice,
    required this.friendName,
    this.leadOnAccept = false,
    super.key,
  });

  final PartnerAccessChoice choice;
  final String friendName;

  /// A request: the friend sees it only after accepting.
  final bool leadOnAccept;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final days = choice.duration.days;

    Widget line(IconData icon, String text, {Color? color}) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: AppIconSizes.sm,
            color: color ?? tokens.successColor,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );

    final until = choice.keptExpiresAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          leadOnAccept
              ? l10n.partnerAccessConfirmLeadOnAccept(friendName)
              : l10n.partnerAccessConfirmLead(friendName),
          style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumCard(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final scope in PartnerAccessScope.regular)
                if (choice.scopes.contains(scope))
                  line(Icons.check_rounded, l10n.scopeLabel(scope)),
              line(
                Icons.history_rounded,
                choice.fromToday
                    ? l10n.partnerAccessConfirmFromDay(
                        l10n.dayMonth(choice.keptShareFrom ?? now),
                      )
                    : l10n.partnerAccessConfirmAllDays,
                color: tokens.textMuted,
              ),
              line(
                Icons.timer_outlined,
                until != null
                    ? l10n.partnerAccessExpiresOn(l10n.dayMonth(until))
                    : days == null
                    ? l10n.partnerAccessConfirmUntil
                    : l10n.partnerAccessConfirmForDays(l10n.digits(days)),
                color: tokens.textMuted,
              ),
              line(
                choice.sharesMood
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                choice.sharesMood
                    ? l10n.partnerAccessConfirmMoodOn
                    : l10n.partnerAccessConfirmMoodOff,
                color: tokens.textMuted,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        PartnerAccessNeverNote(text: l10n.partnerAccessConfirmFoot),
      ],
    );
  }
}

/// My own user id on a connection.
String myIdOn(PartnerConnection connection) =>
    connection.requesterId == connection.partnerUserId
    ? connection.receiverId
    : connection.requesterId;

/// The friend's display name (name, else email).
String partnerName(PartnerConnection connection) {
  final name = connection.partnerDisplayName?.trim();
  return name == null || name.isEmpty ? connection.partnerEmail : name;
}

/// What I show [connection]'s friend, with every action on it.
Future<void> showFriendAccessSheet(
  BuildContext context,
  PartnerConnection connection,
) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => FriendAccessSheet(connection: connection),
  );
}

class FriendAccessSheet extends ConsumerWidget {
  const FriendAccessSheet({required this.connection, super.key});

  final PartnerConnection connection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final name = partnerName(connection);
    final overview = ref.watch(partnerAccessOverviewProvider);
    final grant = overview.value?.given[connection.id];
    final level = grant?.effectiveLevel ?? PartnerAccessLevel.summary;
    final isLoading = ref.watch(partnerSharingControllerProvider).isLoading;
    final controller = ref.read(partnerSharingControllerProvider.notifier);
    final now = DateTime.now();

    Future<void> apply(PartnerAccessChoice choice) async {
      final ok = await controller.setAccess(connection.id, choice);
      if (ok && context.mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(l10n.partnerAccessSaved)));
      }
    }

    Future<void> change() async {
      final choice = await showPartnerAccessChoiceSheet(
        context,
        friendName: name,
        flow: PartnerAccessFlow.change,
        initial: PartnerAccessChoice.fromGrant(grant),
      );
      if (choice != null) await apply(choice);
    }

    Future<void> toSummary() async {
      final ok = await showPremiumConfirmDialog(
        context: context,
        title: l10n.partnerAccessSummaryConfirmTitle(name),
        content: l10n.partnerAccessSummaryConfirmBody(name),
        cancelText: l10n.cancel,
        confirmText: l10n.partnerAccessToSummary,
        isDanger: false,
      );
      if (ok == true) await apply(const PartnerAccessChoice());
    }

    Future<void> stop() async {
      final ok = await showPremiumConfirmDialog(
        context: context,
        title: l10n.partnerAccessStopConfirmTitle(name),
        content: l10n.partnerAccessStopNote(name),
        cancelText: l10n.cancel,
        confirmText: l10n.partnerAccessStop,
        isDanger: true,
      );
      if (ok == true) {
        await apply(const PartnerAccessChoice(level: PartnerAccessLevel.none));
      }
    }

    void openHistory() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AccessHistoryScreen(
            connectionId: connection.id,
            friendName: name,
          ),
        ),
      );
    }

    void openPreview() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SharedDayScreen(
            ownerId: myIdOn(connection),
            ownerName: name,
            previewViewerId: connection.partnerUserId,
          ),
        ),
      );
    }

    Widget row(String label, String value, {Color? valueColor}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(color: tokens.textMuted),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(
                color: valueColor ?? tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    final full = level == PartnerAccessLevel.full;
    final lastViewed = grant?.lastViewedAt;
    return PremiumBottomSheet(
      title: l10n.partnerAccessSheetTitle(name),
      children: [
        PremiumCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            children: [
              row(
                l10n.partnerAccessRowSees,
                l10n.levelLabel(grant),
                valueColor: switch (level) {
                  PartnerAccessLevel.full => tokens.successColor,
                  PartnerAccessLevel.none => tokens.dangerColor,
                  PartnerAccessLevel.summary => tokens.textPrimary,
                },
              ),
              if (full) ...[
                row(
                  l10n.partnerAccessRowLastSeen,
                  lastViewed == null
                      ? l10n.partnerAccessNeverSeen
                      : l10n.whenLabel(lastViewed, now),
                ),
                row(
                  l10n.partnerAccessRowParts,
                  [
                    for (final scope in PartnerAccessScope.regular)
                      if (grant!.scopes.contains(scope)) l10n.scopeLabel(scope),
                  ].join(' · '),
                ),
                row(
                  l10n.partnerAccessRowMood,
                  grant!.scopes.contains(PartnerAccessScope.mood)
                      ? l10n.partnerAccessShown
                      : l10n.partnerAccessNotShown,
                ),
                row(
                  l10n.partnerAccessRowFrom,
                  grant.shareFrom == null
                      ? l10n.partnerAccessAllDays
                      : l10n.partnerAccessFromDate(
                          l10n.dayMonth(grant.shareFrom!),
                        ),
                ),
                row(
                  l10n.partnerAccessRowExpiry,
                  grant.expiresAt == null
                      ? l10n.partnerAccessUntilStopped
                      : l10n.partnerAccessExpiresOn(
                          l10n.dayMonth(grant.expiresAt!),
                        ),
                ),
              ],
            ],
          ),
        ),
        if (isLoading) ...[
          const SizedBox(height: AppSpacing.sm),
          const LinearProgressIndicator(minHeight: 2),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (full) ...[
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('partner-access-change'),
                  onPressed: isLoading ? null : change,
                  icon: const Icon(Icons.tune_rounded, size: AppIconSizes.sm),
                  label: Text(l10n.partnerAccessChange),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('partner-access-preview'),
                  onPressed: openPreview,
                  icon: const Icon(
                    Icons.visibility_outlined,
                    size: AppIconSizes.sm,
                  ),
                  label: Text(l10n.partnerAccessPreview),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ] else
          FilledButton.icon(
            key: const ValueKey('partner-access-give-full'),
            onPressed: isLoading ? null : change,
            icon: const Icon(
              Icons.calendar_view_day_rounded,
              size: AppIconSizes.sm,
            ),
            label: Text(l10n.partnerAccessGiveFull),
          ),
        if (level == PartnerAccessLevel.none) ...[
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            key: const ValueKey('partner-access-give-summary'),
            onPressed: isLoading
                ? null
                : () => apply(const PartnerAccessChoice()),
            child: Text(l10n.partnerAccessGiveSummary),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          key: const ValueKey('partner-access-history'),
          onPressed: openHistory,
          icon: const Icon(Icons.history_rounded, size: AppIconSizes.sm),
          label: Text(l10n.partnerAccessHistory),
        ),
        if (full) ...[
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            key: const ValueKey('partner-access-to-summary'),
            onPressed: isLoading ? null : toSummary,
            child: Text(l10n.partnerAccessToSummary),
          ),
        ],
        if (level != PartnerAccessLevel.none) ...[
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            key: const ValueKey('partner-access-stop'),
            style: TextButton.styleFrom(foregroundColor: tokens.dangerColor),
            onPressed: isLoading ? null : stop,
            child: Text(l10n.partnerAccessStop),
          ),
          Text(
            l10n.partnerAccessStopNote(name),
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textMuted,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

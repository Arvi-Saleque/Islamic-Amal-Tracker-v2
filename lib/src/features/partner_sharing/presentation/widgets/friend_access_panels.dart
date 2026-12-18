import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/partner_access_models.dart';
import '../../data/partner_sharing_models.dart';
import '../partner_access_flows.dart';
import '../partner_access_format.dart';
import '../providers/partner_access_providers.dart';
import '../providers/partner_sharing_controller.dart';
import '../shared_day_screen.dart';
import 'access_choice_editor.dart';

/// Under a search result: what the friend will see of me, then "send".
/// Summary sends at once; full opens the parts sheet and its confirm step.
class PartnerSendAccessPanel extends ConsumerStatefulWidget {
  const PartnerSendAccessPanel({
    required this.email,
    required this.friendName,
    super.key,
  });

  final String email;
  final String friendName;

  @override
  ConsumerState<PartnerSendAccessPanel> createState() =>
      _PartnerSendAccessPanelState();
}

class _PartnerSendAccessPanelState
    extends ConsumerState<PartnerSendAccessPanel> {
  PartnerAccessLevel _level = PartnerAccessLevel.summary;

  Future<void> _send() async {
    var choice = const PartnerAccessChoice();
    if (_level == PartnerAccessLevel.full) {
      final picked = await showPartnerAccessChoiceSheet(
        context,
        friendName: widget.friendName,
        flow: PartnerAccessFlow.send,
      );
      if (picked == null || !mounted) return;
      choice = picked;
    }
    await ref
        .read(partnerSharingControllerProvider.notifier)
        .sendRequestWithAccess(widget.email, choice);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final isLoading = ref.watch(partnerSharingControllerProvider).isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.partnerAccessWhatSees(widget.friendName),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PartnerAccessLevelPicker(
          level: _level,
          onChanged: (level) => setState(() => _level = level),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          key: const ValueKey('partner-access-send-request'),
          onPressed: isLoading ? null : _send,
          child: Text(l10n.partnerAccessSendRequest),
        ),
      ],
    );
  }
}

/// An incoming request: what the friend offers to show me, what I show
/// back, and decline / accept. Accepting is the consent.
class PartnerRequestOfferPanel extends ConsumerStatefulWidget {
  const PartnerRequestOfferPanel({required this.connection, super.key});

  final PartnerConnection connection;

  @override
  ConsumerState<PartnerRequestOfferPanel> createState() =>
      _PartnerRequestOfferPanelState();
}

class _PartnerRequestOfferPanelState
    extends ConsumerState<PartnerRequestOfferPanel> {
  PartnerAccessLevel _level = PartnerAccessLevel.summary;

  Future<void> _accept() async {
    final name = partnerName(widget.connection);
    var choice = const PartnerAccessChoice();
    if (_level == PartnerAccessLevel.full) {
      final picked = await showPartnerAccessChoiceSheet(
        context,
        friendName: name,
        flow: PartnerAccessFlow.accept,
      );
      if (picked == null || !mounted) return;
      choice = picked;
    }
    await ref
        .read(partnerSharingControllerProvider.notifier)
        .acceptRequestWithAccess(widget.connection.id, choice);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final name = partnerName(widget.connection);
    final isLoading = ref.watch(partnerSharingControllerProvider).isLoading;
    final offer = ref
        .watch(partnerAccessOverviewProvider)
        .value
        ?.received[widget.connection.id];
    final controller = ref.read(partnerSharingControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offer != null && offer.level == PartnerAccessLevel.full) ...[
          _OfferBox(offer: offer, friendName: name),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(
          l10n.partnerAccessWhatYouShow(name),
          style: textTheme.titleSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PartnerAccessLevelPicker(
          level: _level,
          onChanged: (level) => setState(() => _level = level),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.partnerAccessAcceptNote(name),
          style: textTheme.bodySmall?.copyWith(
            color: tokens.textMuted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: isLoading
                    ? null
                    : () => controller.declineRequest(widget.connection.id),
                child: Text(l10n.partnerDecline),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                key: const ValueKey('partner-access-accept-request'),
                onPressed: isLoading ? null : _accept,
                child: Text(l10n.partnerAccessAccept),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OfferBox extends StatelessWidget {
  const _OfferBox({required this.offer, required this.friendName});

  final PartnerAccessGrant offer;
  final String friendName;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final days = offer.expiresAt == null
        ? null
        : offer.expiresAt!.difference(DateTime.now()).inDays + 1;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.successColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.successColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.partnerAccessOffersDay(friendName),
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final scope in PartnerAccessScope.values)
                if (offer.scopes.contains(scope))
                  _ScopeChip(text: l10n.scopeLabel(scope)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            [
              if (offer.shareFrom case final from?)
                l10n.partnerAccessFromDate(l10n.dayMonth(from))
              else
                l10n.partnerAccessAllDays,
              days == null
                  ? l10n.partnerAccessOfferUntilStopped
                  : l10n.partnerAccessOfferForDays(l10n.digits(days)),
            ].join(' · '),
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: tokens.textSecondary),
      ),
    );
  }
}

/// "প্রস্তাব: পূর্ণ" on my own pending request that offers full access.
class PartnerOfferedBadge extends ConsumerWidget {
  const PartnerOfferedBadge({required this.connectionId, super.key});

  final String connectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final grant = ref
        .watch(partnerAccessOverviewProvider)
        .value
        ?.given[connectionId];
    if (grant == null || grant.level != PartnerAccessLevel.full) {
      return const SizedBox.shrink();
    }
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: tokens.primaryAccent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Text(
            AppLocalizations.of(context).partnerAccessOffered,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: tokens.primaryAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// Under a connected friend: what I show, what they show me, and the way
/// into their day.
class PartnerFriendAccessLine extends ConsumerWidget {
  const PartnerFriendAccessLine({required this.connection, super.key});

  final PartnerConnection connection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final overview = ref.watch(partnerAccessOverviewProvider).value;
    final given = overview?.given[connection.id];
    final received = overview?.received[connection.id];
    final name = partnerName(connection);
    final showsMe = received != null && received.isLiveFull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        Divider(height: 1, color: tokens.dividerColor),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: InkWell(
                key: ValueKey('partner-access-open-${connection.id}'),
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => showFriendAccessSheet(context, connection),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: AppIconSizes.sm,
                        color: tokens.textMuted,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          l10n.partnerAccessYouShow(l10n.levelLabel(given)),
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: AppIconSizes.sm,
                        color: tokens.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (showsMe)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: tokens.successColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Text(
                  received.regularScopes.length ==
                          PartnerAccessScope.regular.length
                      ? l10n.partnerAccessShowsYouAll
                      : l10n.partnerAccessShowsYouParts(
                          l10n.digits(received.regularScopes.length),
                        ),
                  style: textTheme.labelMedium?.copyWith(
                    color: tokens.successColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        if (showsMe) ...[
          const SizedBox(height: AppSpacing.sm),
          FilledButton.tonalIcon(
            key: ValueKey('partner-access-see-day-${connection.id}'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SharedDayScreen(
                  ownerId: connection.partnerUserId,
                  ownerName: name,
                ),
              ),
            ),
            icon: const Icon(
              Icons.calendar_view_day_rounded,
              size: AppIconSizes.sm,
            ),
            label: Text(l10n.partnerAccessSeeDay(name)),
          ),
        ],
      ],
    );
  }
}

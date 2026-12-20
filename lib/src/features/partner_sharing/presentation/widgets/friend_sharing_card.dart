import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../stats/presentation/stats_screen.dart';
import '../../data/partner_sharing_models.dart';
import '../partner_access_flows.dart';
import '../providers/partner_access_providers.dart';
import '../providers/partner_sharing_controller.dart';
import '../sharing_showcase.dart';
import '../../../../shared/widgets/feedback/premium_confirm_dialog.dart';
import 'friend_access_panels.dart';

enum _TrustTab { connected, requests, addFriend }

class FriendSharingCard extends ConsumerStatefulWidget {
  const FriendSharingCard({super.key});

  @override
  ConsumerState<FriendSharingCard> createState() => _FriendSharingCardState();
}

class _FriendSharingCardState extends ConsumerState<FriendSharingCard> {
  final _emailController = TextEditingController();
  _TrustTab _activeTab = _TrustTab.connected;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(partnerSharingControllerProvider.notifier).loadStatus();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(partnerSharingControllerProvider);
    final controller = ref.read(partnerSharingControllerProvider.notifier);
    final status = state.partnerStatus ?? PartnerConnectionStatus.empty();
    final showcaseConfig = SharingShowcase.config(
      context,
      hasAcceptedFriends: status.acceptedFriends.isNotEmpty,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SharingShowcase.buildTarget(
            config: showcaseConfig,
            targetId: SharingShowcaseTargetId.header,
            child: _buildHeader(context),
          ),
          const SizedBox(height: AppSpacing.xl),
          SharingShowcase.buildTarget(
            config: showcaseConfig,
            targetId: SharingShowcaseTargetId.summary,
            child: _buildSummaryStats(context, status),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildSecurityBanner(context),
          const SizedBox(height: AppSpacing.xl),
          _buildTabs(context, showcaseConfig),
          const SizedBox(height: AppSpacing.lg),
          if (state.isLoading) const LinearProgressIndicator(minHeight: 2),
          if (state.errorMessage != null) ...[
            _buildMessage(
              context,
              partnerSharingMessageText(
                AppLocalizations.of(context),
                state.errorMessage!,
              ),
              true,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          _buildTabContent(context, status, controller, state, showcaseConfig),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colorScheme.surface,
            boxShadow: context.lightShadows([
              BoxShadow(
                color: tokens.primaryAccent.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ]),
            border: Border.all(
              color: tokens.primaryAccent.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Center(
            child: Icon(
              Icons.groups_rounded,
              size: 40,
              color: tokens.primaryAccent,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.partnerTrustedCircleTitle,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.partnerTrustedCircleSubtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tokens.primaryAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 12,
                      color: tokens.primaryAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.partnerPrivateByDefault,
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.primaryAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryStats(
    BuildContext context,
    PartnerConnectionStatus status,
  ) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.5)),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ]),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _buildStatItem(
                context,
                icon: Icons.people_alt_rounded,
                value: AppNumberFormatter.localizeDigits(
                  status.acceptedFriends.length.toString(),
                  l10n.localeName,
                ),
                label: l10n.partnerConnectedFriends,
              ),
            ),
            VerticalDivider(
              color: tokens.borderColor.withValues(alpha: 0.5),
              thickness: 1,
              indent: 8,
              endIndent: 8,
            ),
            Expanded(
              child: _buildStatItem(
                context,
                icon: Icons.access_time_rounded,
                value: AppNumberFormatter.localizeDigits(
                  (status.incomingRequests.length +
                          status.outgoingRequests.length)
                      .toString(),
                  l10n.localeName,
                ),
                label: l10n.partnerPendingRequests,
              ),
            ),
            VerticalDivider(
              color: tokens.borderColor.withValues(alpha: 0.5),
              thickness: 1,
              indent: 8,
              endIndent: 8,
            ),
            Expanded(
              child: _buildStatItem(
                context,
                icon: Icons.description_rounded,
                value: l10n.partnerSummaryOnly,
                label: l10n.partnerSharingMode,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context, {
    required IconData icon,
    required String value,
    required String label,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: tokens.primaryAccent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: tokens.primaryAccent, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                    height: 1.1,
                  ),
                ),
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                    height: 1.1,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityBanner(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.primaryAccent.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tokens.primaryAccent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.shield_outlined,
              color: tokens.primaryAccent,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              l10n.partnerSecurityBanner,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(BuildContext context, ShowcaseTourConfig showcaseConfig) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabItem(
              context,
              showcaseConfig: showcaseConfig,
              tab: _TrustTab.connected,
              icon: Icons.people_rounded,
              label: l10n.partnerTabConnected,
            ),
          ),
          Container(
            width: 1,
            height: 24,
            color: tokens.borderColor.withValues(alpha: 0.5),
          ),
          Expanded(
            child: _buildTabItem(
              context,
              showcaseConfig: showcaseConfig,
              tab: _TrustTab.requests,
              icon: Icons.mail_outline_rounded,
              label: l10n.partnerTabRequests,
            ),
          ),
          Container(
            width: 1,
            height: 24,
            color: tokens.borderColor.withValues(alpha: 0.5),
          ),
          Expanded(
            child: _buildTabItem(
              context,
              showcaseConfig: showcaseConfig,
              tab: _TrustTab.addFriend,
              icon: Icons.person_add_outlined,
              label: l10n.partnerTabAddFriend,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(
    BuildContext context, {
    required ShowcaseTourConfig showcaseConfig,
    required _TrustTab tab,
    required IconData icon,
    required String label,
  }) {
    final isActive = _activeTab == tab;
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final targetId = switch (tab) {
      _TrustTab.connected => SharingShowcaseTargetId.tabConnected,
      _TrustTab.requests => SharingShowcaseTargetId.tabRequests,
      _TrustTab.addFriend => SharingShowcaseTargetId.tabAddFriend,
    };

    final widget = GestureDetector(
      onTap: () {
        setState(() {
          _activeTab = tab;
        });
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: isActive
            ? BoxDecoration(
                color: tokens.primaryAccent.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: tokens.primaryAccent.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              )
            : BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.transparent, width: 1.5),
              ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isActive
                  ? tokens.primaryAccent
                  : colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w700,
                color: isActive
                    ? tokens.primaryAccent
                    : colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );

    return SharingShowcase.buildTarget(
      config: showcaseConfig,
      targetId: targetId,
      borderRadius: BorderRadius.circular(16),
      child: widget,
    );
  }

  Widget _buildTabContent(
    BuildContext context,
    PartnerConnectionStatus status,
    PartnerSharingController controller,
    PartnerSharingState state,
    ShowcaseTourConfig showcaseConfig,
  ) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: switch (_activeTab) {
        _TrustTab.connected => _buildConnectedTab(
          context,
          status,
          controller,
          showcaseConfig,
        ),
        _TrustTab.requests => _buildRequestsTab(
          context,
          status,
          controller,
          state,
        ),
        _TrustTab.addFriend => _buildAddFriendTab(context, controller, state),
      },
    );
  }

  Widget _buildConnectedTab(
    BuildContext context,
    PartnerConnectionStatus status,
    PartnerSharingController controller,
    ShowcaseTourConfig showcaseConfig,
  ) {
    final l10n = AppLocalizations.of(context);
    if (status.acceptedFriends.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xxl),
        child: Center(
          child: Text(
            l10n.partnerNoConnectedFriends,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey('connected'),
      children: status.acceptedFriends.asMap().entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: _buildFriendCard(
            context,
            entry.value,
            controller,
            showcaseConfig: showcaseConfig,
            isFirst: entry.key == 0,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFriendCard(
    BuildContext context,
    PartnerConnection connection,
    PartnerSharingController controller, {
    required ShowcaseTourConfig showcaseConfig,
    bool isFirst = false,
  }) {
    final fullAccessOn = ref.watch(partnerFullAccessEnabledProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final name = _displayName(
      connection.partnerDisplayName,
      connection.partnerEmail,
    );
    final initials = name.length > 1
        ? name.substring(0, 2).toUpperCase()
        : name.toUpperCase();

    final menuButton = PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded, color: colorScheme.onSurfaceVariant),
      onSelected: (value) async {
        if (value == 'access') {
          await showFriendAccessSheet(context, connection);
          return;
        }
        if (value == 'disconnect') {
          final confirm = await showPremiumConfirmDialog(
            context: context,
            title: l10n.partnerDisconnectConfirmTitle,
            content: l10n.partnerDisconnectConfirmMessage,
            cancelText: l10n.cancel,
            confirmText: l10n.partnerDisconnect,
            isDanger: true,
          );
          if (confirm == true) {
            await controller.removePartner(connection.id);
          }
        }
      },
      itemBuilder: (context) => [
        if (fullAccessOn)
          PopupMenuItem(value: 'access', child: Text(l10n.partnerAccessMenu)),
        PopupMenuItem(value: 'disconnect', child: Text(l10n.partnerDisconnect)),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.5)),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: tokens.primaryAccent.withValues(alpha: 0.15),
                child: Text(
                  initials,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.primaryAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      connection.partnerEmail,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tokens.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  l10n.partnerTabConnected,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (isFirst)
                SharingShowcase.buildTarget(
                  config: showcaseConfig,
                  targetId: SharingShowcaseTargetId.disconnect,
                  borderRadius: BorderRadius.circular(20),
                  child: menuButton,
                )
              else
                menuButton,
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // A friend's stats live here, not on the Stats page (the owner,
          // 2026-12-20).
          FilledButton.tonalIcon(
            key: ValueKey('friend-stats-${connection.id}'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => FriendStatsScreen(
                  friendUserId: connection.partnerUserId,
                  friendName: name,
                ),
              ),
            ),
            icon: const Icon(Icons.insights_rounded, size: 20),
            label: Text(l10n.friendStatsButton(name)),
          ),
          if (fullAccessOn) PartnerFriendAccessLine(connection: connection),
        ],
      ),
    );
  }

  Widget _buildRequestsTab(
    BuildContext context,
    PartnerConnectionStatus status,
    PartnerSharingController controller,
    PartnerSharingState state,
  ) {
    final l10n = AppLocalizations.of(context);
    if (status.incomingRequests.isEmpty && status.outgoingRequests.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xxl),
        child: Center(
          child: Text(
            l10n.partnerNoPendingRequests,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey('requests'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (status.incomingRequests.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              l10n.partnerRequestsToYou,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          ...status.incomingRequests.map(
            (req) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _buildRequestCard(
                context,
                req,
                controller,
                state,
                isIncoming: true,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (status.outgoingRequests.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              l10n.partnerYourRequests,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          ...status.outgoingRequests.map(
            (req) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _buildRequestCard(
                context,
                req,
                controller,
                state,
                isIncoming: false,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRequestCard(
    BuildContext context,
    PartnerConnection connection,
    PartnerSharingController controller,
    PartnerSharingState state, {
    required bool isIncoming,
  }) {
    final fullAccessOn = ref.watch(partnerFullAccessEnabledProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final name = _displayName(
      connection.partnerDisplayName,
      connection.partnerEmail,
    );
    final initials = name.length > 1
        ? name.substring(0, 2).toUpperCase()
        : name.toUpperCase();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: tokens.primaryAccent.withValues(alpha: 0.1),
                child: Text(
                  initials,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.primaryAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      connection.partnerEmail,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isIncoming && fullAccessOn) ...[
            const SizedBox(height: AppSpacing.md),
            PartnerRequestOfferPanel(connection: connection),
          ] else if (isIncoming) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: state.isLoading
                        ? null
                        : () => controller.declineRequest(connection.id),
                    child: Text(l10n.partnerDecline),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: state.isLoading
                        ? null
                        : () => controller.acceptRequest(connection.id),
                    child: Text(l10n.partnerAcceptTrust),
                  ),
                ),
              ],
            ),
          ] else ...[
            if (fullAccessOn) PartnerOfferedBadge(connectionId: connection.id),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                l10n.partnerRequestPending,
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAddFriendTab(
    BuildContext context,
    PartnerSharingController controller,
    PartnerSharingState state,
  ) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      key: const ValueKey('addFriend'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.stars_rounded, color: tokens.primaryAccent, size: 28),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.partnerAddTrustedFriend,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.partnerAddFriendSubtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.partnerEmailHint,
              prefixIcon: Icon(
                Icons.person_outline_rounded,
                color: tokens.primaryAccent,
              ),
              filled: true,
              fillColor: colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: tokens.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: tokens.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: tokens.primaryAccent),
              ),
            ),
            onSubmitted: (_) {
              final email = _emailController.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.validationEmailInvalid)),
                );
                return;
              }
              controller.searchByEmail(email);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: state.isLoading
                ? null
                : () {
                    final email = _emailController.text.trim();
                    if (email.isEmpty || !email.contains('@')) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.validationEmailInvalid)),
                      );
                      return;
                    }
                    controller.searchByEmail(email);
                  },
            child: Text(
              l10n.partnerFindFriendBtn,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          if (state.searchResult != null) ...[
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(child: Divider(color: tokens.borderColor)),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Text(
                    l10n.partnerSearchResult,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.6,
                      ),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: tokens.borderColor)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _buildSearchResultCard(
              context,
              state.searchResult!,
              controller,
              state.isLoading,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchResultCard(
    BuildContext context,
    PartnerUserSearchResult result,
    PartnerSharingController controller,
    bool isLoading,
  ) {
    final fullAccessOn = ref.watch(partnerFullAccessEnabledProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final name = _displayName(result.displayName, result.email);
    final initials = name.length > 1
        ? name.substring(0, 2).toUpperCase()
        : name.toUpperCase();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.primaryAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: tokens.primaryAccent.withValues(alpha: 0.15),
                child: Text(
                  initials,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.primaryAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      result.email,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!fullAccessOn)
                FilledButton(
                  onPressed: isLoading
                      ? null
                      : () => controller.sendRequest(result.email),
                  child: Text(l10n.partnerSendRequestBtn),
                ),
            ],
          ),
          if (fullAccessOn) ...[
            const SizedBox(height: AppSpacing.md),
            PartnerSendAccessPanel(email: result.email, friendName: name),
          ],
        ],
      ),
    );
  }

  Widget _buildMessage(BuildContext context, String message, bool isError) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: isError
            ? colorScheme.errorContainer.withValues(alpha: 0.6)
            : colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: isError
              ? colorScheme.onErrorContainer
              : colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _displayName(String? displayName, String email) {
  final trimmed = displayName?.trim();
  if (trimmed != null && trimmed.isNotEmpty) return trimmed;
  return email;
}

/// The repository's messages are English; shown in the app's language.
String partnerSharingMessageText(AppLocalizations l10n, String message) {
  return switch (message) {
    'Please sign in to use friend sharing.' => l10n.partnerErrorSignIn,
    'Friend sharing needs internet connection.' => l10n.partnerErrorNoInternet,
    'Friend stats need internet connection.' => l10n.partnerStatsNoInternet,
    'No accepted friend connection was found.' => l10n.partnerErrorNoFriend,
    'No friend stats available yet. Ask your friend to open/sync their Stats page.' =>
      l10n.partnerStatsNotAvailable,
    'A friend request is already pending.' => l10n.partnerErrorPending,
    'You are already connected with this friend.' =>
      l10n.partnerErrorAlreadyConnected,
    'No user was found for that email.' => l10n.partnerErrorUserNotFound,
    'The stats snapshot could not be shared.' =>
      l10n.partnerErrorSnapshotRejected,
    'Friend sharing returned an unexpected response.' =>
      l10n.partnerErrorInvalidResponse,
    'Friend sharing request failed.' => l10n.partnerStatsGenericError,
    'Please enter a valid email address.' => l10n.partnerErrorInvalidEmail,
    'This friend is not sharing their day in detail.' =>
      l10n.partnerAccessNotSharing,
    'This friend is not sharing anything with you now.' =>
      l10n.partnerAccessBlockedError,
    _ => message,
  };
}

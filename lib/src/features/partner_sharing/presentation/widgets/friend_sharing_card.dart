import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../data/partner_sharing_models.dart';
import '../providers/partner_sharing_controller.dart';

class FriendSharingCard extends ConsumerStatefulWidget {
  const FriendSharingCard({super.key});

  @override
  ConsumerState<FriendSharingCard> createState() => _FriendSharingCardState();
}

class _FriendSharingCardState extends ConsumerState<FriendSharingCard> {
  final _emailController = TextEditingController();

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
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(partnerSharingControllerProvider);
    final controller = ref.read(partnerSharingControllerProvider.notifier);
    final status = state.partnerStatus ?? PartnerConnectionStatus.empty();

    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FriendSharingHeader(
            title: l10n.friendSharingLabel,
            description: l10n.friendSharingDesc,
          ),
          const SizedBox(height: AppSpacing.md),
          if (state.isLoading) const LinearProgressIndicator(minHeight: 2),
          if (state.errorMessage != null) ...[
            _FriendSharingMessage(message: state.errorMessage!),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (status.acceptedFriends.isNotEmpty) ...[
            for (final connection in status.acceptedFriends) ...[
              _AcceptedPartnerRow(
                connection: connection,
                onRemove: () => controller.removePartner(connection.id),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ] else
            _MutedText(l10n.friendSharingNoConnected),
          const SizedBox(height: AppSpacing.md),
          _FriendSearchControls(
            l10n: l10n,
            emailController: _emailController,
            searchResult: state.searchResult,
            isLoading: state.isLoading,
            onSearch: () => controller.searchByEmail(_emailController.text),
            onSend: () => controller.sendRequest(
              state.searchResult?.email ?? _emailController.text,
            ),
          ),
          if (status.incomingRequests.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _RequestSection(
              title: l10n.friendSharingIncomingTitle,
              requests: status.incomingRequests,
              actionBuilder: (request) => Wrap(
                spacing: AppSpacing.xs,
                children: [
                  FilledButton(
                    onPressed: state.isLoading
                        ? null
                        : () => controller.acceptRequest(request.id),
                    child: Text(l10n.friendSharingAcceptBtn),
                  ),
                  TextButton(
                    onPressed: state.isLoading
                        ? null
                        : () => controller.declineRequest(request.id),
                    child: Text(l10n.friendSharingDeclineBtn),
                  ),
                ],
              ),
            ),
          ],
          if (status.outgoingRequests.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _RequestSection(
              title: l10n.friendSharingOutgoingTitle,
              requests: status.outgoingRequests,
              actionBuilder: (_) => _MutedText(l10n.friendSharingPending),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: state.isLoading ? null : controller.loadStatus,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.friendSharingRefreshBtn),
            ),
          ),
        ],
      ),
    );
  }
}

class _FriendSharingHeader extends StatelessWidget {
  const _FriendSharingHeader({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            height: AppLineHeights.normal,
          ),
        ),
      ],
    );
  }
}

class _FriendSearchControls extends StatelessWidget {
  const _FriendSearchControls({
    required this.l10n,
    required this.emailController,
    required this.searchResult,
    required this.isLoading,
    required this.onSearch,
    required this.onSend,
  });

  final AppLocalizations l10n;

  final TextEditingController emailController;
  final PartnerUserSearchResult? searchResult;
  final bool isLoading;
  final VoidCallback onSearch;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onSearch(),
          decoration: InputDecoration(
            labelText: l10n.friendSharingEmailLabel,
            prefixIcon: const Icon(Icons.person_search_rounded),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            OutlinedButton.icon(
              onPressed: isLoading ? null : onSearch,
              icon: const Icon(Icons.search_rounded),
              label: Text(l10n.friendSharingSearchBtn),
            ),
            FilledButton.icon(
              onPressed: isLoading ? null : onSend,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(l10n.friendSharingSendReqBtn),
            ),
          ],
        ),
        if (searchResult != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${l10n.friendSharingFoundPrefix}${_displayName(searchResult!.displayName, searchResult!.email)}',
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ],
    );
  }
}

class _AcceptedPartnerRow extends StatelessWidget {
  const _AcceptedPartnerRow({required this.connection, required this.onRemove});

  final PartnerConnection connection;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.verified_user_rounded, color: context.tokens.primaryAccent),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _displayName(
                  connection.partnerDisplayName,
                  connection.partnerEmail,
                ),
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                connection.partnerEmail,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
        TextButton(onPressed: onRemove, child: Text(AppLocalizations.of(context).friendSharingDisconnectBtn)),
      ],
    );
  }
}

class _RequestSection extends StatelessWidget {
  const _RequestSection({
    required this.title,
    required this.requests,
    required this.actionBuilder,
  });

  final String title;
  final List<PartnerConnection> requests;
  final Widget Function(PartnerConnection request) actionBuilder;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final request in requests) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  _displayName(
                    request.partnerDisplayName,
                    request.partnerEmail,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              actionBuilder(request),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
      ],
    );
  }
}

class _FriendSharingMessage extends StatelessWidget {
  const _FriendSharingMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colorScheme.onErrorContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MutedText extends StatelessWidget {
  const _MutedText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
      ),
    );
  }
}

String _displayName(String? displayName, String email) {
  final trimmed = displayName?.trim();
  if (trimmed != null && trimmed.isNotEmpty) return trimmed;
  return email;
}

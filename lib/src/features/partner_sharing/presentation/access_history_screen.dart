import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/partner_access_models.dart';
import 'partner_access_format.dart';
import 'providers/partner_access_providers.dart';
import 'widgets/access_choice_editor.dart';

/// When the friend opened which days, and when the access changed (last
/// 30 days, newest first).
class AccessHistoryScreen extends ConsumerWidget {
  const AccessHistoryScreen({
    required this.connectionId,
    required this.friendName,
    super.key,
  });

  final String connectionId;
  final String friendName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final history = ref.watch(partnerAccessHistoryProvider(connectionId));
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.partnerAccessHistoryTitle),
      ),
      body: RefreshIndicator(
        color: tokens.primaryAccent,
        onRefresh: () =>
            ref.refresh(partnerAccessHistoryProvider(connectionId).future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: [
            Text(
              l10n.partnerAccessHistorySubtitle(friendName),
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...history.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (_, _) => [
                PartnerAccessNeverNote(text: l10n.partnerAccessLoadError),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => ref.invalidate(
                    partnerAccessHistoryProvider(connectionId),
                  ),
                  child: Text(l10n.partnerAccessRetry),
                ),
              ],
              data: (entries) => entries.isEmpty
                  ? [
                      PartnerAccessNeverNote(
                        text: l10n.partnerAccessHistoryEmpty,
                      ),
                    ]
                  : [
                      PremiumCard(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Column(
                          children: [
                            for (final entry in entries)
                              _HistoryRow(entry: entry, now: now),
                          ],
                        ),
                      ),
                    ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PartnerAccessNeverNote(
              text: l10n.partnerAccessHistoryFoot(friendName),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.now});

  final PartnerAccessLogEntry entry;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (icon, color, text) = switch (entry.kind) {
      PartnerAccessLogKind.viewed => (
        Icons.visibility_outlined,
        tokens.infoColor,
        _viewedText(l10n),
      ),
      PartnerAccessLogKind.granted => (
        Icons.lock_open_rounded,
        tokens.successColor,
        l10n.partnerAccessHistoryGranted,
      ),
      PartnerAccessLogKind.changed => (
        Icons.tune_rounded,
        tokens.primaryAccent,
        l10n.partnerAccessHistoryChanged,
      ),
      PartnerAccessLogKind.summary => (
        Icons.insights_rounded,
        tokens.textMuted,
        l10n.partnerAccessHistorySummary,
      ),
      PartnerAccessLogKind.blocked => (
        Icons.block_rounded,
        tokens.dangerColor,
        l10n.partnerAccessHistoryBlocked,
      ),
    };
    return ListTile(
      leading: Icon(icon, color: color, size: AppIconSizes.md),
      title: Text(
        text,
        style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
      ),
      subtitle: Text(
        l10n.whenLabel(entry.at, now),
        style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
      ),
    );
  }

  String _viewedText(AppLocalizations l10n) {
    final from = entry.dayFrom;
    final to = entry.dayTo;
    if (from == null) return l10n.partnerAccessHistoryEmpty;
    if (to == null || to == from) {
      return l10n.partnerAccessHistoryDay(l10n.dayMonth(from));
    }
    return l10n.partnerAccessHistoryRange(
      l10n.dayMonth(from),
      l10n.dayMonth(to),
    );
  }
}

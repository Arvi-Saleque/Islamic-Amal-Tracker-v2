import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/challenge_community.dart';
import '../domain/amal_challenge.dart';

/// "সম্মিলিত অর্জন" (the owner, 2026-12-25): what everyone in the
/// challenge did together. Only totals, both groups together; nobody's
/// own numbers or exemptions.
class ChallengeCommunityCard extends ConsumerWidget {
  const ChallengeCommunityCard({required this.challenge, super.key});

  final AmalChallenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final totals = ref.watch(challengeCommunityTotalsProvider(challenge.id));
    final digits = NumberFormat.decimalPattern(l10n.localeName);
    String n(int value) => digits.format(value);

    Widget body;
    if (totals.value case final value?) {
      final rows = [
        (
          Icons.groups_rounded,
          l10n.challenge2CommunityPeople,
          l10n.challenge2CommunityPeopleCount(n(value.participants)),
        ),
        (
          Icons.favorite_rounded,
          l10n.challenge2CommunityDurood,
          l10n.challenge2CommunityTimes(n(value.durood)),
        ),
        (
          Icons.repeat_rounded,
          l10n.challenge2CommunityIstighfar,
          l10n.challenge2CommunityTimes(n(value.istighfar)),
        ),
        (
          Icons.menu_book_rounded,
          l10n.challenge2CommunityQuranRead,
          challengeMinutesText(l10n, value.quranReadMinutes, n),
        ),
        // A sister's Quran goes as one count now (4129, privacy), so
        // listening shows only while older builds still report it.
        if (value.quranListenMinutes > 0)
          (
            Icons.headphones_rounded,
            l10n.challenge2CommunityQuranListen,
            challengeMinutesText(l10n, value.quranListenMinutes, n),
          ),
        (
          Icons.verified_rounded,
          l10n.challenge2CommunityFullDays,
          l10n.challenge2CommunityDays(n(value.completeDays)),
        ),
      ];
      body = Column(
        children: [
          for (final (icon, label, amount) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(icon, size: 22, color: tokens.primaryAccent),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      style: text.bodyLarge?.copyWith(
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      amount,
                      textAlign: TextAlign.end,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    } else if (totals.hasError) {
      body = Text(
        l10n.challenge2CommunityOffline,
        style: text.bodyMedium?.copyWith(color: tokens.textMuted),
      );
    } else {
      body = const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
      );
    }

    return Card(
      key: const ValueKey('challenge-two-community'),
      margin: EdgeInsets.zero,
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.challenge2CommunitySubtitle,
              style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xs),
            body,
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.challenge2CommunityPrivacy,
              style: text.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Minutes as "৪৫ মিনিট", or "১২ ঘণ্টা ৫ মিনিট" from an hour on.
String challengeMinutesText(
  AppLocalizations l10n,
  int minutes,
  String Function(int) n,
) {
  if (minutes < 60) return l10n.challenge2Minutes(n(minutes));
  return l10n.challenge2HoursMinutes(n(minutes ~/ 60), n(minutes % 60));
}

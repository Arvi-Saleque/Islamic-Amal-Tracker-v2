import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import 'home_date_provider.dart';

/// Returns one of 7 rotating Islamic motivational quotes,
/// cycled by today's day-of-month modulo 7.
final homeInsightProvider = Provider<int>((ref) {
  final today = ref.watch(todayDateProvider);
  return today.day % 7;
});

String homeInsightText(AppLocalizations l10n, int index) {
  return switch (index % 7) {
    0 => l10n.homeInsightQuotePrayerConversation,
    1 => l10n.homeInsightQuoteConsistentDeeds,
    2 => l10n.homeInsightQuoteBeginWithAllah,
    3 => l10n.homeInsightQuoteFirmDhikr,
    4 => l10n.homeInsightQuoteGoodDeed,
    5 => l10n.homeInsightQuoteHardshipEase,
    _ => l10n.homeInsightQuoteSincereDhikr,
  };
}

String homeInsightSource(AppLocalizations l10n, int index) {
  return switch (index % 7) {
    0 || 2 || 6 => l10n.homeInsightSourceDailyReminder,
    1 => l10n.homeInsightSourceBukhariMuslim,
    3 => l10n.homeInsightSourceIbnAlQayyim,
    4 => l10n.homeInsightSourceMuslim,
    _ => l10n.homeInsightSourceQuran9456,
  };
}

import 'package:intl/intl.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../data/partner_access_models.dart';

/// Texts of the Trusted Circle full access, in the app's language.
extension PartnerAccessText on AppLocalizations {
  String scopeLabel(PartnerAccessScope scope) {
    return switch (scope) {
      PartnerAccessScope.prayer => partnerScopePrayer,
      PartnerAccessScope.jamaat => partnerScopeJamaat,
      PartnerAccessScope.sunnah => partnerScopeSunnah,
      PartnerAccessScope.amal => partnerScopeAmal,
      PartnerAccessScope.dhikr => partnerScopeDhikr,
      PartnerAccessScope.reading => partnerScopeReading,
      PartnerAccessScope.kaza => partnerScopeKaza,
      PartnerAccessScope.routine => partnerScopeRoutine,
      PartnerAccessScope.goals => partnerScopeGoals,
      PartnerAccessScope.mood => partnerScopeMood,
    };
  }

  String digits(Object value) =>
      AppNumberFormatter.localizeDigits(value.toString(), localeName);

  /// "18 ডিসেম্বর" / "18 December".
  String dayMonth(DateTime date) =>
      digits(DateFormat('d MMMM', localeName).format(date));

  /// "শুক্রবার, ২১ ডিসেম্বর".
  String weekdayDayMonth(DateTime date) =>
      digits(DateFormat('EEEE, d MMMM', localeName).format(date));

  String weekdayShort(DateTime date) =>
      DateFormat('EEE', localeName).format(date);

  String clock(DateTime time) =>
      AppTimeFormatter.formatDateTime(time.toLocal(), localeName);

  /// "আজ রাত ৯:১২", "গতকাল ...", or the date and time.
  String whenLabel(DateTime time, DateTime now) {
    final day = AppDateUtils.dateOnly(time.toLocal());
    final today = AppDateUtils.dateOnly(now);
    final clockText = clock(time);
    if (day == today) return '$partnerAccessHistoryToday $clockText';
    if (day == today.subtract(const Duration(days: 1))) {
      return '$partnerAccessHistoryYesterday $clockText';
    }
    return '${dayMonth(day)} $clockText';
  }

  String levelLabel(PartnerAccessGrant? grant) {
    final level = grant?.effectiveLevel ?? PartnerAccessLevel.summary;
    return switch (level) {
      PartnerAccessLevel.summary => partnerAccessSummary,
      PartnerAccessLevel.none => partnerAccessSeesNothing,
      PartnerAccessLevel.full =>
        grant!.regularScopes.length == PartnerAccessScope.regular.length
            ? partnerAccessSeesAll(digits(grant.regularScopes.length))
            : partnerAccessSeesSome(digits(grant.regularScopes.length)),
    };
  }
}

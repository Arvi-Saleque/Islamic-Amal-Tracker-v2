import 'dart:io';

void main() {
  final prayerCard = File('lib/src/features/stats/presentation/widgets/stats_monthly_prayer_card.dart');
  var pContent = prayerCard.readAsStringSync();
  
  // Fix Localizations
  pContent = pContent.replaceAll(
    "import 'package:flutter_gen/gen_l10n/app_localizations.dart';",
    "import '../../../../core/localization/generated/app_localizations.dart';"
  );

  // Fix AppRadius
  pContent = pContent.replaceAll('AppRadius.full', 'AppRadius.pill');

  // Fix cardBackgroundLighter
  pContent = pContent.replaceAll('tokens.cardBackgroundLighter', 'tokens.cardBackgroundSoft');

  // Fix prayer target and completed counts
  pContent = pContent.replaceAll(
    'final totalWaqt = report.prayerTargetCount;',
    'final totalWaqt = report.days.fold<int>(0, (sum, day) => sum + day.prayerTargetCount);'
  );
  pContent = pContent.replaceAll(
    'report.prayerCompletedCount',
    'report.days.fold<int>(0, (sum, day) => sum + day.prayerCompletedCount)'
  );

  prayerCard.writeAsStringSync(pContent);


  final otherCard = File('lib/src/features/stats/presentation/widgets/stats_monthly_other_progress.dart');
  var oContent = otherCard.readAsStringSync();
  
  // Fix Localizations
  oContent = oContent.replaceAll(
    "import 'package:flutter_gen/gen_l10n/app_localizations.dart';",
    "import '../../../../core/localization/generated/app_localizations.dart';"
  );

  // Fix gunahAccent
  oContent = oContent.replaceAll('tokens.gunahAccent ?? tokens.readingAccent', 'tokens.reflectionAccent');

  // Fix counts
  oContent = oContent.replaceAll('report.amalCompletedCount', 'report.days.fold<int>(0, (sum, day) => sum + day.amalCompletedCount)');
  oContent = oContent.replaceAll('report.amalTargetCount', 'report.days.fold<int>(0, (sum, day) => sum + day.amalTargetCount)');
  oContent = oContent.replaceAll('report.dhikrCompletedTotal', 'report.days.fold<int>(0, (sum, day) => sum + day.dhikrCompletedTotal)');
  oContent = oContent.replaceAll('report.dhikrTargetTotal', 'report.days.fold<int>(0, (sum, day) => sum + day.dhikrTargetTotal)');
  oContent = oContent.replaceAll('report.readingCompletedTotal.toInt()', 'report.days.fold<double>(0.0, (sum, day) => sum + day.readingCompletedTotal).toInt()');
  oContent = oContent.replaceAll('report.readingTargetTotal.toInt()', 'report.days.fold<double>(0.0, (sum, day) => sum + day.readingTargetTotal).toInt()');

  otherCard.writeAsStringSync(oContent);
}

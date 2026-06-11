import 'dart:io';

void main() {
  final file = File('lib/src/features/stats/presentation/widgets/stats_monthly_prayer_card.dart');
  final lines = file.readAsLinesSync();
  
  final newLines = <String>[];
  bool inCalcBlock = false;
  
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('// Fard and Sunnah')) {
      inCalcBlock = true;
      
      newLines.add('''
    // Calculate active days
    final now = DateTime.now();
    int activeDays = 0;
    if (report.startDate.year == now.year && report.startDate.month == now.month) {
      activeDays = now.day > 1 ? now.day - 1 : 0;
    } else if (report.startDate.isBefore(now)) {
      activeDays = report.days.length;
    } else {
      activeDays = 0;
    }

    final activeDaysList = report.days.take(activeDays).toList();

    // Targets
    final targetWaqt = activeDays * 5;
    final targetFard = activeDays * 17;
    final targetSunnah = activeDays * 12;

    // Completed
    final completedWaqt = activeDaysList.fold<int>(0, (sum, day) => sum + day.prayerCompletedCount);
    final completedFard = activeDaysList.fold<int>(0, (sum, day) => sum + day.prayerFardCompletedRakats);
    final completedSunnah = activeDaysList.fold<int>(0, (sum, day) => sum + day.prayerSunnahCompletedRakats);

    // Progress
    final waqtProgress = targetWaqt > 0 ? completedWaqt / targetWaqt : 0.0;
    final fardProgress = targetFard > 0 ? completedFard / targetFard : 0.0;
    final sunnahProgress = targetSunnah > 0 ? completedSunnah / targetSunnah : 0.0;

    // Breakdowns
    final jamaatCount = activeDaysList.fold<int>(0, (sum, day) => sum + day.prayerJamaatCount);
    final aloneCount = activeDaysList.fold<int>(0, (sum, day) => sum + day.prayerAloneCount);
    final lateKazaCount = activeDaysList.fold<int>(0, (sum, day) => sum + day.prayerLateKazaCount);
    final missedCount = activeDaysList.fold<int>(0, (sum, day) => sum + day.prayerMissedCount);
''');
      continue;
    }
    
    if (inCalcBlock && lines[i].contains('return PremiumCard(')) {
      inCalcBlock = false;
    }
    
    if (!inCalcBlock) {
      newLines.add(lines[i]);
    }
  }

  // Now replace the values used in the widget build
  var content = newLines.join('\n');
  
  content = content.replaceAll(r"report.activeDays", r"$activeDays"); // It's string interpolation so $activeDays
  
  content = content.replaceAll(r"completed: report.days.fold<int>(0, (sum, day) => sum + day.prayerCompletedCount),", r"completed: completedWaqt,");
  content = content.replaceAll(r"target: totalWaqt,", r"target: targetWaqt,");
  
  content = content.replaceAll(r"completed: report.prayerFardCompletedRakats,", r"completed: completedFard,");
  content = content.replaceAll(r"target: report.prayerFardTargetRakats,", r"target: targetFard,");
  
  content = content.replaceAll(r"completed: report.prayerSunnahCompletedRakats,", r"completed: completedSunnah,");
  content = content.replaceAll(r"target: report.prayerSunnahTargetRakats,", r"target: targetSunnah,");
  
  // Fix _buildStatusBreakdown to use new values
  content = content.replaceAll(r"_buildStatusBreakdown(context, tokens, l10n)", r"_buildStatusBreakdown(context, tokens, l10n, jamaatCount, aloneCount, lateKazaCount, missedCount)");
  
  content = content.replaceAll(
    r"AppLocalizations l10n,",
    r"AppLocalizations l10n, int jamaatCount, int aloneCount, int lateKazaCount, int missedCount,"
  );
  
  content = content.replaceAll(r"report.prayerJamaatCount +", r"jamaatCount +");
  content = content.replaceAll(r"report.prayerAloneCount +", r"aloneCount +");
  content = content.replaceAll(r"report.prayerLateKazaCount +", r"lateKazaCount +");
  content = content.replaceAll(r"report.prayerMissedCount;", r"missedCount;");
  
  content = content.replaceAll(r"report.prayerJamaatCount;", r"jamaatCount;");
  content = content.replaceAll(r"report.prayerAloneCount;", r"aloneCount;");
  content = content.replaceAll(r"report.prayerLateKazaCount;", r"lateKazaCount;");
  
  content = content.replaceAll(r"count: report.prayerJamaatCount,", r"count: jamaatCount,");
  content = content.replaceAll(r"count: report.prayerAloneCount,", r"count: aloneCount,");
  content = content.replaceAll(r"count: report.prayerLateKazaCount,", r"count: lateKazaCount,");
  content = content.replaceAll(r"count: report.prayerMissedCount,", r"count: missedCount,");

  file.writeAsStringSync(content);
}

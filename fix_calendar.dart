import 'dart:io';

void main() {
  final file = File('lib/src/features/stats/data/calendar_stats_repository.dart');
  var content = file.readAsStringSync();

  // Insert our variables before prayerScore
  final variables = '''
    int fardRakats = 0;
    int sunnahRakats = 0;
    int jamaatCount = 0;
    int aloneCount = 0;
    int lateKazaCount = 0;
    int missedCount = 0;

    double prayerScore = 0.0;
''';

  content = content.replaceFirst('    double prayerScore = 0.0;', variables);

  // Replace the loop
  final loopOriginal = '''
    for (final record in prayers) {
      if (_isPrayerRecordCompleted(record)) {
        if (record.isJumuah) {
          prayerScore += 1.0;
        } else if (record.fardStatus == FardStatus.kaza.value) {
          prayerScore += 0.3;
        } else if (record.jamaatStatus == JamaatStatus.alone.value) {
          prayerScore += 0.5;
        } else {
          prayerScore += 1.0;
        }
      }
    }
''';

  final loopNew = '''
    for (final record in prayers) {
      if (_isPrayerRecordCompleted(record)) {
        // Calculate Rakats
        int fard = 4;
        if (record.prayerName == 'fajr') fard = 2;
        if (record.prayerName == 'maghrib') fard = 3;
        fardRakats += fard;

        if (record.prayerName == 'fajr' && record.sunnahBeforeStatus == 'prayed') sunnahRakats += 2;
        if (record.prayerName == 'dhuhr') {
           if (record.sunnahBeforeStatus == 'prayed') sunnahRakats += 4;
           if (record.sunnahAfterStatus == 'prayed') sunnahRakats += 2;
        }
        if (record.prayerName == 'maghrib' && record.sunnahAfterStatus == 'prayed') sunnahRakats += 2;
        if (record.prayerName == 'isha' && record.sunnahAfterStatus == 'prayed') sunnahRakats += 2;

        // Calculate Score
        if (record.isJumuah) {
          prayerScore += 1.0;
        } else if (record.fardStatus == FardStatus.kaza.value) {
          prayerScore += 0.3;
        } else if (record.jamaatStatus == JamaatStatus.alone.value) {
          prayerScore += 0.5;
        } else {
          prayerScore += 1.0;
        }
      }

      // Calculate Statuses
      if (record.fardStatus == 'prayed' || record.jumuahStatus == 'prayed_jumuah' || record.jumuahStatus == 'prayed_dhuhr_instead') {
        if (record.jamaatStatus == 'congregation') {
          jamaatCount++;
        } else if (record.jamaatStatus == 'alone') {
          aloneCount++;
        }
        if (record.punctualityStatus == 'late_within_time') {
          lateKazaCount++;
        }
      } else if (record.fardStatus == 'kaza') {
        lateKazaCount++;
      } else if (record.fardStatus == 'missed' || record.jumuahStatus == 'missed') {
        missedCount++;
      }
    }
''';

  content = content.replaceFirst(loopOriginal, loopNew);

  // Now inject into CalendarDaySummary constructor
  final constructorOriginal = '''
      prayerScore: prayerScore,
      amalCompletedCount: amals.where((record) => record.isCompleted).length,
''';

  final constructorNew = '''
      prayerScore: prayerScore,
      prayerFardCompletedRakats: fardRakats,
      prayerSunnahCompletedRakats: sunnahRakats,
      prayerJamaatCount: jamaatCount,
      prayerAloneCount: aloneCount,
      prayerLateKazaCount: lateKazaCount,
      prayerMissedCount: missedCount,
      correctionCompletedCount: reflectionPositiveCount,
      correctionTargetCount: reflectionTotalCount,
      amalCompletedCount: amals.where((record) => record.isCompleted).length,
''';

  content = content.replaceFirst(constructorOriginal, constructorNew);

  file.writeAsStringSync(content);
}

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_settings.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_target.dart';

/// The Durood/Istighfar day target: reminders × count per tap (2026-11-24).
void main() {
  final day = DateTime(2026, 11, 24);
  final anchors = DhikrDayAnchors(fajr: DateTime(2026, 11, 24, 5));
  const hourly = DhikrIntervalSettings(
    kind: DhikrIntervalKind.durood,
    intervalMinutes: 60,
    endMinute: 22 * 60,
    countPerTap: 15,
  );

  test('every hour from 6 to 10 pm, 15 each: 17 × 15 = 255', () {
    final times = dhikrIntervalOccurrences(hourly, day, anchors);
    expect(times, hasLength(17));
    expect(times.first, DateTime(2026, 11, 24, 6));
    expect(times.last, DateTime(2026, 11, 24, 22));
    expect(dhikrIntervalDayTarget(hourly, day, anchors), 255);
  });

  test('quiet slots and prayer starts take reminders out', () {
    final quiet = hourly.copyWith(
      quietSlots: const [
        DhikrQuietSlot(startMinute: 13 * 60, endMinute: 15 * 60),
      ],
    );
    expect(dhikrIntervalOccurrences(quiet, day, anchors), hasLength(15));
    final guarded = DhikrDayAnchors(
      fajr: DateTime(2026, 11, 24, 5),
      prayerStarts: [DateTime(2026, 11, 24, 12, 5)],
    );
    expect(dhikrIntervalOccurrences(hourly, day, guarded), hasLength(16));
  });

  test('a change to 10 at 12:30 keeps the 7 earlier ones at 15', () {
    final ledger = dhikrIntervalLedgerAt(
      before: hourly,
      previous: null,
      date: day,
      now: DateTime(2026, 11, 24, 12, 30),
      anchors: anchors,
    );
    expect(ledger.base, 105);
    final changed = hourly.copyWith(countPerTap: 10, dayLedger: ledger);
    expect(
      dhikrIntervalDayTarget(changed, day, anchors, ledger: changed.dayLedger),
      205,
    );
    // The next day is the new settings only.
    expect(
      dhikrIntervalDayTarget(
        changed,
        DateTime(2026, 11, 25),
        DhikrDayAnchors(fajr: DateTime(2026, 11, 25, 5)),
        ledger: changed.dayLedger,
      ),
      170,
    );
    final read = DhikrIntervalSettings.decode(
      DhikrIntervalKind.durood,
      changed.encode(),
    );
    expect(read.dayLedger?.base, 105);
  });

  test('"Not today" keeps only the reminders that rang', () {
    expect(
      dhikrIntervalDayTarget(
        hourly,
        day,
        anchors,
        pausedAt: DateTime(2026, 11, 24, 14, 5),
      ),
      9 * 15,
    );
  });

  test('turned off: no reminders, no target', () {
    final off = hourly.copyWith(enabled: false);
    expect(dhikrIntervalOccurrences(off, day, anchors), isEmpty);
    expect(dhikrIntervalDayTarget(off, day, anchors), 0);
  });

  test('only plan changes start a ledger', () {
    expect(hourly.plansDifferently(hourly.copyWith(audio: false)), isFalse);
    expect(hourly.plansDifferently(hourly.copyWith(countPerTap: 10)), isTrue);
  });

  test('installed at 6:45 pm: only the reminders from then count', () {
    // 7 pm to 10 pm, every hour: 4 reminders, not the day's 17.
    final since = DateTime(2026, 11, 24, 18, 45);
    expect(
      dhikrIntervalDayTarget(hourly, day, anchors, activeSince: since),
      4 * 15,
    );
    // A change at 8:30 pm keeps the 2 that rang since install (7, 8 pm),
    // not the 15 since Fajr.
    final ledger = dhikrIntervalLedgerAt(
      before: hourly,
      previous: null,
      date: day,
      now: DateTime(2026, 11, 24, 20, 30),
      anchors: anchors,
      activeSince: since,
    );
    expect(ledger.base, 2 * 15);
    final changed = hourly.copyWith(countPerTap: 10, dayLedger: ledger);
    expect(
      dhikrIntervalDayTarget(
        changed,
        day,
        anchors,
        ledger: changed.dayLedger,
        activeSince: since,
      ),
      2 * 15 + 2 * 10,
    );
  });
}

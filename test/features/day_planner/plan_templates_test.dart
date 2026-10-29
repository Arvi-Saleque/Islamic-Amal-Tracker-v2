import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/life_category.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_templates.dart';

int _m(int hour, int minute) => hour * 60 + minute;

/// Dhaka in June (late Isha, early Fajr) and in December (early Maghrib),
/// with the later Hanafi Asr in June and an early Asr in December.
final _seasons = <String, PrayerMinutes>{
  'summer': PrayerMinutes(
    fajr: _m(3, 45),
    sunrise: _m(5, 12),
    dhuhr: _m(11, 59),
    asr: _m(16, 40),
    maghrib: _m(18, 50),
    isha: _m(20, 15),
  ),
  'winter': PrayerMinutes(
    fajr: _m(5, 15),
    sunrise: _m(6, 40),
    dhuhr: _m(11, 55),
    asr: _m(15, 20),
    maghrib: _m(17, 15),
    isha: _m(18, 35),
  ),
  'fallback': PrayerMinutes.fallback,
};

List<PlanBlockRule> _rules(PlanTemplate template) => [
  for (var i = 0; i < template.blocks.length; i++)
    PlanBlockRule(
      id: '${template.key}-$i',
      title: template.blocks[i].titleEn,
      category: template.blocks[i].category.key,
      start: template.blocks[i].start,
      end: template.blocks[i].end,
      repeat: template.blocks[i].repeat,
      sortOrder: i,
    ),
];

void main() {
  test('template keys are unique and every block is complete', () {
    final keys = planTemplates.map((t) => t.key).toSet();
    expect(keys, hasLength(planTemplates.length));
    for (final template in planTemplates) {
      expect(template.nameBn.trim(), isNotEmpty);
      expect(template.nameEn.trim(), isNotEmpty);
      expect(lifeCategoryIconKeys, contains(template.iconKey));
      expect(template.blocks, isNotEmpty);
      for (final block in template.blocks) {
        expect(block.titleBn.trim(), isNotEmpty);
        expect(block.titleEn.trim(), isNotEmpty);
        expect(block.weekdays, isNotEmpty);
      }
    }
  });

  // 2026-11-02 is a Monday; the week runs to Sunday 2026-11-08 (Friday is
  // the 6th, with the longer Jumu'ah spot).
  for (final season in _seasons.entries) {
    test('templates keep clear of the prayers and of each other '
        '(${season.key})', () {
      for (final template in planTemplates) {
        for (var d = 2; d <= 8; d++) {
          final plan = buildDayPlan(
            day: DateTime(2026, 11, d),
            rules: _rules(template),
            yesterday: season.value,
            today: season.value,
            tomorrow: season.value,
          );
          final label = '${template.key} on 2026-11-$d';
          for (final block in plan.blocks) {
            expect(
              block.overlappingPrayers,
              isEmpty,
              reason: '$label: ${block.rule.title} ${block.span}',
            );
            expect(
              block.span.durationMinutes,
              greaterThanOrEqualTo(20),
              reason: '$label: ${block.rule.title} ${block.span}',
            );
          }
          for (var i = 0; i < plan.blocks.length; i++) {
            for (var j = i + 1; j < plan.blocks.length; j++) {
              final a = plan.blocks[i];
              final b = plan.blocks[j];
              expect(
                a.span.overlaps(b.span),
                isFalse,
                reason:
                    '$label: ${a.rule.title} ${a.span} / '
                    '${b.rule.title} ${b.span}',
              );
            }
          }
        }
      }
    });
  }

  test('an existing block with the same title is recognised', () {
    final quran = planTemplates.first.blocks.first;
    expect(
      planTemplateBlockExists(quran, ['  ফজরের   পরে কুরআন '], 'bn'),
      isTrue,
    );
    expect(planTemplateBlockExists(quran, ["qur'an AFTER fajr"], 'en'), isTrue);
    expect(planTemplateBlockExists(quran, ['Math'], 'en'), isFalse);
    expect(quran.title('bn_BD'), quran.titleBn);
    expect(quran.title('en'), quran.titleEn);
  });

  test('nextAfter finds the next block that has not started', () {
    final plan = buildDayPlan(
      day: DateTime(2026, 11, 2),
      rules: _rules(planTemplates.first),
      yesterday: PrayerMinutes.fallback,
      today: PrayerMinutes.fallback,
      tomorrow: PrayerMinutes.fallback,
    );
    // 04:00: last night's sleep is running (carried over), Qur'an is next.
    expect(plan.blockAt(_m(4, 0))?.rule.title, 'Sleep');
    expect(plan.blockAt(_m(4, 0))?.carriedOver, isTrue);
    expect(plan.nextAfter(_m(4, 0))?.rule.title, "Qur'an after Fajr");
    // 07:45, between morning study and school.
    expect(plan.blockAt(_m(7, 45)), isNull);
    expect(plan.nextAfter(_m(7, 45))?.rule.title, 'School or college');
    // After the night's sleep has started nothing else comes today.
    expect(plan.nextAfter(_m(22, 30)), isNull);
  });
}

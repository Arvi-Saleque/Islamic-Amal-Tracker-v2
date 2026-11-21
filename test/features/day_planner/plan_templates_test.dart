import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/life_category.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_templates.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';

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

  test('the templates: university, job, freelancer, sisters', () {
    expect(planTemplates.map((t) => t.key), [
      'university',
      'job',
      'freelancer',
      'sister',
    ]);
    final sister = planTemplates.last;
    expect(
      sister.blocks.where((b) => b.builtinKey != null).map((b) => b.builtinKey),
      ['after_fajr', 'duha'],
    );
  });

  test('the sisters\' template is not offered to a brother', () {
    List<String> keys(PrayerGender? gender) =>
        planTemplatesFor(gender).map((t) => t.key).toList();

    expect(keys(PrayerGender.male), isNot(contains(sisterTemplateKey)));
    expect(keys(PrayerGender.female), contains(sisterTemplateKey));
    // Not answered yet: everything, as elsewhere in the app.
    expect(keys(null), contains(sisterTemplateKey));
    expect(keys(PrayerGender.male), hasLength(planTemplates.length - 1));
  });

  test('the Bangla names have no English words', () {
    final latin = RegExp('[A-Za-z]');
    for (final template in planTemplates) {
      expect(template.nameBn, isNot(contains(latin)), reason: template.key);
      expect(template.hintBn, isNot(contains(latin)), reason: template.key);
      for (final block in template.blocks) {
        expect(block.titleBn, isNot(contains(latin)), reason: block.titleEn);
      }
    }
  });

  test('a block added under its old title is still recognised', () {
    final skill = planTemplates
        .expand((t) => t.blocks)
        .firstWhere((b) => b.titleEn == 'Learn a skill');
    expect(planTemplateBlockExists(skill, ['Skill শেখা'], 'bn'), isTrue);
    expect(planTemplateBlockExists(skill, ['Learn a skill'], 'bn'), isTrue);
  });

  test('the sleep block starts at the user\'s bedtime', () {
    final template = planTemplates.first;
    final moved = template.withSleepAt(24 * 60 + 30);
    final sleep = moved.blocks.firstWhere(
      (b) => b.category == LifeCategoryDefault.sleep,
    );
    expect(
      sleep.start,
      const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 30),
    );
    expect(template.withSleepAt(null), same(template));
  });

  test('an existing block with the same title is recognised', () {
    final study = planTemplates.first.blocks[1];
    expect(study.builtinKey, isNull);
    expect(planTemplateBlockExists(study, ['  ক্লাস '], 'bn'), isTrue);
    expect(planTemplateBlockExists(study, ['CLASSES'], 'en'), isTrue);
    expect(planTemplateBlockExists(study, ['Math'], 'en'), isFalse);
    expect(study.title('bn_BD'), study.titleBn);
    expect(study.title('en'), study.titleEn);
  });

  test('a built-in time block is there when the routine has that time', () {
    final quran = planTemplates.first.blocks.first;
    expect(quran.builtinKey, 'after_fajr');
    expect(
      planTemplateBlockExists(quran, [quran.titleBn], 'bn'),
      isFalse,
      reason: 'a block with its title is not the built-in time',
    );
    expect(
      planTemplateBlockExists(
        quran,
        const [],
        'bn',
        builtinKeysInRoutine: const ['after_fajr'],
      ),
      isTrue,
    );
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
    expect(plan.nextAfter(_m(4, 0))?.rule.title, "Qur'an and dhikr after Fajr");
    // 07:45, between the Qur'an and the classes.
    expect(plan.blockAt(_m(7, 45)), isNull);
    expect(plan.nextAfter(_m(7, 45))?.rule.title, 'Classes');
    // After the night's sleep has started nothing else comes today.
    expect(plan.nextAfter(_m(23, 30)), isNull);
  });

  test('a block\'s name shows in the app language, former ones too', () {
    var former = 0;
    for (final template in planTemplates) {
      for (final block in template.blocks) {
        for (final title in [
          block.titleBn,
          block.titleEn,
          ...block.formerTitles,
        ]) {
          expect(planBlockTitleFor(title, 'bn'), block.titleBn);
          expect(planBlockTitleFor(title, 'en'), block.titleEn);
        }
        former += block.formerTitles.length;
      }
    }
    expect(former, greaterThanOrEqualTo(3));
    expect(planBlockTitleFor('My own time', 'bn'), 'My own time');
    expect(planBlockTitleFor('আমার সময়', 'en'), 'আমার সময়');
  });
}

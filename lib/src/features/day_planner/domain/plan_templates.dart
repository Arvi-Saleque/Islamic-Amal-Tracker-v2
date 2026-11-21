import '../../prayer/domain/prayer_gender.dart';
import 'life_category.dart';
import 'plan_block_time.dart';

/// A ready-made day ("school student", "office job", ...) the user can copy
/// into their own blocks. Nothing here is stored: applying a template saves
/// ordinary blocks, titled in the app language of that moment.
class PlanTemplate {
  const PlanTemplate({
    required this.key,
    required this.nameBn,
    required this.nameEn,
    required this.hintBn,
    required this.hintEn,
    required this.iconKey,
    required this.blocks,
  });

  final String key;
  final String nameBn;
  final String nameEn;
  final String hintBn;
  final String hintEn;

  /// One of [lifeCategoryIconKeys].
  final String iconKey;
  final List<PlanTemplateBlock> blocks;

  String name(String locale) => _isBangla(locale) ? nameBn : nameEn;
  String hint(String locale) => _isBangla(locale) ? hintBn : hintEn;
}

class PlanTemplateBlock {
  const PlanTemplateBlock({
    required this.titleBn,
    required this.titleEn,
    required this.category,
    required this.start,
    required this.end,
    this.weekdays = PlanRepeat.everyDay,
    this.builtinKey,
    this.formerTitles = const [],
  });

  final String titleBn;
  final String titleEn;
  final LifeCategoryDefault category;
  final PlanTimePoint start;
  final PlanTimePoint end;
  final Set<int> weekdays;

  /// Set when the block is a built-in routine time (a `RoutineSlot` value):
  /// adding it adds that time to the routine with this window, instead of
  /// an own time next to it (flow step 3d).
  final String? builtinKey;

  /// Titles the block had before (English words made Bangla, 2026-11-20):
  /// a block added under one of them is still recognised.
  final List<String> formerTitles;

  String title(String locale) => _isBangla(locale) ? titleBn : titleEn;

  PlanRepeat get repeat => PlanRepeat(weekdays: weekdays);
}

bool _isBangla(String locale) => locale.startsWith('bn');

/// Fixed clock time.
class _At extends PlanTimePoint {
  const _At(int hour, [int minute = 0])
    : super(anchor: PlanAnchor.fixed, minutes: hour * 60 + minute);
}

/// Minutes after (or before, when negative) a prayer's start.
class _Prayer extends PlanTimePoint {
  const _Prayer(PlanAnchor anchor, [int minutes = 0])
    : super(anchor: anchor, minutes: minutes);
}

const _fajr = PlanAnchor.fajr;
const _dhuhr = PlanAnchor.dhuhr;
const _asr = PlanAnchor.asr;
const _maghrib = PlanAnchor.maghrib;
const _isha = PlanAnchor.isha;
const _workDays = PlanRepeat.exceptFriday;

// Every block keeps clear of the 20 minutes the timeline gives each prayer,
// so a fresh template shows no overlap warning (checked by a test against
// summer, winter and the fallback times).

const _quranAfterFajr = PlanTemplateBlock(
  titleBn: 'ফজরের পরে কুরআন',
  titleEn: "Qur'an after Fajr",
  category: LifeCategoryDefault.ibadah,
  start: _Prayer(_fajr, 20),
  end: _Prayer(_fajr, 50),
  builtinKey: 'after_fajr',
);

const _familyEvening = PlanTemplateBlock(
  titleBn: 'পরিবারের সাথে সময়',
  titleEn: 'Family time',
  category: LifeCategoryDefault.family,
  start: _Prayer(_maghrib, 20),
  end: _Prayer(_isha),
);

const _lunchRest = PlanTemplateBlock(
  titleBn: 'খাওয়া ও বিশ্রাম',
  titleEn: 'Lunch and rest',
  category: LifeCategoryDefault.rest,
  start: _Prayer(_dhuhr, 20),
  end: _Prayer(_dhuhr, 60),
  // Friday has the longer Jumu'ah spot instead.
  weekdays: _workDays,
);

const _skillAfterAsr = PlanTemplateBlock(
  titleBn: 'দক্ষতা শেখা',
  titleEn: 'Learn a skill',
  formerTitles: ['Skill শেখা'],
  category: LifeCategoryDefault.skill,
  start: _Prayer(_asr, 20),
  end: _Prayer(_maghrib, -10),
);

PlanTemplateBlock _sleep(PlanTimePoint start, PlanTimePoint end) =>
    PlanTemplateBlock(
      titleBn: 'ঘুম',
      titleEn: 'Sleep',
      category: LifeCategoryDefault.sleep,
      start: start,
      end: end,
    );

/// The templates offered to a user of [gender]: the sisters' day is left out
/// for a brother (an unanswered gender offers everything, as elsewhere).
List<PlanTemplate> planTemplatesFor(PrayerGender? gender) => [
  for (final template in planTemplates)
    if (template.key != sisterTemplateKey || gender != PrayerGender.male)
      template,
];

const sisterTemplateKey = 'sister';

final planTemplates = <PlanTemplate>[
  PlanTemplate(
    key: 'university',
    nameBn: 'বিশ্ববিদ্যালয়ের ছাত্র',
    nameEn: 'University student',
    hintBn: 'ক্লাস, নিজের পড়া, দক্ষতা শেখা আর পরিবার',
    hintEn: 'Classes, self-study, a skill and family',
    iconKey: 'book',
    blocks: [
      const PlanTemplateBlock(
        titleBn: 'ফজরের পরে কুরআন ও জিকির',
        titleEn: "Qur'an and dhikr after Fajr",
        category: LifeCategoryDefault.ibadah,
        start: _Prayer(_fajr, 20),
        end: _Prayer(_fajr, 50),
        builtinKey: 'after_fajr',
      ),
      const PlanTemplateBlock(
        titleBn: 'ক্লাস',
        titleEn: 'Classes',
        category: LifeCategoryDefault.study,
        start: _At(9),
        end: _Prayer(_dhuhr),
        weekdays: _workDays,
      ),
      _lunchRest,
      const PlanTemplateBlock(
        titleBn: 'নিজের পড়া',
        titleEn: 'Self-study',
        category: LifeCategoryDefault.study,
        start: _Prayer(_dhuhr, 60),
        end: _Prayer(_asr),
      ),
      _skillAfterAsr,
      const PlanTemplateBlock(
        titleBn: 'পড়া ও অ্যাসাইনমেন্ট',
        titleEn: 'Study and assignments',
        formerTitles: ['পড়া ও assignment'],
        category: LifeCategoryDefault.study,
        start: _Prayer(_maghrib, 20),
        end: _Prayer(_isha),
      ),
      const PlanTemplateBlock(
        titleBn: 'পরিবার ও বিশ্রাম',
        titleEn: 'Family and rest',
        category: LifeCategoryDefault.family,
        start: _Prayer(_isha, 20),
        end: _At(22, 30),
      ),
      _sleep(const _At(23), const _Prayer(_fajr, -10)),
    ],
  ),
  PlanTemplate(
    key: 'job',
    nameBn: 'চাকরিজীবী',
    nameEn: 'Office job',
    hintBn: 'অফিসের আগে ইবাদত আর ব্যায়াম, পরে পরিবার আর দক্ষতা',
    hintEn: 'Ibadah and exercise before work, family and a skill after',
    iconKey: 'work',
    blocks: [
      _quranAfterFajr,
      const PlanTemplateBlock(
        titleBn: 'ব্যায়াম',
        titleEn: 'Exercise',
        category: LifeCategoryDefault.health,
        start: _Prayer(_fajr, 50),
        end: _Prayer(_fajr, 80),
      ),
      const PlanTemplateBlock(
        titleBn: 'অফিস',
        titleEn: 'Office',
        category: LifeCategoryDefault.work,
        start: _At(9),
        end: _Prayer(_dhuhr),
        weekdays: _workDays,
      ),
      const PlanTemplateBlock(
        titleBn: 'অফিস (যোহরের পরে)',
        titleEn: 'Office (after Dhuhr)',
        category: LifeCategoryDefault.work,
        start: _Prayer(_dhuhr, 20),
        end: _Prayer(_asr),
        weekdays: _workDays,
      ),
      _familyEvening,
      const PlanTemplateBlock(
        titleBn: 'দক্ষতা বা পড়া',
        titleEn: 'Skill or reading',
        formerTitles: ['Skill বা পড়া'],
        category: LifeCategoryDefault.skill,
        start: _Prayer(_isha, 20),
        end: _At(22),
      ),
      _sleep(const _At(22, 30), const _Prayer(_fajr, -10)),
    ],
  ),
  PlanTemplate(
    key: 'freelancer',
    nameBn: 'ফ্রিল্যান্সার',
    nameEn: 'Freelancer',
    hintBn: 'মনোযোগের কাজ, ক্লায়েন্টের কাজ, দক্ষতা আর পরিবার',
    hintEn: 'Deep work, client work, a skill and family',
    iconKey: 'code',
    blocks: [
      _quranAfterFajr,
      const PlanTemplateBlock(
        titleBn: 'মনোযোগের কাজ',
        titleEn: 'Deep work',
        category: LifeCategoryDefault.work,
        start: _At(8),
        end: _Prayer(_dhuhr),
        weekdays: _workDays,
      ),
      _lunchRest,
      const PlanTemplateBlock(
        titleBn: 'ক্লায়েন্টের কাজ',
        titleEn: 'Client work',
        formerTitles: ['Client-এর কাজ'],
        category: LifeCategoryDefault.work,
        start: _Prayer(_dhuhr, 60),
        end: _Prayer(_asr),
        weekdays: _workDays,
      ),
      _skillAfterAsr,
      _familyEvening,
      const PlanTemplateBlock(
        titleBn: 'হালকা কাজ ও মেসেজ',
        titleEn: 'Light work and messages',
        category: LifeCategoryDefault.work,
        start: _Prayer(_isha, 20),
        end: _At(22),
        weekdays: _workDays,
      ),
      _sleep(const _At(23), const _Prayer(_fajr, -10)),
    ],
  ),
  // For sisters (the user's list, 2026-11-19): home, Duha, study and
  // family.
  PlanTemplate(
    key: sisterTemplateKey,
    nameBn: 'বোনদের জন্য',
    nameEn: 'For sisters',
    hintBn: 'সংসারের কাজ, দুহা, পড়া বা দক্ষতা আর পরিবার',
    hintEn: 'Home, Duha, study or a skill, and family',
    iconKey: 'family',
    blocks: [
      const PlanTemplateBlock(
        titleBn: 'ফজরের পরে কুরআন ও জিকির',
        titleEn: "Qur'an and dhikr after Fajr",
        category: LifeCategoryDefault.ibadah,
        start: _Prayer(_fajr, 20),
        end: _Prayer(_fajr, 50),
        builtinKey: 'after_fajr',
      ),
      const PlanTemplateBlock(
        titleBn: 'সংসারের কাজ',
        titleEn: 'Housework',
        category: LifeCategoryDefault.family,
        start: _Prayer(_fajr, 50),
        end: _At(10),
      ),
      const PlanTemplateBlock(
        titleBn: 'দুহার নামাজ',
        titleEn: 'Duha prayer',
        category: LifeCategoryDefault.ibadah,
        start: _At(10),
        end: _At(10, 30),
        builtinKey: 'duha',
      ),
      const PlanTemplateBlock(
        titleBn: 'পড়া বা দক্ষতা শেখা',
        titleEn: 'Study or learn a skill',
        formerTitles: ['পড়া বা skill শেখা'],
        category: LifeCategoryDefault.skill,
        start: _At(10, 30),
        end: _Prayer(_dhuhr),
      ),
      _lunchRest,
      const PlanTemplateBlock(
        titleBn: 'সন্তান ও পরিবারের সাথে সময়',
        titleEn: 'Time with children and family',
        category: LifeCategoryDefault.family,
        start: _Prayer(_asr, 20),
        end: _Prayer(_maghrib, -10),
      ),
      const PlanTemplateBlock(
        titleBn: 'দ্বীনি পড়া (তাফসির/হাদিস)',
        titleEn: 'Islamic study (tafsir/hadith)',
        category: LifeCategoryDefault.study,
        start: _Prayer(_maghrib, 20),
        end: _Prayer(_isha),
      ),
      _sleep(const _At(22, 30), const _Prayer(_fajr, -10)),
    ],
  ),
];

/// Whether the user already has a block like [block] (same title in the
/// current language, case and spacing ignored), so applying a template
/// twice does not pick it again by default.
/// [title] in [locale] when it is a template block's name, in either
/// language or a former one ("Skill শেখা" → "দক্ষতা শেখা" in Bangla,
/// "Learn a skill" in English): a block keeps the title it was added with,
/// the screens show it in the app's language (phone check 2026-11-21). A
/// title the user typed stays as it is.
String planBlockTitleFor(String title, String locale) {
  final key = title.trim();
  if (key.isEmpty) return title;
  for (final template in planTemplates) {
    for (final block in template.blocks) {
      if (block.titleBn == key ||
          block.titleEn == key ||
          block.formerTitles.contains(key)) {
        return block.title(locale);
      }
    }
  }
  return title;
}

bool planTemplateBlockExists(
  PlanTemplateBlock block,
  Iterable<String> existingTitles,
  String locale, {
  Iterable<String> builtinKeysInRoutine = const [],
}) {
  if (block.builtinKey case final key?) {
    return builtinKeysInRoutine.contains(key);
  }
  String norm(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  // Its title in either language or a former one: a block added in English,
  // or before its words were made Bangla, is the same block.
  final names = {
    norm(block.title(locale)),
    norm(block.titleBn),
    norm(block.titleEn),
    for (final title in block.formerTitles) norm(title),
  };
  return existingTitles.any((existing) => names.contains(norm(existing)));
}

extension PlanTemplateSleepAt on PlanTemplate {
  /// This template with its sleep block starting at [minute] (the user's
  /// own bedtime, minutes after 00:00, from "সাধারণত কখন ঘুমান?"); itself
  /// when [minute] is null.
  PlanTemplate withSleepAt(int? minute) {
    if (minute == null) return this;
    return PlanTemplate(
      key: key,
      nameBn: nameBn,
      nameEn: nameEn,
      hintBn: hintBn,
      hintEn: hintEn,
      iconKey: iconKey,
      blocks: [
        for (final block in blocks)
          block.category == LifeCategoryDefault.sleep
              ? PlanTemplateBlock(
                  titleBn: block.titleBn,
                  titleEn: block.titleEn,
                  category: block.category,
                  start: PlanTimePoint(
                    anchor: PlanAnchor.fixed,
                    minutes: minute % 1440,
                  ),
                  end: block.end,
                  weekdays: block.weekdays,
                  builtinKey: block.builtinKey,
                  formerTitles: block.formerTitles,
                )
              : block,
      ],
    );
  }
}

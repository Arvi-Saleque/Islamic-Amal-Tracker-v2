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
  titleBn: 'Skill শেখা',
  titleEn: 'Learn a skill',
  category: LifeCategoryDefault.skill,
  start: _Prayer(_asr, 20),
  end: _Prayer(_maghrib, -10),
);

const _playAfterAsr = PlanTemplateBlock(
  titleBn: 'খেলা বা ব্যায়াম',
  titleEn: 'Play or exercise',
  category: LifeCategoryDefault.health,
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

final planTemplates = <PlanTemplate>[
  PlanTemplate(
    key: 'school',
    nameBn: 'স্কুল বা কলেজের ছাত্র',
    nameEn: 'School or college student',
    hintBn: 'ভোরে পড়া, দিনে ক্লাস, বিকেলে খেলা, সন্ধ্যায় বাড়ির কাজ',
    hintEn: 'Study at dawn, classes by day, play after Asr, homework at night',
    iconKey: 'school',
    blocks: [
      _quranAfterFajr,
      const PlanTemplateBlock(
        titleBn: 'সকালের পড়া',
        titleEn: 'Morning study',
        category: LifeCategoryDefault.study,
        start: _Prayer(_fajr, 50),
        end: _At(7, 30),
      ),
      const PlanTemplateBlock(
        titleBn: 'স্কুল বা কলেজ',
        titleEn: 'School or college',
        category: LifeCategoryDefault.study,
        start: _At(8),
        end: _Prayer(_dhuhr),
        weekdays: _workDays,
      ),
      _playAfterAsr,
      const PlanTemplateBlock(
        titleBn: 'বাড়ির কাজ ও পড়া',
        titleEn: 'Homework and study',
        category: LifeCategoryDefault.study,
        start: _Prayer(_maghrib, 20),
        end: _Prayer(_isha),
      ),
      const PlanTemplateBlock(
        titleBn: 'পরিবারের সাথে সময়',
        titleEn: 'Family time',
        category: LifeCategoryDefault.family,
        start: _Prayer(_isha, 20),
        end: _At(21, 30),
      ),
      _sleep(const _At(22), const _Prayer(_fajr, -10)),
    ],
  ),
  PlanTemplate(
    key: 'university',
    nameBn: 'বিশ্ববিদ্যালয়ের ছাত্র',
    nameEn: 'University student',
    hintBn: 'ক্লাস, নিজের পড়া, skill শেখা আর পরিবার',
    hintEn: 'Classes, self-study, a skill and family',
    iconKey: 'book',
    blocks: [
      const PlanTemplateBlock(
        titleBn: 'ফজরের পরে কুরআন ও যিকির',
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
        titleBn: 'পড়া ও assignment',
        titleEn: 'Study and assignments',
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
    hintBn: 'অফিসের আগে ইবাদত আর ব্যায়াম, পরে পরিবার আর skill',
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
        titleBn: 'Skill বা পড়া',
        titleEn: 'Skill or reading',
        category: LifeCategoryDefault.skill,
        start: _Prayer(_isha, 20),
        end: _At(22),
      ),
      _sleep(const _At(22, 30), const _Prayer(_fajr, -10)),
    ],
  ),
  PlanTemplate(
    key: 'madrasa',
    nameBn: 'মাদ্রাসার ছাত্র',
    nameEn: 'Madrasa student',
    hintBn: 'তাহাজ্জুদ, সবক, তাকরার আর মুতালাআ',
    hintEn: "Tahajjud, sabaq, takrar and mutala'a",
    iconKey: 'mosque',
    blocks: [
      const PlanTemplateBlock(
        titleBn: 'তাহাজ্জুদ',
        titleEn: 'Tahajjud',
        category: LifeCategoryDefault.ibadah,
        start: _Prayer(_fajr, -60),
        end: _Prayer(_fajr, -10),
        builtinKey: 'tahajjud',
      ),
      const PlanTemplateBlock(
        titleBn: 'সবক',
        titleEn: 'Sabaq (lesson)',
        category: LifeCategoryDefault.study,
        start: _Prayer(_fajr, 20),
        end: _At(7, 30),
      ),
      const PlanTemplateBlock(
        titleBn: 'মাদ্রাসার ক্লাস',
        titleEn: 'Madrasa classes',
        category: LifeCategoryDefault.study,
        start: _At(8),
        end: _Prayer(_dhuhr),
        weekdays: _workDays,
      ),
      const PlanTemplateBlock(
        titleBn: 'কাইলুলা (দুপুরের বিশ্রাম)',
        titleEn: 'Qailulah (midday rest)',
        category: LifeCategoryDefault.rest,
        start: _Prayer(_dhuhr, 20),
        end: _Prayer(_dhuhr, 60),
        weekdays: _workDays,
      ),
      const PlanTemplateBlock(
        titleBn: 'তাকরার',
        titleEn: 'Takrar (revision)',
        category: LifeCategoryDefault.study,
        start: _Prayer(_dhuhr, 60),
        end: _Prayer(_asr),
      ),
      _playAfterAsr,
      const PlanTemplateBlock(
        titleBn: 'মুতালাআ',
        titleEn: "Mutala'a (self-study)",
        category: LifeCategoryDefault.study,
        start: _Prayer(_maghrib, 20),
        end: _Prayer(_isha),
      ),
      _sleep(const _Prayer(_isha, 60), const _Prayer(_fajr, -70)),
    ],
  ),
  PlanTemplate(
    key: 'freelancer',
    nameBn: 'Freelancer',
    nameEn: 'Freelancer',
    hintBn: 'মনোযোগের কাজ, client-এর কাজ, skill আর পরিবার',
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
        titleBn: 'Client-এর কাজ',
        titleEn: 'Client work',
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
];

/// Whether the user already has a block like [block] (same title in the
/// current language, case and spacing ignored), so applying a template
/// twice does not pick it again by default.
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
  final title = norm(block.title(locale));
  return existingTitles.any((existing) => norm(existing) == title);
}

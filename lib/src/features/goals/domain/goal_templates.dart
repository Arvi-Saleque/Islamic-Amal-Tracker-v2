import '../../day_planner/domain/life_category.dart';

/// A ready-made goal. Choosing one only fills the goal editor: title,
/// category, a target date [days] from today and the milestones. The user
/// changes or removes any of it before saving (nothing is saved by itself).
/// Titles are in code in both languages, like the day templates.
class GoalTemplate {
  const GoalTemplate({
    required this.key,
    required this.titleBn,
    required this.titleEn,
    required this.category,
    required this.days,
    required this.milestones,
  });

  final String key;
  final String titleBn;
  final String titleEn;
  final LifeCategoryDefault category;

  /// Suggested days until the target date.
  final int days;

  /// (Bangla, English) titles of the suggested milestones, in order.
  final List<(String, String)> milestones;

  String title(String locale) => locale.startsWith('bn') ? titleBn : titleEn;

  List<String> milestoneTitles(String locale) => [
    for (final (bn, en) in milestones) locale.startsWith('bn') ? bn : en,
  ];
}

const goalTemplates = <GoalTemplate>[
  GoalTemplate(
    key: 'quran_khatm',
    titleBn: 'কুরআন খতম',
    titleEn: 'Finish the Qur\'an',
    category: LifeCategoryDefault.ibadah,
    days: 30,
    milestones: [
      ('পারা ১–১০', 'Juz 1–10'),
      ('পারা ১১–২০', 'Juz 11–20'),
      ('পারা ২১–৩০', 'Juz 21–30'),
    ],
  ),
  GoalTemplate(
    key: 'hifz_surahs',
    titleBn: 'নতুন সূরা মুখস্থ',
    titleEn: 'Memorise new surahs',
    category: LifeCategoryDefault.ibadah,
    days: 60,
    milestones: [
      ('কোন সূরাগুলো, ঠিক করা', 'Choose the surahs'),
      ('প্রথম সূরা মুখস্থ', 'First surah memorised'),
      ('বাকিগুলো মুখস্থ', 'The rest memorised'),
      ('নামাজে পড়ে রিভিশন', 'Revise them in salah'),
    ],
  ),
  GoalTemplate(
    key: 'exam_prep',
    titleBn: 'পরীক্ষার প্রস্তুতি',
    titleEn: 'Exam preparation',
    category: LifeCategoryDefault.study,
    days: 60,
    milestones: [
      ('সিলেবাস ভাগ করা', 'Split the syllabus'),
      ('প্রথমবার পুরোটা পড়া', 'First full reading'),
      ('রিভিশন', 'Revision'),
      ('মডেল টেস্ট', 'Model tests'),
    ],
  ),
  GoalTemplate(
    key: 'new_skill',
    titleBn: 'নতুন skill শেখা',
    titleEn: 'Learn a new skill',
    category: LifeCategoryDefault.skill,
    days: 90,
    milestones: [
      ('মূল বিষয়গুলো শেখা', 'Learn the basics'),
      ('একটা ছোট project', 'A small project'),
      ('একটা বড় project', 'A bigger project'),
      ('portfolio-তে রাখা', 'Add it to the portfolio'),
    ],
  ),
  GoalTemplate(
    key: 'read_book',
    titleBn: 'একটা বই পড়ে শেষ করা',
    titleEn: 'Finish a book',
    category: LifeCategoryDefault.study,
    days: 30,
    milestones: [
      ('প্রথম তিন ভাগের এক ভাগ', 'First third'),
      ('দ্বিতীয় ভাগ', 'Second third'),
      ('শেষ ভাগ', 'Last third'),
      ('শিক্ষাগুলো লিখে রাখা', 'Write down the lessons'),
    ],
  ),
  GoalTemplate(
    key: 'career_job',
    titleBn: 'চাকরি বা কাজ খোঁজা',
    titleEn: 'Find a job',
    category: LifeCategoryDefault.work,
    days: 90,
    milestones: [
      ('CV আর profile ঠিক করা', 'Update the CV and profile'),
      ('২০টা জায়গায় আবেদন', 'Apply to 20 places'),
      ('interview-এর প্রস্তুতি', 'Interview practice'),
    ],
  ),
  GoalTemplate(
    key: 'health_fitness',
    titleBn: 'স্বাস্থ্য আর ব্যায়াম',
    titleEn: 'Health and exercise',
    category: LifeCategoryDefault.health,
    days: 60,
    milestones: [
      ('সপ্তাহে ৩ দিন হাঁটা', 'Walk 3 days a week'),
      ('ঘুমের সময় ঠিক রাখা', 'Keep a steady sleep time'),
      ('সপ্তাহে ৫ দিন ব্যায়াম', 'Exercise 5 days a week'),
    ],
  ),
];

GoalTemplate? goalTemplateByKey(String key) {
  for (final template in goalTemplates) {
    if (template.key == key) return template;
  }
  return null;
}

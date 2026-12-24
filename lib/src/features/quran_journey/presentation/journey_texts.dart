import 'package:flutter/widgets.dart';

import '../../../core/utils/app_number_formatter.dart';
import '../../quran/domain/surah_names.dart';
import '../../quran/presentation/quran_l10n.dart';
import '../domain/journey_models.dart';

/// The Daily Quran Journey's words in the app's language (J5). Kept here
/// with the screens while they settle; they move to the ARB files once the
/// owner has seen them.
class JourneyTexts {
  JourneyTexts._(this.bn);

  factory JourneyTexts.of(BuildContext context) =>
      JourneyTexts._(context.isBangla);

  final bool bn;

  String _(String bangla, String english) => bn ? bangla : english;

  String n(Object value) =>
      AppNumberFormatter.localizeDigits('$value', bn ? 'bn' : 'en');

  String surah(int number) => bn ? surahNameBn(number) : surahNameEn(number);

  String ref(int surah, int ayah) => bn
      ? 'সূরা ${surahNameBn(surah)} · আয়াত ${n(ayah)}'
      : '${surahNameEn(surah)} · ayah $ayah';

  String shortRef(int surah, int ayah) =>
      bn ? '${surahNameBn(surah)} ${n(ayah)}' : '${surahNameEn(surah)} $ayah';

  String minutes(int m) => bn ? '${n(m)} মিনিট' : '$m min';

  String clock(int seconds) {
    final s = seconds < 0 ? 0 : seconds;
    final sec = s % 60;
    return '${n(s ~/ 60)}:${sec < 10 ? n(0) : ''}${n(sec)}';
  }

  // Card on the Quran page (প১)
  String get title => _('দৈনিক কুরআন জার্নি', 'Daily Quran Journey');
  String get pitch => _(
    'প্রতিদিন মাত্র কয়েক মিনিট। যেখানে থামবেন, কাল সেখান থেকে।',
    'A few minutes a day. Tomorrow starts where you stop.',
  );
  String get startJourney => _('শুরু করি', "Let's start");
  String todayGoal(int m) =>
      bn ? 'আজকের ${minutes(m)}' : "Today's ${minutes(m)}";
  String leftToday(int m) =>
      bn ? 'আর ${minutes(m)} বাকি' : '${minutes(m)} left';
  String fromRef(int surah, int ayah) =>
      bn ? '${shortRef(surah, ayah)} থেকে' : 'from ${shortRef(surah, ayah)}';
  String get continueReading => _('চালিয়ে যান', 'Continue');
  String get startToday => _('শুরু করুন', 'Start');
  String get listen => _('শুনুন', 'Listen');
  String doneToday(int m) => bn
      ? 'আলহামদুলিল্লাহ, আজকের ${minutes(m)} হয়ে গেছে'
      : "Alhamdulillah, today's ${minutes(m)} are done";
  String tomorrowFrom(int surah, int ayah) => bn
      ? 'কাল ${shortRef(surah, ayah)} থেকে'
      : 'Tomorrow from ${shortRef(surah, ayah)}';
  String get readMore => _('আরও পড়ি', 'Read more');
  String get pausedLine =>
      _('বিরতি চলছে · যখন খুশি ফিরে আসুন', 'On a break · come back any time');
  String get resume => _('আবার শুরু', 'Resume');
  String get completedJourney => _(
    'মাশাআল্লাহ, এই জার্নি শেষ হয়েছে',
    'MashaAllah, this journey is complete',
  );
  String get newJourney => _('নতুন জার্নি', 'New journey');
  String streak(int days) => bn ? '${n(days)} দিন' : '$days d';
  String get interrupted =>
      _('আগের সেশনটা মাঝপথে থেমেছিল', 'Your last session stopped half way');
  String get keepIt => _('সময়টা রাখুন', 'Keep the time');
  String get goOn => _('চালিয়ে যান', 'Go on');

  // Setup (প২)
  String stepOf(int i, int of) =>
      bn ? 'ধাপ ${n(i)}/${n(of)}' : 'Step $i of $of';
  String get skip => _('এড়িয়ে যান', 'Skip');
  String get next => _('পরের ধাপ', 'Next');
  String get back => _('আগের ধাপ', 'Back');
  String get whatToRead => _('কী পড়বেন?', 'What will you read?');
  String get wholeQuran =>
      _('পুরো কুরআন, ধারাবাহিক', 'The whole Quran, in order');
  String get oneSurah => _('একটা সূরা', 'One surah');
  String get oneJuz => _('একটা পারা', 'One juz');
  String get fromLastRead => _('যেখানে শেষ পড়েছিলেন', 'Where you last read');
  String fromLastReadHint(int surah, int ayah) => bn
      ? '${shortRef(surah, ayah)} থেকে, পুরো কুরআন ধরে'
      : 'From ${shortRef(surah, ayah)}, through the whole Quran';
  String get fromFatiha => _('সূরা ফাতিহা থেকে', 'From Al-Fatihah');
  String get pickSurah => _('সূরা বেছে নিন', 'Pick a surah');
  String get pickJuz => _('পারা বেছে নিন', 'Pick a juz');
  String juz(int n) => bn ? 'পারা ${this.n(n)}' : 'Juz $n';
  String get howLong => _('প্রতিদিন কতক্ষণ?', 'How long each day?');
  String get custom => _('নিজের', 'Custom');
  String ayahsAbout(int low, int high) =>
      bn ? 'প্রায় ${n(low)}-${n(high)}টা আয়াত' : 'about $low-$high ayahs';
  String finishBy(String when) => bn
      ? 'এভাবে চললে শেষ হবে আনুমানিক $when'
      : 'At this pace you finish $when';
  String get howTo => _('কীভাবে?', 'How?');
  String modeName(JourneyMode m) => switch (m) {
    JourneyMode.listenAlong => _('শুনে শুনে পড়া', 'Listen along'),
    JourneyMode.read => _('নিজে পড়া', 'Read'),
    JourneyMode.listen => _('শুধু শোনা', 'Listen only'),
    JourneyMode.readTranslation => _('পড়া + অর্থ', 'Read with meaning'),
  };
  String modeHint(JourneyMode m) => switch (m) {
    JourneyMode.listenAlong => _(
      'কারি পড়বেন, আপনি লেখা দেখবেন',
      'A reciter reads, you follow the text',
    ),
    JourneyMode.read => _('নিজের গতিতে পড়ুন', 'At your own pace'),
    JourneyMode.listen => _(
      'হাঁটতে, কাজের ফাঁকে',
      'While walking or between tasks',
    ),
    JourneyMode.readTranslation => _(
      'প্রতিটা আয়াতের সাথে অর্থ',
      'The meaning with every ayah',
    ),
  };
  String get suggested => _('প্রস্তাবিত', 'Suggested');
  String get whenRemind => _('কখন মনে করাব?', 'When should I remind you?');
  String get afterFajr => _('ফজরের পরে', 'After Fajr');
  String get afterMaghrib => _('মাগরিবের পরে', 'After Maghrib');
  String get afterIshaChoice => _('এশার পরে', 'After Isha');
  String get atTime => _('নির্দিষ্ট সময়ে', 'At a set time');
  String get noReminder => _('মনে করাতে হবে না', 'No reminder');
  String get secondAfterIsha =>
      _('দিন বাকি থাকলে এশার পরে আরেকবার', 'Once more after Isha if not done');
  String summary(String when, int m, JourneyMode mode, String from) => bn
      ? '$when, ${minutes(m)}, ${modeName(mode)}, $from।'
      : '$when, ${minutes(m)}, ${modeName(mode)}, $from.';
  String get everyDay => _('প্রতিদিন', 'Every day');
  String get startTodayButton => _('আজই শুরু করি', 'Start today');
  String get later => _('পরে', 'Later');

  // Session (প৩, প৪)
  String get closeSession => _('বন্ধ করুন', 'Close');
  String get stopHere => _('আজ এখানেই থামি', 'Stop here today');
  String get timeUp => _(
    'সময় হয়েছে · এই আয়াতটা শেষ করে থামুন',
    "Time's up · finish this ayah, then stop",
  );
  String get keepGoing => _('আরও পড়ি', 'Keep going');
  String get stillReading => _('এখনও পড়ছেন?', 'Still reading?');
  String get yes => _('হ্যাঁ', 'Yes');
  String get no => _('না', 'No');
  String get previous => _('আগের আয়াত', 'Previous ayah');
  String get nextAyah => _('পরের আয়াত', 'Next ayah');
  String get swipeUp => _('উপরে সোয়াইপ: পরের আয়াত', 'Swipe up: next ayah');
  String get meaning => _('অর্থ', 'Meaning');
  String get pause => _('থামান', 'Pause');
  String get play => _('চালান', 'Play');
  String get alhamdulillah => _('আলহামদুলিল্লাহ', 'Alhamdulillah');
  String sessionDone(int m) =>
      bn ? 'আজকের ${minutes(m)} সম্পন্ন' : "Today's ${minutes(m)} done";
  String sessionPartial(String time) =>
      bn ? 'আজ $time পড়া হলো' : '$time today';
  String ayahCount(int c) => bn ? '${n(c)}টা আয়াত' : '$c ayahs';
  String streakDays(int d) => bn ? '${n(d)} দিন একটানা' : '$d days in a row';
  String get twoMore => _('+২ মিনিট আরও', '+2 more minutes');
  String get done => _('সম্পন্ন', 'Done');
  String get finishAyah => _('এই আয়াতটা শেষ করেছি', 'I finished this ayah');

  // Journey page (প৮, প৯)
  String get totalTime => _('মোট সময়', 'Total time');
  String get ayahs => _('আয়াত', 'Ayahs');
  String get dayStreak => _('একটানা', 'Streak');
  String get path => _('পথ', 'Path');
  String scopeName(JourneyScope scope, int? number) => switch (scope) {
    JourneyScope.wholeQuran => _('পুরো কুরআন', 'The whole Quran'),
    JourneyScope.surah =>
      bn ? 'সূরা ${surah(number ?? 1)}' : surah(number ?? 1),
    JourneyScope.juz => juz(number ?? 1),
    JourneyScope.custom => _('নিজের বাছা অংশ', 'A chosen part'),
  };
  String nowAt(int surah, int ayah) =>
      bn ? 'এখন: ${shortRef(surah, ayah)}' : 'Now: ${shortRef(surah, ayah)}';
  String percentDone(int p) => bn ? '${n(p)}% পূর্ণ' : '$p% done';
  String get last30 => _('গত ৩০ দিন', 'Last 30 days');
  String get todaySession => _('আজকের সেশন', "Today's session");
  String get settings => _('জার্নির সেটিংস', 'Journey settings');
  String get daily => _('প্রতিদিন কতক্ষণ', 'Each day');
  String get mode => _('কীভাবে', 'How');
  String get reminder => _('রিমাইন্ডার', 'Reminder');
  String get reminderOff => _('বন্ধ', 'Off');
  String get style => _('ধরন', 'Style');
  String styleName(String s) => switch (s) {
    'silent' => _('নীরব', 'Silent'),
    'strong' => _('জোরালো', 'Strong'),
    _ => _('নরম', 'Gentle'),
  };
  String get days => _('কোন দিন', 'Days');
  String weekday(int iso) => bn
      ? const ['সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি', 'রবি'][iso - 1]
      : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][iso - 1];
  String get takeBreak => _('বিরতি নিন', 'Take a break');
  String get breakHint => _(
    'বিরতির দিনে কিছু বাকি থাকে না, রিমাইন্ডারও আসে না',
    'Nothing is owed on break days, and no reminders come',
  );
  String get endJourney => _('জার্নি মুছে ফেলুন', 'Delete the journey');
  String get endJourneyAsk => _(
    'এই জার্নি আর তার হিসাব মুছে যাবে। কুরআনের পড়ার জায়গা আর বুকমার্ক থাকবে।',
    'This journey and its record go. Your reader place and bookmarks stay.',
  );
  String get delete => _('মুছুন', 'Delete');
  String get cancel => _('বাতিল', 'Cancel');
  String get legendDone => _('পূর্ণ', 'Done');
  String get legendPartial => _('কিছুটা', 'Some');
  String get legendPause => _('বিরতি', 'Break');
}

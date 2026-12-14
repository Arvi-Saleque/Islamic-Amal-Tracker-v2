import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import 'quranic_dua_filter_helper.dart';

/// Localized strings and metadata-backed text selection for the Dua feature.
class DuaL10nHelper {
  DuaL10nHelper._();

  /// The app's one spelling of "dua" (দোয়া, CLAUDE.md section 93) in the
  /// dua book's names, which spell it দু'আ / দু‘আ / দুআ: "নিদ্রা যাইবার সময়ের
  /// দু'আ" shows as "…সময়ের দোয়া". Only names; the dua text is not touched.
  static String standardSpelling(String text) =>
      text.replaceAll(_duaVariant, 'দোয়া');

  static final _duaVariant = RegExp("দু['‘’ʼ]?আ");

  static bool isBangla(BuildContext context) {
    try {
      return Localizations.localeOf(context).languageCode == 'bn';
    } catch (_) {
      return false;
    }
  }

  static const _bnOverrides = {
    // Seeded duas with only an English name: their Bangla names, so a
    // Bangla routine or widget does not show "Dua of Yunus".
    'dua_rabbana_zalamna': {'title': 'ভুলের পর রহমত চাওয়ার দোয়া'},
    'dua_rabbi_zidni_ilma': {'title': 'জ্ঞান বৃদ্ধির দোয়া'},
    'dua_la_ilaha_illa_anta': {'title': 'দোয়া ইউনুস'},
    'dua_rabbana_la_tuzigh': {'title': 'অন্তর দৃঢ় রাখার দোয়া'},
    'dua_rabbana_atmim_nurana': {'title': 'নূর পূর্ণ করার দোয়া'},
    'dua_প্রতিদিনের_waking_up': {'title': 'ঘুম থেকে জাগার দোয়া'},
    'dua_প্রতিদিনের_entering_house': {'title': 'ঘরে প্রবেশের দোয়া'},
    'dua_ahmadullah_1': {'title': 'সকাল-সন্ধ্যার জিকির ১ — আয়াতুল কুরসি'},
    'dua_ahmadullah_2': {
      'title': 'সকাল-সন্ধ্যার জিকির ২ — তিন কুল (ইখলাস, ফালাক, নাস)',
    },
    'dua_ahmadullah_3': {
      'title': 'সকাল-সন্ধ্যার জিকির ৩ — হাসবিয়াল্লাহু লা ইলাহা ইল্লা হুয়া',
    },
    'dua_ahmadullah_4': {
      'title': 'সকাল-সন্ধ্যার জিকির ৪ — সাইয়্যিদুল ইস্তিগফার',
    },
    'dua_ahmadullah_5': {
      'title': 'সকাল-সন্ধ্যার জিকির ৫ — বিসমিল্লাহিল্লাজি লা ইয়াদুররু',
    },
    'dua_ahmadullah_6': {
      'title': 'সকাল-সন্ধ্যার জিকির ৬ — লা ইলাহা ইল্লাল্লাহু (তাহলিল)',
    },
    'dua_ahmadullah_7': {
      'title': 'সকাল-সন্ধ্যার জিকির ৭ — আল্লাহুম্মা আজিরনি মিনান নার',
    },
    'dua_ahmadullah_8': {
      'title': 'সকাল-সন্ধ্যার জিকির ৮ — আল্লাহুম্মা ইন্নি আসআলুকাল আফওয়া',
    },
    'dua_ahmadullah_9': {
      'title': 'সকাল-সন্ধ্যার জিকির ৯ — আল্লাহুম্মা ইন্নি আসবাহতু উশহিদুকা',
    },
    'dua_ahmadullah_10': {
      'title': 'সকাল-সন্ধ্যার জিকির ১০ — আউযু বিকালিমাতিল্লাহিত তাম্মাত',
    },
    'dua_ahmadullah_11': {'title': 'আল্লাহুম্মা আফিনি ফি বাদানি'},
    'dua_ahmadullah_12': {'title': 'আসবাহনা ওয়া আসবাহাল মুলকু লিল্লাহ'},
    'dua_ahmadullah_13': {'title': 'সুবহানাল্লাহি ওয়া বিহামদিহি'},
    'dua_ahmadullah_14': {
      'title': 'সকাল-সন্ধ্যার জিকির ১৪ — আল্লাহুম্মা ফাতিরাস সামাওয়াতি',
    },
    'dua_ahmadullah_15': {
      'title': 'সকাল-সন্ধ্যার জিকির ১৫ — ইয়া হাইয়্যু ইয়া কাইয়্যুম',
    },
    'dua_ahmadullah_16': {
      'title': 'সকাল-সন্ধ্যার জিকির ১৬ — আল্লাহুম্মা মা আসবাহা বি মিন নি‘মাতিন',
    },
    'dua_ahmadullah_17': {
      'title': 'সকাল-সন্ধ্যার জিকির ১৭ — সুবহানাল্লাহি আদাদা খালকিহি',
    },
    'dua_ahmadullah_18': {
      'title':
          'সকাল-সন্ধ্যার জিকির ১৮ — আল্লাহুম্মা ইন্নি আসআলুকা ইলমান নাফি‘আন',
    },
    'dua_ahmadullah_19': {
      'title': 'সকাল-সন্ধ্যার জিকির ১৯ — আসবাহনা আলা ফিতরাতিল ইসলাম',
    },
    'dua_ahmadullah_20': {
      'title': 'সকাল-সন্ধ্যার জিকির ২০ — রাদিতু বিল্লাহি রাব্বা',
    },
    'dua_ahmadullah_21': {
      'title': 'সকাল-সন্ধ্যার জিকির ২১ — আল্লাহুম্মা বিকা আসবাহনা',
    },
    'dua_ahmadullah_22': {
      'title':
          'সকাল-সন্ধ্যার জিকির ২২ — তাসবিহ (সুবহানাল্লাহ, আলহামদুলিল্লাহ, আল্লাহু আকবার)',
    },
    'dua_rabbana_atina': {
      'title': 'দুনিয়া ও আখিরাতের কল্যাণের দোয়া',
      'translit':
          'রাব্বানা আ-তিনা ফিদ্দুন্ইয়া হাছানাতাওঁ ওয়া ফিল আ-খিরাতি হাছানাতাওঁ ওয়া কিনা ‘আযাবান নার।',
      'ref': 'সূরা আল-বাকারা ২:২০১',
      'note':
          'এটি সবচেয়ে ব্যাপক কুরআনিক দোয়াগুলোর একটি—যার মধ্যে দুনিয়া, আখিরাত এবং জাহান্নাম থেকে মুক্তির প্রার্থনা রয়েছে।',
    },
    'dua_প্রতিদিনের_leaving_house': {
      'title': 'ঘর থেকে বের হওয়ার দোয়া',
      'translit':
          'বিসমিল্লাহি তাওয়াক্কালতু আলাল্লাহি, ওয়ালা হাওলা ওয়ালা কুয়্যাতা ইল্লা বিল্লাহ।',
      'ref': 'হিসনুল মুসলিম, তিরমিযী',
      'note':
          'ঘর থেকে বের হওয়ার সময় পড়লে শয়তানের অনিষ্ট ও বাইরের সব ধরণের বিপদ থেকে আল্লাহ হেফাজত করেন।',
    },
    'masnun_dua_01_sleep': {'translit': 'আল্লাহুম্মা বিস্মিকা আমূতু ওয়া আহইয়া'},
    'masnun_dua_02_wake': {
      'translit':
          'আলহামদু লিল্লাহিল-লাযী আহইয়ানা বা’দা মা আমাতানা ওয়া ইলাইহিন নুশূর',
    },
    'masnun_dua_03_morning_evening': {
      'translit':
          'বিসমিল্লাহিল্লাযী লা ইয়াদুররু মা’আসমিহী শাইউন ফিল আরদ্বি ওয়ালা ফিস সামায়ি ওয়া হুওআস সামীউল আলীম',
    },
    'masnun_dua_04_save_from_hell': {
      'translit': 'আল্লাহুম্মা আজিরনী মিনান নার',
    },
    'masnun_dua_05_after_salah': {
      'translit':
          'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু লা শারীকা লাহু, লাহুল মুলকু ওয়া লাহুল হামদু ইউহয়ী ওয়া ইয়ুমীতু বিয়াদিহিল খাইরু ওয়া হুয়া আলা কুল্লি শাইইন ক্বাদীর। আল্লাহুম্মা লা মানি‘আ লিমা আ‘টাইতা, ওয়ালা মু‘ত্বিয়া লিমা মানা‘তা, ওয়ালা ইয়ানফাউ যাল জাদ্দি মিনকাল জাদ্দ।',
    },
    'masnun_dua_06_enter_toilet': {
      'translit': 'আল্লাহুম্মা ইন্নী আ‘ঊযু বিকা মিনাল খুবুছি ওয়াল খাবায়িছ',
    },
    'masnun_dua_07_leave_toilet': {
      'translit': 'আলহামদু লিল্লাহিল্লাযী আযহাবা আন্নিল আযা ওয়া ‘আফানী',
    },
    'masnun_dua_08_after_adhan': {
      'translit':
          'আল্লাহুম্মা রববা হাযিহিদ দাওয়াতিত তাম্মাহ, ওয়াছ ছালাতিল কায়িমাহ, আতি মুহাম্মাদানিল ওছীলাতা ওয়াল ফাদ্বীলাহ, ওয়াব‘আছহু মাক্বামাম মাহমূদানিল্লাযী ওয়া‘আদতাহ',
    },
    'masnun_dua_09_start_wudu': {'translit': 'বিসমিল্লাহি ওয়াল হামদুলিল্লাহ'},
    'masnun_dua_10_during_wudu': {
      'translit':
          'আল্লাহুম্মাগফির লী যাম্বী, ওয়া ওয়াচ্ছি‘ লী ফী দারী, ওয়া বারিক লী ফী রিযক্বী',
    },
    'masnun_dua_11_after_wudu': {
      'translit':
          'আশহাদু আল লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু লা শারীকা লাহু, ওয়া আশহাদু আন্না মুহাম্মাদান ‘আবদুহু ওয়া রাসূলুহু। আল্লাহুম্মাজ‘আলনী মিনাত তাউওয়াবীনা ওয়াজ‘আলনী মিনাল মুত্বাতাহহিরীন',
    },
    'masnun_dua_12_enter_mosque': {
      'translit': 'আল্লাহুম্মাফতাহ লী আবওয়াবা রহমাতিক',
    },
    'masnun_dua_13_leave_mosque': {
      'translit': 'আল্লাহুম্মা ইন্নী আসআলুকা মিন ফাদ্বলিক',
    },
    'masnun_dua_14_enter_home': {
      'translit':
          'আল্লাহুম্মা ইন্নী আসআলুকা খাইরাল মাওলাজি ওয়া খাইরাল মাখরাজি, বিসমিল্লাহি ওয়ালাজনা, ওয়া বিসমিল্লাহি খরাজনা, ওয়া আলা রব্বিনা তাওয়াক্কালনা',
    },
    'masnun_dua_15_leave_home': {
      'translit':
          'বিসমিল্লাহি তাওয়াক্কালতু আলাল্লাহি, লা হাওলা ওয়ালা ক্বুউওয়াতা ইল্লা বিল্লাহ',
    },
    'masnun_dua_16_food_placed': {
      'translit':
          'আল্লাহুম্মা বারিক লানা ফীমা রযাক্বতানা ওয়া ক্বিনা ‘আযাবান নার',
    },
    'masnun_dua_17_start_eating': {
      'translit': 'বিসমিল্লাহি ওয়া আলা বারাকাতিল্লাহ',
    },
    'masnun_dua_18_forget_bismillah': {
      'translit': 'বিসমিল্লাহি আউওয়ালাহু ওয়া আখিরাহু',
    },
    'masnun_dua_19_finish_eating': {
      'translit':
          'আলহামদু লিল্লাহিল্লাযী আত‘আমনা ওয়া সাক্বানা ওয়া জা‘আলনা মিনাল মুসলিমীন',
    },
    'masnun_dua_20_invited_meal': {
      'translit': 'আল্লাহুম্মা আত‘ইম মান আত‘আমানী ওয়াছক্বি মান সাক্বানী',
    },
    'masnun_dua_21_drink_milk': {
      'translit': 'আল্লাহুম্মা বারিক লানা ফীহি ওয়া যিদনা মিনহু',
    },
    'masnun_dua_22_wear_clothes': {
      'translit':
          'আলহামদু লিল্লাহিল্লাযী কাসানী হাযা ওয়া রযাক্বানীহি মিন গাইরি হাওলিম মিন্নী ওয়ালা ক্বুউওয়াহ',
    },
    'masnun_dua_23_wear_new_clothes': {
      'translit':
          'আলহামদু লিল্লাহিল্লাযী কাসানী মা উওয়ারী বিহী ‘আওরাতী ওয়া আতাজাম্মালু বিহী ফী হায়াতী',
    },
    'masnun_dua_24_start_journey': {
      'translit':
          'আল্লাহুম্মা আনতাস ছাহিবু ফিস সাফারি ওয়াল খালীফাতু ফিল আহলি। আল্লাহুম্মাসহাবনা ফী সাফারিনা ওয়াখলুফনা ফী আহলিনা। আল্লাহুম্মা ইন্নী আ‘ঊযু বিকা মিন ওয়া‘ছায়িস সাফারি ওয়া কাআবাতিল মুনক্বালাবি ওয়া মিনাল হাওরি বা‘দাল কাওরি ওয়া মিন দাওয়াতিল মাযলূমি ওয়া সূইল মানযারি ফিল আহলি ওয়াল মাল',
    },
    'masnun_dua_25_stop_during_journey': {
      'translit': 'আ‘ঊযু বিকালিমাতিলাহিত তাম্মাতী মিন শাররি মা খলক্ব',
    },
    'masnun_dua_26_return_from_journey': {
      'translit': 'আইবূনা তাইবূনা ‘আবিদূনা লিরাব্বিনা হামিদূণ',
    },
    'masnun_dua_27_bid_farewell': {
      'translit': 'আস্তাওদি‘উল্লাহা দীনাকা ওয়া আমানাতাকা ওয়া খওয়াতীমা ‘আমালিকা',
    },
    'masnun_dua_28_see_afflicted': {
      'translit':
          'আলহামদু লিল্লাহিল্লাযী ‘আফানী মিম্মাবতালাকা বিহী ওয়া ফাদ্বদ্বালানী আলা কাছীরিম মিম্মান খলাক্ব তাফদ্বীলা',
    },
    'masnun_dua_29_ride_animal_vehicle': {
      'translit':
          'সুবহানাল্লাযী সাখখরা লানা হাযা ওয়া মা কুন্না লাহু মুক্বরিনীনা, ওয়া ইন্না ইলা রব্বিনা লামুনক্বালিবূণ',
    },
    'masnun_dua_30_ride_boat': {
      'translit': 'বিসমিল্লাহি মাজরেহা ওয়া মুরসাহা ইন্না রব্বী লাগফূরুর রহীম',
    },
    'masnun_dua_31_ride_motor_vehicle': {
      'translit':
          'আলহামদু লিল্লাহ, সুবহানাল্লাযী সাখখরা লানা হাযা ওয়া মা কুন্না লাহু মুক্বরিনীনা, ওয়া ইন্না ইলা রব্বিনা লামুনক্বালিবূণ',
    },
    'masnun_dua_32_enter_market': {
      'translit':
          'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু লা শারীকা লাহু, লাহুল মুলকু ওয়া লাহুল হামদু, ইউহয়ী ওয়া ইয়ুমীতু, ওয়া হুয়া হাইয়্যুল লা ইয়ামূতু, বিয়াদিহিল খাইরু, ওয়া হুয়া আলা কুল্লি শাইইন ক্বাদীর',
    },
    'masnun_dua_33_see_new_moon': {
      'translit':
          'আল্লাহুম্মা আহিল্লাহু ‘আলাইনা বিল ইউমনি ওয়াল ঈমানি ওয়াছ ছালামাতি ওয়াল ইসলামী ওয়াত তাওফীক্বি লিমা তুহিব্বু ওয়া তারদ্বা। রব্বী ওয়া রব্বুকালাল্লাহ',
    },
    'masnun_dua_34_leave_gathering': {
      'translit':
          'সুবহানাকা আল্লাহুম্মা ওয়া বিহামদিকা ashহাদু আল লা ইলাহা ইল্লা আনতা আস্তাগফিরুকা ওয়া আতূবু ইলাইক',
    },
    'masnun_dua_35_during_hardship': {
      'translit':
          'লা ইলাহা ইল্লাল্লাহুল ‘আযীমূল হালীম, লা ইলাহা ইল্লাল্লাহু রব্বুল ‘আরশিল ‘আযীম, লা ইলাহা ইল্লাল্লাহু রব্বুস সামাওয়াতি ওয়া রব্বুল আরদ্বি ওয়া রব্বুল ‘আরশিল কারীম',
    },
    'masnun_dua_36_in_debt': {
      'translit':
          'আল্লাহুম্মাকফিনী বিহালালিকা ‘আন হারামিকা ওয়া আগনিনী বিফাদ্বলিক ‘আম্মান সিওয়াক',
    },
    'masnun_dua_37_laylatul_qadr': {
      'translit': 'আল্লাহুম্মা ইন্নাকা ‘আফুউউন তুহিব্বুল ‘আফওয়া ফাফু ‘আন্নী',
    },
    'masnun_dua_38_during_rain': {'translit': 'আল্লাহুম্মা ছাইয়্যিবান নাফি‘আ'},
    'masnun_dua_39_during_storm': {
      'translit':
          'আল্লাহুম্মা ইন্নী আসআলুকা খাইরাহা ওয়া খাইরা মা ফীহা ওয়া খাইরা মা উরসিলাত বিহী, ওয়া আ‘ঊযু বিকা মিন শাররিহা ওয়া শাররি মা ফীহা ওয়া শাররি মা উরসিলাত বিহী',
    },
    'masnun_dua_40_hear_thunder': {
      'translit':
          'আল্লাহুম্মা লা তাক্বতুলনা বিগদ্বাবিকা ওয়ালা তুহলিকনা বি‘আযাবিকা ওয়া ‘আফিনা ক্ববলা যালিকা',
    },
    'masnun_dua_41_fear_oppressor': {
      'translit':
          'আল্লাহুম্মা ইন্নী নাজ‘আলুকা ফী নুহরুহিম ওয়া না‘ঊযু বিকা মিন শুরূরিহিম',
    },
    'masnun_dua_42_when_sneezing': {'translit': 'আলহামদু লিল্লাহ'},
    'masnun_dua_43_reply_to_sneezer': {'translit': 'ইয়ারহামুকাল্লাহ'},
    'masnun_dua_44_reply_to_reply': {
      'translit': 'ইয়াহদীকুমুল্লাহু ওয়া ইউছলিহু বা-লাকুম',
    },
    'masnun_dua_45_see_brother_smiling': {'translit': 'আদ্বহাকাল্লাহু সিন্নাক'},
    'masnun_dua_46_wish_martyrdom_madinah': {
      'translit':
          'আল্লাহুম্মারযুক্বনী শাহাদাতান ফী সাবীলিকা ওয়াজ‘আল মাউতী বিবালাদি রসূলিক',
    },
    'masnun_dua_47_repent_after_sin': {
      'translit':
          'আল্লাহুম্মা মাগফিরাতুকা আওসা‘উ মিন যুনূবী ওয়া রহমাতুকা আরجا ‘ইনদী মিন ‘আমালী',
    },
    'masnun_dua_48_looking_in_mirror': {
      'translit': 'আল্লাহুম্মা হাসসান্তা খলক্বী ফাহাসসিন খুলুক্বী',
    },
    'masnun_dua_49_evil_thoughts': {
      'translit':
          'আল্লাহুম্মা লা ইয়া’তী বিল হাসানাতী ইল্লা আনতা, ওয়ালা ইয়াযহাবু বিস সাইয়্যিআতী ইল্লা আনতা, ওয়ালা হাওলা ওয়ালা ক্বুউওয়াতা ইল্লা বিল্লাহ',
    },
    'masnun_dua_50_iftar': {
      'translit':
          'যাহাবায যমাউ ওয়াবতাল্লাতিল ‘উরূকু ওয়া ছাবাতাল আজরু ইনশাআল্লাহ',
    },
    'masnun_dua_51_hear_rooster': {
      'translit': 'আল্লাহুম্মা ইন্নী আসআলুকা মিন ফাদ্বলিক',
    },
    'masnun_dua_52_hear_donkey_dog': {
      'translit': 'আ‘ঊযু বিল্লাহি মিনাশ শয়তানির রাজীম',
    },
    'masnun_dua_53_thoughts_of_kufr': {
      'translit':
          'আ‘ঊযু বিল্লাহি মিনাশ শয়তানির রাজীম। আমান্তু বিল্লাহি ওয়া মালাইকাতিহী ওয়া কুতুবিহী ওয়া রুসুলিহী ওয়াল ইয়াওমিল আখিরি ওয়াল ক্বদরি খাইরিহী ওয়া শাররিহী মিনাল্লাহি তা‘আলা ওয়াল বা‘ছি বা‘দাল মাউত',
    },
    'masnun_dua_54_eat_new_fruit': {
      'translit':
          'আল্লাহুম্মা বারিক লানা ফী ছামারিনা ওয়া বারিক লানা ফী মাদী নাতিনা ওয়া বারিক লানা ফী ছা‘ইনা ওয়া বারিক লানা ফী মুদ্দিনা',
    },
    'masnun_dua_55_body_pain': {
      'translit':
          'আ‘ঊযু বি‘ইযযাতিল্লাহি ওয়া ক্বুদরতিহী মিন শাররি মা আজিদু ওয়া উহাযির',
    },
    'masnun_dua_56_fever': {
      'translit':
          'বিসমিল্লাহিল কাবীর, আ‘ঊযু বিল্লাহিল ‘আযীমি মিন শাররি কুল্লি ‘ইরক্বিন না‘আরিও ওয়া মিন শাররি হাররিন নার',
    },
    'masnun_dua_57_visiting_sick': {
      'translit':
          'আল্লাহুম্মা আযহিবিল বা’সা রব্বান নাস, ইশফী ওয়া আনতাশ শাফী, লা শিফায়া ইল্লা শিফাউকা শিফায়ান লা ইউগাদিরু ছক্বমা',
    },
    'masnun_dua_58_anxiety_sorrow': {
      'translit':
          'আল্লাহুম্মা ইন্নী আ‘ঊযু বিকা মিনাল হাম্মী ওয়াল হাযানি, ওয়া আ‘ঊযু বিকা মিনাল ‘আজযি ওয়াল কাসালি, ওয়া আ‘ঊযু বিকা মিনাল জুবনি ওয়াল বুখলি, ওয়া আ‘ঊযু বিকা মিন গালাবাতিদ দাইনি ওয়া ক্বাহরির রিজাল',
    },
    'masnun_dua_59_marriage_buy_animal': {
      'translit':
          'আল্লাহুম্মা ইন্নী আসআলুকা খাইরাহা ওয়া খাইরা মা জাবালতাহা ‘আলাইহি, ওয়া আ‘ঊযু বিকা মিন শাররিহা ওয়া শাররি মা জাবালতাহা ‘আলাইহি',
    },
    'masnun_dua_60_before_intimacy': {
      'translit':
          'বিসমিল্লাহি আল্লাহুম্মা জান্নিবনাশ শয়তানা ওয়া জান্নিবিশ শয়তানা মা রযাক্বতানা',
    },
    'masnun_dua_61_istikhara': {
      'translit':
          'আল্লাহুম্মা ইন্নী আস্তাক্বীরুকা বি‘ইলমিকা ওয়া আস্তাক্বদিরুকা বিক্বুদরতিকা ওয়া আসআলুকা মিন ফাদ্বলিকাল ‘আযীম। কেননা আপনি শক্তিমান, আমি ক্ষমতাহীন। আপনি জ্ঞানবান, আমি জ্ঞানহীন এবং আপনি অদৃশ্য বিষয়ে সম্পূর্ণ জ্ঞানী। হে আল্লাহ! আপনার জ্ঞানে যদি এ কাজটি আমার দ্বীন, আমার জীবন-জীবিকা এবং আমার কাজের পরিণতির দিক দিয়ে আমার জন্য কল্যাণকর হয়, তবে তা আমার জন্য নির্ধারিত করে দিন এবং সেটা আমার জন্য সহজ করে দিন, অতঃপর তাতে আমার জন্য বরকত দিন। আর আপনার জ্ঞানে যদি এ কাজটি আমার দ্বীন, আমার জীবন-জীবিকা এবং আমার কাজের পরিণতির দিক দিয়ে আমার জন্য অকল্যাণকর হয়, তবে তা আমার থেকে দূরে সরিয়ে দিন এবং আমাকেও তা থেকে দূরে সরিয়ে দিন। আর কল্যাণ যেখানেই থাকুক না কেন, তা আমার জন্য নির্ধারিত করে দিন। অতঃপর আমাকে সেটির প্রতি সন্তুষ্ট করে দিন।',
    },
  };

  // Decoded once per entry object: lists, search and filters ask for the
  // same entry's metadata many times per frame.
  static final _metadataCache = Expando<Map<String, dynamic>>('duaMetadata');

  static Map<String, dynamic> metadataOf(DuaEntry entry) {
    final cached = _metadataCache[entry];
    if (cached != null) return cached;
    final raw = entry.metadataJson;
    Map<String, dynamic> result = const {};
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) result = decoded;
      } catch (_) {}
    }
    _metadataCache[entry] = result;
    return result;
  }

  static int? parseMetadataInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static String entryTitle(BuildContext context, DuaEntry entry) =>
      entryTitleFor(entry, bangla: isBangla(context));

  /// [entryTitle] without a context (widgets, background work).
  static String entryTitleFor(DuaEntry entry, {required bool bangla}) {
    if (bangla && _bnOverrides.containsKey(entry.id)) {
      final override = _bnOverrides[entry.id]?['title'];
      if (override != null && override.isNotEmpty) {
        return override;
      }
    }
    final metadata = metadataOf(entry);
    final text = bangla
        ? _firstText(metadata['heading_bn'], entry.title)
        : _firstText(metadata['heading_en'], entry.title);

    final result = bangla
        ? standardSpelling(AppTimeFormatter.localizeDigits(text, 'bn'))
        : text;

    return bangla ? result : result.replaceAll('আল্লাহ', 'Allah');
  }

  static String entryMeaning(BuildContext context, DuaEntry entry) =>
      entryMeaningFor(entry, bangla: isBangla(context));

  /// [entryMeaning] without a context.
  static String entryMeaningFor(DuaEntry entry, {required bool bangla}) {
    if (bangla && _bnOverrides.containsKey(entry.id)) {
      final override = _bnOverrides[entry.id]?['meaning'];
      if (override != null && override.isNotEmpty) {
        return override;
      }
    }
    final metadata = metadataOf(entry);
    final text = bangla
        ? _firstText(metadata['meaning_bn'], entry.banglaMeaning)
        : _firstText(metadata['meaning_en'], entry.englishMeaning);

    final result = bangla ? AppTimeFormatter.localizeDigits(text, 'bn') : text;

    return bangla ? result : result.replaceAll('আল্লাহ', 'Allah');
  }

  static String entryShortMeaning(BuildContext context, DuaEntry entry) {
    if (isBangla(context) && _bnOverrides.containsKey(entry.id)) {
      final override = _bnOverrides[entry.id]?['short_meaning'];
      if (override != null && override.isNotEmpty) {
        return override;
      }
    }
    final metadata = metadataOf(entry);
    final text = isBangla(context)
        ? _firstText(
            metadata['short_meaning_bn'],
            metadata['meaning_bn'],
            entry.banglaMeaning,
          )
        : _firstText(
            metadata['short_meaning_en'],
            metadata['meaning_en'],
            entry.englishMeaning,
          );

    final result = isBangla(context)
        ? AppTimeFormatter.localizeDigits(text, 'bn')
        : text;

    return isBangla(context) ? result : result.replaceAll('আল্লাহ', 'Allah');
  }

  static final _quranReference = RegExp(
    r'\b(Quran|Surah)\b',
    caseSensitive: false,
  );

  /// Entries in other collections whose text is an ayah, though their source
  /// names a hadith or book: riding, boat and vehicle duas (43:13-14, 11:41),
  /// the three Quls, and 9:129.
  static const _ayahEntryIds = {
    'masnun_dua_29_ride_animal_vehicle',
    'masnun_dua_30_ride_boat',
    'masnun_dua_31_ride_motor_vehicle',
    'dua_ahmadullah_2',
    'dua_ahmadullah_3',
  };

  /// True when the entry's text is from the Quran: the Quranic Duas and
  /// Quranic Messages books, ayahs in other collections (their English
  /// source names the Quran or a surah) and [_ayahEntryIds].
  static bool isQuranicText(DuaEntry entry) {
    if (_ayahEntryIds.contains(entry.id)) return true;
    final bookId = metadataOf(entry)['book_id'];
    if (bookId == 'quranic_dua' || bookId == 'quranic_msg') return true;
    if (entry.categoryId == 'dua_category_quranic' ||
        entry.categoryId == 'dua_category_quranic_message') {
      return true;
    }
    return _quranReference.hasMatch(entry.sourceReference);
  }

  /// Quranic text never shows a transliteration (user's rule).
  static String entryTransliteration(BuildContext context, DuaEntry entry) {
    if (isQuranicText(entry)) return '';
    if (isBangla(context) && _bnOverrides.containsKey(entry.id)) {
      final override = _bnOverrides[entry.id]?['translit'];
      if (override != null && override.isNotEmpty) {
        return override;
      }
    }
    final metadata = metadataOf(entry);
    final text = isBangla(context)
        ? _firstText(metadata['transliteration_bn'], entry.transliteration)
        : _firstText(metadata['transliteration_en'], entry.transliteration);

    return isBangla(context) ? text : text.replaceAll('আল্লাহ', 'Allah');
  }

  /// The font to show [entryArabicText] with: the chosen font ("noorehuda",
  /// the removed IndoPak font's legacy name, reads as Noorehuda).
  static ArabicFontMode entryArabicFontMode(
    DuaEntry entry,
    ArabicFontSettings settings,
  ) {
    return settings.fontMode == ArabicFontMode.noorehuda
        ? ArabicFontMode.noorehudaText
        : settings.fontMode;
  }

  /// A Quranic entry's Uthmani text, else its stored Arabic. (The IndoPak
  /// script was removed on 2026-11-22.)
  static String entryArabicText(DuaEntry entry) {
    final metadata = metadataOf(entry);
    final uthmani = metadata['arabic_uthmani'];
    if (uthmani is String && uthmani.trim().isNotEmpty) {
      return uthmani.trim();
    }

    return entry.arabicText; // Fallback to current default (assumed Uthmani)
  }

  static String entrySourceReference(BuildContext context, DuaEntry entry) {
    if (isBangla(context) && _bnOverrides.containsKey(entry.id)) {
      final override = _bnOverrides[entry.id]?['ref'];
      if (override != null && override.isNotEmpty) {
        return AppTimeFormatter.localizeDigits(override, 'bn');
      }
    }
    final metadata = metadataOf(entry);
    String text = isBangla(context)
        ? _firstText(metadata['reference_text'], entry.sourceReference)
        : _firstText(metadata['reference_text_en'], entry.sourceReference);

    if (isBangla(context) && text.startsWith('Surah ')) {
      final surahNo = parseMetadataInt(metadata['surah_no']);
      if (surahNo != null) {
        final surahNameBn = QuranicDuaFilterHelper.getSurahNameBn(surahNo);
        text = text.replaceFirst(
          RegExp(r'^Surah .*?(?=\s*\d|$)'),
          'সূরা $surahNameBn',
        );
      } else {
        // Fallback to regex extraction if surah_no is missing
        final match = RegExp(r'^Surah .*? (\d+)').firstMatch(text);
        if (match != null) {
          final parsedNo = int.tryParse(match.group(1)!);
          if (parsedNo != null) {
            final surahNameBn = QuranicDuaFilterHelper.getSurahNameBn(parsedNo);
            text = text.replaceFirst(
              RegExp(r'^Surah .*?(?=\s*\d|$)'),
              'সূরা $surahNameBn',
            );
          }
        }
      }
    }

    return isBangla(context)
        ? AppTimeFormatter.localizeDigits(text, 'bn')
        : text;
  }

  /// Short label for a Quranic entry that holds only part of an ayah:
  /// "অংশ ১/৩" when the ayah is split into several entries, otherwise
  /// "আয়াতের অংশ". Empty for full ayahs and non-Quranic entries.
  static String entryAyahPartLabel(BuildContext context, DuaEntry entry) =>
      ayahPartLabel(metadataOf(entry), bangla: isBangla(context));

  static String ayahPartLabel(
    Map<String, dynamic> metadata, {
    required bool bangla,
  }) {
    if (metadata['is_full_ayah'] != false) return '';
    final partNo = parseMetadataInt(metadata['ayah_part_no']);
    final partCount = parseMetadataInt(metadata['ayah_part_count']);
    if (partNo != null &&
        partCount != null &&
        partCount > 1 &&
        partNo >= 1 &&
        partNo <= partCount) {
      return bangla
          ? AppTimeFormatter.localizeDigits('অংশ $partNo/$partCount', 'bn')
          : 'Part $partNo of $partCount';
    }
    return bangla ? 'আয়াতের অংশ' : 'Part of an ayah';
  }

  /// [reference] followed by the entry's ayah part label, if it has one.
  static String withAyahPartLabel(
    BuildContext context,
    DuaEntry entry,
    String reference,
  ) {
    final label = entryAyahPartLabel(context, entry);
    if (label.isEmpty) return reference;
    if (reference.isEmpty) return label;
    return '$reference · $label';
  }

  static final _bengaliLetters = RegExp(r'[\u0980-\u09FF]');

  static String entryNote(BuildContext context, DuaEntry entry) {
    if (isBangla(context) && _bnOverrides.containsKey(entry.id)) {
      final override = _bnOverrides[entry.id]?['note'];
      if (override != null && override.isNotEmpty) {
        return AppTimeFormatter.localizeDigits(override, 'bn');
      }
    }
    final metadata = metadataOf(entry);
    if (!isBangla(context)) {
      return _joinNonEmpty([
        metadata['note_en'],
        metadata['when_to_read_en'],
        metadata['benefit_summary_en'],
        entry.benefitNote,
      ]);
    }

    // The entry's own note is English for most duas; in Bangla it is shown
    // only when it is written in Bangla (an English line ended the note).
    final ownNote = entry.benefitNote;
    final text = _joinNonEmpty([
      metadata['note_bn'],
      metadata['when_to_read_bn'],
      metadata['benefit_summary_bn'],
      // ("আল্লাহ" alone does not count: the English notes spell it so.)
      if (ownNote != null &&
          _bengaliLetters.hasMatch(ownNote.replaceAll('আল্লাহ', '')))
        ownNote,
    ]).replaceAll('Quranic context', 'কুরআনের প্রেক্ষাপট');

    return AppTimeFormatter.localizeDigits(text, 'bn');
  }

  static String read(BuildContext context) =>
      isBangla(context) ? 'পড়ুন' : 'Read';
  static String copied(BuildContext context) =>
      isBangla(context) ? 'কপি করা হয়েছে' : 'Copied';
  static String copyArabic(BuildContext context) =>
      isBangla(context) ? 'আরবি কপি করুন' : 'Copy Arabic';
  static String all(BuildContext context) => isBangla(context) ? 'সব' : 'All';
  static String searchWithinBook(BuildContext context) => isBangla(context)
      ? 'এই বইয়ের মধ্যে খুঁজুন...'
      : 'Search within this book...';
  static String contents(BuildContext context) =>
      isBangla(context) ? 'সূচিপত্র' : 'Contents';
  static String noDuasMatchingSearch(BuildContext context) => isBangla(context)
      ? 'সার্চের সাথে মিলে এমন কোনো দোয়া পাওয়া যায়নি'
      : 'No duas found matching search';

  // Search Scope localized labels
  static String searchScopeSmart(BuildContext context) =>
      isBangla(context) ? 'স্মার্ট' : 'Smart';
  static String searchScopeMeaning(BuildContext context) =>
      isBangla(context) ? 'বিষয় ও অর্থ' : 'Subject & Meaning';
  static String searchScopeArabic(BuildContext context) =>
      isBangla(context) ? 'আরবি' : 'Arabic';
  static String searchScopeTransliteration(BuildContext context) =>
      isBangla(context) ? 'উচ্চারণ' : 'Pronunciation';
  static String searchScopeReference(BuildContext context) =>
      isBangla(context) ? 'রেফারেন্স' : 'Reference';

  static String duaCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context) ? '$bnCount টি দোয়া' : '$count Duas';
  }

  static String totalDuaCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context) ? 'মোট $bnCount টি দোয়া' : '$count Duas Total';
  }

  static String savedCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context) ? '$bnCount টি সেভ করা' : '$count Saved';
  }

  static String repeatCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context) ? '$bnCount বার' : '${count}x';
  }

  static String compiledCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context)
        ? '$bnCount টি দোয়া সংকলিত'
        : '$count Duas compiled';
  }

  static String collections(BuildContext context) =>
      isBangla(context) ? 'সংগ্রহ' : 'Collections';

  static String collectionMorningEvening(BuildContext context) =>
      isBangla(context) ? 'সকাল ও সন্ধ্যার দোয়া' : 'Morning & Evening Duas';
  static String collectionMorningEveningDesc(BuildContext context) =>
      isBangla(context)
      ? 'দৈনন্দিন নিরাপত্তা ও জিকির'
      : 'Daily protection and remembrance';

  static String collectionQuranic(BuildContext context) =>
      isBangla(context) ? 'কুরআনিক দোয়া' : 'Quranic Duas';
  static String collectionQuranicDesc(BuildContext context) =>
      isBangla(context) ? 'কুরআন থেকে সরাসরি দোয়া' : 'Duas from the Quran';

  static String collectionProphetic(BuildContext context) =>
      isBangla(context) ? 'নবীজির দোয়া' : 'Prophetic Duas';
  static String collectionPropheticDesc(BuildContext context) =>
      isBangla(context)
      ? 'সুন্নাহ থেকে প্রমাণিত দোয়া'
      : 'Authentic duas from Sunnah';

  static String collectionHardTimes(BuildContext context) =>
      isBangla(context) ? 'কঠিন সময়ের জন্য' : 'For Hard Times';
  static String collectionHardTimesDesc(BuildContext context) =>
      isBangla(context) ? 'দুঃখ, ভয়, বিপদ ও ঋণ' : 'Sadness, fear, danger, debt';

  static String collectionLifeMoments(BuildContext context) =>
      isBangla(context) ? 'দৈনন্দিন কাজের দোয়া' : 'Duas for Daily Actions';
  static String collectionLifeMomentsDesc(BuildContext context) =>
      isBangla(context)
      ? 'ঘুম, সফর, পরিবার ও গুরুত্বপূর্ণ কাজের দোয়া'
      : 'Supplications for daily actions, travel, and knowledge';

  static String collectionSaved(BuildContext context) =>
      isBangla(context) ? 'আমার সেভ করা দোয়া' : 'My Saved Duas';
  static String collectionSavedDesc(BuildContext context) =>
      isBangla(context) ? 'আপনার প্রিয় দোয়াগুলো' : 'Your favorite duas';

  static String collectionReminders(BuildContext context) =>
      isBangla(context) ? 'রিমাইন্ডার দেওয়া দোয়া' : 'Duas With Reminders';
  static String collectionRemindersDesc(BuildContext context) =>
      isBangla(context) ? 'নির্ধারিত সময়ের দোয়া' : 'Scheduled duas';

  static String collectionAhmadullah(BuildContext context) =>
      isBangla(context) ? 'শায়খ আহমাদুল্লাহর দোয়া' : "Shaykh Ahmadullah's Duas";
  static String collectionAhmadullahDesc(BuildContext context) =>
      isBangla(context)
      ? 'শায়খ আহমাদুল্লাহর বই ও লেকচার থেকে সংকলিত দোয়া'
      : 'Duas recommended by Shaykh Ahmadullah';

  static String collectionOtherAuthors(BuildContext context) =>
      isBangla(context) ? 'প্রখ্যাত লেখকদের দোয়া' : 'Duas by Renowned Authors';
  static String collectionOtherAuthorsDesc(BuildContext context) =>
      isBangla(context)
      ? 'হিসনুল মুসলিম, ইমাম নববী ও অন্যান্য সংকলন থেকে'
      : 'Duas compiled by Hisnul Muslim, Imam Nawawi & others';

  static String collectionQuranicNew(BuildContext context) =>
      isBangla(context) ? 'কুরআনিক দোয়া' : 'Quranic Duas';
  static String collectionQuranicNewDesc(BuildContext context) =>
      isBangla(context)
      ? 'পবিত্র কুরআন থেকে সরাসরি সংকলিত দোয়া'
      : 'Direct supplications from the Holy Quran';

  static String collectionQuranicMessage(BuildContext context) =>
      isBangla(context) ? 'কুরআনে বর্ণিত মেসেজ' : 'Quranic Messages';
  static String collectionQuranicMessageDesc(BuildContext context) =>
      isBangla(context)
      ? 'পবিত্র কুরআন থেকে বর্ণিত বিভিন্ন মেসেজ'
      : 'Messages and guidance from the Holy Quran';

  static String collectionMasnunDua(BuildContext context) =>
      isBangla(context) ? 'রেগুলার মাসনূন দোয়া' : 'Regular Masnun Dua';
  static String collectionMasnunDuaDesc(BuildContext context) =>
      isBangla(context)
      ? 'নূরানী পদ্ধতির দৈনন্দিন মাসনূন দোয়াসমূহ'
      : 'Daily essential duas from authentic sources';

  static String collectionSavedDuas(BuildContext context) =>
      isBangla(context) ? 'সংরক্ষিত দোয়া' : 'Saved Duas';
  static String collectionSavedDuasDesc(BuildContext context) =>
      isBangla(context)
      ? 'আপনার পছন্দ করা ও সেভ করা দোয়াসমূহ'
      : 'Your bookmarked and favorite supplications';

  static String collectionHisnulMuslim(BuildContext context) =>
      isBangla(context) ? 'হিসনুল মুসলিম' : 'Hisnul Muslim';
  static String collectionHisnulMuslimDesc(BuildContext context) =>
      isBangla(context)
      ? 'হিসনুল মুসলিম থেকে সংকলিত দোয়া'
      : 'Supplications from the fortress of the Muslim';

  static String collectionProtection(BuildContext context) =>
      isBangla(context) ? 'সুরক্ষার দোয়া' : 'Protection Duas';
  static String collectionProtectionDesc(BuildContext context) =>
      isBangla(context)
      ? 'বিপদ, অনিষ্ট ও ক্ষতি থেকে বাঁচার দোয়া'
      : 'Duas for protection from harm, evil, and danger';

  static String collectionForgiveness(BuildContext context) =>
      isBangla(context) ? 'ক্ষমা ও তওবার দোয়া' : 'Forgiveness Duas';
  static String collectionForgivenessDesc(BuildContext context) =>
      isBangla(context)
      ? 'আল্লাহর কাছে তওবা ও ক্ষমা প্রার্থনার দোয়া'
      : 'Supplications for repentance, mercy, and forgiveness';

  static String needProtection(BuildContext context) =>
      isBangla(context) ? 'নিরাপত্তা' : 'Protection';
  static String needForgiveness(BuildContext context) =>
      isBangla(context) ? 'ক্ষমা' : 'Forgiveness';
  static String needSadness(BuildContext context) =>
      isBangla(context) ? 'দুঃখ' : 'Sadness';
  static String needRizq(BuildContext context) =>
      isBangla(context) ? 'রিজিক' : 'Rizq';
  static String needDebt(BuildContext context) =>
      isBangla(context) ? 'ঋণ' : 'Debt';
  static String needParents(BuildContext context) =>
      isBangla(context) ? 'পিতা-মাতা' : 'Parents';
  static String needStudy(BuildContext context) =>
      isBangla(context) ? 'পড়ালেখা' : 'Study';
  static String needSleep(BuildContext context) =>
      isBangla(context) ? 'ঘুম' : 'Sleep';
  static String needTravel(BuildContext context) =>
      isBangla(context) ? 'ভ্রমণ' : 'Travel';
  static String needMorning(BuildContext context) =>
      isBangla(context) ? 'সকাল' : 'Morning';
  static String needEvening(BuildContext context) =>
      isBangla(context) ? 'সন্ধ্যা' : 'Evening';

  static String emptyStateBody(BuildContext context) => isBangla(context)
      ? 'অন্য শব্দ দিয়ে চেষ্টা করুন, যেমন সকাল, বিপদ, ক্ষমা বা রিজিক।'
      : 'Try another word like morning, protection, forgiveness, rizq.';

  static List<(String, String, IconData)> emotionalChips(BuildContext context) {
    final isBn = isBangla(context);
    return [
      (
        isBn ? 'দুঃখ' : 'Sadness',
        isBn ? 'dukkho' : 'sadness',
        Icons.cloud_outlined,
      ),
      (
        isBn ? 'বিপদ' : 'Danger',
        isBn ? 'bipod' : 'danger',
        Icons.offline_bolt_rounded,
      ),
      (
        isBn ? 'ঋণ' : 'Debt',
        isBn ? 'reen' : 'debt',
        Icons.account_balance_wallet_outlined,
      ),
      (
        isBn ? 'সকাল' : 'Morning',
        isBn ? 'sokal' : 'morning',
        Icons.wb_sunny_outlined,
      ),
    ];
  }

  static List<String> searchHints(BuildContext context) {
    return isBangla(context)
        ? [
            'সকাল ও সন্ধ্যার দোয়া খুঁজুন...',
            'বিপদ লিখে সুরক্ষার দোয়া খুঁজুন...',
            'ঋণ লিখে মুক্তির দোয়া খুঁজুন...',
            'ক্ষমা লিখে তওবার দোয়া খুঁজুন...',
            'রিজিক ও জীবিকার দোয়া খুঁজুন...',
          ]
        : [
            'Search morning & evening duas...',
            'Search "bipod" for safety duas...',
            'Search "reen" for debt relief...',
            'Search "khoma" for forgiveness...',
            'Search "rizq" for provision...',
          ];
  }

  static String decreaseFontSize(BuildContext context) =>
      isBangla(context) ? 'ফন্টের আকার কমান' : 'Decrease font size';
  static String increaseFontSize(BuildContext context) =>
      isBangla(context) ? 'ফন্টের আকার বাড়ান' : 'Increase font size';
  static String complete(BuildContext context) =>
      isBangla(context) ? 'সম্পন্ন!' : 'Complete!';

  static String libraryTitle(BuildContext context) => isBangla(context)
      ? 'ইসলামিক দোয়া লাইব্রেরি'
      : 'Islamic Supplications Library';
  static String librarySubtitle(BuildContext context) => isBangla(context)
      ? 'পড়তে ও আমল করতে নিচের যেকোনো একটি বই বেছে নিন:'
      : 'Select a collection below to start reading and acting:';
  static String headerTitle(BuildContext context) =>
      isBangla(context) ? 'দোয়া লাইব্রেরি' : 'Dua Library';
  static String headerSubtitle(BuildContext context) => isBangla(context)
      ? 'ইসলামিক দোয়ার বই ও অধ্যায়সমূহ ব্রাউজ করুন।'
      : 'Browse Islamic supplication books and chapters.';

  static String localizeCategoryName(
    BuildContext context,
    DuaCategory? category, {
    String fallback = '',
  }) {
    if (category == null) return fallback;
    final isBn = isBangla(context);
    final bnName = category.nameBn?.trim();
    final enName = category.nameEn.trim();

    if (isBn) {
      if (bnName != null && bnName.isNotEmpty) return bnName;
      if (enName.isNotEmpty) return enName;
      return fallback;
    } else {
      if (enName.isNotEmpty) return enName;
      if (bnName != null && bnName.isNotEmpty) return bnName;
      return fallback;
    }
  }

  static String localizeCategoryDescription(
    BuildContext context,
    DuaCategory? category, {
    String fallback = '',
  }) {
    if (category == null) return fallback;
    final isBn = isBangla(context);
    final bnDesc = category.descriptionBn?.trim();
    final enDesc = category.descriptionEn?.trim();

    if (isBn) {
      if (bnDesc != null && bnDesc.isNotEmpty) return bnDesc;
      if (enDesc != null && enDesc.isNotEmpty) return enDesc;
      return fallback;
    } else {
      if (enDesc != null && enDesc.isNotEmpty) return enDesc;
      if (bnDesc != null && bnDesc.isNotEmpty) return bnDesc;
      return fallback;
    }
  }

  static String _firstText(
    Object? first, [
    Object? second,
    Object? third,
    Object? fourth,
  ]) {
    for (final value in [first, second, third, fourth]) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }

  static String _joinNonEmpty(List<Object?> values) {
    return values
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join('\n\n');
  }
}

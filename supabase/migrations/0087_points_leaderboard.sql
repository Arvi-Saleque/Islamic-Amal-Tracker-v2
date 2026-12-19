-- Points leaderboard (update 4113, behind FeatureFlags.pointsLeaderboard).
--
-- Plans: Claude Doc "আমল ট্র্যাকার: পরের কাজগুলোর ধাপে ধাপে পরিকল্পনা"
-- (stage 2) and "আমল ট্র্যাকার: পয়েন্ট লিডারবোর্ডের পুরো প্ল্যান"; the
-- friend's review in docs/notes/friend_plan.md. Every number is in
-- public.points_config.rules, so the owner can change one without a build.
--
-- How it works
--   * The phone sends no totals. The server reads the rows the phone already
--     syncs (prayer_logs, daily_amal_logs, dhikr_logs, reading_logs and their
--     items, app_settings 'prayer.jamaat_split') and writes one row per user
--     and day into points_days. Nothing here writes to a sync table, and
--     sync_push_v1 / natural keys are untouched.
--   * A day has at most 100 points: five fard 65 (13 each, never a minus),
--     sunnah and witr 10 (by share), the app's own amal 8, dhikr 7 (tiers),
--     Quran 8, Istighfar and Durood together 1000 +2.
--   * A mark counts when the phone marked it before the next day's
--     mark_cutoff (05:00, Asia/Dhaka: about the next Fajr) and it reached the
--     server before the day froze (sync_grace_hours later). A frozen day
--     never changes.
--   * Boards: 'brothers' (total points + the week's streak bonus), 'sisters'
--     (per cent of the points possible on counted days; a fully excused day
--     is not counted at all, and at least sister_min_days counted days rank
--     as final) and 'fajr' (Rijalul Fajr: days with Fajr in jamaat from the
--     first takbir, brothers only). A brother never reads the sisters'
--     boards and a sister never reads the brothers'.
--   * Others see a row's place, its name (the challenge name, or a random
--     code) and its score, nothing more. A new member starts as "only me":
--     ranked for themselves, shown to nobody.
--
-- RPCs for the app (authenticated):
--   points_status(p_gender)            -> jsonb (also keeps the board's
--                                         gender, at most gender_change_limit
--                                         changes)
--   points_join(p_gender, p_mode)      -> jsonb
--   points_set_mode(p_mode)            -> jsonb ('self' | 'anon' | 'handle')
--   points_leave()                     -> void
--   points_refresh_me()                -> void  (the caller's last 14 days)
--   points_board_summary(board, from, to)               -> jsonb
--   points_board_page(board, from, to, offset, limit)   -> rows
--   points_my_days(from, to)                            -> rows
-- For a scheduled job (service_role): points_refresh_recent().
--
-- Not run on the live project: the owner runs it in the SQL Editor after
-- saying yes, then supabase/points_leaderboard_0087_check.sql.

begin;

-- ---------------------------------------------------------------------------
-- Rules
-- ---------------------------------------------------------------------------

create table if not exists public.points_config (
  id int primary key default 1 check (id = 1),
  rules jsonb not null,
  updated_at timestamptz not null default now()
);

-- Defaults (the 10 recommended rules of 2026-12-19, kept until the owner
-- decides otherwise). A second run keeps whatever the owner changed since.
insert into public.points_config (id, rules) values (1, $rules$
{
  "version": 1,
  "start_date": "2026-12-19",
  "timezone": "Asia/Dhaka",
  "mark_cutoff": "05:00",
  "sync_grace_hours": 48,
  "fard": {
    "male":   {"takbir_ula": 13, "jamaat": 11, "masbuq": 10, "alone": 8, "kaza": 3},
    "female": {"awal": 13, "on_time": 11, "late": 8, "kaza": 3}
  },
  "sunnah_max": 10,
  "amal_per_item": 1,
  "amal_max": 8,
  "dhikr_tiers": [[50, 1], [100, 2], [200, 3], [300, 4], [500, 5], [750, 6], [1000, 7]],
  "quran_max": 8,
  "quran_keys": ["quran", "quran_10_minutes"],
  "quran_category_keys": ["quran"],
  "quran_per_point": {"minutes": 10, "pages": 2, "ayah": 10, "surah": 1, "juz": 0.2},
  "quran_custom_done": 2,
  "target_keys": ["astaghfirullah", "durood_shareef"],
  "target_count": 1000,
  "target_bonus": 2,
  "week_streak_days": 5,
  "week_streak_bonus": 10,
  "badge_days": [3, 7, 10, 20, 40, 100, 365],
  "sister_min_days": 3,
  "gender_change_limit": 3,
  "default_mode": "self"
}
$rules$::jsonb)
on conflict (id) do nothing;

alter table public.points_config enable row level security;
revoke all on public.points_config from anon, authenticated;

create or replace function public.points_rules()
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $$ select rules from public.points_config where id = 1 $$;

-- ---------------------------------------------------------------------------
-- The app's own titles (scripts/gen_points_title_keys.py prints them from
-- the three *_l10n_helper.dart files; test/features/leaderboard/
-- points_title_keys_test.dart checks the two agree).
-- ---------------------------------------------------------------------------

create table if not exists public.points_title_keys (
  section text not null,
  kind text not null check (kind in ('item', 'category')),
  title text not null,
  key text not null,
  primary key (section, kind, title)
);

alter table public.points_title_keys enable row level security;
revoke all on public.points_title_keys from anon, authenticated;

-- BEGIN generated title keys
insert into public.points_title_keys (section, kind, title, key) values
  ('daily_amal', 'item', 'use miswak', 'use_miswak'),
  ('daily_amal', 'item', 'মিসওয়াক ব্যবহার', 'use_miswak'),
  ('daily_amal', 'item', 'মিসওয়াক ব্যবহার', 'use_miswak'),
  ('daily_amal', 'item', 'surah mulk', 'read_surah_mulk'),
  ('daily_amal', 'item', 'সূরা মুলক', 'read_surah_mulk'),
  ('daily_amal', 'item', 'read surah mulk', 'read_surah_mulk'),
  ('daily_amal', 'item', 'সূরা মুলক পড়া', 'read_surah_mulk'),
  ('daily_amal', 'item', 'সূরা মুলক পাঠ', 'read_surah_mulk'),
  ('daily_amal', 'item', 'make dua for parents', 'make_dua_for_parents'),
  ('daily_amal', 'item', 'মা-বাবার জন্য দোয়া', 'make_dua_for_parents'),
  ('daily_amal', 'item', 'মা-বাবার জন্য দুআ', 'make_dua_for_parents'),
  ('daily_amal', 'item', 'morning azkar', 'morning_azkar'),
  ('daily_amal', 'item', 'সকালের আজকার', 'morning_azkar'),
  ('daily_amal', 'item', 'evening azkar', 'evening_azkar'),
  ('daily_amal', 'item', 'সন্ধ্যার আজকার', 'evening_azkar'),
  ('daily_amal', 'item', 'two rakah nafl', 'two_rakah_nafl'),
  ('daily_amal', 'item', 'দুই রাকাত নফল', 'two_rakah_nafl'),
  ('daily_amal', 'item', '২ রাকাত নফল', 'two_rakah_nafl'),
  ('daily_amal', 'item', 'read one page quran', 'read_one_page_quran'),
  ('daily_amal', 'item', 'কুরআনের এক পৃষ্ঠা পড়া', 'read_one_page_quran'),
  ('daily_amal', 'item', 'কুরআনের এক পৃষ্ঠা পাঠ', 'read_one_page_quran'),
  ('daily_amal', 'item', 'review a short surah', 'review_short_surah'),
  ('daily_amal', 'item', 'ছোট সূরা রিভিউ', 'review_short_surah'),
  ('daily_amal', 'item', 'ছোট সূরা রিভিশন', 'review_short_surah'),
  ('daily_amal', 'item', 'listen to quran recitation', 'listen_quran_recitation'),
  ('daily_amal', 'item', 'কুরআন তিলাওয়াত শোনা', 'listen_quran_recitation'),
  ('daily_amal', 'item', 'কুরআন তিলাওয়াত শ্রবণ', 'listen_quran_recitation'),
  ('daily_amal', 'item', 'miswak (fajr)', 'miswak_fajr'),
  ('daily_amal', 'item', 'মেসওয়াক (ফজর)', 'miswak_fajr'),
  ('daily_amal', 'item', 'মিসওয়াক (ফজর)', 'miswak_fajr'),
  ('daily_amal', 'item', 'miswak (dhuhr)', 'miswak_dhuhr'),
  ('daily_amal', 'item', 'মেসওয়াক (জোহর)', 'miswak_dhuhr'),
  ('daily_amal', 'item', 'মিসওয়াক (জোহর)', 'miswak_dhuhr'),
  ('daily_amal', 'item', 'miswak (asr)', 'miswak_asr'),
  ('daily_amal', 'item', 'মেসওয়াক (আসর)', 'miswak_asr'),
  ('daily_amal', 'item', 'মিসওয়াক (আসর)', 'miswak_asr'),
  ('daily_amal', 'item', 'miswak (maghrib)', 'miswak_maghrib'),
  ('daily_amal', 'item', 'মেসওয়াক (মাগরিব)', 'miswak_maghrib'),
  ('daily_amal', 'item', 'মিসওয়াক (মাগরিব)', 'miswak_maghrib'),
  ('daily_amal', 'item', 'miswak (isha)', 'miswak_isha'),
  ('daily_amal', 'item', 'মেসওয়াক (এশা)', 'miswak_isha'),
  ('daily_amal', 'item', 'মিসওয়াক (এশা)', 'miswak_isha'),
  ('daily_amal', 'item', 'ayatul kursi (fajr)', 'ayatul_kursi_fajr'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (ফজর)', 'ayatul_kursi_fajr'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (ফজর)', 'ayatul_kursi_fajr'),
  ('daily_amal', 'item', 'ayatul kursi (dhuhr)', 'ayatul_kursi_dhuhr'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (জোহর)', 'ayatul_kursi_dhuhr'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (জোহর)', 'ayatul_kursi_dhuhr'),
  ('daily_amal', 'item', 'ayatul kursi (asr)', 'ayatul_kursi_asr'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (আসর)', 'ayatul_kursi_asr'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (আসর)', 'ayatul_kursi_asr'),
  ('daily_amal', 'item', 'ayatul kursi (maghrib)', 'ayatul_kursi_maghrib'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (মাগরিব)', 'ayatul_kursi_maghrib'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (মাগরিব)', 'ayatul_kursi_maghrib'),
  ('daily_amal', 'item', 'ayatul kursi (isha)', 'ayatul_kursi_isha'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (এশা)', 'ayatul_kursi_isha'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি (এশা)', 'ayatul_kursi_isha'),
  ('daily_amal', 'item', 'ayatul kursi', 'ayatul_kursi'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি', 'ayatul_kursi'),
  ('daily_amal', 'item', 'আয়াতুল কুরসী', 'ayatul_kursi'),
  ('daily_amal', 'item', 'আয়াতুল কুরসি', 'ayatul_kursi'),
  ('daily_amal', 'item', 'আয়াতুল কুরসী', 'ayatul_kursi'),
  ('daily_amal', 'item', 'surah yasin', 'surah_yasin_reminder'),
  ('daily_amal', 'item', 'সূরা ইয়াসিন', 'surah_yasin_reminder'),
  ('daily_amal', 'item', 'সূরা ইয়াসিন', 'surah_yasin_reminder'),
  ('daily_amal', 'item', 'surah yasin reminder', 'surah_yasin_reminder'),
  ('daily_amal', 'item', 'সূরা ইয়াসিন রিমাইন্ডার', 'surah_yasin_reminder'),
  ('daily_amal', 'item', 'surah waqiah', 'surah_waqiah_reminder'),
  ('daily_amal', 'item', 'সূরা ওয়াকিয়াহ', 'surah_waqiah_reminder'),
  ('daily_amal', 'item', 'সূরা ওয়াকিয়াহ', 'surah_waqiah_reminder'),
  ('daily_amal', 'item', 'surah waqiah reminder', 'surah_waqiah_reminder'),
  ('daily_amal', 'item', 'সূরা ওয়াকিয়াহ রিমাইন্ডার', 'surah_waqiah_reminder'),
  ('daily_amal', 'item', 'give charity', 'give_charity'),
  ('daily_amal', 'item', 'দান-সদকা করা', 'give_charity'),
  ('daily_amal', 'item', 'help someone', 'help_someone'),
  ('daily_amal', 'item', 'কাউকে সাহায্য করা', 'help_someone'),
  ('daily_amal', 'item', 'duha prayer', 'duha_prayer'),
  ('daily_amal', 'item', 'দুহার নামাজ', 'duha_prayer'),
  ('daily_amal', 'item', 'last 2 ayat of al-baqarah', 'baqarah_last_two'),
  ('daily_amal', 'item', 'সূরা বাকারার শেষ ২ আয়াত', 'baqarah_last_two'),
  ('daily_amal', 'item', 'সূরা বাকারার শেষ ২ আয়াত', 'baqarah_last_two'),
  ('daily_amal', 'item', 'surah as-sajdah', 'surah_sajdah'),
  ('daily_amal', 'item', 'সূরা সাজদা', 'surah_sajdah'),
  ('daily_amal', 'item', 'tahajjud 2 rakah', 'tahajjud_two_rakah'),
  ('daily_amal', 'item', 'তাহাজ্জুদ ২ রাকাত', 'tahajjud_two_rakah'),
  ('daily_amal', 'category', 'miswak', 'miswak'),
  ('daily_amal', 'category', 'মিসওয়াক', 'miswak'),
  ('daily_amal', 'category', 'মিসওয়াক', 'miswak'),
  ('daily_amal', 'category', 'nafl prayer', 'nafl_prayer'),
  ('daily_amal', 'category', 'নফল নামাজ', 'nafl_prayer'),
  ('daily_amal', 'category', 'নফল সালাত', 'nafl_prayer'),
  ('daily_amal', 'category', 'quran', 'quran'),
  ('daily_amal', 'category', 'কুরআন', 'quran'),
  ('daily_amal', 'category', 'dua', 'dua'),
  ('daily_amal', 'category', 'দোয়া', 'dua'),
  ('daily_amal', 'category', 'দোয়া ও যিকির', 'dua'),
  ('daily_amal', 'category', 'দুআ', 'dua'),
  ('daily_amal', 'category', 'masnun amal', 'masnun_amal'),
  ('daily_amal', 'category', 'মাসনুন আমল', 'masnun_amal'),
  ('daily_amal', 'category', 'charity', 'charity'),
  ('daily_amal', 'category', 'দান', 'charity'),
  ('daily_amal', 'category', 'সাদাকাহ', 'charity'),
  ('daily_amal', 'category', 'সাদাকাহ / দান', 'charity'),
  ('daily_amal', 'category', 'parents', 'parents'),
  ('daily_amal', 'category', 'মা-বাবা', 'parents'),
  ('daily_amal', 'category', 'পিতা-মাতা', 'parents'),
  ('daily_amal', 'category', 'পিতামাতা', 'parents'),
  ('daily_amal', 'category', 'good character', 'good_character'),
  ('daily_amal', 'category', 'উত্তম চরিত্র', 'good_character'),
  ('daily_amal', 'category', 'চরিত্র', 'good_character'),
  ('daily_amal', 'category', 'custom', 'custom'),
  ('daily_amal', 'category', 'কাস্টম', 'custom'),
  ('dhikr', 'item', 'subhanallah', 'subhanallah'),
  ('dhikr', 'item', 'সুবহানাল্লাহ', 'subhanallah'),
  ('dhikr', 'item', 'alhamdulillah', 'alhamdulillah'),
  ('dhikr', 'item', 'আলহামদুলিল্লাহ', 'alhamdulillah'),
  ('dhikr', 'item', 'allahu akbar', 'allahu_akbar'),
  ('dhikr', 'item', 'আল্লাহু আকবার', 'allahu_akbar'),
  ('dhikr', 'item', 'astaghfirullah', 'astaghfirullah'),
  ('dhikr', 'item', 'আস্তাগফিরুল্লাহ', 'astaghfirullah'),
  ('dhikr', 'item', 'durood shareef', 'durood_shareef'),
  ('dhikr', 'item', 'দরুদ শরীফ', 'durood_shareef'),
  ('dhikr', 'item', 'দরূদ শরীফ', 'durood_shareef'),
  ('dhikr', 'item', 'দরুদ শরিফ', 'durood_shareef'),
  ('dhikr', 'item', 'allahumma ajirni minan-nar · اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ', 'allahumma_ajirni'),
  ('dhikr', 'item', 'আল্লাহুম্মা আজিরনি মিনান নার · اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ', 'allahumma_ajirni'),
  ('dhikr', 'item', 'allahumma ajirni minan-nar', 'allahumma_ajirni'),
  ('dhikr', 'item', 'আল্লাহুম্মা আজিরনি মিনান নার', 'allahumma_ajirni'),
  ('dhikr', 'item', 'sayyidul istighfar · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ', 'sayyidul_istighfar'),
  ('dhikr', 'item', 'সাইয়্যেদুল ইস্তিগফার · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ', 'sayyidul_istighfar'),
  ('dhikr', 'item', 'সাইয়্যেদুল ইস্তিগফার · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ', 'sayyidul_istighfar'),
  ('dhikr', 'item', 'sayyidul istighfar', 'sayyidul_istighfar'),
  ('dhikr', 'item', 'সাইয়্যেদুল ইস্তিগফার', 'sayyidul_istighfar'),
  ('dhikr', 'item', 'সাইয়্যেদুল ইস্তিগফার', 'sayyidul_istighfar'),
  ('dhikr', 'item', 'la ilaha illallahu wahdahu · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 'la_ilaha_wahdahu'),
  ('dhikr', 'item', 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 'la_ilaha_wahdahu'),
  ('dhikr', 'item', 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 'la_ilaha_wahdahu'),
  ('dhikr', 'item', 'la ilaha illallahu wahdahu', 'la_ilaha_wahdahu'),
  ('dhikr', 'item', 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু', 'la_ilaha_wahdahu'),
  ('dhikr', 'item', 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু', 'la_ilaha_wahdahu'),
  ('dhikr', 'item', 'subhanallahi wa bihamdihi · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'subhanallahi_wa_bihamdihi'),
  ('dhikr', 'item', 'সুবহানাল্লাহি ওয়া বিহামদিহি · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'subhanallahi_wa_bihamdihi'),
  ('dhikr', 'item', 'সুবহানাল্লাহি ওয়া বিহামদিহি · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'subhanallahi_wa_bihamdihi'),
  ('dhikr', 'item', 'subhanallahi wa bihamdihi', 'subhanallahi_wa_bihamdihi'),
  ('dhikr', 'item', 'সুবহানাল্লাহি ওয়া বিহামদিহি', 'subhanallahi_wa_bihamdihi'),
  ('dhikr', 'item', 'সুবহানাল্লাহি ওয়া বিহামদিহি', 'subhanallahi_wa_bihamdihi'),
  ('dhikr', 'item', 'three quls (ikhlas, falaq, nas)', 'three_quls'),
  ('dhikr', 'item', 'তিন কুল (ইখলাস, ফালাক, নাস)', 'three_quls'),
  ('dhikr', 'item', 'three quls', 'three_quls'),
  ('dhikr', 'item', 'তিন কুল', 'three_quls'),
  ('dhikr', 'item', 'bismillahilladhi la yadurru · بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ', 'bismillahilladhi'),
  ('dhikr', 'item', 'বিসমিল্লাহিল্লাজি লা ইয়াদুররু · بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ', 'bismillahilladhi'),
  ('dhikr', 'item', 'bismillahilladhi la yadurru', 'bismillahilladhi'),
  ('dhikr', 'item', 'বিসমিল্লাহিল্লাজি লা ইয়াদুররু', 'bismillahilladhi'),
  ('dhikr', 'item', 'hasbiyallahu la ilaha illa huwa · حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ', 'hasbiyallahu'),
  ('dhikr', 'item', 'হাসবিয়াল্লাহু লা ইলাহা ইল্লা হুয়া · حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ', 'hasbiyallahu'),
  ('dhikr', 'item', 'hasbiyallahu la ilaha illa huwa', 'hasbiyallahu'),
  ('dhikr', 'item', 'হাসবিয়াল্লাহু লা ইলাহা ইল্লা হুয়া', 'hasbiyallahu'),
  ('dhikr', 'category', 'tasbih', 'tasbih'),
  ('dhikr', 'category', 'তাসবীহ', 'tasbih'),
  ('dhikr', 'category', 'তাসবিহ', 'tasbih'),
  ('dhikr', 'category', 'istighfar', 'istighfar'),
  ('dhikr', 'category', 'ইস্তিগফার', 'istighfar'),
  ('dhikr', 'category', 'এস্তেগফার', 'istighfar'),
  ('dhikr', 'category', 'durood', 'durood'),
  ('dhikr', 'category', 'দরুদ', 'durood'),
  ('dhikr', 'category', 'দরূদ', 'durood'),
  ('dhikr', 'category', 'morning dhikr', 'morning_dhikr'),
  ('dhikr', 'category', 'সকালের যিকির', 'morning_dhikr'),
  ('dhikr', 'category', 'evening dhikr', 'evening_dhikr'),
  ('dhikr', 'category', 'সন্ধ্যার যিকির', 'evening_dhikr'),
  ('dhikr', 'category', 'praise', 'praise'),
  ('dhikr', 'category', 'প্রশংসা', 'praise'),
  ('dhikr', 'category', 'seeking forgiveness', 'seeking_forgiveness'),
  ('dhikr', 'category', 'ক্ষমা প্রার্থনা', 'seeking_forgiveness'),
  ('dhikr', 'category', 'custom', 'custom'),
  ('dhikr', 'category', 'কাস্টম', 'custom'),
  ('reading', 'item', 'quran 10 minutes', 'quran_10_minutes'),
  ('reading', 'item', '১০ মিনিট কুরআন', 'quran_10_minutes'),
  ('reading', 'item', 'কুরআন ১০ মিনিট', 'quran_10_minutes'),
  ('reading', 'item', 'hadith 1-2', 'hadith_1_2'),
  ('reading', 'item', '১-২টি হাদিস', 'hadith_1_2'),
  ('reading', 'item', 'tafsir 10 minutes', 'tafsir_10_minutes'),
  ('reading', 'item', '১০ মিনিট তাফসির', 'tafsir_10_minutes'),
  ('reading', 'item', 'তাফসীর ১০ মিনিট', 'tafsir_10_minutes'),
  ('reading', 'item', 'তাফসির ১০ মিনিট', 'tafsir_10_minutes'),
  ('reading', 'category', 'quran', 'quran'),
  ('reading', 'category', 'কুরআন', 'quran'),
  ('reading', 'category', 'hadith', 'hadith'),
  ('reading', 'category', 'হাদিস', 'hadith'),
  ('reading', 'category', 'tafsir', 'tafsir'),
  ('reading', 'category', 'তাফসির', 'tafsir'),
  ('reading', 'category', 'তাফসীর', 'tafsir'),
  ('reading', 'category', 'seerah', 'seerah'),
  ('reading', 'category', 'সিরাহ', 'seerah'),
  ('reading', 'category', 'islamic book', 'islamic_book'),
  ('reading', 'category', 'ইসলামিক বই', 'islamic_book'),
  ('reading', 'category', 'custom', 'custom'),
  ('reading', 'category', 'কাস্টম', 'custom')
on conflict (section, kind, title) do update set key = excluded.key;
-- END generated title keys

-- The Durood / Istighfar reminder's own cards ("দরুদ", "Durood"; the
-- reminder makes them when the user has none, dhikr_interval_service.dart).
insert into public.points_title_keys (section, kind, title, key) values
  ('dhikr', 'item', 'durood', 'durood_shareef'),
  ('dhikr', 'item', 'দরুদ', 'durood_shareef')
on conflict (section, kind, title) do update set key = excluded.key;

-- The app's key of an item (section 'daily_amal' | 'dhikr' | 'reading'), or
-- null for a user's own item.
create or replace function public.points_item_key(
  p_section text,
  p_title text,
  p_metadata jsonb
)
returns text
language sql
stable
security definer
set search_path to 'public'
as $$
  select case coalesce(p_metadata ->> 'key', '')
    when 'dhikr_interval_durood' then 'durood_shareef'
    when 'dhikr_interval_istighfar' then 'astaghfirullah'
    else (
      select k.key from public.points_title_keys k
      where k.section = p_section and k.kind = 'item'
        and k.title = lower(btrim(coalesce(p_title, ''), E' \t\r\n'))
    )
  end
$$;

create or replace function public.points_category_key(p_section text, p_name text)
returns text
language sql
stable
security definer
set search_path to 'public'
as $$
  select k.key from public.points_title_keys k
  where k.section = p_section and k.kind = 'category'
    and k.title = lower(btrim(coalesce(p_name, ''), E' \t\r\n'))
$$;

-- ---------------------------------------------------------------------------
-- One day's points from its summary (pure: the same cases run in the app's
-- test/features/leaderboard/points_parity_cases.json).
--
-- p_in: {"gender": "male"|"female", "split": bool,
--        "prayers": [{"key", "fard", "jamaat", "punct", "sb", "sa", "witr",
--                     "jumuah", "js", "late"}],   -- missing = not marked
--        "amal": int, "dhikr": int, "target": int,
--        "quran": [{"unit", "value", "target"}]}
-- ---------------------------------------------------------------------------

create or replace function public.points_score_day(p_in jsonb, p_rules jsonb)
returns jsonb
language plpgsql
immutable
set search_path to 'public'
as $$
declare
  v_male boolean := coalesce(p_in ->> 'gender', 'male') <> 'female';
  v_split boolean := coalesce((p_in ->> 'split')::boolean, false);
  v_f jsonb := p_rules -> 'fard' -> (case when v_male then 'male' else 'female' end);
  v_keys text[] := array['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  v_key text;
  v_p jsonb;
  v_fard text;
  v_js text;
  v_jumuah boolean;
  v_late boolean;
  v_pts int;
  v_top boolean;
  v_prayed boolean;
  v_countable int := 0;
  v_fard_pts int := 0;
  v_prayed_n int := 0;
  v_top_n int := 0;
  v_fajr_top boolean := false;
  v_parts_total int := 0;
  v_parts_done int := 0;
  v_part text;
  v_sunnah int := 0;
  v_sunnah_max int := 0;
  v_amal int;
  v_dhikr int := 0;
  v_tier jsonb;
  v_quran numeric := 0;
  v_q jsonb;
  v_per numeric;
  v_quran_pts int;
  v_target int := 0;
  v_eligible boolean;
  v_points int;
  v_max int;
begin
  foreach v_key in array v_keys loop
    select x into v_p
    from jsonb_array_elements(coalesce(p_in -> 'prayers', '[]'::jsonb)) x
    where x ->> 'key' = v_key
    limit 1;
    v_p := coalesce(v_p, '{}'::jsonb);
    v_fard := coalesce(nullif(v_p ->> 'fard', ''), 'not_marked');
    v_jumuah := coalesce((v_p ->> 'jumuah')::boolean, false) and v_key = 'dhuhr';
    v_js := coalesce(nullif(v_p ->> 'js', ''), 'not_marked');
    v_late := coalesce((v_p ->> 'late')::boolean, false);

    -- An excused prayer is not counted at all (a sister's days; a brother's
    -- old marks): no points, and the day's maximum shrinks.
    if v_fard = 'excused' or (v_jumuah and v_js = 'excused') then
      continue;
    end if;
    v_countable := v_countable + 1;

    -- Marked after the cutoff: as if not marked (0, never a minus).
    if v_late then
      v_fard := 'not_marked';
      v_js := 'not_marked';
    end if;

    v_pts := 0;
    v_top := false;
    v_prayed := false;
    if v_jumuah and v_js = 'prayed_jumuah' then
      v_prayed := true;
      if v_male then
        v_top := v_split;
        v_pts := case when v_split then (v_f ->> 'takbir_ula')::int else (v_f ->> 'jamaat')::int end;
      else
        v_top := true;
        v_pts := (v_f ->> 'awal')::int;
      end if;
    elsif v_fard = 'prayed' or (v_jumuah and v_js = 'prayed_dhuhr_instead') then
      v_prayed := true;
      if v_male then
        if v_fard = 'prayed' and coalesce(v_p ->> 'jamaat', '') = 'congregation' then
          if v_split and coalesce(v_p ->> 'punct', '') <> 'late_within_time' then
            v_top := true;
            v_pts := (v_f ->> 'takbir_ula')::int;
          else
            v_pts := (v_f ->> 'jamaat')::int;
          end if;
        elsif v_fard = 'prayed' and coalesce(v_p ->> 'jamaat', '') = 'congregation_masbuq' then
          v_pts := (v_f ->> 'masbuq')::int;
        else
          v_pts := (v_f ->> 'alone')::int;
        end if;
      else
        if coalesce(v_p ->> 'punct', '') = 'on_time' then
          v_top := true;
          v_pts := (v_f ->> 'awal')::int;
        elsif coalesce(v_p ->> 'punct', '') = 'late_within_time' then
          v_pts := (v_f ->> 'late')::int;
        else
          v_pts := (v_f ->> 'on_time')::int;
        end if;
      end if;
    elsif v_fard = 'kaza' then
      v_pts := (v_f ->> 'kaza')::int;
    end if;

    v_fard_pts := v_fard_pts + v_pts;
    if v_prayed then v_prayed_n := v_prayed_n + 1; end if;
    if v_top then v_top_n := v_top_n + 1; end if;
    if v_key = 'fajr' and v_top and v_male then v_fajr_top := true; end if;

    -- Sunnah and witr of this (counted) prayer: each part that applies.
    foreach v_part in array (case v_key
        when 'fajr' then array['sb']
        when 'dhuhr' then array['sb', 'sa']
        when 'maghrib' then array['sa']
        when 'isha' then array['sa', 'witr']
        else array[]::text[] end) loop
      if coalesce(v_p ->> v_part, '') <> 'not_applicable' then
        v_parts_total := v_parts_total + 1;
        if not v_late and v_p ->> v_part = 'prayed' then
          v_parts_done := v_parts_done + 1;
        end if;
      end if;
    end loop;
  end loop;

  v_eligible := v_countable > 0;
  if not v_eligible then
    -- A fully excused day: not counted, neither points nor a maximum.
    return jsonb_build_object(
      'points', 0, 'max', 0, 'eligible', false,
      'all_fard', false, 'all_sunnah', false, 'perfect', false,
      'fajr_takbir', false,
      'parts', jsonb_build_object('fard', 0, 'sunnah', 0, 'amal', 0,
        'dhikr', 0, 'quran', 0, 'target', 0),
      'counts', jsonb_build_object('prayers', 0, 'prayed', 0, 'top', 0,
        'sunnah', 0, 'sunnah_total', 0)
    );
  end if;

  if v_parts_total > 0 then
    v_sunnah_max := (p_rules ->> 'sunnah_max')::int;
    v_sunnah := round(v_sunnah_max::numeric * v_parts_done / v_parts_total);
  end if;

  v_amal := least(
    greatest(coalesce((p_in ->> 'amal')::int, 0), 0) * (p_rules ->> 'amal_per_item')::int,
    (p_rules ->> 'amal_max')::int
  );

  for v_tier in select * from jsonb_array_elements(p_rules -> 'dhikr_tiers') loop
    if coalesce((p_in ->> 'dhikr')::int, 0) >= (v_tier ->> 0)::int then
      v_dhikr := greatest(v_dhikr, (v_tier ->> 1)::int);
    end if;
  end loop;

  for v_q in select * from jsonb_array_elements(coalesce(p_in -> 'quran', '[]'::jsonb)) loop
    v_per := (p_rules -> 'quran_per_point' ->> (v_q ->> 'unit'))::numeric;
    if v_per is not null and v_per > 0 then
      v_quran := v_quran + greatest(coalesce((v_q ->> 'value')::numeric, 0), 0) / v_per;
    elsif v_q ->> 'unit' = 'custom'
        and coalesce((v_q ->> 'target')::numeric, 0) > 0
        and coalesce((v_q ->> 'value')::numeric, 0) >= (v_q ->> 'target')::numeric then
      v_quran := v_quran + (p_rules ->> 'quran_custom_done')::numeric;
    end if;
  end loop;
  v_quran_pts := least(floor(v_quran)::int, (p_rules ->> 'quran_max')::int);

  if coalesce((p_in ->> 'target')::int, 0) >= (p_rules ->> 'target_count')::int then
    v_target := (p_rules ->> 'target_bonus')::int;
  end if;

  v_points := v_fard_pts + v_sunnah + v_amal + v_dhikr + v_quran_pts + v_target;
  v_max := v_countable * greatest((v_f ->> 'takbir_ula')::int, coalesce((v_f ->> 'awal')::int, 0))
    + v_sunnah_max
    + (p_rules ->> 'amal_max')::int
    + (select max((t ->> 1)::int) from jsonb_array_elements(p_rules -> 'dhikr_tiers') t)
    + (p_rules ->> 'quran_max')::int
    + (p_rules ->> 'target_bonus')::int;

  return jsonb_build_object(
    'points', v_points,
    'max', v_max,
    'eligible', true,
    'all_fard', v_prayed_n = v_countable,
    'all_sunnah', v_parts_total > 0 and v_parts_done = v_parts_total,
    'perfect', v_top_n = v_countable,
    'fajr_takbir', v_fajr_top,
    'parts', jsonb_build_object('fard', v_fard_pts, 'sunnah', v_sunnah,
      'amal', v_amal, 'dhikr', v_dhikr, 'quran', v_quran_pts,
      'target', v_target),
    'counts', jsonb_build_object('prayers', v_countable, 'prayed', v_prayed_n,
      'top', v_top_n, 'sunnah', v_parts_done, 'sunnah_total', v_parts_total)
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Members and their days
-- ---------------------------------------------------------------------------

create table if not exists public.points_participants (
  user_id uuid primary key references auth.users(id) on delete cascade,
  gender text not null check (gender in ('male', 'female')),
  mode text not null default 'self' check (mode in ('self', 'anon', 'handle')),
  joined_on date not null,
  gender_changes int not null default 0 check (gender_changes >= 0),
  public_code text not null,
  best_streak int not null default 0,
  current_streak int not null default 0,
  last_refreshed_at timestamptz,
  excluded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists points_participants_code_key
  on public.points_participants (public_code);
create index if not exists points_participants_gender_idx
  on public.points_participants (gender) where excluded_at is null;

create table if not exists public.points_days (
  user_id uuid not null references public.points_participants(user_id) on delete cascade,
  day date not null,
  gender text not null check (gender in ('male', 'female')),
  points int not null default 0 check (points >= 0),
  max_points int not null default 0 check (max_points >= 0),
  eligible boolean not null default true,
  all_fard boolean not null default false,
  all_sunnah boolean not null default false,
  perfect boolean not null default false,
  fajr_takbir boolean not null default false,
  parts jsonb not null default '{}'::jsonb,
  final boolean not null default false,
  computed_at timestamptz not null default now(),
  primary key (user_id, day)
);

create index if not exists points_days_day_idx on public.points_days (day, gender);

alter table public.points_participants enable row level security;
alter table public.points_days enable row level security;

drop policy if exists "Users read their own points membership" on public.points_participants;
create policy "Users read their own points membership"
on public.points_participants for select to authenticated using (user_id = auth.uid());

drop policy if exists "Users read their own points days" on public.points_days;
create policy "Users read their own points days"
on public.points_days for select to authenticated using (user_id = auth.uid());

revoke all on public.points_participants, public.points_days from anon;
revoke insert, update, delete on public.points_participants, public.points_days from authenticated;
grant select on public.points_participants, public.points_days to authenticated;

drop trigger if exists set_points_participants_updated_at on public.points_participants;
create trigger set_points_participants_updated_at
before update on public.points_participants
for each row execute function public.set_updated_at();

-- The Saturday that starts [p_day]'s week (the boards' week: Sat-Fri).
create or replace function public.points_week_start(p_day date)
returns date
language sql
immutable
as $$ select p_day - ((extract(dow from p_day)::int + 1) % 7) $$;

-- Today on the boards' clock.
create or replace function public.points_today()
returns date
language sql
stable
security definer
set search_path to 'public'
as $$ select (now() at time zone (public.points_rules() ->> 'timezone'))::date $$;

-- ---------------------------------------------------------------------------
-- A day's summary from the synced rows (what points_score_day reads).
-- ---------------------------------------------------------------------------

create or replace function public.points_collect_day(
  p_user uuid,
  p_day date,
  p_gender text,
  p_cutoff timestamptz,
  p_freeze timestamptz
)
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $$
  with rules as (select public.points_rules() as r),
  split as (
    select coalesce((
      select s.value = '1' from public.app_settings s
      where s.user_id = p_user and s.key = 'prayer.jamaat_split'
        and s.deleted_at is null
      order by s.updated_at desc limit 1
    ), false) as is_on
  ),
  pr as (
    select distinct on (pl.prayer_key)
      pl.prayer_key as key,
      coalesce(nullif(pl.fard_status, ''), nullif(pl.status, ''), 'not_marked') as fard,
      coalesce(pl.jamaat_status, '') as jamaat,
      coalesce(pl.punctuality_status, '') as punct,
      coalesce(pl.sunnah_before_status, '') as sb,
      coalesce(pl.sunnah_after_status, '') as sa,
      coalesce(pl.witr_status, '') as witr,
      coalesce(pl.is_jumuah, false) as jumuah,
      coalesce(pl.jumuah_status, '') as js,
      (coalesce(pl.logged_at, pl.completed_at, pl.updated_at) > p_cutoff
        or pl.updated_at > p_freeze) as late
    from public.prayer_logs pl
    where pl.user_id = p_user and pl.local_date = p_day and pl.deleted_at is null
      and pl.prayer_key in ('fajr', 'dhuhr', 'asr', 'maghrib', 'isha')
    order by pl.prayer_key, pl.updated_at desc
  ),
  am as (
    select count(distinct public.points_item_key('daily_amal', i.title, i.metadata_json)) as n
    from public.daily_amal_logs l
    join public.tracker_items i on i.id = coalesce(l.tracker_item_id, l.tracker_item_remote_id)
    where l.user_id = p_user and l.local_date = p_day and l.deleted_at is null
      and l.is_completed
      and coalesce(i.section, 'daily_amal') = 'daily_amal'
      and coalesce(l.logged_at, l.completed_at, l.updated_at) <= p_cutoff
      and l.updated_at <= p_freeze
      and coalesce(public.points_item_key('daily_amal', i.title, i.metadata_json), 'custom') <> 'custom'
  ),
  dh as (
    select
      greatest(coalesce(l.count, 0), coalesce(l.completed_count, 0)) as n,
      public.points_item_key('dhikr',
        coalesce(nullif(t.title, ''), d.title),
        coalesce(t.metadata_json, d.metadata_json)) as key
    from public.dhikr_logs l
    left join public.tracker_items t on t.id = coalesce(l.tracker_item_id, l.tracker_item_remote_id)
    left join public.dhikr_items d on d.id = coalesce(l.dhikr_item_id, l.dhikr_item_remote_id)
    where l.user_id = p_user and coalesce(l.local_date, l.log_date) = p_day
      and l.deleted_at is null and l.updated_at <= p_freeze
  ),
  rd as (
    select
      coalesce(nullif(l.unit, ''), ri.unit, t.unit, '') as unit,
      greatest(coalesce(l.completed_value, 0), coalesce(l.amount, 0)) as value,
      coalesce(l.target_value, t.target_value, ri.target_amount) as target
    from public.reading_logs l
    left join public.reading_items ri on ri.id = coalesce(l.reading_item_id, l.tracker_item_remote_id, l.tracker_item_id)
    left join public.tracker_items t on t.id = coalesce(l.tracker_item_id, l.tracker_item_remote_id)
    left join public.tracker_categories c on c.id = coalesce(t.category_id, ri.category_id)
    cross join rules
    where l.user_id = p_user and coalesce(l.local_date, l.log_date) = p_day
      and l.deleted_at is null
      and coalesce(l.logged_at, l.completed_at, l.updated_at) <= p_cutoff
      and l.updated_at <= p_freeze
      and (
        public.points_item_key('reading', coalesce(nullif(t.title, ''), ri.title), coalesce(t.metadata_json, ri.metadata_json))
          in (select jsonb_array_elements_text(rules.r -> 'quran_keys'))
        or public.points_category_key('reading', c.name)
          in (select jsonb_array_elements_text(rules.r -> 'quran_category_keys'))
      )
  )
  select jsonb_build_object(
    'gender', p_gender,
    'split', (select is_on from split),
    'prayers', coalesce((select jsonb_agg(to_jsonb(pr)) from pr), '[]'::jsonb),
    'amal', (select n from am),
    'dhikr', coalesce((select sum(n) from dh), 0),
    'target', coalesce((
      select sum(n) from dh, rules
      where dh.key in (select jsonb_array_elements_text(rules.r -> 'target_keys'))
    ), 0),
    'quran', coalesce((select jsonb_agg(to_jsonb(rd)) from rd), '[]'::jsonb)
  )
$$;

-- ---------------------------------------------------------------------------
-- Refresh: days from the member's first counted day (the Saturday of the
-- week they joined, never before start_date) to today; a frozen day stays.
-- ---------------------------------------------------------------------------

create or replace function public.points_refresh_user(p_user uuid, p_from date, p_to date)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_rules jsonb := public.points_rules();
  v_tz text := v_rules ->> 'timezone';
  v_part public.points_participants;
  v_from date;
  v_to date;
  v_day date;
  v_cutoff timestamptz;
  v_freeze timestamptz;
  v_out jsonb;
  v_run int := 0;
  v_best int := 0;
  v_current int := 0;
  r record;
begin
  select * into v_part from public.points_participants where user_id = p_user;
  if not found then return; end if;

  v_from := greatest(
    coalesce(p_from, public.points_week_start(v_part.joined_on)),
    public.points_week_start(v_part.joined_on),
    (v_rules ->> 'start_date')::date
  );
  v_to := least(coalesce(p_to, public.points_today()), public.points_today());

  v_day := v_from;
  while v_day <= v_to loop
    if not exists (
      select 1 from public.points_days
      where user_id = p_user and day = v_day and final
    ) then
      v_cutoff := ((v_day + 1)::timestamp + (v_rules ->> 'mark_cutoff')::time) at time zone v_tz;
      v_freeze := v_cutoff + make_interval(hours => (v_rules ->> 'sync_grace_hours')::int);
      v_out := public.points_score_day(
        public.points_collect_day(p_user, v_day, v_part.gender, v_cutoff, v_freeze),
        v_rules
      );
      insert into public.points_days as d (
        user_id, day, gender, points, max_points, eligible, all_fard,
        all_sunnah, perfect, fajr_takbir, parts, final, computed_at
      ) values (
        p_user, v_day, v_part.gender,
        (v_out ->> 'points')::int, (v_out ->> 'max')::int,
        (v_out ->> 'eligible')::boolean, (v_out ->> 'all_fard')::boolean,
        (v_out ->> 'all_sunnah')::boolean, (v_out ->> 'perfect')::boolean,
        (v_out ->> 'fajr_takbir')::boolean,
        jsonb_build_object('parts', v_out -> 'parts', 'counts', v_out -> 'counts'),
        now() > v_freeze, now()
      )
      on conflict (user_id, day) do update set
        gender = excluded.gender, points = excluded.points,
        max_points = excluded.max_points, eligible = excluded.eligible,
        all_fard = excluded.all_fard, all_sunnah = excluded.all_sunnah,
        perfect = excluded.perfect, fajr_takbir = excluded.fajr_takbir,
        parts = excluded.parts, final = excluded.final,
        computed_at = excluded.computed_at
      where not d.final;
    end if;
    v_day := v_day + 1;
  end loop;

  -- Lifetime streak of days with every counted fard prayed (badges). A fully
  -- excused day neither breaks nor extends it; today, still open, does not
  -- break it either.
  for r in
    select day, all_fard from public.points_days
    where user_id = p_user and eligible
    order by day
  loop
    if r.all_fard then
      v_run := v_run + 1;
      v_best := greatest(v_best, v_run);
    elsif r.day < public.points_today() then
      v_run := 0;
    end if;
  end loop;
  v_current := v_run;

  update public.points_participants
  set best_streak = greatest(best_streak, v_best),
      current_streak = v_current,
      last_refreshed_at = now()
  where user_id = p_user;
end;
$$;

-- For a scheduled job: every member's last three days.
create or replace function public.points_refresh_recent()
returns int
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid;
  v_n int := 0;
begin
  for v_user in
    select user_id from public.points_participants where excluded_at is null
  loop
    perform public.points_refresh_user(v_user, public.points_today() - 2, null);
    v_n := v_n + 1;
  end loop;
  return v_n;
end;
$$;

-- ---------------------------------------------------------------------------
-- Membership
-- ---------------------------------------------------------------------------

-- The badge (a lifetime streak milestone) for [p_days], 0 below the first.
create or replace function public.points_badge(p_days int)
returns int
language sql
stable
security definer
set search_path to 'public'
as $$
  select coalesce(max(b::int), 0)
  from jsonb_array_elements_text(public.points_rules() -> 'badge_days') b
  where b::int <= coalesce(p_days, 0)
$$;

create or replace function public.points_status_of(p_user uuid, p_locked boolean)
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $$
  select coalesce((
    select jsonb_build_object(
      'joined', true,
      'gender', p.gender,
      'mode', p.mode,
      'code', p.public_code,
      'handle', (select h.handle from public.challenge_handles h where h.user_id = p.user_id),
      'gender_locked', coalesce(p_locked, false),
      'gender_changes_left', greatest(
        (public.points_rules() ->> 'gender_change_limit')::int - p.gender_changes, 0),
      'best_streak', p.best_streak,
      'current_streak', p.current_streak,
      'badge', public.points_badge(p.best_streak),
      'joined_on', p.joined_on,
      'excluded', p.excluded_at is not null
    )
    from public.points_participants p where p.user_id = p_user
  ), jsonb_build_object(
    'joined', false,
    'handle', (select h.handle from public.challenge_handles h where h.user_id = p_user)
  ))
$$;

-- The caller's membership. [p_gender] is the app's ভাই / বোন now: a change
-- moves the member to the other board from today, at most
-- gender_change_limit times (then 'gender_locked' and the old board stays).
create or replace function public.points_status(p_gender text default null)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid := auth.uid();
  v_part public.points_participants;
  v_locked boolean := false;
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  select * into v_part from public.points_participants where user_id = v_user;
  if found and p_gender in ('male', 'female') and p_gender <> v_part.gender then
    if v_part.gender_changes < (public.points_rules() ->> 'gender_change_limit')::int then
      update public.points_participants
      set gender = p_gender, gender_changes = gender_changes + 1
      where user_id = v_user;
      -- Days not yet frozen move with the member; frozen ones stay where
      -- they were counted.
      delete from public.points_days where user_id = v_user and not final;
    else
      v_locked := true;
    end if;
  end if;
  return public.points_status_of(v_user, v_locked);
end;
$$;

create or replace function public.points_join(p_gender text, p_mode text default null)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid := auth.uid();
  v_mode text := coalesce(p_mode, public.points_rules() ->> 'default_mode', 'self');
  v_code text;
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if p_gender not in ('male', 'female') then
    raise exception 'gender_missing' using errcode = '22023';
  end if;
  if v_mode not in ('self', 'anon', 'handle') then
    raise exception 'invalid mode' using errcode = '22023';
  end if;
  if v_mode = 'handle' and not exists (
    select 1 from public.challenge_handles where user_id = v_user
  ) then
    raise exception 'handle_missing' using errcode = '22023';
  end if;

  if exists (select 1 from public.points_participants where user_id = v_user) then
    perform public.points_status(p_gender);
    update public.points_participants set mode = v_mode where user_id = v_user;
  else
    loop
      v_code := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 5));
      exit when not exists (
        select 1 from public.points_participants where public_code = v_code
      );
    end loop;
    insert into public.points_participants (user_id, gender, mode, joined_on, public_code)
    values (v_user, p_gender, v_mode, public.points_today(), v_code);
  end if;

  perform public.points_refresh_user(v_user, null, null);
  return public.points_status_of(v_user, false);
end;
$$;

create or replace function public.points_set_mode(p_mode text)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if p_mode not in ('self', 'anon', 'handle') then
    raise exception 'invalid mode' using errcode = '22023';
  end if;
  if p_mode = 'handle' and not exists (
    select 1 from public.challenge_handles where user_id = v_user
  ) then
    raise exception 'handle_missing' using errcode = '22023';
  end if;
  update public.points_participants set mode = p_mode where user_id = v_user;
  if not found then
    raise exception 'not joined' using errcode = 'P0002';
  end if;
  return public.points_status_of(v_user, false);
end;
$$;

-- Leaves the boards; every point goes with it.
create or replace function public.points_leave()
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  if auth.uid() is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  delete from public.points_participants where user_id = auth.uid();
end;
$$;

-- The caller's last 14 days (at most once a minute).
create or replace function public.points_refresh_me()
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if exists (
    select 1 from public.points_participants
    where user_id = v_user
      and (last_refreshed_at is null or last_refreshed_at < now() - interval '1 minute')
  ) then
    perform public.points_refresh_user(v_user, public.points_today() - 13, null);
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Boards
-- ---------------------------------------------------------------------------

-- Every row of [p_board] between [p_from] and [p_to] as [p_viewer] may see
-- it: members of the viewer's own gender who show themselves, and the viewer.
create or replace function public.points_board_rows(
  p_viewer uuid,
  p_board text,
  p_from date,
  p_to date
)
returns table (
  user_id uuid,
  place int,
  score numeric,
  points int,
  provisional boolean,
  badge int,
  handle text,
  code text,
  is_me boolean
)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_rules jsonb := public.points_rules();
  v_gender text;
  v_board_gender text;
  v_today date := public.points_today();
begin
  select p.gender into v_gender
  from public.points_participants p where p.user_id = p_viewer;
  if v_gender is null then
    raise exception 'not joined' using errcode = 'P0002';
  end if;
  v_board_gender := case p_board
    when 'brothers' then 'male'
    when 'fajr' then 'male'
    when 'sisters' then 'female'
  end;
  if v_board_gender is null then
    raise exception 'invalid board' using errcode = '22023';
  end if;
  -- A brother never reads the sisters' board, nor a sister the brothers'.
  if v_board_gender <> v_gender then
    raise exception 'not your board' using errcode = '42501';
  end if;
  if p_from is null or p_to is null or p_from > p_to
     or p_to - p_from > 3700 then
    raise exception 'invalid dates' using errcode = '22023';
  end if;
  p_from := greatest(p_from, (v_rules ->> 'start_date')::date);
  p_to := least(p_to, v_today);

  return query
  with ppl as (
    select p.user_id, p.mode, p.public_code, p.best_streak
    from public.points_participants p
    where p.gender = v_board_gender
      and (p.user_id = p_viewer or (p.mode <> 'self' and p.excluded_at is null))
  ),
  d as (
    select pd.* from public.points_days pd
    join ppl on ppl.user_id = pd.user_id
    where pd.day between p_from and p_to and pd.gender = v_board_gender
  ),
  e as (
    select d.user_id, d.day, (d.all_fard and d.all_sunnah) as full_day,
      d.perfect, public.points_week_start(d.day) as wk,
      row_number() over (partition by d.user_id, public.points_week_start(d.day) order by d.day) as rn
    from d where d.eligible
  ),
  runs as (
    select e.user_id, e.wk, 'full' as kind,
      count(*) as len
    from (select e.*, e.rn - row_number() over (
            partition by e.user_id, e.wk order by e.day) as grp
          from e where e.full_day) e
    group by e.user_id, e.wk, e.grp
    union all
    select e.user_id, e.wk, 'perfect', count(*)
    from (select e.*, e.rn - row_number() over (
            partition by e.user_id, e.wk order by e.day) as grp
          from e where e.perfect) e
    group by e.user_id, e.wk, e.grp
  ),
  bonus as (
    select x.user_id, sum(x.b)::int as bonus from (
      select runs.user_id, runs.wk, runs.kind,
        case when max(runs.len) >= (v_rules ->> 'week_streak_days')::int
          then (v_rules ->> 'week_streak_bonus')::int else 0 end as b
      from runs group by runs.user_id, runs.wk, runs.kind
    ) x group by x.user_id
  ),
  possible as (
    -- The bonus a sister could have had: weeks with enough counted days.
    select w.user_id, (count(*) * 2 * (v_rules ->> 'week_streak_bonus')::int)::int as bonus_max
    from (select e.user_id, e.wk from e group by e.user_id, e.wk
          having count(*) >= (v_rules ->> 'week_streak_days')::int) w
    group by w.user_id
  ),
  agg as (
    select d.user_id,
      sum(d.points)::int as pts,
      sum(d.max_points)::int as mx,
      count(*) filter (where d.eligible)::int as counted,
      count(*) filter (where d.fajr_takbir)::int as fajr
    from d group by d.user_id
  ),
  scored as (
    select ppl.user_id,
      case p_board
        when 'brothers' then (coalesce(agg.pts, 0) + coalesce(bonus.bonus, 0))::numeric
        when 'fajr' then coalesce(agg.fajr, 0)::numeric
        else round(100.0 * (coalesce(agg.pts, 0) + coalesce(bonus.bonus, 0))
          / nullif(coalesce(agg.mx, 0) + coalesce(possible.bonus_max, 0), 0), 1)
      end as score,
      (coalesce(agg.pts, 0) + coalesce(bonus.bonus, 0))::int as pts,
      (p_board = 'sisters'
        and coalesce(agg.counted, 0) < (v_rules ->> 'sister_min_days')::int) as provisional,
      public.points_badge(ppl.best_streak) as badge,
      case when ppl.mode = 'handle' then (
        select h.handle from public.challenge_handles h where h.user_id = ppl.user_id
      ) end as handle,
      ppl.public_code as code,
      ppl.user_id = p_viewer as is_me
    from ppl
    left join agg on agg.user_id = ppl.user_id
    left join bonus on bonus.user_id = ppl.user_id
    left join possible on possible.user_id = ppl.user_id
  )
  select s.user_id,
    (rank() over (order by s.provisional, coalesce(s.score, 0) desc))::int as place,
    coalesce(s.score, 0), s.pts, s.provisional, s.badge, s.handle, s.code, s.is_me
  from scored s;
end;
$$;

-- One page of a board, in board order (equal scores share a place).
create or replace function public.points_board_page(
  p_board text,
  p_from date,
  p_to date,
  p_offset int default 0,
  p_limit int default 20
)
returns table (
  place int,
  score numeric,
  points int,
  provisional boolean,
  badge int,
  handle text,
  code text,
  is_me boolean
)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
begin
  if auth.uid() is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  return query
  select r.place, r.score, r.points, r.provisional, r.badge, r.handle, r.code, r.is_me
  from public.points_board_rows(auth.uid(), p_board, p_from, p_to) r
  order by r.place, r.is_me desc, r.code
  offset greatest(coalesce(p_offset, 0), 0)
  limit least(greatest(coalesce(p_limit, 20), 1), 100);
end;
$$;

-- How many are on the board, the caller's row and the top three.
create or replace function public.points_board_summary(p_board text, p_from date, p_to date)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_out jsonb;
begin
  if auth.uid() is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  with r as (
    select * from public.points_board_rows(auth.uid(), p_board, p_from, p_to)
  )
  select jsonb_build_object(
    'people', (select count(*) from r),
    'me', (select jsonb_build_object('place', place, 'score', score,
            'points', points, 'provisional', provisional, 'badge', badge,
            'handle', handle, 'code', code, 'is_me', true)
           from r where is_me),
    'top', coalesce((select jsonb_agg(jsonb_build_object('place', place,
            'score', score, 'points', points, 'provisional', provisional,
            'badge', badge, 'handle', handle, 'code', code, 'is_me', is_me)
            order by place, is_me desc, code)
           from (select * from r order by place, is_me desc, code limit 3) t), '[]'::jsonb)
  ) into v_out;
  return v_out;
end;
$$;

-- The caller's own days with every part (My Progress).
create or replace function public.points_my_days(p_from date, p_to date)
returns table (
  day date,
  points int,
  max_points int,
  eligible boolean,
  all_fard boolean,
  all_sunnah boolean,
  perfect boolean,
  fajr_takbir boolean,
  parts jsonb,
  final boolean
)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
begin
  if auth.uid() is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if p_from is null or p_to is null or p_to - p_from > 400 then
    raise exception 'invalid dates' using errcode = '22023';
  end if;
  return query
  select d.day, d.points, d.max_points, d.eligible, d.all_fard, d.all_sunnah,
    d.perfect, d.fajr_takbir, d.parts, d.final
  from public.points_days d
  where d.user_id = auth.uid() and d.day between p_from and p_to
  order by d.day;
end;
$$;

-- ---------------------------------------------------------------------------
-- Who may call what
-- ---------------------------------------------------------------------------

revoke all on function
  public.points_rules(),
  public.points_item_key(text, text, jsonb),
  public.points_category_key(text, text),
  public.points_score_day(jsonb, jsonb),
  public.points_week_start(date),
  public.points_today(),
  public.points_collect_day(uuid, date, text, timestamptz, timestamptz),
  public.points_refresh_user(uuid, date, date),
  public.points_refresh_recent(),
  public.points_badge(int),
  public.points_status_of(uuid, boolean),
  public.points_board_rows(uuid, text, date, date),
  public.points_status(text),
  public.points_join(text, text),
  public.points_set_mode(text),
  public.points_leave(),
  public.points_refresh_me(),
  public.points_board_page(text, date, date, int, int),
  public.points_board_summary(text, date, date),
  public.points_my_days(date, date)
from public, anon, authenticated;

grant execute on function
  public.points_status(text),
  public.points_join(text, text),
  public.points_set_mode(text),
  public.points_leave(),
  public.points_refresh_me(),
  public.points_board_page(text, date, date, int, int),
  public.points_board_summary(text, date, date),
  public.points_my_days(date, date)
to authenticated;

grant execute on function public.points_refresh_recent() to service_role;

commit;

-- A refresh every 15 minutes, when pg_cron is on (Dashboard -> Database ->
-- Extensions -> pg_cron). Without it, each member's own days still refresh
-- when they open their board; the others' totals then wait for them.
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('points-refresh', '*/15 * * * *',
      'select public.points_refresh_recent()');
  else
    raise notice 'pg_cron is off: points_refresh_recent() is not scheduled';
  end if;
end $$;

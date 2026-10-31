# সময় ব্যবস্থার পূর্ণ নকশা (time_system_design)

তারিখ: ২০২৬-১০-৩১। ব্যবহারকারী চারটা সিদ্ধান্তেই সুপারিশ মেনেছেন ("thik ache sob best")। এই file-টাই ধাপ ৩-এর (রুটিন + আমার দিন মেশানো) কাজের ভিত্তি; আগে `docs/notes/app_flow_plan.md` পড়ে নিতে হবে। ব্যবহারকারীর জন্য সহজ ভাষার সংস্করণ claude.ai doc "Amal Tracker: app-এর flow নতুন করে সাজানো"-এর "সময় ব্যবস্থা" tab-এ।

## ০. মূল নীতি

1. **প্রতিটা তথ্যের একটাই ঘর।** দরজা (যেখান থেকে বদলানো যায়) কয়েকটা হতে পারে, কিন্তু সবাই একই ঘরে লেখে, কোনো পাতা নিজের copy রাখে না।
2. **"কখন"-এর হিসাব এক জায়গায়** (সময়ের registry)। রুটিন পাতা, আমল পাতার সূর্যপথ, Home, রিমাইন্ডার, smart পরামর্শ সবাই সেটাই ব্যবহার করবে।
3. **তৈরি জিনিস code-এ, copy নয়।** তৈরি সময় (আর আগের মতো তৈরি বিভাগ) phone-এ row হিসেবে বানানো হয় না, তাই দুই phone মিলে duplicate হতে পারে না। ব্যবহারকারী বদলালে শুধু বদলটা row হয়, আর server (ব্যবহারকারী, key) মিলিয়ে একটাই রাখে।
4. **অগ্রগতি একবার।** একটা কাজের "হয়েছে" একটাই জায়গায় (জিনিসের log)। সময়ের অগ্রগতি তার ভেতরের জিনিস থেকে হিসাব হয়।
5. **পুরনো app ভাঙবে না।** তৈরি সময়ের নাম (`after_fajr` …) বদলাচ্ছে না।

## ১. ব্যবহারকারীর সিদ্ধান্ত (২০২৬-১০-৩১)

| প্রশ্ন | সিদ্ধান্ত |
|---|---|
| তৈরি সময়ের সীমা বদলানো যাবে? | হ্যাঁ (যেমন "ফজরের পর" সূর্যোদয় পর্যন্ত) |
| রুটিন পাতায় ফাঁকা তৈরি সময় দেখাবে? | না; শুধু যেগুলোতে কিছু আছে বা ব্যবহারকারী নিজে যোগ করেছেন। বাকিগুলো "নতুন সময়" sheet-এ |
| সময়ের রিমাইন্ডার আর জিনিসের রিমাইন্ডার? | দুটোই; সময়েরটা মূল, জিনিসেরটা চাইলে |
| নিজের সময় মুছলে ভেতরের জিনিস? | মুছবে না, "যেকোনো সময়"-এ যাবে; আগে জিজ্ঞেস করবে |

## ২. শব্দ

- **সময় (routine time):** দিনের একটা ভাগ, যার শুরু-শেষ আছে আর যার ভেতরে রুটিনের জিনিস থাকতে পারে।
- **তৈরি সময় (built-in):** app-এর ৮টা: `tahajjud`, `after_fajr`, `after_dhuhr`, `after_asr`, `after_maghrib`, `after_isha`, `before_sleep`, `friday`। ভেতরের নাম এখনকার `RoutineSlot` মান।
- **নিজের সময় (custom):** ব্যবহারকারীর বানানো, একটা `plan_blocks` row (এখনকার planner block)।
- **জিনিস (routine item):** `tracker_items`-এর একটা row: আমল, যিকির, পড়া, রিফ্লেকশন, দোয়া (section দিয়ে আলাদা; server-এ আলাদা table-এ যায়)।
- **সময়ের key (`RoutineTimeKey`):** একটা সময়ের স্থায়ী নাম, string: তৈরি সময়ের নাম (`after_fajr`), নয়তো `time:<plan_block remote id>`।

## ৩. Data: কোথায় কী থাকে

### ৩.১ সময়

| | কোথায় | নোট |
|---|---|---|
| তৈরি সময়ের পূর্বনির্ধারিত সীমা | code (`builtinRoutineTimes`, নিচে ৪.১) | সবার জন্য এক; row নয় |
| তৈরি সময়ের বদল বা "যোগ করা" | `plan_blocks` row, `builtin_key` = সেই নাম | নতুন column। (user, builtin_key) unique। `is_archived = true` মানে আবার "নিজে থেকে" অবস্থায় ফেরা (row মোছে না, পরে আবার যোগ করলে একই row ফিরে আসে) |
| নিজের সময় | `plan_blocks` row, `builtin_key` = null | এখনকার block; শিরোনাম, বিভাগ, শুরু-শেষ, দিন |
| ফাঁকা সময়ের দিনের অবস্থা | `block_day_statuses` | শুধু যে সময়ে কোনো জিনিস নেই |

তৈরি সময়ের row-তে `title` থাকে (NOT NULL), তবে app সেটা দেখায় না; নাম সবসময় অনুবাদ থেকে। row-এর `category` = `ibadah`।

### ৩.২ জিনিস কোন সময়ে

- একমাত্র ঘর: `tracker_items.routine_slot`, কমা দিয়ে key-এর তালিকা, যেমন `after_fajr,time:3f2a…`। ক্রম = যোগ করার ক্রম; প্রথমটা "মূল সময়" (আমল পাতার সূর্যপথে গোনার জন্য)।
- সময়ের ভেতরের ক্রম: `metadata_json.slot_sort_orders[<key>]` (এখনকার মতো, key এখন string)।
- যিকিরের সময়-ভিত্তিক লক্ষ্য: `metadata_json.slot_targets[<key>]` (এখনকার মতো)।
- যিকিরের সময়-ভিত্তিক গণনা: log-এর counts map `[<key>]` (এখনকার মতো)।
- নিয়ম: যে code `routine_slot` লেখে, সে **অচেনা key ফেলে দেবে না** (এখনকার `RoutineSlot.listFromValue` অচেনা মান বাদ দেয়; নতুন code সব key রাখবে)।

### ৩.৩ রিমাইন্ডার

| রিমাইন্ডার | target | নোট |
|---|---|---|
| নিজের সময়ের | `custom`, target id = block id | 1c-2-এ যা আছে |
| তৈরি সময়ের | `custom`, target id = `routine:<builtin_key>` | নতুন; শিরোনাম সময়ের নাম |
| জিনিসের | এখনকার মতো (`tracker_item` ইত্যাদি) | sheet খুললে আগে থেকে জিনিসের মূল সময়ের শুরু বসানো থাকবে |

সময় সরালে তার রিমাইন্ডার একই ব্যবধানে সরে (1c-2-এর `followBlockReminder` নিয়ম; তৈরি সময়ের বদলেও একই)।

## ৪. Registry: এক জায়গার হিসাব

### ৪.১ তৈরি সময়ের পূর্বনির্ধারিত সীমা

নামাজের জায়গা ২০ মিনিট ধরে (planner-এর `prayerSpotsFor`), যাতে কোনো সময় নামাজের সাথে না মেলে।

| key | শুরু | শেষ | দিন |
|---|---|---|---|
| `tahajjud` | ফজর −৬০ | ফজর −১০ | প্রতিদিন |
| `after_fajr` | ফজর +২০ | সূর্যোদয় | প্রতিদিন |
| `after_dhuhr` | যোহর +২০ | যোহর +৬০ | প্রতিদিন (শুক্রবারে জুমু'আর ৬০ মিনিটের পরে শুরু) |
| `after_asr` | আসর +২০ | মাগরিব −১০ | প্রতিদিন |
| `after_maghrib` | মাগরিব +২০ | এশা | প্রতিদিন |
| `after_isha` | এশা +২০ | এশা +৬০ | প্রতিদিন |
| `before_sleep` | ২২:০০ | ২২:৩০ | প্রতিদিন (ব্যবহারকারীর "ঘুম" নামের নিজের সময় থাকলে তার আগের ৩০ মিনিট: 3d-তে) |
| `friday` | সূর্যোদয় +৩০ | যোহর | শুধু শুক্রবার |

### ৪.২ Code-এর আকার

```
// lib/src/features/routine_times/domain/  (নতুন feature; day_planner-এর domain ব্যবহার করে)
class RoutineTimeKey { final String value; bool get isBuiltin; RoutineSlot? get builtin; String? get customRemoteId;
  static List<RoutineTimeKey> listFromValue(String?)   // সব key রাখে, ফাঁকা আর duplicate বাদ
  static String? joinValue(List<RoutineTimeKey>) }
class RoutineTime { RoutineTimeKey key; String? blockId; bool isBuiltin; bool pinned;
  String titleOrNull; String category; PlanTimePoint start, end; PlanRepeat repeat; }
List<RoutineTime> resolveRoutineTimes({builtinDefaults, overrideBlocks, customBlocks})
AmalTimeGroup groupOf(RoutineTime, PrayerMinutes)      // সূর্যপথ: শুরু কোন নামাজের সময়ে পড়ে
List<RoutineTime> timesAt(int minute, DayPlan)          // Home আর smart পরামর্শ: এখন কোন সময় চলছে
```

- `resolveRoutineTimes`: প্রতিটা তৈরি সময়ের জন্য override থাকলে (archived নয়) তার সীমা, না থাকলে code-এর সীমা; তারপর নিজের সময়গুলো।
- **দেখানোর নিয়ম (রুটিন পাতা):** তৈরি সময় দেখাবে যদি `pinned` (override আছে) অথবা ভেতরে অন্তত একটা জিনিস আছে। নিজের সময় সবসময়।
- `buildDayPlan` এখন `PlanBlockRule` নেয়; তৈরি সময়কেও `PlanBlockRule` বানিয়ে দেওয়া হবে (id = `builtin:<key>`, শুধু memory-তে), তাই timeline-এর হিসাব একটাই।
- যে পাঁচ জায়গায় এখন আলাদা নিয়ম আছে সেগুলো registry-তে যাবে: `my_day_screen._routineItemsFor`, `amal_time_group.dart` (slot → নামাজ), `smart_routine_slot_matcher.dart`, `routine_slot_picker_dialog`-এর তালিকা, `daily_amal_routine_selector`-এর তালিকা।

### ৪.৩ Providers

- `routineTimesProvider` (stream): plan_blocks + registry → `List<RoutineTime>`।
- `routineDayProvider(day)`: সেই দিনের timeline (নামাজ + সময় + ভেতরের জিনিস + অগ্রগতি)।
- `routineItemsByTimeProvider`: `Map<RoutineTimeKey, List<TrackerItem>>` (এখনকার `watchItemsByRoutineSlot`-এর বদলে, অচেনা key-ও রাখে)।

## ৫. লেখার পথ (একমাত্র API)

সব UI শুধু এগুলো ডাকবে; কোথাও সরাসরি `routine_slot` string বানানো চলবে না।

| কাজ | method | কী করে |
|---|---|---|
| জিনিসের সময় ঠিক করা | `TrackerRepository.setItemTimes(itemId, List<RoutineTimeKey>)` | পুরো তালিকা লেখে; বাদ পড়া key-এর `slot_sort_orders`/`slot_targets` সরায়; নতুন key-এ ক্রম শেষে বসায় |
| এক সময় থেকে আরেকে সরানো | `moveItemTime(itemId, from, to)` | বাকি key রাখে (এখনকার `moveTrackerItemRoutineSlot`-এর নতুন রূপ) |
| সময়ে যোগ / সরানো | `addItemToTime`, `removeItemFromTime` | |
| সময়ের ভেতরে ক্রম | `reorderTime(key, ids)` | |
| তৈরি সময় যোগ / সীমা বদল | `RoutineTimeRepository.pinBuiltin(key, {start, end, repeat})` | override row খোঁজে (archived হলেও), না পেলে বানায় |
| তৈরি সময় সরানো | `unpinBuiltin(key)` | override archived; ভেতরে জিনিস থাকলে UI আগে জিজ্ঞেস করে, তখন সময়টা নিজে থেকেই দেখাতে থাকবে |
| নিজের সময় বানানো/বদল | `saveCustomTime(...)` | এখনকার `saveBlock` |
| নিজের সময় মোছা | `deleteCustomTime(id)` | এক transaction-এ: সব জিনিস থেকে `time:<id>` সরায় (তাদের sort/target key সহ), সময়ের রিমাইন্ডার মোছে, block soft delete। গণনার পুরনো ইতিহাস থাকে |

এখনকার `RoutineSlot`-ভিত্তিক method-গুলো কিছুদিন থাকবে, ভেতরে নতুন method ডাকবে, যাতে সব জায়গা একসাথে বদলাতে না হয়।

## ৬. নিয়ম (দুবার বা ছড়ানো যেন না হয়)

1. **একটা জিনিস কোন দিনে:** দেখাবে যদি জিনিসটা সেই দিনের (জিনিসের নিজের schedule) **এবং** তার সময়টা সেই দিনে থাকে। আমল পাতা জিনিস-কেন্দ্রিক, তাই সেখানে জিনিসের দিন অনুযায়ী দেখায়, দল হয় মূল সময় ধরে।
2. **অগ্রগতি:** জিনিসওয়ালা সময়ের অগ্রগতি = ভেতরের জিনিসের অগ্রগতি (আমল টিক, যিকির লক্ষ্যের কত, পড়া log)। এমন সময়ে হয়েছে/আংশিক/বাদ বোতাম থাকবে না। ফাঁকা সময়ে থাকবে (`block_day_statuses`)। তৈরি সময়ের কখনো status row হয় না।
3. **এক জিনিস কয়েক সময়ে:** চলবে। রুটিন পাতায় প্রতিটা সময়ে দেখায় (যিকিরের গণনা সময়-ভিত্তিক); আমল পাতার মোট গণনায় একবারই।
4. **একই সময়ে দুটো সময় মিলে গেলে:** দুটোই timeline-এ দেখায়, পাশে সতর্কবার্তা (এখনকার overlap নিয়মের মতো); বন্ধ করা হয় না।
5. **নিজের সময় মুছলে:** জিনিস "যেকোনো সময়"-এ (অথবা তার অন্য সময়গুলোতে থেকে যায়)।
6. **পুরনো Play build:** `time:` key চেনে না, তাই সেই জিনিস তার রুটিনে দেখায় না; জিনিসের নিজের পাতায় ঠিক থাকে। পুরনো build কোনো জিনিসের সময় বদলালে `time:` key হারাতে পারে (তার code অচেনা মান বাদ দেয়); এটা মেনে নেওয়া হলো, নতুন release-এর পরে পুরনো build কমে যাবে।
7. **নতুন phone / restore:** তৈরি সময় code থেকে আসে, override আর নিজের সময় sync থেকে; কোনো seed নেই, তাই duplicate হয় না।

## ৭. Server: migration 0061

Live function definitions থেকে লিখতে হবে (0060-এর পরে নতুন CSV export; CRLF আগে normalize; local Postgres-এ পরীক্ষা; ব্যবহারকারীর অনুমতিতে SQL Editor-এ)।

1. **`routine_slot` যাচাই** (`sync_push_v1_phase9h_base`, `tracker_items`/`dhikr_items`/`reading_items`): নতুন helper `public.sync_routine_slot_valid(text)`: null বা ফাঁকা হলে ঠিক; নইলে কমা দিয়ে ভাঙা প্রতিটা অংশ হবে পুরনো ৭টা + `tahajjud` + `after_dhuhr`-এর একটা, নয়তো `^time:[0-9a-f-]{36}$`। এতে জুন থেকে চলা bug-ও ঠিক হয় (তাহাজ্জুদ, যোহরের পর, একাধিক সময় এখন ফিরে আসে); app ফিরে আসা জিনিস দিনে একবার আবার পাঠায়, তাই নিজে থেকেই sync হবে।
2. **`plan_blocks.builtin_key`:** `text null`, check (৮টা নামের একটা), unique index `(user_id, builtin_key) where builtin_key is not null`।
3. **`sync_push_planner_v1`** (0060-এ আমাদের নিজের function, পুরোটা নতুন করে লেখা যায়): allowlist-এ `builtin_key`, তার মান যাচাই, natural-key conflict (একই user-এর একই `builtin_key`-এর আরেকটা row থাকলে `natural_key_conflict` + server-এর row-এর id; `block_day_statuses`-এর মতো), `sync_natural_key_twin_id`-এ `plan_blocks` যোগ।
4. Pull আর bootstrap `to_jsonb(row)` ফেরত দেয়, তাই নতুন column নিজে থেকেই যায়; planner table schemaVersion ≥ 2-এর পেছনেই থাকে।

## ৮. App-এর বদল

- **DB schema 30:** `plan_blocks.builtin_key` (nullable) + local unique index `builtin_key` where not null। Migration test।
- **Sync:** `PlannerSyncMapper` (payload আর parse-এ `builtin_key`), conflict resolver-এ plan_blocks-এর natural key, `PlannerRemoteWriter`।
- **Registry আর API:** ৪ আর ৫ নম্বর অংশ।
- **UI (ধাপ অনুযায়ী, নিচে):** রুটিন পাতা (খসড়ার মতো), "নতুন সময়" sheet, সব "কখন" বাছাই (আমল, যিকির, পড়া, রিফ্লেকশন, দোয়া থেকে "রুটিনে যোগ", onboarding preset) একই component (`RoutineTimePicker`) ব্যবহার করবে, যেটা তৈরি সময় + নিজের সময় দেখায়।

## ৯. কাজের ধাপ

| ধাপ | Branch | কী | Test |
|---|---|---|---|
| 3a | `feat/routine-times-core` | `RoutineTimeKey`, registry, পাঁচ জায়গার নিয়ম registry-তে, লেখার API (অচেনা key রাখে), schema 30, sync mapper, migration 0061 (server fix সহ) | key parse/join, registry, দেখানোর নিয়ম, API-তে custom key টিকে থাকা, natural key, SQL test (local Postgres) |
| 3b | `feat/routine-merge` | নতুন রুটিন পাতা (নামাজ + সময় + জিনিস + নিয়ন্ত্রণ), "আমার দিন" পাতা ও "আরও"-র entry সরানো, পুরনো `/my-day` link রুটিনে, Home card registry থেকে | widget smoke, পুরনো link |
| 3c | `feat/routine-time-editing` | "নতুন সময়" sheet (তৈরি সময় যোগ/সীমা বদল, নিজের সময়), নিজের সময় মোছা (জিজ্ঞেস করে), `RoutineTimePicker` সব জায়গায়, সূর্যপথে নিজের সময় | delete-এর পরে জিনিস "যেকোনো সময়"-এ |
| 3d | `feat/routine-time-extras` | তৈরি সময়ের রিমাইন্ডার, জিনিসের রিমাইন্ডারে সময় আগে থেকে বসানো, template এক করা (রুটিন template + দিনের template), smart পরামর্শ registry-তে, before_sleep-কে ঘুমের সময়ের সাথে, পরিচিতি tour | |

প্রতিটা ধাপের পরে AAB; phone test-এর checklist CLAUDE.md-তে যোগ হবে।

## ১০. ঝুঁকি

- **`routine_slot` লেখার সব জায়গা খুঁজে বের করা:** `grep "routineSlot"` (৪০টার মতো file)। 3a-তে লেখার সব পথ নতুন API-তে আনতে হবে, নইলে কোনো পুরনো পথ `time:` key ফেলে দিতে পারে। Test দিয়ে ধরা।
- **Server-এর বদল:** live function থেকে না লিখলে পুরনো বদল মুছে যেতে পারে (0060-এর শিক্ষা)।
- **Intelligence table-গুলো** (`tracker_action_events`, `habit_insight_cache`, `smart_reminder_events`) `routine_slot` string রাখে, শুধু হিসাবের জন্য; `time:` key এলে ক্ষতি নেই, তবে smart নিয়ম 3d-তে registry-তে আনতে হবে।

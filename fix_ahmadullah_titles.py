import re
import json

file_path = "lib/src/core/database/seeds/dua_entry_seed.dart"

translations = {
    "Morning & evening dhikr #1 — Ayatul Kursi": "সকাল-সন্ধ্যার জিকির #১ — আয়াতুল কুরসি",
    "Morning & evening dhikr #2 — 3 Quls (Ikhlas, Falaq, Nas)": "সকাল-সন্ধ্যার জিকির #২ — তিন কুল (ইখলাস, ফালাক্ব, নাস)",
    "Morning & evening dhikr #3 — Hasbiyallahu la ilaha illa huwa": "সকাল-সন্ধ্যার জিকির #৩ — হাসবিয়াল্লাহু লা ইলাহা ইল্লা হুয়া",
    "Morning & evening dhikr #4 — Sayyidul Istighfar": "সকাল-সন্ধ্যার জিকির #৪ — সাইয়্যিদুল ইস্তিগফার",
    "Morning & evening dhikr #5 — Bismillahilladhi la yadurru": "সকাল-সন্ধ্যার জিকির #৫ — বিসমিল্লাহিল্লাজি লা ইয়াদুররু",
    "Morning & evening dhikr #6 — La ilaha illallahu... (Tahlil)": "সকাল-সন্ধ্যার জিকির #৬ — লা ইলাহা ইল্লাল্লাহু... (তাহলিল)",
    "Morning & evening dhikr #7 — Allahumma ajirni minan-nar": "সকাল-সন্ধ্যার জিকির #৭ — আল্লাহুম্মা আজিরনী মিনান-নার",
    "Morning & evening dhikr #8 — Allahumma inni as'alukal 'afwa": "সকাল-সন্ধ্যার জিকির #৮ — আল্লাহুম্মা ইন্নি আসআলুকাল আফওয়া",
    "Morning & evening dhikr #9 — Allahumma inni asbahtu ushhiduka": "সকাল-সন্ধ্যার জিকির #৯ — আল্লাহুম্মা ইন্নি আসবাহতু উশহিদুকা",
    "Morning & evening dhikr #10 — A'udhu bi kalimatillahit-tammat": "সকাল-সন্ধ্যার জিকির #১০ — আউযু বি-কালিমাতিল্লাহিত তাম্মাত",
    "Allahumma 'afini fi badani": "আল্লাহুম্মা আফিনি ফি বাদানি",
    "Asbahna wa asbahal mulku lillah": "আসবাহনা ওয়া আসবাহাল মুলকু লিল্লাহ",
    "Subhanallahi wa bihamdih": "সুবহানাল্লাহি ওয়া বিহামদিহ",
    "Morning & evening dhikr #14 — Allahumma fatiras-samawati": "সকাল-সন্ধ্যার জিকির #১৪ — আল্লাহুম্মা ফাতিরস-সামাওয়াতি",
    "Morning & evening dhikr #15 — Ya Hayyu Ya Qayyum": "সকাল-সন্ধ্যার জিকির #১৫ — ইয়া হাইয়্যু ইয়া কাইয়্যুম",
    "Morning & evening dhikr #16 — Allahumma ma asbaha bi min ni'matin": "সকাল-সন্ধ্যার জিকির #১৬ — আল্লাহুম্মা মা আসবাহা বি মিন নি'মাতিন",
    "Morning & evening dhikr #17 — Subhanallahi... 'adada khalqihi": "সকাল-সন্ধ্যার জিকির #১৭ — সুবহানাল্লাহি... আ'দাদা খালক্বিহী",
    "Morning & evening dhikr #18 — Allahumma inni as'aluka ilman nafi'an": "সকাল-সন্ধ্যার জিকির #১৮ — আল্লাহুম্মা ইন্নি আসআলুকা ইলমান নাফি'আন",
    "Morning & evening dhikr #19 — Asbahna 'ala fitratil Islam": "সকাল-সন্ধ্যার জিকির #১৯ — আসবাহনা 'আলা ফিতরাতুল ইসলাম",
    "Morning & evening dhikr #20 — Radhitu billahi rabba": "সকাল-সন্ধ্যার জিকির #২০ — রাদিতু বিল্লাহি রাব্বা",
    "Morning & evening dhikr #21 — Allahumma bika asbahna": "সকাল-সন্ধ্যার জিকির #২১ — আল্লাহুম্মা বিকা আসবাহনা",
    "Morning & evening dhikr #22 — Tasbih (Subhanallah, Alhamdulillah, Allahu Akbar)": "সকাল-সন্ধ্যার জিকির #২২ — তাসবিহ (সুবহানাল্লাহ, আলহামদুলিল্লাহ, আল্লাহু আকবর)"
}

with open(file_path, "r", encoding="utf-8") as f:
    content = f.read()

# We will match `_duaEntry( ... id: 'dua_ahmadullah_X', ... title: '...', ... now: now, )` 
# and inject `metadataJson: '...',` right after `title:` or replace the block.
# Since Dart syntax can be tricky with newlines, let's process line by line.

lines = content.split('\n')
new_lines = []
in_ahmadullah = False
current_title_lines = []
title_capturing = False

for i, line in enumerate(lines):
    new_lines.append(line)
    
    if "id: 'dua_ahmadullah_" in line:
        in_ahmadullah = True
    
    if in_ahmadullah and "title:" in line:
        title_capturing = True
        current_title_lines = [line]
        # check if it ends with a comma (single line title)
        if line.strip().endswith(','):
            title_capturing = False
            title_str = line.split("title:")[1].strip().strip("',")
            # handle escaped quotes
            title_str = title_str.replace("\\'", "'")
            
            bn_title = translations.get(title_str)
            if bn_title:
                meta = {"heading_bn": bn_title, "heading_en": title_str}
                meta_json = json.dumps(meta, ensure_ascii=False)
                # escape single quotes for dart string
                meta_json = meta_json.replace("'", "\\'")
                new_lines.append(f"        metadataJson: '{meta_json}',")
            in_ahmadullah = False
            
    elif in_ahmadullah and title_capturing:
        current_title_lines.append(line)
        if line.strip().endswith(','):
            title_capturing = False
            # joined title
            joined = " ".join([l.strip() for l in current_title_lines])
            title_str = joined.split("title:")[1].strip().strip("',")
            title_str = title_str.strip("'").replace("\\'", "'")
            
            bn_title = translations.get(title_str)
            if bn_title:
                meta = {"heading_bn": bn_title, "heading_en": title_str}
                meta_json = json.dumps(meta, ensure_ascii=False)
                meta_json = meta_json.replace("'", "\\'")
                new_lines.append(f"        metadataJson: '{meta_json}',")
            in_ahmadullah = False

with open(file_path, "w", encoding="utf-8") as f:
    f.write('\n'.join(new_lines))

print("Updated seed file.")

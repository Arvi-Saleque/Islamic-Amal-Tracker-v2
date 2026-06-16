import json
import re

seed_file = 'lib/src/core/database/seeds/dua_entry_seed.dart'
json_file = 'assets/fonts/arabic/indopak-nastaleeq.json/indopak-nastaleeq.json'

with open(json_file, 'r', encoding='utf-8') as f:
    indopak_data = json.load(f)

quran = {}
for entry in indopak_data.values():
    s = int(entry['surah'])
    a = int(entry['ayah'])
    w = int(entry['word'])
    t = entry['text']
    
    if s not in quran:
        quran[s] = {}
    if a not in quran[s]:
        quran[s][a] = {}
    quran[s][a][w] = t

def normalize(text):
    text = re.sub(r'[\u0610-\u061A\u064B-\u065F\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED]', '', text)
    text = re.sub(r'[أإآ]', 'ا', text)
    text = text.replace('ة', 'ه')
    text = re.sub(r'[يىئ]', 'ی', text)
    text = text.replace('ك', 'ک')
    text = text.replace('ؤ', 'و')
    text = re.sub(r'[ۖۗۘۙۚۛۜ۝۞۩۠ۡ]', '', text)
    text = text.replace('ٱ', 'ا')
    return text.strip()

def get_indopak_text(surah, ayah_start, ayah_end, uthmani_text, is_full_ayah):
    words = []
    for ayah in range(ayah_start, ayah_end + 1):
        if ayah in quran.get(surah, {}):
            ayah_words = [quran[surah][ayah][k] for k in sorted(quran[surah][ayah].keys())]
            
            if is_full_ayah or ayah_start != ayah_end:
                words.extend(ayah_words)
            else:
                uthmani_words = uthmani_text.split()
                uth_norm = [normalize(w) for w in uthmani_words]
                indo_norm = [normalize(w) for w in ayah_words]
                
                match_start = -1
                for i in range(len(indo_norm) - len(uth_norm) + 1):
                    match = True
                    for j in range(len(uth_norm)):
                        if indo_norm[i+j] != uth_norm[j]:
                            match = False
                            break
                    if match:
                        match_start = i
                        break
                
                if match_start != -1:
                    words.extend(ayah_words[match_start:match_start + len(uth_norm)])
                else:
                    print(f"Warning: Could not match partial ayah {surah}:{ayah}. Falling back to Uthmani.")
                    return uthmani_text
    
    res = " ".join(words)
    res = re.sub(r' (۝|ۖ|ۗ|ۚ|ۙ)', r'\1', res)
    return res

with open(seed_file, 'r', encoding='utf-8') as f:
    content = f.read()

def replacer(match):
    json_str = match.group(1)
    
    raw_json = json_str.replace(r'\"', '"').replace(r'\n', '\n')
    try:
        data = json.loads(raw_json)
        
        # Check both surah_no and surah_number
        s = data.get('surah_no') or data.get('surah_number')
        uthmani = data.get('arabic_uthmani') or data.get('arabic')
        
        if s is not None and uthmani is not None and 'ayah_start' in data and 'ayah_end' in data:
            a_start = data['ayah_start']
            a_end = data['ayah_end']
            is_full = data.get('is_full_ayah', False)
            
            indopak = get_indopak_text(s, a_start, a_end, uthmani, is_full)
            data['arabic_indopak'] = indopak
            
            new_json = json.dumps(data, ensure_ascii=False)
            new_json = new_json.replace('"', r'\"').replace('\n', r'\n')
            return f"r'''{new_json}'''"
    except Exception as e:
        print("Error parsing:", e)
    
    return match.group(0)

new_content = re.sub(r"r'''(\{.*?\})'''", replacer, content, flags=re.DOTALL)

with open(seed_file, 'w', encoding='utf-8') as f:
    f.write(new_content)

print("Done python script 2")

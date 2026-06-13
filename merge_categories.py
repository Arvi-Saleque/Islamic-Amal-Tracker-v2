import re
import json

file_path = "lib/src/core/database/seeds/dua_entry_seed.dart"

def categorize(cat_str):
    c = cat_str.lower()
    if any(k in c for k in ['forgive', 'tawbah', 'repent', 'istighfar']):
        return "Forgiveness & Repentance", "ক্ষমা ও তাওবা"
    if any(k in c for k in ['patience', 'hardship', 'trial', 'steadfast', 'relief', 'test', 'grief', 'difficulty', 'distress', 'sorrow']):
        return "Patience & Hardships", "ধৈর্য ও বিপদ-আপদ"
    if any(k in c for k in ['family', 'parent', 'child', 'offspring', 'marriage', 'spouse', 'descendant']):
        return "Family & Children", "পরিবার ও সন্তান"
    if any(k in c for k in ['jannah', 'akhirah', 'hellfire', 'resurrection', 'judgment', 'reward', 'paradise', 'hereafter', 'jahannam', 'fire']):
        return "Hereafter", "আখিরাত ও জান্নাত-জাহান্নাম"
    if any(k in c for k in ['protection', 'safety', 'refuge', 'enemy', 'shirk', 'devil', 'shaytan', 'corruption', 'evil', 'save', 'secur']):
        return "Protection & Safety", "নিরাপত্তা ও আশ্রয়"
    if any(k in c for k in ['rizq', 'wealth', 'success', 'provision', 'dunya', 'rich', 'poor', 'need']):
        return "Provision & Success", "রিজিক ও সফলতা"
    if any(k in c for k in ['guidance', 'knowledge', 'wisdom', 'light', 'truth', 'quran', 'revelation', 'insight']):
        return "Guidance & Knowledge", "হিদায়াত ও জ্ঞান"
    if any(k in c for k in ['mercy', 'compassion', 'grace', 'blessing', 'favor']):
        return "Allah's Mercy", "আল্লাহর রহমত"
    if any(k in c for k in ['gratitude', 'praise', 'tasbih', 'dhikr', 'alhamdulillah', 'thank', 'salawat', 'glor']):
        return "Praise & Gratitude", "প্রশংসা ও কৃতজ্ঞতা"
    if any(k in c for k in ['worship', 'prayer', 'zakah', 'charity', 'sujood', 'night', 'masjid', 'hajj', 'fast', 'ibadah', 'sacred']):
        return "Worship & Rituals", "ইবাদত ও আমল"
    if any(k in c for k in ['justice', 'oppress', 'humil', 'character', 'honest', 'integrity', 'conduct', 'right', 'purity', 'purif']):
        return "Justice & Morality", "ন্যায়বিচার ও আখলাক"
    if any(k in c for k in ['tawakkul', 'trust', 'reli', 'depend']):
        return "Trust in Allah", "তাওয়াক্কুল"
    if any(k in c for k in ['iman', 'faith', 'tawhid', 'ikhlas', 'submission', 'belief', 'islam', 'witness', 'surrender', 'sincer']):
        return "Faith & Belief", "ঈমান ও আকীদা"
    if any(k in c for k in ['righteous', 'good deed', 'ihsan', 'action', 'obedience', 'taqwa', 'piety']):
        return "Righteous Deeds", "নেক আমল"
    
    return "General Duas", "অন্যান্য দোয়া"

with open(file_path, "r", encoding="utf-8") as f:
    content = f.read()

# We will use regex to find all metadataJson string literals.
# Since Dart raw strings look like r'''{...}''', we can match that.
def replace_json(match):
    raw_str = match.group(1)
    try:
        data = json.loads(raw_str)
        if "category" in data:
            old_cat = data["category"]
            old_cat_bn = data.get("category_bn", "")
            
            new_cat_en, new_cat_bn = categorize(old_cat)
            
            # preserve old categories in search_tags
            if "search_tags_en" not in data:
                data["search_tags_en"] = []
            if "search_tags_bn" not in data:
                data["search_tags_bn"] = []
                
            # add words from old cat to tags
            words_en = [w.strip() for w in old_cat.replace('&', '').replace('and', '').split()]
            words_bn = [w.strip() for w in old_cat_bn.replace('ও', '').split()]
            
            data["search_tags_en"].extend([w for w in words_en if w not in data["search_tags_en"]])
            data["search_tags_bn"].extend([w for w in words_bn if w not in data["search_tags_bn"]])
            
            data["category"] = new_cat_en
            data["category_bn"] = new_cat_bn
            
            new_raw = json.dumps(data, ensure_ascii=False)
            return "r'''" + new_raw + "'''"
    except Exception as e:
        print("Error parsing JSON:", e)
        pass
    
    return match.group(0)

# Replace all r'''{...}'''
pattern = re.compile(r"r'''(\{.*?\})'''", re.DOTALL)
new_content = pattern.sub(replace_json, content)

# There is also one metadataJson: '{...}' that we just injected for Ahmadullah. 
# They don't have category in metadataJson though.

with open(file_path, "w", encoding="utf-8") as f:
    f.write(new_content)

print("Updated categories successfully.")

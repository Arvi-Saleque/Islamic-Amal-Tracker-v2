import json
import sys

def main():
    filename = sys.argv[1] if len(sys.argv) > 1 else 'new_duas_19.json'
    with open(filename, 'r', encoding='utf-8') as f:
        duas = json.load(f)

    dart_entries = []
    for dua in duas:
        # Generate id if missing
        if 'id' not in dua:
            surah_name = dua.get('surah_name_en', '').lower().replace('-', '')
            surah_name = surah_name.replace("'", "")
            surah_no = str(dua.get('surah_no', '')).zfill(3)
            ayah_start = str(dua.get('ayah_start', '')).zfill(3)
            # just some default id generation if they don't have it, but we also want it in the json
            dua_id = f"quranic_dua_{surah_name}_{surah_no}_{ayah_start}"
            # create a simple slug from heading_en
            slug = "".join(x for x in dua.get('heading_en', '').lower() if x.isalnum() or x == ' ').replace(' ', '_')
            if len(slug) > 20:
                slug = slug[:20].rstrip('_')
            dua['id'] = f"{dua_id}_{slug}"
            
        # Add book_id and index_id if missing
        if 'book_id' not in dua:
            dua['book_id'] = 'quranic_dua'
        if 'index_id' not in dua:
            dua['index_id'] = f"para_{str(dua.get('juz_no', '')).zfill(2)}_duas"

        # also generate reference_text_en if missing
        if 'reference_text_en' not in dua:
            dua['reference_text_en'] = dua.get('reference_text', '')

        # Generate raw metadata json
        # ensure ascii is False, and use separators to make it compact or indent it.
        metadata_json = json.dumps(dua, ensure_ascii=False)
        # Escape single quotes and dollar signs in the json string since it's going inside r'''...'''
        # Actually in raw string r'''...''', we don't need to escape quotes if it doesn't contain '''
        # But wait, the json might have quotes. In json it's double quotes `""`.
        
        entry = f"""      _quranicDuaEntryFromMetadataJson(
        metadataJson:
            r'''{metadata_json}''',
        now: now,
      ),"""
        dart_entries.append(entry)

    all_new_entries = "\n".join(dart_entries)

    with open('lib/src/core/database/seeds/dua_entry_seed.dart', 'r', encoding='utf-8') as f:
        content = f.read()

    target = "\n    ];\n\n    final uniqueEntries"
    replacement = f"\n{all_new_entries}\n    ];\n\n    final uniqueEntries"

    if target in content:
        new_content = content.replace(target, replacement)
        with open('lib/src/core/database/seeds/dua_entry_seed.dart', 'w', encoding='utf-8') as f:
            f.write(new_content)
        print(f"Successfully appended {len(duas)} new duas.")
    else:
        print("Target string not found in dua_entry_seed.dart")

if __name__ == '__main__':
    main()

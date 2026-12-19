Quran text and metadata from the Tanzil Project (https://tanzil.net):

- quran-uthmani.txt: Tanzil Uthmani, "Text (with aya numbers)", version
  1.1, verbatim with its notice at the end. Never edit it (Tanzil's terms);
  test/features/quran/quran_tanzil_text_test.dart checks its sha256.
- quran-data.xml: Tanzil Quran metadata, version 1.0, verbatim (surahs,
  juz, hizb quarters, manzils, rukus, the Madani mushaf's 604 pages,
  sajdas); test/features/quran/quran_tanzil_metadata_test.dart checks it.

- bn.bengali.txt: Muhiuddin Khan's Bangla translation from Tanzil
  (tanzil.net/trans, bn.bengali, last update 30 April 2011), verbatim
  with its notice; quran_translation_test.dart checks its sha256.
- bengali_zakaria.json: Dr. Abu Bakr Muhammad Zakaria's Bangla
  translation with footnotes from QuranEnc (bengali_zakaria, version
  1.1.1, downloads/sqlite/bengali_zakaria.zip). The SQLite rows (sura,
  aya, translation, footnotes) are copied as they are into JSON; only the
  file format changed (QuranEnc's terms allow that, not changes to the
  text). For a new version, rebuild it from the new SQLite file and
  update the hash in quran_translation_test.dart.

.gitattributes keeps git from changing their line endings.
This folder must exist because pubspec.yaml lists it as an asset folder.

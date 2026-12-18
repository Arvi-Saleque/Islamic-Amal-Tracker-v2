Quran text and metadata from the Tanzil Project (https://tanzil.net):

- quran-uthmani.txt: Tanzil Uthmani, "Text (with aya numbers)", version
  1.1, verbatim with its notice at the end. Never edit it (Tanzil's terms);
  test/features/quran/quran_tanzil_text_test.dart checks its sha256.
- quran-data.xml: Tanzil Quran metadata, version 1.0, verbatim (surahs,
  juz, hizb quarters, manzils, rukus, the Madani mushaf's 604 pages,
  sajdas); test/features/quran/quran_tanzil_metadata_test.dart checks it.

.gitattributes keeps git from changing their line endings.
This folder must exist because pubspec.yaml lists it as an asset folder.

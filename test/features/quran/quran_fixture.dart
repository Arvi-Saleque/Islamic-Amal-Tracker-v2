import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';

/// A tiny Quran in Tanzil's two formats, for parser, search and widget
/// tests (the real files are checked in quran_text_test.dart).
const fixtureBismillah = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';

const fixtureMetadataXml = '''<?xml version="1.0" encoding="utf-8" ?>
<!--
# Test copy. <sura index="99" ayas="1" start="0" /> inside a comment is ignored.
-->
<quran type="metadata" version="1.0">
  <suras alias="chapters">
    <sura index="1" ayas="3" start="0" name="الفاتحة" tname="Al-Faatiha" ename="The Opening" type="Meccan" order="5" rukus="1" />
    <sura index="2" ayas="4" start="3" name="البقرة" tname="Al-Baqara" ename="The Cow" type="Medinan" order="87" rukus="1" />
    <sura index="3" ayas="2" start="7" name="آل عمران" tname="Aal-i-Imraan" ename="The Family of Imraan" type="Medinan" order="89" rukus="1" />
  </suras>
  <juzs alias="parts">
    <juz index="1" sura="1" aya="1" />
    <juz index="2" sura="2" aya="3" />
  </juzs>
  <hizbs alias="groups">
    <quarter index="1" sura="1" aya="1" />
    <quarter index="2" sura="2" aya="2" />
  </hizbs>
  <manzils alias="stations">
    <manzil index="1" sura="1" aya="1" />
  </manzils>
  <rukus alias="sections">
    <ruku index="1" sura="1" aya="1" />
    <ruku index="2" sura="2" aya="1" />
    <ruku index="3" sura="3" aya="1" />
  </rukus>
  <pages>
    <page index="1" sura="1" aya="1" />
    <page index="2" sura="2" aya="1" />
    <page index="3" sura="3" aya="1" />
  </pages>
  <sajdas>
    <sajda index="1" sura="2" aya="4" type="recommended" />
  </sajdas>
</quran>
''';

const fixtureText =
    '''1|1|$fixtureBismillah
1|2|ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ
1|3|ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ
2|1|$fixtureBismillah الٓمٓ
2|2|ذَٰلِكَ ٱلْكِتَـٰبُ لَا رَيْبَ ۛ فِيهِ ۛ هُدًى لِّلْمُتَّقِينَ
2|3|ٱلَّذِينَ يُؤْمِنُونَ بِٱلْغَيْبِ
2|4|وَٱسْجُدُوا۟ ۩
3|1|$fixtureBismillah الٓمٓ
3|2|ٱللَّهُ لَآ إِلَـٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ

# PLEASE DO NOT REMOVE OR CHANGE THIS COPYRIGHT BLOCK
# Test notice line.
''';

QuranData fixtureQuran() =>
    buildQuranData((text: fixtureText, metadata: fixtureMetadataXml));

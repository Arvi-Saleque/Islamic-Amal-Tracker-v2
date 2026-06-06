import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/reflection/utils/gratitude_note_helper.dart';

void main() {
  group('GratitudeNoteHelper tests', () {
    test('parseNote returns empty map for null or empty input', () {
      expect(GratitudeNoteHelper.parseNote(null), isEmpty);
      expect(GratitudeNoteHelper.parseNote(''), isEmpty);
    });

    test('parseNote parses valid JSON correctly', () {
      final jsonStr =
          '{"privateNote":"Thank you","expressed":"Said Alhamd","reflection":"Felt peaceful"}';
      final result = GratitudeNoteHelper.parseNote(jsonStr);
      expect(result['privateNote'], 'Thank you');
      expect(result['expressed'], 'Said Alhamd');
      expect(result['reflection'], 'Felt peaceful');
    });

    test('parseNote falls back to privateNote for non-JSON text', () {
      final text = 'Just a normal plain note';
      final result = GratitudeNoteHelper.parseNote(text);
      expect(result['privateNote'], text);
      expect(result['expressed'], isNull);
    });

    test('encodeNote serializes fields correctly', () {
      final encoded = GratitudeNoteHelper.encodeNote(
        privateNote: 'Blessing detail',
        expressed: 'Expressed Shukr',
        reflection: 'Realized lesson',
      );
      expect(encoded, contains('"privateNote":"Blessing detail"'));
      expect(encoded, contains('"expressed":"Expressed Shukr"'));
      expect(encoded, contains('"reflection":"Realized lesson"'));
    });

    test('encodeNote saves space if only privateNote is provided', () {
      final encoded = GratitudeNoteHelper.encodeNote(
        privateNote: 'Only this note',
      );
      expect(encoded, 'Only this note');
    });

    test('extractDisplayNote returns privateNote or null', () {
      final jsonStr = '{"privateNote":"Thank you","expressed":"Alhamd"}';
      expect(GratitudeNoteHelper.extractDisplayNote(jsonStr), 'Thank you');
      expect(
        GratitudeNoteHelper.extractDisplayNote('Simple note'),
        'Simple note',
      );
      expect(GratitudeNoteHelper.extractDisplayNote(null), isNull);
    });

    test('hasAnySavedGratitudeDetail checks presence correctly', () {
      expect(
        GratitudeNoteHelper.hasAnySavedGratitudeDetail(
          '{"expressed":"Alhamd"}',
        ),
        isTrue,
      );
      expect(
        GratitudeNoteHelper.hasAnySavedGratitudeDetail('{"privateNote":""}'),
        isFalse,
      );
      expect(GratitudeNoteHelper.hasAnySavedGratitudeDetail(''), isFalse);
    });
  });
}

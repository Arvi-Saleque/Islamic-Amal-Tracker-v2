import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/supabase/supabase_config.dart';

void main() {
  group('C6 Enforcement: SupabaseConfig validation and fail-fast checks', () {
    const validUrl = 'https://abcdefghijklm.supabase.co';
    const validAnonKey =
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSJ9.validSignatureKey1234567890';

    group('isValidConfig', () {
      test('accepts valid production HTTPS url and 20+ char anon key', () {
        expect(
          SupabaseConfig.isValidConfig(
            url: validUrl,
            anonKey: validAnonKey,
            isRelease: true,
          ),
          isTrue,
        );
      });

      test(
        'accepts valid HTTP localhost in debug mode (isRelease = false)',
        () {
          expect(
            SupabaseConfig.isValidConfig(
              url: 'http://localhost:54321',
              anonKey: validAnonKey,
              isRelease: false,
            ),
            isTrue,
          );
        },
      );

      test('rejects HTTP in release mode (isRelease = true)', () {
        expect(
          SupabaseConfig.isValidConfig(
            url: 'http://my-insecure-supabase.com',
            anonKey: validAnonKey,
            isRelease: true,
          ),
          isFalse,
        );
      });

      test('rejects empty or whitespace-only URL', () {
        expect(
          SupabaseConfig.isValidConfig(url: '', anonKey: validAnonKey),
          isFalse,
        );
        expect(
          SupabaseConfig.isValidConfig(url: '   ', anonKey: validAnonKey),
          isFalse,
        );
      });

      test('rejects invalid URL formats', () {
        expect(
          SupabaseConfig.isValidConfig(url: 'not-a-url', anonKey: validAnonKey),
          isFalse,
        );
        expect(
          SupabaseConfig.isValidConfig(
            url: 'ftp://ftp.supabase.co',
            anonKey: validAnonKey,
          ),
          isFalse,
        );
      });

      test('rejects empty or whitespace-only anon key', () {
        expect(
          SupabaseConfig.isValidConfig(url: validUrl, anonKey: ''),
          isFalse,
        );
        expect(
          SupabaseConfig.isValidConfig(url: validUrl, anonKey: '    '),
          isFalse,
        );
      });

      test('rejects suspiciously short anon keys (< 20 characters)', () {
        expect(
          SupabaseConfig.isValidConfig(url: validUrl, anonKey: 'short_key_123'),
          isFalse,
        );
      });

      test('rejects placeholder anon keys', () {
        expect(
          SupabaseConfig.isValidConfig(
            url: validUrl,
            anonKey: 'your-anon-key-placeholder-string-here',
          ),
          isFalse,
        );
        expect(
          SupabaseConfig.isValidConfig(
            url: validUrl,
            anonKey: 'TODO:replace-with-real-supabase-key-12345',
          ),
          isFalse,
        );
        expect(
          SupabaseConfig.isValidConfig(
            url: validUrl,
            anonKey: 'dummy-anon-key-for-testing-purposes-123',
          ),
          isFalse,
        );
      });
    });

    group('getValidationErrors', () {
      test('returns specific error messages for missing fields', () {
        final errors = SupabaseConfig.getValidationErrors(
          url: '',
          anonKey: '',
          isRelease: true,
        );
        expect(errors, contains(contains('SUPABASE_URL is missing or empty')));
        expect(
          errors,
          contains(contains('SUPABASE_ANON_KEY is missing or empty')),
        );
      });

      test('returns scheme warning when HTTP is used in release', () {
        final errors = SupabaseConfig.getValidationErrors(
          url: 'http://test.supabase.co',
          anonKey: validAnonKey,
          isRelease: true,
        );
        expect(
          errors,
          contains(
            contains('SUPABASE_URL must use https:// in release builds'),
          ),
        );
      });

      test('returns empty list when all fields are valid', () {
        final errors = SupabaseConfig.getValidationErrors(
          url: validUrl,
          anonKey: validAnonKey,
          isRelease: true,
        );
        expect(errors, isEmpty);
      });
    });

    group('ensureValidForRelease', () {
      test(
        'does not throw when isRelease is false even if defines are empty',
        () {
          expect(
            () => SupabaseConfig.ensureValidForRelease(isRelease: false),
            returnsNormally,
          );
        },
      );

      test(
        'throws StateError when isRelease is true and environment defines are empty',
        () {
          // By default during testing, fromEnvironment returns empty default strings
          expect(
            () => SupabaseConfig.ensureValidForRelease(isRelease: true),
            throwsA(
              isA<StateError>().having(
                (e) => e.message,
                'message',
                contains('C6 Enforcement'),
              ),
            ),
          );
        },
      );
    });
  });
}

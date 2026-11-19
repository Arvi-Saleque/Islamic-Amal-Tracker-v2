import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('C6 Architecture Gate: Release Build Hardening', () {
    test(
      'android/app/build.gradle.kts never assigns debug signing to release build type',
      () {
        final gradleFile = File('android/app/build.gradle.kts');
        expect(
          gradleFile.existsSync(),
          isTrue,
          reason: 'android/app/build.gradle.kts must exist',
        );

        final content = gradleFile.readAsStringSync();
        // Ensure buildTypes release does not fallback to debug
        final releaseBlockMatch = RegExp(
          r'buildTypes\s*\{[\s\S]*?release\s*\{([\s\S]*?)\}',
        );
        final match = releaseBlockMatch.firstMatch(content);
        expect(
          match,
          isNotNull,
          reason: 'release block in buildTypes must be present',
        );

        final releaseBody = match!.group(1)!;
        expect(
          releaseBody.contains('signingConfigs.getByName("debug")'),
          isFalse,
          reason:
              'buildTypes.release must NEVER fall back to debug signingConfig',
        );
        expect(
          releaseBody.contains('signingConfigs.getByName("release")'),
          isTrue,
          reason: 'buildTypes.release must always use release signingConfig',
        );
      },
    );

    test(
      'android/app/build.gradle.kts includes taskGraph gate for release builds',
      () {
        final gradleFile = File('android/app/build.gradle.kts');
        final content = gradleFile.readAsStringSync();

        expect(
          content.contains('gradle.taskGraph.whenReady'),
          isTrue,
          reason:
              'build.gradle.kts must validate release signing at task execution time',
        );
        expect(
          content.contains('hasReleaseSigning'),
          isTrue,
          reason:
              'build.gradle.kts must check hasReleaseSigning before building release',
        );
        expect(
          content.contains('dart-defines'),
          isTrue,
          reason:
              'build.gradle.kts must verify dart-defines for release builds',
        );
      },
    );

    test('key.properties is not tracked by git', () {
      final gitignoreFile = File('.gitignore');
      expect(gitignoreFile.existsSync(), isTrue);
      final gitignoreContent = gitignoreFile.readAsStringSync();
      expect(
        gitignoreContent.contains('key.properties'),
        isTrue,
        reason: 'key.properties must be in .gitignore',
      );

      final gitResult = Process.runSync('git', [
        'ls-files',
        '--error-unmatch',
        'android/key.properties',
      ]);
      expect(
        gitResult.exitCode,
        isNot(0),
        reason: 'android/key.properties must not be tracked in git repository',
      );
    });

    test('lib/main.dart calls SupabaseConfig.ensureValidForRelease()', () {
      final mainFile = File('lib/main.dart');
      expect(mainFile.existsSync(), isTrue);

      final content = mainFile.readAsStringSync();
      expect(
        content.contains('SupabaseConfig.ensureValidForRelease()'),
        isTrue,
        reason: 'main.dart must enforce cloud configuration before runApp',
      );
      expect(
        content.contains('rethrow'),
        isTrue,
        reason:
            'main.dart must not swallow Supabase init exceptions in release mode',
      );
    });
  });
}

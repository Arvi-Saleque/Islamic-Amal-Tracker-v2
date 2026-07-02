import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/presentation/providers/prayer_mutation_controller.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Test helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Minimal sheet widget used by tests 4 & 5.
class _NoteSheet extends ConsumerWidget {
  const _NoteSheet({required this.onSavePressed, super.key});

  final Future<void> Function(BuildContext, WidgetRef) onSavePressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Note'),
        ElevatedButton(
          onPressed: () => onSavePressed(context, ref),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

void main() {
  // ---------------------------------------------------------------------------
  // Helper: build a minimal ProviderScope + MaterialApp so we have a
  // BuildContext that owns a ScaffoldMessenger.
  // ---------------------------------------------------------------------------
  Future<(BuildContext, PrayerMutationController)> setup(
    WidgetTester tester,
  ) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (ctx) {
                capturedContext = ctx;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final container = ProviderScope.containerOf(capturedContext);
    final notifier = container.read(prayerMutationControllerProvider.notifier);
    return (capturedContext, notifier);
  }

  // ---------------------------------------------------------------------------
  // 1. Returns true after success
  // ---------------------------------------------------------------------------
  testWidgets('runMutation returns true after a successful action', (
    tester,
  ) async {
    final (ctx, notifier) = await setup(tester);

    final result = await notifier.runMutation(
      context: ctx,
      key: 'test_key',
      action: () async {},
    );

    expect(result, isTrue);
  });

  // ---------------------------------------------------------------------------
  // 2. Returns false after an exception
  // ---------------------------------------------------------------------------
  testWidgets('runMutation returns false when the action throws', (
    tester,
  ) async {
    final (ctx, notifier) = await setup(tester);

    final result = await notifier.runMutation(
      context: ctx,
      key: 'test_key',
      action: () async => throw StateError('forced failure'),
    );

    expect(result, isFalse);
  });

  // ---------------------------------------------------------------------------
  // 3. Duplicate call returns false and does not execute a second write
  // ---------------------------------------------------------------------------
  testWidgets(
    'duplicate runMutation call returns false without a second write',
    (tester) async {
      final (ctx, notifier) = await setup(tester);

      var writeCount = 0;
      final firstDone = Completer<void>();

      // First call – stays in flight until firstDone is completed.
      final first = notifier.runMutation(
        context: ctx,
        key: 'shared_key',
        action: () async {
          writeCount++;
          await firstDone.future;
        },
      );

      // Give the event loop a tick so the first call acquires the lock.
      await tester.pump();

      // Second call while the first is still running.
      final second = await notifier.runMutation(
        context: ctx,
        key: 'shared_key',
        action: () async {
          writeCount++;
        },
      );

      // Complete the first.
      firstDone.complete();
      final firstResult = await first;

      expect(firstResult, isTrue);
      expect(second, isFalse);
      expect(writeCount, 1, reason: 'Only the first action should have run');
    },
  );

  // ---------------------------------------------------------------------------
  // 4. Failed note save keeps the bottom sheet open
  // ---------------------------------------------------------------------------
  testWidgets('failed note save keeps the bottom sheet open', (tester) async {
    var sheetClosed = false;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () async {
                  await showModalBottomSheet<void>(
                    context: ctx,
                    builder: (_) => _NoteSheet(
                      onSavePressed: (innerCtx, ref) async {
                        final saved = await ref
                            .read(prayerMutationControllerProvider.notifier)
                            .runMutation(
                              context: innerCtx,
                              key: 'note_key',
                              action: () async => throw StateError('db error'),
                            );
                        if (saved && innerCtx.mounted) {
                          Navigator.of(innerCtx).pop();
                          sheetClosed = true;
                        }
                      },
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(_NoteSheet), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Sheet must still be visible.
    expect(find.byType(_NoteSheet), findsOneWidget);
    expect(sheetClosed, isFalse);
  });

  // ---------------------------------------------------------------------------
  // 5. Successful note save closes the bottom sheet
  // ---------------------------------------------------------------------------
  testWidgets('successful note save closes the bottom sheet', (tester) async {
    var sheetClosed = false;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () async {
                  await showModalBottomSheet<void>(
                    context: ctx,
                    builder: (_) => _NoteSheet(
                      onSavePressed: (innerCtx, ref) async {
                        final saved = await ref
                            .read(prayerMutationControllerProvider.notifier)
                            .runMutation(
                              context: innerCtx,
                              key: 'note_key',
                              action: () async {}, // succeeds
                            );
                        if (saved && innerCtx.mounted) {
                          Navigator.of(innerCtx).pop();
                          sheetClosed = true;
                        }
                      },
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(_NoteSheet), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Sheet should be gone.
    expect(find.byType(_NoteSheet), findsNothing);
    expect(sheetClosed, isTrue);
  });
}

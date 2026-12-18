import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/reader/sequence_reader.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.fromPreset(AppThemePreset.iamLight),
  home: child,
);

void main() {
  testWidgets('swipe up goes to the next page, down to the one before', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        SequenceReader(
          itemCount: 3,
          title: 'T',
          positionLabel: (i) => '${i + 1}/3',
          pageBuilder: (_, i) => Center(child: Text('page $i')),
        ),
      ),
    );
    expect(find.text('page 0'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);

    await tester.fling(find.text('page 0'), const Offset(0, -400), 1500);
    await tester.pumpAndSettle();
    expect(find.text('page 1'), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);

    await tester.fling(find.text('page 1'), const Offset(0, 400), 1500);
    await tester.pumpAndSettle();
    expect(find.text('page 0'), findsOneWidget);
  });

  testWidgets('a tap moves on when tapToAdvance, then the finish page', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        SequenceReader(
          itemCount: 2,
          title: 'T',
          tapToAdvance: true,
          initialIndex: 1,
          pageBuilder: (_, i) => Center(child: Text('page $i')),
          finishBuilder: (_, nav) => Text('done ${nav.onFinish}'),
        ),
      ),
    );
    expect(find.text('page 1'), findsOneWidget);
    await tester.tap(find.text('page 1'));
    await tester.pumpAndSettle();
    expect(find.text('done true'), findsOneWidget);
  });

  testWidgets('a long page scrolls first, then pulling past its end moves on', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        SequenceReader(
          itemCount: 2,
          title: 'T',
          pageBuilder: (_, i) => SingleChildScrollView(
            child: Column(
              children: [
                Text('top $i'),
                const SizedBox(height: 3000),
                Text('end $i'),
              ],
            ),
          ),
        ),
      ),
    );
    // The first drag scrolls the long page, it does not change pages.
    await tester.drag(find.text('top 0'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('top 1'), findsNothing);

    // Scrolling on to its end and past it moves to the next page.
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -5000),
    );
    await tester.pumpAndSettle();
    expect(find.text('top 1'), findsOneWidget);
  });

  testWidgets('the bar arrows move and stop at the ends', (tester) async {
    await tester.pumpWidget(
      _app(
        SequenceReader(
          itemCount: 2,
          title: 'T',
          pageBuilder: (_, i) => Center(child: Text('page $i')),
          bottomBuilder: (_, nav) => SequenceReaderBar(
            nav: nav,
            axis: Axis.vertical,
            previousTooltip: 'prev',
            nextTooltip: 'next',
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('next'));
    await tester.pumpAndSettle();
    expect(find.text('page 1'), findsOneWidget);
    await tester.tap(find.byTooltip('prev'));
    await tester.pumpAndSettle();
    expect(find.text('page 0'), findsOneWidget);
  });
}

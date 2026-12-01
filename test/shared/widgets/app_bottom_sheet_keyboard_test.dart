import 'package:islamic_amal_tracker_v2/src/shared/widgets/layout/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// 2.3.7: opening the keyboard in any sheet closed it again at once, because
// the sheet's content was rebuilt when the bottom padding went to 0.
void main() {
  testWidgets('a text field in a sheet keeps its focus when the keyboard opens', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(bottom: 144); // 3-button bar
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const Padding(
                  padding: EdgeInsets.all(16),
                  child: TextField(key: Key('field')),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('field')));
    await tester.pump();

    final before = tester.state<EditableTextState>(find.byType(EditableText));
    expect(before.widget.focusNode.hasFocus, isTrue);

    // The keyboard opens: the bar's padding goes to 0, the inset grows.
    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();

    final after = tester.state<EditableTextState>(find.byType(EditableText));
    expect(identical(before, after), isTrue, reason: 'the text field was built again');
    expect(after.widget.focusNode.hasFocus, isTrue);
  });
}

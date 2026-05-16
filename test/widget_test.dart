import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/src/app/amal_tracker_app.dart';

void main() {
  testWidgets('shows the foundation app shell', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: AmalTrackerApp()));
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsWidgets);
    expect(find.text('Prayer'), findsOneWidget);
    expect(find.text('Amal'), findsOneWidget);
    expect(find.text('Foundation ready'), findsOneWidget);
  });
}

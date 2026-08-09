// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:tlaloc/main.dart';

void main() {
  testWidgets('App builds and shows welcome title',
      (WidgetTester tester) async {
    // Build the app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // The welcome screen should display the app title 'TLALOC'.
    expect(find.text('TLALOC'), findsOneWidget);

    // The 'SIGUIENTE' button should be present to continue to camera.
    expect(find.text('SIGUIENTE'), findsOneWidget);
  });
}

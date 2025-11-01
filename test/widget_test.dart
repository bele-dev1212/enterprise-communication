import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:enterprise_communication_pro/main.dart';

void main() {
  testWidgets('App launches and shows authentication screen', (
    WidgetTester tester,
  ) async {
    // Mock SharedPreferences for the test
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(prefs: prefs));

    // Verify that our app shows the loading indicator initially
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Wait for authentication check to complete
    await tester.pumpAndSettle();

    // Verify that the app shows login screen elements
    expect(find.text('Enterprise Connect'), findsOneWidget);
    expect(find.text('Secure business communication platform'), findsOneWidget);
  });

  testWidgets('App shows login options', (WidgetTester tester) async {
    // Mock SharedPreferences for the test
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // Build our app
    await tester.pumpWidget(MyApp(prefs: prefs));
    await tester.pumpAndSettle();

    // Verify login options are present
    expect(find.text('Continue with Email'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });
}

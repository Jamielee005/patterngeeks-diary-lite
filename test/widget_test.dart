// Smoke test for the diary app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:patterngeeks_diary_lite/main.dart';

void main() {
  testWidgets('Log sheet opens with category chips', (WidgetTester tester) async {
    // Storage reads shared_preferences on startup — start empty.
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const DiaryApp());
    // Let the initial async load of entries settle.
    await tester.pumpAndSettle();

    // Empty state is shown before anything is logged.
    expect(find.text('Nothing logged yet'), findsOneWidget);

    // Tapping the Log FAB opens the "Log Symptom / Note" sheet.
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Log'));
    await tester.pumpAndSettle();

    expect(find.text('Log Symptom / Note'), findsOneWidget);
    // The symptom-category chips are present.
    expect(find.widgetWithText(ChoiceChip, 'seizure'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'medication'), findsOneWidget);
  });
}

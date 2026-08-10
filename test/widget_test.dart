// Smoke tests for the wellness journal.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:patterngeeks_diary_lite/main.dart';
import 'package:patterngeeks_diary_lite/widgets/check_in_sheet.dart';

void main() {
  testWidgets('Empty journal invites a first check-in', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const JournalApp());
    await tester.pumpAndSettle();

    expect(find.text('Your journal is quiet'), findsOneWidget);
    expect(find.text('Add your first check-in'), findsOneWidget);
  });

  testWidgets('Check-in sheet opens with kind picker and event categories',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const JournalApp());
    await tester.pumpAndSettle();

    // Open the composer via the Check in FAB.
    await tester.tap(find.text('Check in'));
    await tester.pumpAndSettle();

    expect(find.byType(CheckInSheet), findsOneWidget);
    // Kind picker present.
    expect(find.text('Sleep'), findsWidgets);
    expect(find.text('Feeling'), findsWidgets);
    // Default kind is "Moment" (event) — its category chips are shown.
    expect(find.text('seizure'), findsOneWidget);
    expect(find.text('fever'), findsOneWidget);
  });
}

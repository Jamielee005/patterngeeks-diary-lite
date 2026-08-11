// Accessibility is a promise, so it's worth asserting mechanically: the
// check-in composer should meet the platform tap-target and text-contrast
// guidelines on the controls a person actually touches.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:patterngeeks_diary_lite/main.dart';

/// Use a realistic phone canvas so floating elements (e.g. the FAB) don't get
/// jammed over list content the way they do in the default 800x600 test window
/// — otherwise the contrast sampler reads FAB pixels behind unrelated text.
void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _openComposer(WidgetTester tester) async {
  await tester.pumpWidget(const JournalApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Check in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('composer meets tap-target and contrast guidelines',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final handle = tester.ensureSemantics();

    await _openComposer(tester);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    handle.dispose();
  });

  testWidgets('journal with entries meets tap-target and contrast guidelines',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'journal_entries_v1':
          '[{"id":"1","kind":"feeling","occurredAt":"2026-08-10T09:00:00.000",'
          '"note":"","mood":4,"energy":3},'
          '{"id":"2","kind":"sleep","occurredAt":"2026-08-09T23:00:00.000",'
          '"note":"","sleepHours":7.5}]',
    });
    _usePhoneViewport(tester);
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(const JournalApp());
    await tester.pumpAndSettle();

    // The greeting is present — we're on the populated timeline, not the
    // empty state.
    expect(find.textContaining('check-in'), findsWidgets);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    handle.dispose();
  });

  testWidgets('feeling controls meet tap-target guidelines', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final handle = tester.ensureSemantics();

    await _openComposer(tester);
    // Switch to the Feeling kind, where the smallest controls (mood faces and
    // energy bars) live.
    await tester.tap(find.text('Feeling').first);
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));

    handle.dispose();
  });
}

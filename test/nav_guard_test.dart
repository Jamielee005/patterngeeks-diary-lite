// A fast double-tap on a navigation trigger (the FAB, search, calendar,
// export) must not stack two routes/sheets — see EntryActions.guardNav.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:patterngeeks_diary_lite/main.dart';
import 'package:patterngeeks_diary_lite/models/journal_entry.dart';
import 'package:patterngeeks_diary_lite/services/check_in_prefs.dart';
import 'package:patterngeeks_diary_lite/services/journal_store.dart';
import 'package:patterngeeks_diary_lite/widgets/check_in_sheet.dart';
import 'package:patterngeeks_diary_lite/widgets/entry_actions.dart';

void main() {
  testWidgets('double-tapping the check-in FAB only opens one sheet',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const JournalApp());
    await tester.pumpAndSettle();

    // Two taps back-to-back, with no settle in between — the second tap
    // lands while the first navigation is still in flight.
    await tester.tap(find.text('Check in'));
    await tester.tap(find.text('Check in'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byType(CheckInSheet), findsOneWidget);
  });

  testWidgets(
      'guardNav ignores a second call while the first is still in flight',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _GuardHarness()));

    final state = tester.state<_GuardHarnessState>(find.byType(_GuardHarness));

    // The first call blocks on a Completer under our control (no timers, so
    // nothing depends on the test's fake clock). The second call, made
    // before the first resolves, is exactly what a fast double-tap produces
    // at the call-site level.
    final first = state.runGuarded();
    final second = state.runGuarded();
    state.releaseGate();
    await Future.wait([first, second]);

    expect(state.runCount, 1);

    // The guard releases once the first action completes, so a later,
    // non-overlapping call still goes through normally.
    state.resetGate();
    final third = state.runGuarded();
    state.releaseGate();
    await third;
    expect(state.runCount, 2);
  });
}

class _GuardHarness extends StatefulWidget {
  const _GuardHarness();
  @override
  State<_GuardHarness> createState() => _GuardHarnessState();
}

class _GuardHarnessState extends State<_GuardHarness> with EntryActions {
  @override
  final JournalStore store = JournalStore();
  @override
  final CheckInPrefs prefs = CheckInPrefs();
  @override
  void onEntriesChanged(List<JournalEntry> entries) {}

  int runCount = 0;
  Completer<void> _gate = Completer<void>();

  void releaseGate() => _gate.complete();
  void resetGate() => _gate = Completer<void>();

  Future<void> runGuarded() => guardNav(() async {
        await _gate.future;
        runCount++;
      });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

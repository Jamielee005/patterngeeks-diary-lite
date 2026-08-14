// EntryActions must never leave the user wondering whether something saved:
// a store failure on edit/delete/undo should surface a clear message and
// leave the entry list unchanged, not fail silently or crash.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:patterngeeks_diary_lite/models/entry_kind.dart';
import 'package:patterngeeks_diary_lite/models/journal_entry.dart';
import 'package:patterngeeks_diary_lite/services/check_in_prefs.dart';
import 'package:patterngeeks_diary_lite/services/journal_store.dart';
import 'package:patterngeeks_diary_lite/theme/app_theme.dart';
import 'package:patterngeeks_diary_lite/widgets/entry_actions.dart';

class _ThrowingStore extends JournalStore {
  @override
  Future<List<JournalEntry>> delete(String id) => throw Exception('disk full');
}

class _Harness extends StatefulWidget {
  const _Harness({super.key, required this.entry});
  final JournalEntry entry;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> with EntryActions {
  @override
  final JournalStore store = _ThrowingStore();
  @override
  final CheckInPrefs prefs = CheckInPrefs();

  bool changedCalled = false;

  @override
  void onEntriesChanged(List<JournalEntry> entries) {
    changedCalled = true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ElevatedButton(
        onPressed: () => deleteEntry(widget.entry),
        child: const Text('Delete'),
      ),
    );
  }
}

void main() {
  testWidgets('a failed delete shows a clear message and leaves state untouched',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final entry = JournalEntry(
      id: 'x',
      kind: EntryKind.note,
      occurredAt: DateTime(2026, 8, 10),
      note: 'hi',
    );

    final key = GlobalKey<_HarnessState>();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: _Harness(key: key, entry: entry),
    ));

    await tester.tap(find.text('Delete'));
    await tester.pump(); // let the failed future resolve
    await tester.pump(); // let the SnackBar animate in

    expect(find.text("Couldn't delete. Please try again."), findsOneWidget);
    expect(key.currentState!.changedCalled, isFalse);
  });
}

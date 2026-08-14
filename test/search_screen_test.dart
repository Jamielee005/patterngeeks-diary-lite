// Search results render lazily so a broad query against a large diary never
// builds thousands of off-screen widgets up front (see _LazyResults in
// search_screen.dart).

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:patterngeeks_diary_lite/models/entry_kind.dart';
import 'package:patterngeeks_diary_lite/models/journal_entry.dart';
import 'package:patterngeeks_diary_lite/screens/search_screen.dart';
import 'package:patterngeeks_diary_lite/services/check_in_prefs.dart';
import 'package:patterngeeks_diary_lite/services/journal_store.dart';
import 'package:patterngeeks_diary_lite/theme/app_theme.dart';
import 'package:patterngeeks_diary_lite/widgets/entry_tile.dart';

List<JournalEntry> _manyMatchingEntries(int count) {
  final base = DateTime(2026, 1, 1);
  return List.generate(count, (i) {
    return JournalEntry(
      id: 'e$i',
      kind: EntryKind.note,
      occurredAt: base.add(Duration(days: i)),
      note: 'searchable note $i',
    );
  });
}

Future<void> _pumpSearch(WidgetTester tester, List<JournalEntry> seed) async {
  SharedPreferences.setMockInitialValues({
    'journal_entries_v1': jsonEncode(seed.map((e) => e.toJson()).toList()),
  });

  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    home: SearchScreen(store: JournalStore(), prefs: CheckInPrefs()),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a broad match over many entries only builds the visible tiles',
      (tester) async {
    const total = 300;
    await _pumpSearch(tester, _manyMatchingEntries(total));

    await tester.enterText(find.byType(TextField), 'searchable');
    await tester.pump();

    expect(find.text('$total results'), findsOneWidget);

    // With a lazy ListView.builder, only the tiles near the (fixed-size test)
    // viewport exist — nowhere near all 300. Before the lazy-rendering fix,
    // every matching entry was built into a plain Column up front.
    final built = tester.widgetList(find.byType(EntryTile)).length;
    expect(built, lessThan(total));
    expect(built, greaterThan(0));
  });

  testWidgets('tapping a result opens its detail sheet', (tester) async {
    final entries = [
      JournalEntry(
        id: 'a',
        kind: EntryKind.note,
        occurredAt: DateTime(2026, 8, 10),
        note: 'a note about headaches',
      ),
    ];
    await _pumpSearch(tester, entries);

    await tester.enterText(find.byType(TextField), 'headaches');
    await tester.pumpAndSettle();

    expect(find.byType(EntryTile), findsOneWidget);
    await tester.tap(find.byType(EntryTile));
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });
}

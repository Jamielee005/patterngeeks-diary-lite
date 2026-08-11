// The store must survive a corrupt blob (no crash-loop for real users) and
// support the undo path (delete then re-add restores the entry).

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:patterngeeks_diary_lite/models/entry_kind.dart';
import 'package:patterngeeks_diary_lite/models/journal_entry.dart';
import 'package:patterngeeks_diary_lite/services/journal_store.dart';

JournalEntry _note(String id, DateTime when) =>
    JournalEntry(id: id, kind: EntryKind.note, occurredAt: when, note: 'hi');

void main() {
  test('a corrupt store does not crash and starts clean', () async {
    SharedPreferences.setMockInitialValues({
      'journal_entries_v1': '{ this is not valid json ]',
    });
    final store = JournalStore();
    final entries = await store.load();

    expect(entries, isEmpty);
    expect(store.lastLoadRecovered, isTrue);

    // The unreadable blob is quarantined, never destroyed.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('journal_entries_v1_corrupt'), isNotNull);

    // And the store is writable again afterwards.
    final after = await store.add(_note('a', DateTime(2026, 8, 10)));
    expect(after, hasLength(1));
  });

  test('delete then re-add restores the entry (undo)', () async {
    SharedPreferences.setMockInitialValues({});
    final store = JournalStore();
    final e = _note('x', DateTime(2026, 8, 10, 9));
    await store.add(e);

    final afterDelete = await store.delete('x');
    expect(afterDelete, isEmpty);

    final afterUndo = await store.add(e);
    expect(afterUndo.map((x) => x.id), contains('x'));
  });

  test('entries come back newest-first regardless of insert order', () async {
    SharedPreferences.setMockInitialValues({});
    final store = JournalStore();
    await store.add(_note('old', DateTime(2026, 8, 1)));
    await store.add(_note('new', DateTime(2026, 8, 9)));
    final result = await store.add(_note('mid', DateTime(2026, 8, 5)));
    expect(result.map((e) => e.id).toList(), ['new', 'mid', 'old']);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:patterngeeks_diary_lite/models/entry_kind.dart';
import 'package:patterngeeks_diary_lite/models/entry_search.dart';
import 'package:patterngeeks_diary_lite/models/journal_entry.dart';

JournalEntry _e(String id, EntryKind kind,
        {String note = '', String? category, int? mood, bool? medTaken, String? medName}) =>
    JournalEntry(
      id: id,
      kind: kind,
      occurredAt: DateTime(2026, 8, 10),
      note: note,
      category: category,
      mood: mood,
      medTaken: medTaken,
      medName: medName,
    );

void main() {
  final entries = [
    _e('1', EntryKind.event, category: 'headache', note: 'behind the eyes'),
    _e('2', EntryKind.feeling, mood: 4, note: 'good walk'),
    _e('3', EntryKind.medication, medTaken: false, medName: 'Keppra'),
    _e('4', EntryKind.note, note: 'called the clinic'),
  ];

  test('empty query returns everything unchanged', () {
    expect(searchEntries(entries, ''), hasLength(4));
    expect(searchEntries(entries, '   '), hasLength(4));
  });

  test('matches note text case-insensitively', () {
    final r = searchEntries(entries, 'EYES');
    expect(r.map((e) => e.id), ['1']);
  });

  test('matches category, mood label, and medication name', () {
    expect(searchEntries(entries, 'headache').map((e) => e.id), ['1']);
    expect(searchEntries(entries, 'good').map((e) => e.id), ['2']);
    expect(searchEntries(entries, 'keppra').map((e) => e.id), ['3']);
  });

  test('a missed dose is findable by "missed"', () {
    expect(searchEntries(entries, 'missed').map((e) => e.id), ['3']);
  });

  test('multiple terms are ANDed', () {
    expect(searchEntries(entries, 'called clinic').map((e) => e.id), ['4']);
    expect(searchEntries(entries, 'headache walk'), isEmpty);
  });
}

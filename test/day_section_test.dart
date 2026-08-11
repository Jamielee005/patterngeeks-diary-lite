import 'package:flutter_test/flutter_test.dart';
import 'package:patterngeeks_diary_lite/models/day_section.dart';
import 'package:patterngeeks_diary_lite/models/entry_kind.dart';
import 'package:patterngeeks_diary_lite/models/journal_entry.dart';

JournalEntry _e(String id, DateTime when) =>
    JournalEntry(id: id, kind: EntryKind.note, occurredAt: when, note: id);

void main() {
  test('groups a newest-first list into per-day sections, order preserved', () {
    final entries = [
      _e('a', DateTime(2026, 8, 10, 20)),
      _e('b', DateTime(2026, 8, 10, 8)),
      _e('c', DateTime(2026, 8, 9, 22)),
    ];
    final sections = groupEntriesByDay(entries);
    expect(sections, hasLength(2));
    expect(sections[0].day, DateTime(2026, 8, 10));
    expect(sections[0].entries.map((e) => e.id), ['a', 'b']);
    expect(sections[1].entries.map((e) => e.id), ['c']);
  });

  test('empty input yields no sections', () {
    expect(groupEntriesByDay(const []), isEmpty);
  });

  test('dayLabel is relative to the given now', () {
    final now = DateTime(2026, 8, 10, 12);
    expect(dayLabel(DateTime(2026, 8, 10), now: now), 'Today');
    expect(dayLabel(DateTime(2026, 8, 9), now: now), 'Yesterday');
    expect(dayLabel(DateTime(2026, 8, 4), now: now), 'Tuesday, Aug 4');
  });
}

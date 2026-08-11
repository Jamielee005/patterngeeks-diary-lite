// The weekly summary is the one place the app aggregates data, so its honesty
// matters most: every number must be a plain count or average of what the user
// entered, and nothing outside the seven-day window may leak in.

import 'package:flutter_test/flutter_test.dart';
import 'package:patterngeeks_diary_lite/models/entry_kind.dart';
import 'package:patterngeeks_diary_lite/models/journal_entry.dart';
import 'package:patterngeeks_diary_lite/models/week_summary.dart';

JournalEntry _entry(EntryKind kind, DateTime when,
    {String? category, int? mood, double? sleepHours, bool? medTaken}) {
  return JournalEntry(
    id: when.toIso8601String() + kind.id,
    kind: kind,
    occurredAt: when,
    category: category,
    mood: mood,
    sleepHours: sleepHours,
    medTaken: medTaken,
  );
}

void main() {
  final ref = DateTime(2026, 8, 10, 12); // a fixed "today" — pure, no clock

  test('empty history yields an empty summary', () {
    final s = WeekSummary.forWeekEnding(const [], ref);
    expect(s.isEmpty, isTrue);
    expect(s.totalCheckIns, 0);
    expect(s.averageSleepHours, isNull);
    expect(s.topMood, isNull);
  });

  test('counts only entries inside the seven-day window', () {
    final entries = [
      _entry(EntryKind.event, ref, category: 'headache'),
      _entry(EntryKind.event, ref.subtract(const Duration(days: 6))), // in
      _entry(EntryKind.event, ref.subtract(const Duration(days: 7))), // out
      _entry(EntryKind.event, ref.add(const Duration(days: 1))), // future, out
    ];
    final s = WeekSummary.forWeekEnding(entries, ref);
    expect(s.totalCheckIns, 2);
    expect(s.eventCount, 2);
  });

  test('average sleep is the mean of entered hours, nothing invented', () {
    final entries = [
      _entry(EntryKind.sleep, ref, sleepHours: 8),
      _entry(EntryKind.sleep, ref.subtract(const Duration(days: 1)), sleepHours: 7),
      _entry(EntryKind.sleep, ref.subtract(const Duration(days: 2))), // no hours
    ];
    final s = WeekSummary.forWeekEnding(entries, ref);
    expect(s.nightsSleepLogged, 2); // the hour-less night is not counted
    expect(s.averageSleepHours, 7.5);
  });

  test('top mood is the most frequently chosen value', () {
    final entries = [
      _entry(EntryKind.feeling, ref, mood: 4),
      _entry(EntryKind.feeling, ref.subtract(const Duration(days: 1)), mood: 4),
      _entry(EntryKind.feeling, ref.subtract(const Duration(days: 2)), mood: 2),
    ];
    final s = WeekSummary.forWeekEnding(entries, ref);
    expect(s.feelingCount, 3);
    expect(s.topMood, 4);
  });

  test('distinct days logged is capped by the calendar, not entry count', () {
    final entries = [
      _entry(EntryKind.note, ref),
      _entry(EntryKind.event, ref), // same day
      _entry(EntryKind.feeling, ref.subtract(const Duration(days: 3)), mood: 3),
    ];
    final s = WeekSummary.forWeekEnding(entries, ref);
    expect(s.totalCheckIns, 3);
    expect(s.daysLogged, 2);
  });

  test('missed medication is tallied separately from taken', () {
    final entries = [
      _entry(EntryKind.medication, ref, medTaken: true),
      _entry(EntryKind.medication, ref.subtract(const Duration(days: 1)), medTaken: false),
    ];
    final s = WeekSummary.forWeekEnding(entries, ref);
    expect(s.medsTaken, 1);
    expect(s.medsMissed, 1);
  });
}

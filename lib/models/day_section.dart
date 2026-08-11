import 'package:intl/intl.dart';
import 'journal_entry.dart';

/// A run of entries that share one calendar day, in newest-first order — the
/// unit the timeline, search results, and calendar day-view all render.
class DaySection {
  const DaySection({required this.day, required this.entries});

  /// Midnight of the day these entries belong to.
  final DateTime day;
  final List<JournalEntry> entries;
}

/// Groups a newest-first entry list into per-day sections, preserving order.
/// Pure and side-effect free so every surface groups identically and it stays
/// trivial to test.
List<DaySection> groupEntriesByDay(List<JournalEntry> entries) {
  final sections = <DaySection>[];
  DateTime? current;
  List<JournalEntry> bucket = [];

  void flush() {
    if (bucket.isEmpty) return;
    sections.add(DaySection(day: current!, entries: bucket));
  }

  for (final e in entries) {
    final day = DateTime(e.occurredAt.year, e.occurredAt.month, e.occurredAt.day);
    if (current == null || day != current) {
      flush();
      bucket = [];
      current = day;
    }
    bucket.add(e);
  }
  flush();
  return sections;
}

/// Human day label relative to [now] (defaults to today): "Today",
/// "Yesterday", else e.g. "Monday, Aug 4".
String dayLabel(DateTime day, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final d = DateTime(day.year, day.month, day.day);
  final today = DateTime(ref.year, ref.month, ref.day);
  final diff = today.difference(d).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return DateFormat('EEEE, MMM d').format(day);
}

import 'entry_kind.dart';
import 'journal_entry.dart';

/// The text an entry can be found by — everything the user typed or chose,
/// flattened into one lowercase haystack.
String searchableText(JournalEntry e) {
  final parts = <String>[
    e.kind.label,
    e.displayTitle,
    e.note,
    if (e.category != null) e.category!,
    if (e.medName != null) e.medName!,
    if (e.mood != null) moodLabel(e.mood!),
    if (e.energy != null) energyLabel(e.energy!),
    if (e.kind == EntryKind.sleep && e.sleepDisrupted) 'routine disrupted',
    if (e.medTaken == false) 'missed',
  ];
  return parts.join(' ').toLowerCase();
}

/// Filters [entries] to those matching [query]. Whitespace-separated terms are
/// ANDed, so "sleep disrupted" narrows rather than widens. An empty query
/// returns the list unchanged. Order is preserved (callers pass newest-first).
List<JournalEntry> searchEntries(List<JournalEntry> entries, String query) {
  final terms = query.toLowerCase().trim().split(RegExp(r'\s+'))
    ..removeWhere((t) => t.isEmpty);
  if (terms.isEmpty) return entries;
  return entries.where((e) {
    final hay = searchableText(e);
    return terms.every(hay.contains);
  }).toList();
}

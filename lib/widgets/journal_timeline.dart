import 'package:flutter/material.dart';

import '../models/day_section.dart';
import '../models/journal_entry.dart';
import '../theme/app_tokens.dart';
import 'entry_tile.dart';
import 'ui.dart';

/// Renders entries as the connected, day-grouped timeline used across the app,
/// as a plain [Column] for bounded contexts (search results, a single day).
///
/// The main journal screen keeps its own lazy `ListView.builder` for scale;
/// this shares the *grouping and look* via [groupEntriesByDay] so the timeline
/// reads identically wherever it appears.
class JournalTimeline extends StatelessWidget {
  const JournalTimeline({
    super.key,
    required this.entries,
    required this.onTap,
    this.showDayHeaders = true,
  });

  final List<JournalEntry> entries;
  final ValueChanged<JournalEntry> onTap;
  final bool showDayHeaders;

  @override
  Widget build(BuildContext context) {
    final sections = groupEntriesByDay(entries);
    final children = <Widget>[];

    for (final section in sections) {
      if (showDayHeaders) {
        children.add(Padding(
          padding: const EdgeInsets.only(left: space4, bottom: space12),
          child: SectionLabel(dayLabel(section.day)),
        ));
      }
      for (int i = 0; i < section.entries.length; i++) {
        children.add(EntryTile(
          entry: section.entries[i],
          isFirst: i == 0,
          isLast: i == section.entries.length - 1,
          onTap: () => onTap(section.entries[i]),
        ));
      }
      children.add(const SizedBox(height: space16));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

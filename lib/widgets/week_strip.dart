import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/journal_entry.dart';
import '../theme/app_tokens.dart';

/// A quiet seven-day ribbon showing which of the last seven days have entries.
/// Deliberately presence-only — a filled dot means "you logged something that
/// day," nothing more. No streaks, scores, or inferred patterns.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.entries});

  final List<JournalEntry> entries;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Count entries per calendar day (only needed for the last 7 days).
    final counts = <DateTime, int>{};
    for (final e in entries) {
      final d = DateTime(e.occurredAt.year, e.occurredAt.month, e.occurredAt.day);
      if (today.difference(d).inDays.abs() <= 6) {
        counts[d] = (counts[d] ?? 0) + 1;
      }
    }

    const initials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (int i = 6; i >= 0; i--)
          Builder(builder: (_) {
            final day = today.subtract(Duration(days: i));
            final count = counts[day] ?? 0;
            return _DayDot(
              initial: initials[day.weekday - 1],
              count: count,
              isToday: i == 0,
              label: _semanticLabel(day, count, isToday: i == 0),
              accent: c.accent,
            );
          }),
      ],
    );
  }

  String _semanticLabel(DateTime day, int count, {required bool isToday}) {
    final name = isToday ? 'Today' : DateFormat('EEEE').format(day);
    if (count == 0) return '$name, no entries';
    return '$name, $count ${count == 1 ? 'entry' : 'entries'}';
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.initial,
    required this.count,
    required this.isToday,
    required this.label,
    required this.accent,
  });

  final String initial;
  final int count;
  final bool isToday;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasEntries = count > 0;
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Column(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isToday ? accent : Colors.transparent,
                border: isToday ? null : Border.all(color: c.hairline),
              ),
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isToday ? Colors.white : c.textMuted,
                ),
              ),
            ),
            const SizedBox(height: space8),
            // Presence is shown by both fill and a ring so it never depends on
            // colour alone.
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasEntries ? accent : Colors.transparent,
                border: Border.all(
                  color: hasEntries ? accent : c.hairline,
                  width: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

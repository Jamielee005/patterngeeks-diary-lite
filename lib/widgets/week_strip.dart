import 'package:flutter/material.dart';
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
          _DayDot(
            initial: initials[today.subtract(Duration(days: i)).weekday - 1],
            hasEntries: (counts[today.subtract(Duration(days: i))] ?? 0) > 0,
            isToday: i == 0,
            accent: c.accent,
          ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.initial,
    required this.hasEntries,
    required this.isToday,
    required this.accent,
  });

  final String initial;
  final bool hasEntries;
  final bool isToday;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isToday ? accent : Colors.transparent,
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
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hasEntries ? accent : c.hairline,
          ),
        ),
      ],
    );
  }
}

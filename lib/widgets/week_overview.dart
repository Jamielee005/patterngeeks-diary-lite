import 'package:flutter/material.dart';

import '../models/entry_kind.dart';
import '../models/journal_entry.dart';
import '../models/week_summary.dart';
import '../theme/app_tokens.dart';
import 'ui.dart';
import 'week_strip.dart';

/// The "this week" card: the seven-day presence ribbon plus a small set of
/// plain-language facts drawn straight from what the user logged.
///
/// Honesty contract: everything shown here is a count or a simple average of
/// the user's own entries. It is explicitly framed as a summary — never a
/// health assessment, trend judgement, or prediction. When there isn't enough
/// logged to say something factual, the card simply doesn't say it.
class WeekOverview extends StatelessWidget {
  const WeekOverview({super.key, required this.entries});

  final List<JournalEntry> entries;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final summary = WeekSummary.forWeekEnding(entries, DateTime.now());

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: space16, vertical: space16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: c.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SectionLabel('This week'),
              const Spacer(),
              Semantics(
                label: 'A summary of what you logged, not a health assessment',
                child: Text(
                  'What you logged',
                  style: TextStyle(fontSize: 11, color: c.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: space16),
          WeekStrip(entries: entries),
          if (!summary.isEmpty) ...[
            const SizedBox(height: space16),
            Divider(height: 1, color: c.hairline),
            const SizedBox(height: space16),
            _Facts(summary: summary),
          ],
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.summary});
  final WeekSummary summary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = summary;
    final facts = <_Fact>[
      _Fact(
        icon: Icons.check_circle_outline_rounded,
        value: '${s.totalCheckIns}',
        label: s.totalCheckIns == 1 ? 'check-in' : 'check-ins',
        color: c.accent,
      ),
      _Fact(
        icon: Icons.calendar_today_rounded,
        value: '${s.daysLogged}/7',
        label: 'days logged',
        color: c.accent,
      ),
      if (s.averageSleepHours != null)
        _Fact(
          icon: EntryKind.sleep.icon,
          value: '${_trim(s.averageSleepHours!)}h',
          label: 'avg sleep', // "avg" is explicit: a mean of entered values.
          color: c.sleep,
        ),
      if (s.topMood != null)
        _Fact(
          icon: moodIcon(s.topMood!),
          value: moodLabel(s.topMood!),
          label: 'mood most often',
          color: c.feeling,
        ),
      if (s.eventCount > 0)
        _Fact(
          icon: EntryKind.event.icon,
          value: '${s.eventCount}',
          label: s.eventCount == 1 ? 'moment' : 'moments',
          color: c.event,
        ),
      if (s.medsMissed > 0)
        _Fact(
          icon: EntryKind.medication.icon,
          value: '${s.medsMissed}',
          label: s.medsMissed == 1 ? 'dose missed' : 'doses missed',
          color: c.medication,
        ),
    ];

    return Wrap(
      spacing: space20,
      runSpacing: space16,
      children: [for (final f in facts) f],
    );
  }

  static String _trim(double h) =>
      h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: '$value $label',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: space8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(label, style: TextStyle(fontSize: 11.5, color: c.textMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/entry_kind.dart';
import '../models/journal_entry.dart';
import '../theme/app_tokens.dart';
import 'ui.dart';

/// What the caller should do after the detail sheet closes. The sheet reports
/// intent only; the screen (which owns storage) carries it out.
enum EntryDetailAction { edit, delete }

/// A calm, readable view of a single entry with Edit / Delete affordances.
class EntryDetailSheet extends StatelessWidget {
  const EntryDetailSheet({super.key, required this.entry});

  final JournalEntry entry;

  IconData get _icon => entry.kind == EntryKind.event
      ? iconForEventCategory(entry.category ?? 'other')
      : entry.kind.icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = entry.kind.color(c);
    final details = _details();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(space20, space12, space20, space20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: GrabHandle()),
            const SizedBox(height: space20),
            Row(
              children: [
                SoftIconBadge(icon: _icon, color: color, size: 48),
                const SizedBox(width: space16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.displayTitle,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: space2),
                      Text(
                        DateFormat('EEEE, MMM d · h:mm a').format(entry.occurredAt),
                        style: TextStyle(color: c.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (details.isNotEmpty) ...[
              const SizedBox(height: space20),
              Container(
                decoration: BoxDecoration(
                  color: c.surfaceHigh,
                  borderRadius: BorderRadius.circular(radiusMd),
                  border: Border.all(color: c.hairline),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < details.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: c.hairline),
                      _DetailRow(label: details[i].$1, value: details[i].$2),
                    ],
                  ],
                ),
              ),
            ],
            if (entry.note.trim().isNotEmpty && entry.kind != EntryKind.note) ...[
              const SizedBox(height: space16),
              Text(entry.note.trim(),
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5)),
            ],
            if (entry.kind == EntryKind.note) ...[
              const SizedBox(height: space16),
              Text(entry.note.trim(),
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5)),
            ],
            const SizedBox(height: space24),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'Edit',
                    icon: Icons.edit_outlined,
                    ghost: true,
                    onPressed: () =>
                        Navigator.of(context).pop(EntryDetailAction.edit),
                  ),
                ),
                const SizedBox(width: space12),
                Expanded(
                  child: _DangerButton(
                    onPressed: () =>
                        Navigator.of(context).pop(EntryDetailAction.delete),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Kind-specific factual detail rows — restatements of what the user entered.
  List<(String, String)> _details() {
    switch (entry.kind) {
      case EntryKind.event:
        return [('Type', entry.category ?? 'moment')];
      case EntryKind.sleep:
        return [
          if (entry.sleepHours != null)
            ('Duration', '${_hours(entry.sleepHours!)} hours'),
          ('Routine', entry.sleepDisrupted ? 'Disrupted' : 'As usual'),
        ];
      case EntryKind.feeling:
        return [
          if (entry.mood != null) ('Mood', moodLabel(entry.mood!)),
          if (entry.energy != null) ('Energy', energyLabel(entry.energy!)),
        ];
      case EntryKind.medication:
        return [
          ('Status', entry.medTaken == false ? 'Missed' : 'Taken'),
          if (entry.medName != null && entry.medName!.isNotEmpty)
            ('Medication', entry.medName!),
        ];
      case EntryKind.note:
        return const [];
    }
  }

  static String _hours(double h) =>
      h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: space16, vertical: space12),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: c.textSecondary)),
          const Spacer(),
          Text(value,
              style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _DangerButton extends StatelessWidget {
  const _DangerButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onPressed,
      haptic: true,
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radiusMd),
          border: Border.all(color: c.danger.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_outline_rounded, size: 20, color: c.danger),
            const SizedBox(width: space8),
            Text('Delete',
                style: TextStyle(color: c.danger, fontWeight: FontWeight.w600, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

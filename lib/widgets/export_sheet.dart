import 'package:flutter/material.dart';

import '../models/journal_entry.dart';
import '../services/journal_export.dart';
import '../theme/app_tokens.dart';
import 'ui.dart';

/// Opens the export composer. Returns true if a share was initiated.
Future<bool?> showExportSheet(BuildContext context, List<JournalEntry> entries) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ExportSheet(entries: entries),
  );
}

enum _Range { week, month, all }

extension on _Range {
  String get label => switch (this) {
        _Range.week => 'Last 7 days',
        _Range.month => 'Last 30 days',
        _Range.all => 'All time',
      };
}

/// Lets the user pick a range and format, states plainly what the file is, and
/// hands off to the OS share sheet. The privacy line is not decoration — it
/// keeps the honesty boundary intact once data leaves the app.
class ExportSheet extends StatefulWidget {
  const ExportSheet({super.key, required this.entries});
  final List<JournalEntry> entries;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  _Range _range = _Range.all;
  ExportFormat _format = ExportFormat.pdf;
  bool _busy = false;

  List<JournalEntry> get _filtered {
    if (_range == _Range.all) return widget.entries;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: _range == _Range.week ? 6 : 29));
    return widget.entries
        .where((e) => !DateTime(e.occurredAt.year, e.occurredAt.month, e.occurredAt.day)
            .isBefore(start))
        .toList();
  }

  Future<void> _export() async {
    final entries = _filtered;
    if (entries.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await JournalExport.share(entries, _format);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't open the share sheet.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final count = _filtered.length;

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
            Text('Export your journal',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: space12),
            Container(
              padding: const EdgeInsets.all(space12),
              decoration: BoxDecoration(
                color: c.accentSoft,
                borderRadius: BorderRadius.circular(radiusMd),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 18, color: c.accent),
                  const SizedBox(width: space8),
                  Expanded(
                    child: Text(
                      'Your journal stays on this device. Exporting creates a file only you choose to share. ${JournalExport.provenance}',
                      style: TextStyle(color: c.textSecondary, fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: space20),
            const SectionLabel('Range'),
            const SizedBox(height: space12),
            Wrap(
              spacing: space8,
              runSpacing: space8,
              children: [
                for (final r in _Range.values)
                  _ChoicePill(
                    label: r.label,
                    selected: _range == r,
                    onTap: () => setState(() => _range = r),
                  ),
              ],
            ),
            const SizedBox(height: space20),
            const SectionLabel('Format'),
            const SizedBox(height: space12),
            for (final f in ExportFormat.values) ...[
              _FormatRow(
                format: f,
                selected: _format == f,
                onTap: () => setState(() => _format = f),
              ),
              if (f != ExportFormat.values.last) const SizedBox(height: space8),
            ],
            const SizedBox(height: space20),
            PrimaryButton(
              label: count == 0
                  ? 'No entries in range'
                  : 'Export $count ${count == 1 ? 'entry' : 'entries'}',
              icon: Icons.ios_share_rounded,
              onPressed: count == 0 || _busy ? null : _export,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      haptic: true,
      selected: selected,
      semanticLabel: label,
      minSize: kMinTapTarget,
      child: AnimatedContainer(
        duration: context.motion(motionFast),
        padding: const EdgeInsets.symmetric(horizontal: space16, vertical: space12),
        decoration: BoxDecoration(
          color: selected ? c.accent.withValues(alpha: 0.16) : c.surfaceHigh,
          borderRadius: BorderRadius.circular(radiusPill),
          border: Border.all(
              color: selected ? c.accent.withValues(alpha: 0.5) : c.hairline),
        ),
        child: Text(label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected ? c.textPrimary : c.textSecondary,
            )),
      ),
    );
  }
}

class _FormatRow extends StatelessWidget {
  const _FormatRow({required this.format, required this.selected, required this.onTap});
  final ExportFormat format;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (format) {
        ExportFormat.pdf => Icons.picture_as_pdf_rounded,
        ExportFormat.text => Icons.description_rounded,
        ExportFormat.csv => Icons.table_chart_rounded,
      };

  String get _hint => switch (format) {
        ExportFormat.pdf => 'A formatted document to print or send',
        ExportFormat.text => 'Plain text for reading or sharing',
        ExportFormat.csv => 'For spreadsheets and records',
      };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: '${format.label}. $_hint',
      child: AnimatedContainer(
        duration: context.motion(motionFast),
        padding: const EdgeInsets.symmetric(horizontal: space16, vertical: space12),
        decoration: BoxDecoration(
          color: selected ? c.accent.withValues(alpha: 0.10) : c.surfaceHigh,
          borderRadius: BorderRadius.circular(radiusMd),
          border: Border.all(
              color: selected ? c.accent.withValues(alpha: 0.5) : c.hairline),
        ),
        child: Row(
          children: [
            Icon(_icon, size: 20, color: selected ? c.accent : c.textSecondary),
            const SizedBox(width: space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(format.label,
                      style: TextStyle(
                          color: c.textPrimary, fontWeight: FontWeight.w600)),
                  Text(_hint, style: TextStyle(color: c.textMuted, fontSize: 12.5)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: selected ? c.accent : c.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

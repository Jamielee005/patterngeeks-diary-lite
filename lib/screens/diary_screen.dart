import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/diary_entry.dart';
import '../services/diary_storage_service.dart';
import '../widgets/entry_card.dart';
import '../widgets/log_entry_sheet.dart';

/// The diary — a reverse-chronological list of "Log Symptom / Note" entries.
/// Tap the FAB to log a new one; tap a card to view/edit/delete; swipe a card
/// left to delete. Ported (lite) from flutter-demo's HistoryView + its global
/// "Log Symptom" entry point.
class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  final _storage = DiaryStorageService();

  List<DiaryEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    final entries = await _storage.loadEntries();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _loading = false;
    });
  }

  Future<void> _logEntry() async {
    final entry = await showLogEntrySheet(context);
    if (entry == null) return;
    final updated = await _storage.addEntry(entry);
    if (!mounted) return;
    setState(() => _entries = updated);
  }

  Future<void> _editEntry(DiaryEntry entry) async {
    final edited = await showLogEntrySheet(context, existingEntry: entry);
    if (edited == null) return;
    final updated = await _storage.updateEntry(edited);
    if (!mounted) return;
    setState(() => _entries = updated);
  }

  Future<void> _deleteEntry(DiaryEntry entry) async {
    final updated = await _storage.deleteEntry(entry.id);
    if (!mounted) return;
    setState(() => _entries = updated);
  }

  Future<bool> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: const Text("This can't be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _showDetail(DiaryEntry entry) async {
    final action = await showModalBottomSheet<_DetailAction>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _DetailSheet(entry: entry),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _DetailAction.edit:
        await _editEntry(entry);
      case _DetailAction.delete:
        if (await _confirmDelete()) await _deleteEntry(entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diary')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _logEntry,
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('Log'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
              ? _EmptyState(onLog: _logEntry)
              : Column(
                  children: [
                    _EntryCountSummary(entries: _entries),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: _entries.length,
                        itemBuilder: (context, index) {
                          final entry = _entries[index];
                          return Dismissible(
                            key: ValueKey(entry.id),
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (_) => _confirmDelete(),
                            onDismissed: (_) => _deleteEntry(entry),
                            background: Container(
                              alignment: Alignment.centerRight,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .error
                                    .withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.delete_outline_rounded,
                                  color: Colors.white),
                            ),
                            child: EntryCard(
                              entry: entry,
                              onTap: () => _showDetail(entry),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}

/// Shown when there are no entries yet.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onLog});

  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodyMedium;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.spa_outlined,
                size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text('Nothing logged yet',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Notes saved with "Log" show up here.',
                textAlign: TextAlign.center, style: muted),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: onLog,
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Log a symptom'),
            ),
          ],
        ),
      ),
    );
  }
}

/// A plain factual count above the list — entries logged and the distinct
/// calendar days they fall on. Deliberately not a streak.
class _EntryCountSummary extends StatelessWidget {
  const _EntryCountSummary({required this.entries});

  final List<DiaryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final days = entries
        .map((e) => DateTime(e.dateTime.year, e.dateTime.month, e.dateTime.day))
        .toSet();
    final entryWord = entries.length == 1 ? 'entry' : 'entries';
    final dayWord = days.length == 1 ? 'day' : 'days';
    final muted = Theme.of(context).textTheme.bodySmall;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Icon(Icons.calendar_today_outlined,
              size: 14, color: muted?.color),
          const SizedBox(width: 6),
          Text(
            '${entries.length} $entryWord logged across ${days.length} $dayWord',
            style: muted,
          ),
        ],
      ),
    );
  }
}

enum _DetailAction { edit, delete }

/// Full-note detail with Edit/Delete buttons. Reports the chosen action back
/// to the caller (which owns storage) rather than touching it itself.
class _DetailSheet extends StatelessWidget {
  const _DetailSheet({required this.entry});

  final DiaryEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('MMM d, y  h:mm a');
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryChip(category: entry.category),
                const Spacer(),
                Text(dateFormat.format(entry.dateTime),
                    style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              entry.note.isEmpty ? '(no note text)' : entry.note,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(_DetailAction.edit),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(_DetailAction.delete),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(color: theme.colorScheme.error),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

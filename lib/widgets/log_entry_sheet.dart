import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/diary_entry.dart';

/// Symptom categories — free-form strings (not an enum) so the vocabulary can
/// grow without a code change. Ported from flutter-demo's kLogEventCategories.
const List<String> kEntryCategories = [
  'aura',
  'seizure',
  'medication',
  'mood',
  'other',
];

/// Leading glyph per category — a visual scan aid only; the stored string is
/// unaffected. Falls back to a generic dot for any category not in this map,
/// so a future free-form addition degrades gracefully instead of throwing.
const Map<String, IconData> kCategoryIcons = {
  'aura': Icons.blur_on_rounded,
  'seizure': Icons.bolt_rounded,
  'medication': Icons.medication_rounded,
  'mood': Icons.mood_rounded,
  'other': Icons.more_horiz_rounded,
};

IconData iconForCategory(String category) =>
    kCategoryIcons[category] ?? Icons.circle;

/// Opens the log/edit bottom sheet. Pass [existingEntry] to open in EDIT
/// mode (pre-filled, preserving the entry's id and dateTime). Resolves to the
/// composed [DiaryEntry] on save, or null if the user cancels.
Future<DiaryEntry?> showLogEntrySheet(
  BuildContext context, {
  DiaryEntry? existingEntry,
}) {
  return showModalBottomSheet<DiaryEntry>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => LogEntrySheet(existingEntry: existingEntry),
  );
}

class LogEntrySheet extends StatefulWidget {
  const LogEntrySheet({super.key, this.existingEntry});

  /// When non-null, the sheet edits this entry in place instead of creating a
  /// new one. Its id and dateTime are preserved — editing the note never
  /// changes when it was logged.
  final DiaryEntry? existingEntry;

  bool get isEditing => existingEntry != null;

  @override
  State<LogEntrySheet> createState() => _LogEntrySheetState();
}

class _LogEntrySheetState extends State<LogEntrySheet> {
  static const _uuid = Uuid();

  late String _category =
      widget.existingEntry?.category ?? kEntryCategories.first;
  late final TextEditingController _noteController =
      TextEditingController(text: widget.existingEntry?.note ?? '');

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    final existing = widget.existingEntry;
    final entry = existing == null
        ? DiaryEntry(
            id: _uuid.v4(),
            dateTime: DateTime.now(),
            note: _noteController.text.trim(),
            category: _category,
          )
        : existing.copyWith(
            note: _noteController.text.trim(),
            category: _category,
          );
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isEditing ? 'Edit Symptom / Note' : 'Log Symptom / Note',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              for (final category in kEntryCategories)
                ChoiceChip(
                  avatar: Icon(iconForCategory(category), size: 16),
                  label: Text(category),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            maxLines: 4,
            autofocus: !widget.isEditing,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _save,
                child: Text(widget.isEditing ? 'Save changes' : 'Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

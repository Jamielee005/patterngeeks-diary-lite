import 'package:flutter/material.dart';

import '../models/journal_entry.dart';
import '../services/check_in_prefs.dart';
import '../services/journal_store.dart';
import 'check_in_sheet.dart';
import 'entry_detail_sheet.dart';

/// Shared entry interactions — open detail, edit, and delete-with-undo — used
/// by every screen that shows entries (journal, search, calendar). Keeping this
/// in one place means "delete is forgiving" and "edits persist" behave
/// identically everywhere, and there's a single path to change.
///
/// A host [State] mixes this in, exposes its [store]/[prefs], and reacts to
/// [onEntriesChanged] with whatever refresh it needs.
mixin EntryActions<T extends StatefulWidget> on State<T> {
  JournalStore get store;
  CheckInPrefs get prefs;

  /// Called with the new, sorted entry list after any mutation.
  void onEntriesChanged(List<JournalEntry> entries);

  bool _navBusy = false;

  /// Runs [action] only if no other guarded navigation from this mixin is
  /// already in flight. A modal route's barrier blocks taps almost as soon as
  /// it's pushed, but there's a brief window beforehand where a fast double
  /// tap could open two routes stacked on each other; this closes it.
  @protected
  Future<void> guardNav(Future<void> Function() action) async {
    if (_navBusy) return;
    _navBusy = true;
    try {
      await action();
    } finally {
      _navBusy = false;
    }
  }

  Future<void> showEntryDetail(JournalEntry entry) => guardNav(() async {
        final action = await showModalBottomSheet<EntryDetailAction>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => EntryDetailSheet(entry: entry),
        );
        if (!mounted || action == null) return;
        switch (action) {
          case EntryDetailAction.edit:
            await editEntry(entry);
          case EntryDetailAction.delete:
            await deleteEntry(entry);
        }
      });

  Future<void> editEntry(JournalEntry entry) async {
    final edited = await showCheckIn(context, existing: entry, prefs: prefs);
    if (edited == null) return;
    List<JournalEntry> updated;
    try {
      updated = await store.update(edited);
    } catch (e) {
      debugPrint('EntryActions: could not save edit ($e)');
      if (mounted) showJournalMessage("Couldn't save changes. Please try again.");
      return;
    }
    if (!mounted) return;
    onEntriesChanged(updated);
    showJournalMessage('Updated');
  }

  Future<void> deleteEntry(JournalEntry entry) async {
    List<JournalEntry> updated;
    try {
      updated = await store.delete(entry.id);
    } catch (e) {
      debugPrint('EntryActions: could not delete entry ($e)');
      if (mounted) showJournalMessage("Couldn't delete. Please try again.");
      return;
    }
    if (!mounted) return;
    onEntriesChanged(updated);
    _showUndoDelete(entry);
  }

  void showJournalMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 2),
      ));
  }

  void _showUndoDelete(JournalEntry entry) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Entry removed'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              final restored = await store.add(entry);
              if (mounted) onEntriesChanged(restored);
            } catch (e) {
              debugPrint('EntryActions: could not restore entry ($e)');
              if (mounted) showJournalMessage("Couldn't restore the entry.");
            }
          },
        ),
      ));
  }
}

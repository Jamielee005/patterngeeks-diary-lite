import 'package:flutter/material.dart';

import '../models/entry_search.dart';
import '../models/journal_entry.dart';
import '../services/check_in_prefs.dart';
import '../services/journal_store.dart';
import '../theme/app_tokens.dart';
import '../widgets/entry_actions.dart';
import '../widgets/journal_timeline.dart';
import '../widgets/ui.dart';

/// Full-text search across everything the user typed or chose. Reuses the
/// store, the composer (via [EntryActions]), and the timeline, so a result is a
/// first-class entry — tappable, editable, deletable — not a dead-end preview.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.store, required this.prefs});

  final JournalStore store;
  final CheckInPrefs prefs;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> with EntryActions {
  final TextEditingController _controller = TextEditingController();
  List<JournalEntry> _entries = [];
  String _query = '';

  @override
  JournalStore get store => widget.store;
  @override
  CheckInPrefs get prefs => widget.prefs;
  @override
  void onEntriesChanged(List<JournalEntry> entries) =>
      setState(() => _entries = entries);

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final entries = await widget.store.load();
    if (mounted) setState(() => _entries = entries);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final results = searchEntries(_entries, _query);
    final hasQuery = _query.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(space12, space8, space16, space8),
              child: Row(
                children: [
                  IconActionButton(
                    icon: Icons.arrow_back_rounded,
                    semanticLabel: 'Back',
                    filledSurface: false,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: space4),
                  Expanded(child: _SearchField(controller: _controller, onChanged: (v) => setState(() => _query = v))),
                ],
              ),
            ),
            if (hasQuery)
              Padding(
                padding: const EdgeInsets.fromLTRB(space20, space4, space20, space8),
                child: Text(
                  results.isEmpty
                      ? 'No matches'
                      : '${results.length} ${results.length == 1 ? 'result' : 'results'}',
                  style: TextStyle(color: c.textMuted, fontSize: 13),
                ),
              ),
            Expanded(
              child: !hasQuery
                  ? const _SearchHint()
                  : results.isEmpty
                      ? _NoResults(query: _query)
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(space20, space8, space20, space40),
                          children: [
                            JournalTimeline(entries: results, onTap: showEntryDetail),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TextField(
      controller: controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      style: TextStyle(color: c.textPrimary, fontSize: 16),
      decoration: InputDecoration(
        hintText: 'Search your journal',
        prefixIcon: Icon(Icons.search_rounded, color: c.textMuted, size: 20),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: Icon(Icons.close_rounded, color: c.textMuted, size: 20),
                tooltip: 'Clear',
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: space12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: c.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: c.hairline),
        ),
      ),
    );
  }
}

class _SearchHint extends StatelessWidget {
  const _SearchHint();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_rounded, size: 40, color: c.textMuted),
            const SizedBox(height: space16),
            Text('Search your journal',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: space8),
            Text(
              'Find entries by note, feeling, medication, or what happened — try “headache” or “disrupted”.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.textSecondary, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.query});
  final String query;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(space32),
        child: Text('Nothing matched “${query.trim()}”.',
            textAlign: TextAlign.center,
            style: TextStyle(color: c.textSecondary, height: 1.5)),
      ),
    );
  }
}

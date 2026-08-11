import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/day_section.dart';
import '../models/entry_kind.dart';
import '../models/journal_entry.dart';
import '../services/check_in_prefs.dart';
import '../services/journal_store.dart';
import '../theme/app_tokens.dart';
import '../widgets/check_in_sheet.dart';
import '../widgets/entry_actions.dart';
import '../widgets/entry_tile.dart';
import '../widgets/ui.dart';
import '../widgets/export_sheet.dart';
import '../widgets/week_overview.dart';
import 'calendar_screen.dart';
import 'search_screen.dart';

/// The journal — a personal, chronological space. A greeting, a quiet "this
/// week" overview, kind filters, and a connected timeline of check-ins.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> with EntryActions {
  final JournalStore _store = JournalStore();
  final CheckInPrefs _prefs = CheckInPrefs();

  List<JournalEntry> _entries = [];
  bool _loading = true;
  bool _appeared = false;
  EntryKind? _filter;

  // ── EntryActions wiring ─────────────────────────────────────────────────
  @override
  JournalStore get store => _store;
  @override
  CheckInPrefs get prefs => _prefs;
  @override
  void onEntriesChanged(List<JournalEntry> entries) =>
      setState(() => _entries = entries);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([_store.load(), _prefs.load()]);
    if (!mounted) return;
    setState(() {
      _entries = results[0] as List<JournalEntry>;
      _loading = false;
    });
    if (_store.lastLoadRecovered) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showJournalMessage(
              "Some earlier entries couldn't be read and were set aside safely.");
        }
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _appeared = true);
    });
  }

  Future<void> _checkIn({EntryKind? initialKind}) async {
    final entry = await showCheckIn(
      context,
      initialKind: initialKind ?? _prefs.lastKind,
      prefs: _prefs,
    );
    if (entry == null) return;
    final updated = await _store.add(entry);
    await _prefs.remember(
      kind: entry.kind,
      category: entry.category,
      sleepHours: entry.sleepHours,
      medName: entry.medName,
    );
    if (!mounted) return;
    setState(() => _entries = updated);
    showJournalMessage('Saved · ${_confirmationFor(entry)}');
  }

  // Gentle, supportive confirmation — an acknowledgement, never a reward loop.
  String _confirmationFor(JournalEntry e) {
    switch (e.kind) {
      case EntryKind.event:
        return e.displayTitle.toLowerCase();
      case EntryKind.sleep:
        return 'rest logged';
      case EntryKind.feeling:
        return 'how you feel';
      case EntryKind.medication:
        return e.medTaken == false ? 'noted as missed' : 'dose noted';
      case EntryKind.note:
        return 'note kept';
    }
  }

  // ── Navigation to history surfaces ──────────────────────────────────────
  Future<void> _openSearch() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SearchScreen(store: _store, prefs: _prefs),
    ));
    await _reloadFromCache(); // reflect edits/deletes made while away
  }

  Future<void> _openCalendar() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CalendarScreen(store: _store, prefs: _prefs),
    ));
    await _reloadFromCache();
  }

  Future<void> _openExport() => showExportSheet(context, _entries);

  Future<void> _reloadFromCache() async {
    final entries = await _store.load();
    if (mounted) setState(() => _entries = entries);
  }

  void _selectFilter(EntryKind? k) => setState(() => _filter = k);

  List<JournalEntry> get _filtered =>
      _filter == null ? _entries : _entries.where((e) => e.kind == _filter).toList();

  int get _todayCount {
    final now = DateTime.now();
    return _entries.where((e) {
      return e.occurredAt.year == now.year &&
          e.occurredAt.month == now.month &&
          e.occurredAt.day == now.day;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      floatingActionButton: _CheckInFab(onTap: () => _checkIn()),
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const _LoadingView()
            : AnimatedSlide(
                duration: context.motion(motionSlow),
                curve: motionEmphasized,
                offset: _appeared ? Offset.zero : const Offset(0, 0.03),
                child: AnimatedOpacity(
                  duration: context.motion(motionSlow),
                  opacity: _appeared ? 1 : 0,
                  child: RefreshIndicator(
                    onRefresh: () {
                      // A pull-to-refresh should reflect any external change;
                      // clear the cache so the next load re-reads disk.
                      _store.invalidate();
                      return _load();
                    },
                    color: c.accent,
                    child: _entries.isEmpty
                        ? _EmptyView(onCheckIn: () => _checkIn())
                        : _content(),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _content() {
    final items = _buildItems();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(space20, space8, space20, 120),
      itemCount: items.length,
      itemBuilder: (context, i) => items[i].build(context, this),
    );
  }

  /// Flattens the screen into a lazy list so the timeline scales to thousands
  /// of entries — only the visible tiles are ever built.
  List<_Row> _buildItems() {
    final rows = <_Row>[
      _ActionBarRow(),
      const _GapRow(space12),
      _WidgetRow(_Header(todayCount: _todayCount)),
      const _GapRow(space20),
      _WidgetRow(WeekOverview(entries: _entries)),
      const _GapRow(space20),
      _FilterRowItem(selected: _filter),
      const _GapRow(space24),
    ];

    final entries = _filtered;
    if (entries.isEmpty) {
      rows.add(_EmptyFilterRow(kind: _filter!));
      return rows;
    }

    // Shared grouping keeps the timeline identical to search and calendar.
    for (final section in groupEntriesByDay(entries)) {
      rows.add(_DayHeaderRow(section.day));
      rows.add(const _GapRow(space12));
      for (int i = 0; i < section.entries.length; i++) {
        rows.add(_TileRow(
          entry: section.entries[i],
          isFirst: i == 0,
          isLast: i == section.entries.length - 1,
        ));
      }
      rows.add(const _GapRow(space16));
    }
    return rows;
  }
}

// ── Lazy row model ─────────────────────────────────────────────────────
// Each screen row knows how to build itself; the callbacks it needs live on
// the state, passed in at build time.
abstract class _Row {
  const _Row();
  Widget build(BuildContext context, _JournalScreenState s);
}

class _WidgetRow extends _Row {
  const _WidgetRow(this.child);
  final Widget child;
  @override
  Widget build(BuildContext context, _JournalScreenState s) => child;
}

class _GapRow extends _Row {
  const _GapRow(this.height);
  final double height;
  @override
  Widget build(BuildContext context, _JournalScreenState s) =>
      SizedBox(height: height);
}

class _FilterRowItem extends _Row {
  const _FilterRowItem({required this.selected});
  final EntryKind? selected;
  @override
  Widget build(BuildContext context, _JournalScreenState s) => _FilterRow(
        selected: selected,
        onSelect: s._selectFilter,
      );
}

class _DayHeaderRow extends _Row {
  const _DayHeaderRow(this.day);
  final DateTime day;
  @override
  Widget build(BuildContext context, _JournalScreenState s) => _DayHeader(day: day);
}

class _TileRow extends _Row {
  const _TileRow({required this.entry, required this.isFirst, required this.isLast});
  final JournalEntry entry;
  final bool isFirst;
  final bool isLast;
  @override
  Widget build(BuildContext context, _JournalScreenState s) => EntryTile(
        entry: entry,
        isFirst: isFirst,
        isLast: isLast,
        onTap: () => s.showEntryDetail(entry),
      );
}

class _ActionBarRow extends _Row {
  @override
  Widget build(BuildContext context, _JournalScreenState s) => Row(
        children: [
          IconActionButton(
            icon: Icons.search_rounded,
            semanticLabel: 'Search entries',
            onTap: s._openSearch,
          ),
          const SizedBox(width: space8),
          IconActionButton(
            icon: Icons.calendar_month_rounded,
            semanticLabel: 'Calendar',
            onTap: s._openCalendar,
          ),
          const Spacer(),
          IconActionButton(
            icon: Icons.ios_share_rounded,
            semanticLabel: 'Export your journal',
            onTap: s._openExport,
          ),
        ],
      );
}

class _EmptyFilterRow extends _Row {
  const _EmptyFilterRow({required this.kind});
  final EntryKind kind;
  @override
  Widget build(BuildContext context, _JournalScreenState s) => Padding(
        padding: const EdgeInsets.only(top: space40),
        child: Center(
          child: Text('No ${kind.label.toLowerCase()} entries yet',
              style: TextStyle(color: context.colors.textMuted)),
        ),
      );
}

// ── Header ─────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  const _Header({required this.todayCount});
  final int todayCount;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    if (h < 21) return 'Good evening';
    return 'Good night';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final summary = todayCount == 0
        ? 'No check-ins yet today'
        : '$todayCount check-in${todayCount == 1 ? '' : 's'} today';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(DateFormat('EEEE, MMMM d').format(DateTime.now()).toUpperCase(),
            style: TextStyle(
                color: c.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8)),
        const SizedBox(height: space8),
        Text(_greeting(), style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: space4),
        Text(summary, style: TextStyle(color: c.textSecondary, fontSize: 15)),
      ],
    );
  }
}

// ── Filter row ─────────────────────────────────────────────────────────
class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.selected, required this.onSelect});
  final EntryKind? selected;
  final ValueChanged<EntryKind?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: kMinTapTarget,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          _FilterPill(
            label: 'All',
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final k in EntryKind.values) ...[
            const SizedBox(width: space8),
            _FilterPill(
              label: k.label,
              icon: k.icon,
              color: k.color(context.colors),
              selected: selected == k,
              onTap: () => onSelect(k),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = color ?? c.accent;
    return Pressable(
      onTap: onTap,
      haptic: true,
      selected: selected,
      semanticLabel: '$label filter',
      child: AnimatedContainer(
        duration: context.motion(motionFast),
        padding: const EdgeInsets.symmetric(horizontal: space16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.16) : c.surface,
          borderRadius: BorderRadius.circular(radiusPill),
          border: Border.all(
              color: selected ? accent.withValues(alpha: 0.5) : c.hairline),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: selected ? accent : c.textSecondary),
              const SizedBox(width: space4 + 2),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: selected ? c.textPrimary : c.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Day header ─────────────────────────────────────────────────────────
class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day});
  final DateTime day;

  String _label() {
    final now = DateTime.now();
    final d = DateTime(day.year, day.month, day.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEEE, MMM d').format(day);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: space4),
      child: SectionLabel(_label()),
    );
  }
}

// ── FAB ────────────────────────────────────────────────────────────────
class _CheckInFab extends StatelessWidget {
  const _CheckInFab({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      haptic: true,
      scale: 0.95,
      semanticLabel: 'Check in — add an entry',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: space24, vertical: space16),
        decoration: BoxDecoration(
          color: c.accent,
          borderRadius: BorderRadius.circular(radiusPill),
          boxShadow: [
            BoxShadow(
              color: c.accent.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: Colors.white, size: 22),
            SizedBox(width: space8),
            Text('Check in',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
          ],
        ),
      ),
    );
  }
}

// ── Empty & loading ────────────────────────────────────────────────────
class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onCheckIn});
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(space24, space40, space24, space24),
      children: [
        const _Header(todayCount: 0),
        const SizedBox(height: space40),
        Center(
          child: Column(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.auto_stories_rounded, size: 34, color: c.accent),
              ),
              const SizedBox(height: space20),
              Text('Your journal is quiet',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: space8),
              Text(
                'Take a moment to note how you slept, how you feel, or anything that happened today.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, height: 1.5),
              ),
              const SizedBox(height: space24),
              PrimaryButton(
                label: 'Add your first check-in',
                onPressed: onCheckIn,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 26,
        height: 26,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          color: context.colors.accent,
        ),
      ),
    );
  }
}

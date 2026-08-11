import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/day_section.dart';
import '../models/journal_entry.dart';
import '../services/check_in_prefs.dart';
import '../services/journal_store.dart';
import '../theme/app_tokens.dart';
import '../widgets/entry_actions.dart';
import '../widgets/journal_timeline.dart';
import '../widgets/ui.dart';

/// A month calendar for navigating history by date. Days with entries are
/// marked (dot *and* count, never colour alone); tapping a day reveals its
/// entries below, fully interactive via [EntryActions].
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.store, required this.prefs});

  final JournalStore store;
  final CheckInPrefs prefs;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> with EntryActions {
  Map<DateTime, List<JournalEntry>> _byDay = {};
  late DateTime _visibleMonth; // first day of the month in view
  late DateTime _selected; // midnight of the selected day

  @override
  JournalStore get store => widget.store;
  @override
  CheckInPrefs get prefs => widget.prefs;
  @override
  void onEntriesChanged(List<JournalEntry> entries) =>
      setState(() => _byDay = _index(entries));

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
    _refresh();
  }

  Future<void> _refresh() async {
    final entries = await widget.store.load();
    if (mounted) setState(() => _byDay = _index(entries));
  }

  Map<DateTime, List<JournalEntry>> _index(List<JournalEntry> entries) {
    final map = <DateTime, List<JournalEntry>>{};
    for (final e in entries) {
      final d = DateTime(e.occurredAt.year, e.occurredAt.month, e.occurredAt.day);
      (map[d] ??= []).add(e);
    }
    return map;
  }

  bool get _canGoForward {
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month);
    return _visibleMonth.isBefore(thisMonth);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dayEntries = _byDay[_selected] ?? const [];

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(space12, space8, space12, space8),
                child: Row(
                  children: [
                    IconActionButton(
                      icon: Icons.arrow_back_rounded,
                      semanticLabel: 'Back',
                      filledSurface: false,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    Text(DateFormat('MMMM yyyy').format(_visibleMonth),
                        style: Theme.of(context).textTheme.titleLarge),
                    const Spacer(),
                    IconActionButton(
                      icon: Icons.chevron_left_rounded,
                      semanticLabel: 'Previous month',
                      filledSurface: false,
                      onTap: () => _shiftMonth(-1),
                    ),
                    Opacity(
                      opacity: _canGoForward ? 1 : 0.3,
                      child: IconActionButton(
                        icon: Icons.chevron_right_rounded,
                        semanticLabel: 'Next month',
                        filledSurface: false,
                        onTap: _canGoForward ? () => _shiftMonth(1) : () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: space16),
                child: _MonthGrid(
                  month: _visibleMonth,
                  selected: _selected,
                  countFor: (d) => (_byDay[d] ?? const []).length,
                  onSelect: (d) => setState(() => _selected = d),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(space20, space24, space20, space8),
                child: Row(
                  children: [
                    Text(dayLabel(_selected),
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(width: space8),
                    Text(
                      dayEntries.isEmpty
                          ? ''
                          : '· ${dayEntries.length} ${dayEntries.length == 1 ? 'entry' : 'entries'}',
                      style: TextStyle(color: c.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            if (dayEntries.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(space20, space24, space20, space40),
                  child: Text('Nothing logged on this day.',
                      style: TextStyle(color: c.textSecondary)),
                ),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(space20, space8, space20, space40),
                  child: JournalTimeline(
                    entries: dayEntries,
                    onTap: showEntryDetail,
                    showDayHeaders: false,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A Monday-first month grid. Cells are ≥44pt, mark presence with a dot, and
/// carry a full spoken label for screen readers.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.countFor,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime selected;
  final int Function(DateTime) countFor;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstWeekday = DateTime(month.year, month.month, 1).weekday; // 1=Mon
    final leading = firstWeekday - 1;

    const initials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final cells = <Widget>[];
    for (int i = 0; i < leading; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      cells.add(_DayCell(
        date: date,
        count: countFor(date),
        isToday: date == today,
        isSelected: date == selected,
        isFuture: date.isAfter(today),
        onTap: () => onSelect(date),
      ));
    }

    return Column(
      children: [
        Row(
          children: [
            for (final i in initials)
              Expanded(
                child: Center(
                  child: Text(i,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: c.textMuted)),
                ),
              ),
          ],
        ),
        const SizedBox(height: space8),
        for (int row = 0; row * 7 < cells.length; row++)
          Row(
            children: [
              for (int col = 0; col < 7; col++)
                Expanded(
                  child: (row * 7 + col) < cells.length
                      ? cells[row * 7 + col]
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.count,
    required this.isToday,
    required this.isSelected,
    required this.isFuture,
    required this.onTap,
  });

  final DateTime date;
  final int count;
  final bool isToday;
  final bool isSelected;
  final bool isFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasEntries = count > 0;
    final semantic = [
      DateFormat('EEEE, MMMM d').format(date),
      if (isToday) 'today',
      if (hasEntries) '$count ${count == 1 ? 'entry' : 'entries'}' else 'no entries',
    ].join(', ');

    return Pressable(
      onTap: onTap,
      selected: isSelected,
      semanticLabel: semantic,
      child: Container(
        height: 46,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isSelected ? c.accent.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(radiusSm),
          border: isToday
              ? Border.all(color: c.accent, width: 1.5)
              : (isSelected ? Border.all(color: c.accent.withValues(alpha: 0.4)) : null),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: isToday || isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isFuture ? c.textMuted : c.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasEntries ? c.accent : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

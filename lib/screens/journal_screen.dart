import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/entry_kind.dart';
import '../models/journal_entry.dart';
import '../services/journal_store.dart';
import '../theme/app_tokens.dart';
import '../widgets/check_in_sheet.dart';
import '../widgets/entry_detail_sheet.dart';
import '../widgets/entry_tile.dart';
import '../widgets/ui.dart';
import '../widgets/week_strip.dart';

/// The journal — a personal, chronological space. A greeting, a quiet week
/// ribbon, kind filters, and a connected timeline of check-ins.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final JournalStore _store = JournalStore();

  List<JournalEntry> _entries = [];
  bool _loading = true;
  bool _appeared = false;
  EntryKind? _filter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await _store.load();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _loading = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _appeared = true);
    });
  }

  Future<void> _checkIn({EntryKind? initialKind}) async {
    final entry = await showCheckIn(context, initialKind: initialKind);
    if (entry == null) return;
    final updated = await _store.add(entry);
    if (!mounted) return;
    setState(() => _entries = updated);
  }

  Future<void> _edit(JournalEntry entry) async {
    final edited = await showCheckIn(context, existing: entry);
    if (edited == null) return;
    final updated = await _store.update(edited);
    if (!mounted) return;
    setState(() => _entries = updated);
  }

  Future<void> _delete(JournalEntry entry) async {
    final updated = await _store.delete(entry.id);
    if (!mounted) return;
    setState(() => _entries = updated);
  }

  Future<bool> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: const Text("This can't be undone."),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: context.colors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _showDetail(JournalEntry entry) async {
    final action = await showModalBottomSheet<EntryDetailAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => EntryDetailSheet(entry: entry),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case EntryDetailAction.edit:
        await _edit(entry);
      case EntryDetailAction.delete:
        if (await _confirmDelete()) await _delete(entry);
    }
  }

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
                duration: motionSlow,
                curve: motionEmphasized,
                offset: _appeared ? Offset.zero : const Offset(0, 0.03),
                child: AnimatedOpacity(
                  duration: motionSlow,
                  opacity: _appeared ? 1 : 0,
                  child: RefreshIndicator(
                    onRefresh: _load,
                    color: c.accent,
                    child: _entries.isEmpty
                        ? _EmptyView(onCheckIn: () => _checkIn())
                        : _content(c),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _content(AppColors c) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(space20, space8, space20, 120),
      children: [
        _Header(todayCount: _todayCount),
        const SizedBox(height: space20),
        _Panel(child: WeekStrip(entries: _entries)),
        const SizedBox(height: space20),
        _FilterRow(
          selected: _filter,
          onSelect: (k) => setState(() => _filter = k),
        ),
        const SizedBox(height: space24),
        ..._timeline(c),
      ],
    );
  }

  List<Widget> _timeline(AppColors c) {
    final entries = _filtered;
    if (entries.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: space40),
          child: Center(
            child: Text('No ${_filter!.label.toLowerCase()} entries yet',
                style: TextStyle(color: c.textMuted)),
          ),
        ),
      ];
    }

    // Group consecutive entries by calendar day (list is newest-first).
    final widgets = <Widget>[];
    DateTime? currentDay;
    List<JournalEntry> bucket = [];

    void flush() {
      if (bucket.isEmpty) return;
      widgets.add(_DayHeader(day: bucket.first.occurredAt));
      widgets.add(const SizedBox(height: space12));
      for (int i = 0; i < bucket.length; i++) {
        widgets.add(EntryTile(
          entry: bucket[i],
          isFirst: i == 0,
          isLast: i == bucket.length - 1,
          onTap: () => _showDetail(bucket[i]),
        ));
      }
      widgets.add(const SizedBox(height: space16));
    }

    for (final e in entries) {
      final day = DateTime(e.occurredAt.year, e.occurredAt.month, e.occurredAt.day);
      if (currentDay == null || day != currentDay) {
        flush();
        bucket = [];
        currentDay = day;
      }
      bucket.add(e);
    }
    flush();
    return widgets;
  }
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
      height: 36,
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
      child: AnimatedContainer(
        duration: motionFast,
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

// ── Panel ──────────────────────────────────────────────────────────────
class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: space16, vertical: space16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: c.hairline),
      ),
      child: child,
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

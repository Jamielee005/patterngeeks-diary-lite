import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../models/entry_kind.dart';
import '../models/journal_entry.dart';
import '../services/check_in_prefs.dart';
import '../theme/app_tokens.dart';
import 'ui.dart';

/// Opens the check-in composer. Pass [existing] to edit, or [initialKind] to
/// jump straight to a kind. Pass [prefs] to pre-fill a new entry with the
/// person's recent choices. Resolves to the composed [JournalEntry], or null
/// if dismissed.
Future<JournalEntry?> showCheckIn(
  BuildContext context, {
  JournalEntry? existing,
  EntryKind? initialKind,
  CheckInPrefs? prefs,
}) {
  return showModalBottomSheet<JournalEntry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        CheckInSheet(existing: existing, initialKind: initialKind, prefs: prefs),
  );
}

class CheckInSheet extends StatefulWidget {
  const CheckInSheet({super.key, this.existing, this.initialKind, this.prefs});

  final JournalEntry? existing;
  final EntryKind? initialKind;
  final CheckInPrefs? prefs;

  bool get isEditing => existing != null;

  @override
  State<CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends State<CheckInSheet> {
  static const _uuid = Uuid();

  late EntryKind _kind;
  late DateTime _occurredAt;
  late final TextEditingController _note;
  late final TextEditingController _medName;

  String? _category;
  int? _mood;
  int? _energy;
  double _sleepHours = 7.5;
  bool _sleepDisrupted = false;
  bool _medTaken = true;
  bool _noteOpen = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    // Smart defaults only ever seed a *new* entry; editing preserves exactly
    // what was saved. `p` is null while editing so remembered values can't
    // leak into an existing record.
    final p = e == null ? widget.prefs : null;
    _kind = e?.kind ?? widget.initialKind ?? p?.lastKind ?? EntryKind.event;
    _occurredAt = e?.occurredAt ?? DateTime.now();
    _note = TextEditingController(text: e?.note ?? '');
    _medName = TextEditingController(text: e?.medName ?? p?.lastMedName ?? '');
    _category = e?.category ?? p?.lastCategory ?? kEventCategories.first;
    _mood = e?.mood;
    _energy = e?.energy;
    _sleepHours = e?.sleepHours ?? p?.lastSleepHours ?? 7.5;
    _sleepDisrupted = e?.sleepDisrupted ?? false;
    _medTaken = e?.medTaken ?? true;
    _noteOpen = (e?.note ?? '').isNotEmpty;
  }

  @override
  void dispose() {
    _note.dispose();
    _medName.dispose();
    super.dispose();
  }

  bool get _canSave {
    switch (_kind) {
      case EntryKind.feeling:
        return _mood != null;
      case EntryKind.note:
        return _note.text.trim().isNotEmpty;
      case EntryKind.event:
      case EntryKind.sleep:
      case EntryKind.medication:
        return true;
    }
  }

  void _selectKind(EntryKind k) {
    if (k == _kind) return;
    HapticFeedback.selectionClick();
    setState(() {
      _kind = k;
      if (k == EntryKind.note) _noteOpen = true;
    });
  }

  Future<void> _pickWhen() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      helpText: 'When did this happen?',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
      helpText: 'What time?',
    );
    if (!mounted) return;
    final t = time ?? TimeOfDay.fromDateTime(_occurredAt);
    setState(() {
      _occurredAt = DateTime(date.year, date.month, date.day, t.hour, t.minute);
    });
  }

  void _save() {
    final e = widget.existing;
    final entry = JournalEntry(
      id: e?.id ?? _uuid.v4(),
      kind: _kind,
      occurredAt: _occurredAt,
      note: _note.text.trim(),
      category: _kind == EntryKind.event ? _category : null,
      mood: _kind == EntryKind.feeling ? _mood : null,
      energy: _kind == EntryKind.feeling ? _energy : null,
      sleepHours: _kind == EntryKind.sleep ? _sleepHours : null,
      sleepDisrupted: _kind == EntryKind.sleep && _sleepDisrupted,
      medTaken: _kind == EntryKind.medication ? _medTaken : null,
      medName: _kind == EntryKind.medication && _medName.text.trim().isNotEmpty
          ? _medName.text.trim()
          : null,
    );
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(space20, space12, space20, space20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: GrabHandle()),
              const SizedBox(height: space20),
              Text(
                widget.isEditing ? 'Edit entry' : 'Check in',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: space16),
              _KindPicker(selected: _kind, onSelect: _selectKind),
              const SizedBox(height: space20),
              AnimatedSize(
                duration: context.motion(motionBase),
                curve: motionEmphasized,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: context.motion(motionBase),
                  switchInCurve: motionEase,
                  switchOutCurve: motionEase,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SizeTransition(
                        sizeFactor: anim, alignment: Alignment.topCenter, child: child),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(_kind),
                    child: _body(),
                  ),
                ),
              ),
              const SizedBox(height: space20),
              _WhenPill(when: _occurredAt, onTap: _pickWhen),
              const SizedBox(height: space12),
              if (_kind != EntryKind.note) _noteSection(c),
              const SizedBox(height: space20),
              PrimaryButton(
                label: widget.isEditing ? 'Save changes' : 'Save',
                onPressed: _canSave ? _save : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    switch (_kind) {
      case EntryKind.event:
        return _EventBody(
          selected: _category,
          onSelect: (v) => setState(() => _category = v),
        );
      case EntryKind.sleep:
        return _SleepBody(
          hours: _sleepHours,
          disrupted: _sleepDisrupted,
          onHours: (v) => setState(() => _sleepHours = v),
          onDisrupted: (v) => setState(() => _sleepDisrupted = v),
        );
      case EntryKind.feeling:
        return _FeelingBody(
          mood: _mood,
          energy: _energy,
          onMood: (v) => setState(() => _mood = v),
          onEnergy: (v) => setState(() => _energy = v),
        );
      case EntryKind.medication:
        return _MedBody(
          taken: _medTaken,
          nameController: _medName,
          onTaken: (v) => setState(() => _medTaken = v),
        );
      case EntryKind.note:
        return _NoteField(controller: _note, autofocus: true, onChanged: () => setState(() {}));
    }
  }

  Widget _noteSection(AppColors c) {
    if (!_noteOpen) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Pressable(
          onTap: () => setState(() => _noteOpen = true),
          semanticLabel: 'Add a note',
          child: Container(
            constraints: const BoxConstraints(minHeight: kMinTapTarget),
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 18, color: c.accent),
                const SizedBox(width: space4),
                Text('Add a note',
                    style: TextStyle(color: c.accent, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );
    }
    return _NoteField(controller: _note, autofocus: false, onChanged: () => setState(() {}));
  }
}

// ── Kind picker ────────────────────────────────────────────────────────
class _KindPicker extends StatelessWidget {
  const _KindPicker({required this.selected, required this.onSelect});

  final EntryKind selected;
  final ValueChanged<EntryKind> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        for (final k in EntryKind.values) ...[
          Expanded(
            child: _KindSegment(
              kind: k,
              selected: k == selected,
              color: k.color(c),
              onTap: () => onSelect(k),
            ),
          ),
          if (k != EntryKind.values.last) const SizedBox(width: space8),
        ],
      ],
    );
  }
}

class _KindSegment extends StatelessWidget {
  const _KindSegment({
    required this.kind,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final EntryKind kind;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: kind.label,
      child: AnimatedContainer(
        duration: context.motion(motionFast),
        curve: motionEase,
        padding: const EdgeInsets.symmetric(vertical: space12, horizontal: space4),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : c.surfaceHigh,
          borderRadius: BorderRadius.circular(radiusMd),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.5) : c.hairline,
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(kind.icon, size: 22, color: selected ? color : c.textSecondary),
            const SizedBox(height: space4),
            Text(
              kind.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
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

// ── Event body ─────────────────────────────────────────────────────────
class _EventBody extends StatelessWidget {
  const _EventBody({required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('What happened'),
        const SizedBox(height: space12),
        Wrap(
          spacing: space8,
          runSpacing: space8,
          children: [
            for (final cat in kEventCategories)
              _SelectChip(
                label: cat,
                icon: iconForEventCategory(cat),
                selected: cat == selected,
                color: context.colors.event,
                onTap: () => onSelect(cat),
              ),
          ],
        ),
      ],
    );
  }
}

class _SelectChip extends StatelessWidget {
  const _SelectChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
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
        padding: const EdgeInsets.symmetric(horizontal: space12, vertical: space8),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : c.surfaceHigh,
          borderRadius: BorderRadius.circular(radiusPill),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.55) : c.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? color : c.textSecondary),
            const SizedBox(width: space8),
            Text(
              label,
              style: TextStyle(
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

// ── Sleep body ─────────────────────────────────────────────────────────
class _SleepBody extends StatelessWidget {
  const _SleepBody({
    required this.hours,
    required this.disrupted,
    required this.onHours,
    required this.onDisrupted,
  });

  final double hours;
  final bool disrupted;
  final ValueChanged<double> onHours;
  final ValueChanged<bool> onDisrupted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = hours == hours.roundToDouble()
        ? hours.toStringAsFixed(0)
        : hours.toStringAsFixed(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Hours slept'),
        const SizedBox(height: space12),
        Row(
          children: [
            _StepButton(
              icon: Icons.remove_rounded,
              semanticLabel: 'Less sleep, half hour',
              onTap: hours > 0 ? () => onHours((hours - 0.5).clamp(0, 14)) : null,
            ),
            Expanded(
              child: Semantics(
                label: '$label hours slept',
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: label,
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                          letterSpacing: -1,
                        ),
                      ),
                      TextSpan(
                        text: '  h',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600, color: c.textMuted),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
            _StepButton(
              icon: Icons.add_rounded,
              semanticLabel: 'More sleep, half hour',
              onTap: hours < 14 ? () => onHours((hours + 0.5).clamp(0, 14)) : null,
            ),
          ],
        ),
        const SizedBox(height: space16),
        _ToggleRow(
          icon: Icons.bedtime_off_rounded,
          label: 'Sleep routine disrupted',
          value: disrupted,
          onChanged: onDisrupted,
          color: c.sleep,
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, this.onTap, this.semanticLabel});
  final IconData icon;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onTap != null;
    return Pressable(
      onTap: onTap == null ? null : () { HapticFeedback.selectionClick(); onTap!(); },
      semanticLabel: semanticLabel,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: c.surfaceHigh,
          shape: BoxShape.circle,
          border: Border.all(color: c.hairline),
        ),
        child: Icon(icon, color: enabled ? c.textPrimary : c.textMuted),
      ),
    );
  }
}

// ── Feeling body ───────────────────────────────────────────────────────
class _FeelingBody extends StatelessWidget {
  const _FeelingBody({
    required this.mood,
    required this.energy,
    required this.onMood,
    required this.onEnergy,
  });

  final int? mood;
  final int? energy;
  final ValueChanged<int> onMood;
  final ValueChanged<int> onEnergy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('How you feel'),
        const SizedBox(height: space12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (int v = 1; v <= 5; v++)
              _MoodFace(
                value: v,
                selected: mood == v,
                color: c.feeling,
                onTap: () { HapticFeedback.selectionClick(); onMood(v); },
              ),
          ],
        ),
        const SizedBox(height: space20),
        Row(
          children: [
            const SectionLabel('Energy'),
            const SizedBox(width: space8),
            Text('optional', style: TextStyle(fontSize: 11, color: c.textMuted)),
          ],
        ),
        const SizedBox(height: space12),
        Row(
          children: [
            for (int v = 1; v <= 5; v++) ...[
              Expanded(
                child: _EnergyDot(
                  value: v,
                  filled: energy != null && v <= energy!,
                  color: c.energy,
                  onTap: () { HapticFeedback.selectionClick(); onEnergy(v); },
                ),
              ),
              if (v < 5) const SizedBox(width: space8),
            ],
          ],
        ),
      ],
    );
  }
}

class _MoodFace extends StatelessWidget {
  const _MoodFace({
    required this.value,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: 'Mood ${moodLabel(value).toLowerCase()}',
      child: AnimatedScale(
        scale: selected ? 1.08 : 1.0,
        duration: context.motion(motionFast),
        curve: motionEase,
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: selected ? color.withValues(alpha: 0.18) : c.surfaceHigh,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? color : c.hairline,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Icon(moodIcon(value),
                  color: selected ? color : c.textSecondary, size: 28),
            ),
            const SizedBox(height: space4),
            Text(
              moodLabel(value),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: selected ? c.textPrimary : c.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnergyDot extends StatelessWidget {
  const _EnergyDot({
    required this.value,
    required this.filled,
    required this.color,
    required this.onTap,
  });
  final int value;
  final bool filled;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // The visible bar stays 12px, but a transparent inset lifts the actual hit
    // area to a comfortable ~48px so the control is easy to hit and passes
    // touch-target guidance.
    return Pressable(
      onTap: onTap,
      selected: filled,
      semanticLabel: 'Energy level $value of 5',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: AnimatedContainer(
          duration: context.motion(motionFast),
          height: 12,
          decoration: BoxDecoration(
            color: filled ? color : c.hairline,
            borderRadius: BorderRadius.circular(radiusPill),
          ),
        ),
      ),
    );
  }
}

// ── Medication body ────────────────────────────────────────────────────
class _MedBody extends StatelessWidget {
  const _MedBody({
    required this.taken,
    required this.nameController,
    required this.onTaken,
  });

  final bool taken;
  final TextEditingController nameController;
  final ValueChanged<bool> onTaken;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Medication'),
        const SizedBox(height: space12),
        Row(
          children: [
            Expanded(
              child: _BigChoice(
                label: 'Taken',
                icon: Icons.check_rounded,
                selected: taken,
                color: c.medication,
                onTap: () { HapticFeedback.selectionClick(); onTaken(true); },
              ),
            ),
            const SizedBox(width: space12),
            Expanded(
              child: _BigChoice(
                label: 'Missed',
                icon: Icons.close_rounded,
                selected: !taken,
                color: c.danger,
                onTap: () { HapticFeedback.selectionClick(); onTaken(false); },
              ),
            ),
          ],
        ),
        const SizedBox(height: space12),
        TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Medication name (optional)',
            hintText: 'e.g. Ibuprofen',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
      ],
    );
  }
}

class _BigChoice extends StatelessWidget {
  const _BigChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: context.motion(motionFast),
        padding: const EdgeInsets.symmetric(vertical: space16),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : c.surfaceHigh,
          borderRadius: BorderRadius.circular(radiusMd),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.55) : c.hairline,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? color : c.textSecondary),
            const SizedBox(width: space8),
            Text(
              label,
              style: TextStyle(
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

// ── Shared small controls ──────────────────────────────────────────────
class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.color,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        label: label,
        child: Pressable(
          onTap: () { HapticFeedback.selectionClick(); onChanged(!value); },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: space16, vertical: space12),
            decoration: BoxDecoration(
              color: c.surfaceHigh,
              borderRadius: BorderRadius.circular(radiusMd),
              border: Border.all(color: c.hairline),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: value ? color : c.textSecondary),
                const SizedBox(width: space12),
                Expanded(
                  child: Text(label,
                      style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w500)),
                ),
                ExcludeSemantics(
                  child: Switch(
                    value: value,
                    onChanged: (v) { HapticFeedback.selectionClick(); onChanged(v); },
                    activeThumbColor: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteField extends StatelessWidget {
  const _NoteField({
    required this.controller,
    required this.autofocus,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool autofocus;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      maxLines: 4,
      minLines: 2,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) => onChanged(),
      decoration: const InputDecoration(
        // A persistent label (not just hintText, which disappears once
        // there's a value and isn't reliably exposed as the field's
        // accessible name) so screen-reader and low-vision users always
        // know what this field is for.
        labelText: 'Note',
        hintText: 'Write freely…',
        border: OutlineInputBorder(),
      ),
    );
  }
}

// ── When pill ──────────────────────────────────────────────────────────
class _WhenPill extends StatelessWidget {
  const _WhenPill({required this.when, required this.onTap});
  final DateTime when;
  final VoidCallback onTap;

  String _label() {
    final now = DateTime.now();
    final d = DateTime(when.year, when.month, when.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(d).inDays;
    final h = when.hour % 12 == 0 ? 12 : when.hour % 12;
    final m = when.minute.toString().padLeft(2, '0');
    final period = when.hour < 12 ? 'AM' : 'PM';
    final time = '$h:$m $period';
    if (diff == 0) {
      if (now.difference(when).inMinutes.abs() < 2) return 'Just now';
      return 'Today, $time';
    }
    if (diff == 1) return 'Yesterday, $time';
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[when.month - 1]} ${when.day}, $time';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: space16, vertical: space12),
        decoration: BoxDecoration(
          color: c.surfaceHigh,
          borderRadius: BorderRadius.circular(radiusMd),
          border: Border.all(color: c.hairline),
        ),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, size: 18, color: c.textSecondary),
            const SizedBox(width: space12),
            Text('When', style: TextStyle(color: c.textSecondary)),
            const Spacer(),
            Text(_label(),
                style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600)),
            const SizedBox(width: space4),
            Icon(Icons.expand_more_rounded, size: 18, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

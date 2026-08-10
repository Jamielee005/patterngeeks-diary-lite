import 'entry_kind.dart';

/// A single check-in. One flexible record whose meaningful fields depend on
/// [kind] — an event carries a [category], sleep carries [sleepHours], a
/// feeling carries [mood]/[energy], and so on. Everything a kind doesn't use
/// stays null. Persisted as JSON in shared_preferences (see JournalStore).
class JournalEntry {
  final String id;
  final EntryKind kind;

  /// When the thing happened (user-controllable), distinct from when it was
  /// typed. Timeline order and day-grouping key off this.
  final DateTime occurredAt;

  /// Free-text note. Always available, never required except for [kind.note].
  final String note;

  // ── event ──
  final String? category;

  // ── feeling ──
  final int? mood; // 1..5
  final int? energy; // 1..5, optional

  // ── sleep ──
  final double? sleepHours;
  final bool sleepDisrupted;

  // ── medication ──
  final bool? medTaken; // true = taken, false = missed
  final String? medName;

  const JournalEntry({
    required this.id,
    required this.kind,
    required this.occurredAt,
    this.note = '',
    this.category,
    this.mood,
    this.energy,
    this.sleepHours,
    this.sleepDisrupted = false,
    this.medTaken,
    this.medName,
  });

  JournalEntry copyWith({
    EntryKind? kind,
    DateTime? occurredAt,
    String? note,
    String? category,
    int? mood,
    int? energy,
    double? sleepHours,
    bool? sleepDisrupted,
    bool? medTaken,
    String? medName,
  }) {
    return JournalEntry(
      id: id,
      kind: kind ?? this.kind,
      occurredAt: occurredAt ?? this.occurredAt,
      note: note ?? this.note,
      category: category ?? this.category,
      mood: mood ?? this.mood,
      energy: energy ?? this.energy,
      sleepHours: sleepHours ?? this.sleepHours,
      sleepDisrupted: sleepDisrupted ?? this.sleepDisrupted,
      medTaken: medTaken ?? this.medTaken,
      medName: medName ?? this.medName,
    );
  }

  // ── Display helpers ────────────────────────────────────────────────
  // Titles are factual restatements of what the user entered — never an
  // interpretation or inference.

  String get displayTitle {
    switch (kind) {
      case EntryKind.event:
        final c = category ?? 'moment';
        return c[0].toUpperCase() + c.substring(1);
      case EntryKind.sleep:
        if (sleepHours != null) return 'Slept ${_trimHours(sleepHours!)}h';
        return 'Sleep';
      case EntryKind.feeling:
        return mood != null ? 'Feeling ${moodLabel(mood!).toLowerCase()}' : 'Feeling';
      case EntryKind.medication:
        final base = medTaken == false ? 'Medication missed' : 'Medication taken';
        return medName != null && medName!.isNotEmpty ? '$base · $medName' : base;
      case EntryKind.note:
        final firstLine = note.trim().split('\n').first;
        return firstLine.isEmpty ? 'Note' : firstLine;
    }
  }

  /// Secondary line under the title in the timeline — structured detail for
  /// non-note kinds, or the note snippet. Empty string when there's nothing to
  /// add (the tile hides the line rather than showing a placeholder).
  String get displaySubtitle {
    switch (kind) {
      case EntryKind.sleep:
        final parts = <String>[];
        if (sleepDisrupted) parts.add('Routine disrupted');
        if (note.trim().isNotEmpty) parts.add(note.trim());
        return parts.join(' · ');
      case EntryKind.feeling:
        final parts = <String>[];
        if (energy != null) parts.add('Energy ${energyLabel(energy!)}');
        if (note.trim().isNotEmpty) parts.add(note.trim());
        return parts.join(' · ');
      case EntryKind.note:
        // The note itself is the title; show the remaining lines if any.
        final lines = note.trim().split('\n');
        return lines.length > 1 ? lines.sublist(1).join(' ').trim() : '';
      case EntryKind.event:
      case EntryKind.medication:
        return note.trim();
    }
  }

  static String _trimHours(double h) {
    // 7.0 -> "7", 7.5 -> "7.5"
    return h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);
  }

  // ── Serialization ──────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.id,
        'occurredAt': occurredAt.toIso8601String(),
        'note': note,
        'category': category,
        'mood': mood,
        'energy': energy,
        'sleepHours': sleepHours,
        'sleepDisrupted': sleepDisrupted,
        'medTaken': medTaken,
        'medName': medName,
      };

  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
        id: j['id'] as String,
        kind: EntryKindX.fromId(j['kind'] as String? ?? 'note'),
        occurredAt: DateTime.parse(j['occurredAt'] as String),
        note: (j['note'] as String?) ?? '',
        category: j['category'] as String?,
        mood: (j['mood'] as num?)?.toInt(),
        energy: (j['energy'] as num?)?.toInt(),
        sleepHours: (j['sleepHours'] as num?)?.toDouble(),
        sleepDisrupted: (j['sleepDisrupted'] as bool?) ?? false,
        medTaken: j['medTaken'] as bool?,
        medName: j['medName'] as String?,
      );

  /// Upgrades a record from the previous "Log Symptom / Note" schema
  /// ({id, dateTime, note/description, category ∈ aura|seizure|medication|
  /// fever|sleep|sleep disruption|mood|other}) into a [JournalEntry], so
  /// nothing a user already logged is lost on this redesign.
  factory JournalEntry.fromLegacyDiary(Map<String, dynamic> j) {
    final id = j['id'] as String;
    final when = DateTime.parse(j['dateTime'] as String);
    final note = (j['note'] ?? j['description'] ?? '') as String;
    final cat = (j['category'] ?? 'other') as String;

    switch (cat) {
      case 'medication':
        return JournalEntry(
            id: id, kind: EntryKind.medication, occurredAt: when, note: note, medTaken: true);
      case 'sleep':
        return JournalEntry(id: id, kind: EntryKind.sleep, occurredAt: when, note: note);
      case 'sleep disruption':
        return JournalEntry(
            id: id, kind: EntryKind.sleep, occurredAt: when, note: note, sleepDisrupted: true);
      case 'mood':
        return JournalEntry(id: id, kind: EntryKind.feeling, occurredAt: when, note: note);
      default: // aura, seizure, fever, nausea, headache, other, or unknown
        return JournalEntry(
            id: id, kind: EntryKind.event, occurredAt: when, note: note, category: cat);
    }
  }
}

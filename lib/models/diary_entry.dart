/// A single diary entry: a free-text note tagged with a symptom category
/// and the wall-clock time it was logged.
///
/// Ported (lite) from the flutter-demo "Log Symptom / Note" feature. That
/// app backed entries with sqflite and an int primary key; this lightweight
/// app keeps its shared_preferences storage, so the id is a String (uuid).
/// The session-linkage concept from the original (linkedMarkerIds) is
/// dropped here — this app has no recording sessions to link against.
class DiaryEntry {
  final String id;
  final DateTime dateTime;

  /// Free-text body of the note. May be empty (a bare category log).
  final String note;

  /// Symptom category, e.g. 'aura', 'seizure', 'medication', 'mood', 'other'.
  /// Kept as a free-form string (not an enum) so the vocabulary can grow
  /// without a code change — mirrors the original feature's design.
  final String category;

  const DiaryEntry({
    required this.id,
    required this.dateTime,
    required this.note,
    required this.category,
  });

  DiaryEntry copyWith({String? note, String? category}) => DiaryEntry(
        id: id,
        dateTime: dateTime,
        note: note ?? this.note,
        category: category ?? this.category,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateTime': dateTime.toIso8601String(),
        'note': note,
        'category': category,
      };

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
        id: json['id'] as String,
        dateTime: DateTime.parse(json['dateTime'] as String),
        // Tolerant of the pre-port schema, which used 'description'.
        note: (json['note'] ?? json['description'] ?? '') as String,
        category: (json['category'] ?? 'other') as String,
      );
}

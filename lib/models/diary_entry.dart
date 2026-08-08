class DiaryEntry {
  final String id;
  final DateTime dateTime;
  final String description;
  final int? durationMinutes;

  DiaryEntry({
    required this.id,
    required this.dateTime,
    required this.description,
    this.durationMinutes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateTime': dateTime.toIso8601String(),
        'description': description,
        'durationMinutes': durationMinutes,
      };

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
        id: json['id'] as String,
        dateTime: DateTime.parse(json['dateTime'] as String),
        description: json['description'] as String,
        durationMinutes: json['durationMinutes'] as int?,
      );
}

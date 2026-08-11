import 'entry_kind.dart';
import 'journal_entry.dart';

/// A plain-arithmetic summary of the last seven days.
///
/// Every field here is either a *count* of things the user recorded or a simple
/// *average* of numbers the user typed — nothing more. This class deliberately
/// draws no conclusions, makes no predictions, and never characterises a trend
/// as good or bad. It exists to help someone see what they already recorded,
/// not to interpret it. The UI must present these as "what you logged", clearly
/// distinct from measurement or diagnosis.
class WeekSummary {
  const WeekSummary({
    required this.totalCheckIns,
    required this.daysLogged,
    required this.eventCount,
    required this.averageSleepHours,
    required this.nightsSleepLogged,
    required this.feelingCount,
    required this.topMood,
    required this.medsTaken,
    required this.medsMissed,
  });

  /// Total entries whose [JournalEntry.occurredAt] falls in the window.
  final int totalCheckIns;

  /// Distinct calendar days (0–7) with at least one entry.
  final int daysLogged;

  /// Number of "moment"/event entries.
  final int eventCount;

  /// Mean of the sleep-hours the user entered, or null if none were logged.
  /// An average, not a measurement — labelled as such in the UI.
  final double? averageSleepHours;
  final int nightsSleepLogged;

  final int feelingCount;

  /// The most frequently chosen mood value (1–5) among feeling entries, or null
  /// if none. "Most often" — a tally, never "your mood was X".
  final int? topMood;

  final int medsTaken;
  final int medsMissed;

  bool get isEmpty => totalCheckIns == 0;

  /// Builds the summary for the seven calendar days ending on [reference]'s day
  /// (inclusive). [reference] is passed in rather than read from the clock so
  /// this stays a pure function — trivial to test and free of hidden state.
  factory WeekSummary.forWeekEnding(
    List<JournalEntry> entries,
    DateTime reference,
  ) {
    final endDay = DateTime(reference.year, reference.month, reference.day);
    final startDay = endDay.subtract(const Duration(days: 6));

    bool inWindow(DateTime t) {
      final d = DateTime(t.year, t.month, t.day);
      return !d.isBefore(startDay) && !d.isAfter(endDay);
    }

    final days = <DateTime>{};
    var total = 0, events = 0, feelings = 0, medsTaken = 0, medsMissed = 0;
    var sleepSum = 0.0, sleepNights = 0;
    final moodTally = <int, int>{};

    for (final e in entries) {
      if (!inWindow(e.occurredAt)) continue;
      total++;
      days.add(DateTime(e.occurredAt.year, e.occurredAt.month, e.occurredAt.day));
      switch (e.kind) {
        case EntryKind.event:
          events++;
        case EntryKind.sleep:
          if (e.sleepHours != null) {
            sleepSum += e.sleepHours!;
            sleepNights++;
          }
        case EntryKind.feeling:
          feelings++;
          if (e.mood != null) moodTally[e.mood!] = (moodTally[e.mood!] ?? 0) + 1;
        case EntryKind.medication:
          if (e.medTaken == false) {
            medsMissed++;
          } else {
            medsTaken++;
          }
        case EntryKind.note:
          break;
      }
    }

    int? topMood;
    var best = 0;
    moodTally.forEach((mood, count) {
      if (count > best) {
        best = count;
        topMood = mood;
      }
    });

    return WeekSummary(
      totalCheckIns: total,
      daysLogged: days.length,
      eventCount: events,
      averageSleepHours: sleepNights == 0 ? null : sleepSum / sleepNights,
      nightsSleepLogged: sleepNights,
      feelingCount: feelings,
      topMood: topMood,
      medsTaken: medsTaken,
      medsMissed: medsMissed,
    );
  }
}

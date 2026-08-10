import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// The five things a person checks in about. Deliberately small — each maps to
/// a distinct, meaningful moment of a day, not an open-ended taxonomy of forms.
enum EntryKind { event, sleep, feeling, medication, note }

extension EntryKindX on EntryKind {
  /// Stable storage key — never localize or reorder these.
  String get id => switch (this) {
        EntryKind.event => 'event',
        EntryKind.sleep => 'sleep',
        EntryKind.feeling => 'feeling',
        EntryKind.medication => 'medication',
        EntryKind.note => 'note',
      };

  /// Short human label used on the picker and filters.
  String get label => switch (this) {
        EntryKind.event => 'Moment',
        EntryKind.sleep => 'Sleep',
        EntryKind.feeling => 'Feeling',
        EntryKind.medication => 'Meds',
        EntryKind.note => 'Note',
      };

  /// One-line invitation used as the picker subtitle.
  String get prompt => switch (this) {
        EntryKind.event => 'Something happened',
        EntryKind.sleep => 'How you slept',
        EntryKind.feeling => 'How you feel',
        EntryKind.medication => 'Took your meds',
        EntryKind.note => 'Jot a thought',
      };

  IconData get icon => switch (this) {
        EntryKind.event => Icons.bolt_rounded,
        EntryKind.sleep => Icons.bedtime_rounded,
        EntryKind.feeling => Icons.favorite_rounded,
        EntryKind.medication => Icons.medication_rounded,
        EntryKind.note => Icons.edit_note_rounded,
      };

  Color color(AppColors c) => switch (this) {
        EntryKind.event => c.event,
        EntryKind.sleep => c.sleep,
        EntryKind.feeling => c.feeling,
        EntryKind.medication => c.medication,
        EntryKind.note => c.note,
      };

  static EntryKind fromId(String id) {
    return EntryKind.values.firstWhere(
      (k) => k.id == id,
      orElse: () => EntryKind.note,
    );
  }
}

/// The sub-types for [EntryKind.event] — free-form strings so the vocabulary
/// can grow without a code change. Ordered most-common first for quick tapping.
const List<String> kEventCategories = [
  'seizure',
  'aura',
  'headache',
  'fever',
  'nausea',
  'other',
];

const Map<String, IconData> kEventCategoryIcons = {
  'seizure': Icons.bolt_rounded,
  'aura': Icons.blur_on_rounded,
  'headache': Icons.psychology_alt_rounded,
  'fever': Icons.thermostat_rounded,
  'nausea': Icons.sick_rounded,
  'other': Icons.more_horiz_rounded,
};

IconData iconForEventCategory(String category) =>
    kEventCategoryIcons[category] ?? Icons.circle;

/// Five-point mood scale, low → high. Index 0 is unused so values read 1..5.
const List<String> kMoodLabels = ['', 'Rough', 'Low', 'Okay', 'Good', 'Great'];

const List<IconData> kMoodIcons = [
  Icons.circle,
  Icons.sentiment_very_dissatisfied_rounded,
  Icons.sentiment_dissatisfied_rounded,
  Icons.sentiment_neutral_rounded,
  Icons.sentiment_satisfied_rounded,
  Icons.sentiment_very_satisfied_rounded,
];

String moodLabel(int value) =>
    (value >= 1 && value <= 5) ? kMoodLabels[value] : 'Feeling';

IconData moodIcon(int value) =>
    (value >= 1 && value <= 5) ? kMoodIcons[value] : Icons.favorite_rounded;

/// Five-point energy scale, low → high.
String energyLabel(int value) =>
    const ['', 'very low', 'low', 'steady', 'high', 'very high'][value.clamp(0, 5)];

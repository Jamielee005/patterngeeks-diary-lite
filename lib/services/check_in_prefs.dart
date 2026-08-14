import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/entry_kind.dart';

/// Remembers the small, non-sensitive choices a person tends to repeat, so a
/// new check-in can start from where they usually land instead of a cold form.
///
/// This is deliberately modest personalization: it only ever stores the *last*
/// value for each field, all on-device, and only nudges the starting state of a
/// brand-new entry. Nothing here infers anything about the user or leaves the
/// phone. Editing an existing entry never reads these.
class CheckInPrefs {
  static const _kLastKind = 'ci_last_kind';
  static const _kLastCategory = 'ci_last_category';
  static const _kLastSleepHours = 'ci_last_sleep_hours';
  static const _kLastMedName = 'ci_last_med_name';

  EntryKind? lastKind;
  String? lastCategory;
  double? lastSleepHours;
  String? lastMedName;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final kindId = prefs.getString(_kLastKind);
    lastKind = kindId == null ? null : EntryKindX.fromId(kindId);
    lastCategory = prefs.getString(_kLastCategory);
    lastSleepHours = prefs.getDouble(_kLastSleepHours);
    lastMedName = prefs.getString(_kLastMedName);
  }

  /// Records the choices from a just-saved entry. Silent no-op on failure —
  /// a remembered default is a convenience, never something worth an error.
  Future<void> remember({
    required EntryKind kind,
    String? category,
    double? sleepHours,
    String? medName,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      lastKind = kind;
      await prefs.setString(_kLastKind, kind.id);

      if (category != null && category.isNotEmpty) {
        lastCategory = category;
        await prefs.setString(_kLastCategory, category);
      }
      if (sleepHours != null) {
        lastSleepHours = sleepHours;
        await prefs.setDouble(_kLastSleepHours, sleepHours);
      }
      if (medName != null && medName.isNotEmpty) {
        lastMedName = medName;
        await prefs.setString(_kLastMedName, medName);
      }
    } catch (e) {
      // Documented contract: a remembered default is a convenience, never
      // something worth failing the check-in that's already been saved.
      debugPrint('CheckInPrefs: could not remember last choices ($e)');
    }
  }
}

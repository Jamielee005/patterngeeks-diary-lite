import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/journal_entry.dart';

/// Local persistence for journal entries — a single JSON array in
/// shared_preferences. Lightweight by design; all reads return entries
/// newest-first by [JournalEntry.occurredAt].
///
/// On first read it transparently migrates the previous "Log Symptom / Note"
/// data (stored under [_legacyKey]) into the new schema, then writes it under
/// [_key] and leaves the legacy blob untouched as a safety net.
class JournalStore {
  static const _key = 'journal_entries_v1';
  static const _legacyKey = 'diary_entries';

  Future<List<JournalEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();

    final raw = prefs.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      return _decode(raw);
    }

    // No v1 data yet — attempt a one-time migration from the old schema.
    final legacy = prefs.getString(_legacyKey);
    if (legacy != null && legacy.isNotEmpty) {
      final migrated = _decodeLegacy(legacy);
      if (migrated.isNotEmpty) {
        await _save(prefs, migrated);
        return _sorted(migrated);
      }
    }
    return const [];
  }

  Future<List<JournalEntry>> add(JournalEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = await load()
      ..add(entry);
    return _persist(prefs, entries);
  }

  Future<List<JournalEntry>> update(JournalEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = await load();
    final i = entries.indexWhere((e) => e.id == entry.id);
    if (i != -1) entries[i] = entry;
    return _persist(prefs, entries);
  }

  Future<List<JournalEntry>> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = await load()..removeWhere((e) => e.id == id);
    return _persist(prefs, entries);
  }

  Future<List<JournalEntry>> _persist(
      SharedPreferences prefs, List<JournalEntry> entries) async {
    final sorted = _sorted(entries);
    await _save(prefs, sorted);
    return sorted;
  }

  Future<void> _save(SharedPreferences prefs, List<JournalEntry> entries) async {
    await prefs.setString(
        _key, jsonEncode(entries.map((e) => e.toJson()).toList()));
  }

  List<JournalEntry> _decode(String raw) {
    final list = (jsonDecode(raw) as List)
        .map((e) => JournalEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    return _sorted(list);
  }

  List<JournalEntry> _decodeLegacy(String raw) {
    return (jsonDecode(raw) as List)
        .map((e) => JournalEntry.fromLegacyDiary(e as Map<String, dynamic>))
        .toList();
  }

  List<JournalEntry> _sorted(List<JournalEntry> entries) {
    entries.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return entries;
  }
}

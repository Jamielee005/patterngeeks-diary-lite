import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/journal_entry.dart';

/// Local persistence for journal entries — a single JSON array in
/// shared_preferences, mirrored by an in-memory cache so the common
/// add/update/delete path never re-reads disk or re-runs migration.
///
/// On first read it transparently migrates the previous "Log Symptom / Note"
/// data (stored under [_legacyKey]) into the new schema, then writes it under
/// [_key] and leaves the legacy blob untouched as a safety net.
///
/// Resilience: a corrupt store must never crash the app on launch (that would
/// be a permanent crash-loop for a real user). Instead the bad blob is set
/// aside under [_corruptKey] and the app starts clean rather than losing the
/// chance to recover it later.
class JournalStore {
  static const _key = 'journal_entries_v1';
  static const _legacyKey = 'diary_entries';
  static const _corruptKey = 'journal_entries_v1_corrupt';

  List<JournalEntry>? _cache;

  /// True when the last load quarantined an unreadable store. The UI can use
  /// this to reassure the user rather than silently swallow the situation.
  bool lastLoadRecovered = false;

  /// Drops the in-memory cache so the next [load] re-reads from disk. Used by
  /// pull-to-refresh, which should reflect any change made outside this store.
  void invalidate() => _cache = null;

  Future<List<JournalEntry>> load() async {
    if (_cache != null) return List.unmodifiable(_cache!);

    final prefs = await SharedPreferences.getInstance();
    lastLoadRecovered = false;

    final raw = prefs.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      final decoded = _tryDecode(raw);
      if (decoded != null) {
        _cache = _sorted(decoded);
        return List.unmodifiable(_cache!);
      }
      // Unreadable — quarantine the blob so nothing is silently destroyed,
      // then continue with an empty (but writable) store.
      await prefs.setString(_corruptKey, raw);
      await prefs.remove(_key);
      lastLoadRecovered = true;
      _cache = [];
      return const [];
    }

    // No v1 data yet — attempt a one-time migration from the old schema.
    final legacy = prefs.getString(_legacyKey);
    if (legacy != null && legacy.isNotEmpty) {
      final migrated = _tryDecodeLegacy(legacy);
      if (migrated != null && migrated.isNotEmpty) {
        _cache = _sorted(migrated);
        await _save(prefs, _cache!);
        return List.unmodifiable(_cache!);
      }
    }

    _cache = [];
    return const [];
  }

  Future<List<JournalEntry>> add(JournalEntry entry) async {
    final entries = await load();
    return _persist([...entries, entry]);
  }

  Future<List<JournalEntry>> update(JournalEntry entry) async {
    final entries = [...await load()];
    final i = entries.indexWhere((e) => e.id == entry.id);
    if (i != -1) {
      entries[i] = entry;
    } else {
      entries.add(entry);
    }
    return _persist(entries);
  }

  Future<List<JournalEntry>> delete(String id) async {
    final entries = [...await load()]..removeWhere((e) => e.id == id);
    return _persist(entries);
  }

  Future<List<JournalEntry>> _persist(List<JournalEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final sorted = _sorted(entries);
    _cache = sorted;
    await _save(prefs, sorted);
    return List.unmodifiable(sorted);
  }

  Future<void> _save(SharedPreferences prefs, List<JournalEntry> entries) async {
    await prefs.setString(
        _key, jsonEncode(entries.map((e) => e.toJson()).toList()));
  }

  List<JournalEntry>? _tryDecode(String raw) {
    try {
      return (jsonDecode(raw) as List)
          .map((e) => JournalEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('JournalStore: could not decode entries ($e)');
      return null;
    }
  }

  List<JournalEntry>? _tryDecodeLegacy(String raw) {
    try {
      return (jsonDecode(raw) as List)
          .map((e) => JournalEntry.fromLegacyDiary(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('JournalStore: could not migrate legacy entries ($e)');
      return null;
    }
  }

  List<JournalEntry> _sorted(List<JournalEntry> entries) {
    final list = [...entries]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return list;
  }
}

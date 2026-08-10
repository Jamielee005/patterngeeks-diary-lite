import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/diary_entry.dart';

/// Local persistence for diary entries. Backed by shared_preferences (one
/// JSON blob under [_storageKey]) — the lite counterpart to flutter-demo's
/// sqflite EventStore. All reads return entries newest-first.
class DiaryStorageService {
  static const _storageKey = 'diary_entries';

  Future<List<DiaryEntry>> loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];

    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    final entries = decoded
        .map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    _sortNewestFirst(entries);
    return entries;
  }

  Future<void> saveEntries(List<DiaryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(entries.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<List<DiaryEntry>> addEntry(DiaryEntry entry) async {
    final entries = await loadEntries();
    entries.add(entry);
    _sortNewestFirst(entries);
    await saveEntries(entries);
    return entries;
  }

  /// Overwrites the note/category of an existing entry in place, matched by
  /// id. When it was logged (dateTime) is never changed by an edit — editing
  /// the text shouldn't silently move when the moment happened.
  Future<List<DiaryEntry>> updateEntry(DiaryEntry entry) async {
    final entries = await loadEntries();
    final index = entries.indexWhere((e) => e.id == entry.id);
    if (index != -1) {
      entries[index] = entries[index].copyWith(
        note: entry.note,
        category: entry.category,
      );
    }
    _sortNewestFirst(entries);
    await saveEntries(entries);
    return entries;
  }

  Future<List<DiaryEntry>> deleteEntry(String id) async {
    final entries = await loadEntries();
    entries.removeWhere((e) => e.id == id);
    await saveEntries(entries);
    return entries;
  }

  void _sortNewestFirst(List<DiaryEntry> entries) {
    entries.sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }
}

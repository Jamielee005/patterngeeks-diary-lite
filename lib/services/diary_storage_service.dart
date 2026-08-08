import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/diary_entry.dart';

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
    entries.sort((a, b) => b.dateTime.compareTo(a.dateTime));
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
    await saveEntries(entries);
    entries.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return entries;
  }

  Future<List<DiaryEntry>> deleteEntry(String id) async {
    final entries = await loadEntries();
    entries.removeWhere((e) => e.id == id);
    await saveEntries(entries);
    return entries;
  }
}

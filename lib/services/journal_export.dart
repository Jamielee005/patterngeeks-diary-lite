import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/day_section.dart';
import '../models/entry_kind.dart';
import '../models/journal_entry.dart';

enum ExportFormat { csv, text }

extension ExportFormatX on ExportFormat {
  String get label => switch (this) {
        ExportFormat.csv => 'Spreadsheet (CSV)',
        ExportFormat.text => 'Readable text',
      };
  String get extension => switch (this) {
        ExportFormat.csv => 'csv',
        ExportFormat.text => 'txt',
      };
  String get mime => switch (this) {
        ExportFormat.csv => 'text/csv',
        ExportFormat.text => 'text/plain',
      };
}

/// Turns journal entries into shareable documents.
///
/// Honesty contract: an export is a faithful transcript of *what the user
/// entered*. It adds no interpretation, no derived metrics, and no averages —
/// only the raw fields, plus a header that states plainly it is a personal
/// record and not a medical document. This keeps the boundary between
/// user-entered data and anything calculated intact even once the data leaves
/// the app.
class JournalExport {
  /// One-line statement of what the document is (and isn't). Shown to the user
  /// before export and embedded at the top of every export.
  static const provenance =
      'A personal record of what you entered in PatternGeeks Journal. '
      'It is not a medical document and contains no measurements or diagnoses.';

  /// Comma-separated values, one row per entry, newest first. Every meaningful
  /// field gets a column; unused fields for a given kind are left blank.
  static String toCsv(List<JournalEntry> entries, {DateTime? generatedAt}) {
    final rows = <String>[];
    // A leading comment line keeps the provenance with the data without
    // breaking the header row for spreadsheet apps.
    rows.add('# ${_csvEscape(provenance)}');
    rows.add([
      'Date',
      'Time',
      'Kind',
      'Category',
      'Mood',
      'Energy',
      'Sleep hours',
      'Sleep disrupted',
      'Medication taken',
      'Medication name',
      'Note',
    ].map(_csvEscape).join(','));

    for (final e in entries) {
      rows.add([
        DateFormat('yyyy-MM-dd').format(e.occurredAt),
        DateFormat('HH:mm').format(e.occurredAt),
        e.kind.label,
        e.category ?? '',
        e.mood == null ? '' : moodLabel(e.mood!),
        e.energy == null ? '' : energyLabel(e.energy!),
        e.sleepHours == null ? '' : _trimHours(e.sleepHours!),
        e.kind == EntryKind.sleep ? (e.sleepDisrupted ? 'yes' : 'no') : '',
        e.medTaken == null ? '' : (e.medTaken! ? 'yes' : 'no'),
        e.medName ?? '',
        e.note.replaceAll('\n', ' ').trim(),
      ].map(_csvEscape).join(','));
    }
    return rows.join('\n');
  }

  /// Human-readable report grouped by day — the format to hand to a clinician.
  static String toReadableText(List<JournalEntry> entries, {DateTime? generatedAt}) {
    final now = generatedAt ?? DateTime.now();
    final b = StringBuffer()
      ..writeln('PatternGeeks Journal')
      ..writeln(provenance)
      ..writeln();

    if (entries.isEmpty) {
      b.writeln('No entries in this range.');
      return b.toString();
    }

    final first = entries.last.occurredAt;
    final last = entries.first.occurredAt;
    final fmt = DateFormat('MMM d, yyyy');
    b
      ..writeln('${entries.length} ${entries.length == 1 ? 'entry' : 'entries'} · '
          '${fmt.format(first)} – ${fmt.format(last)}')
      ..writeln('Generated ${DateFormat('MMM d, yyyy · h:mm a').format(now)}')
      ..writeln();

    for (final section in groupEntriesByDay(entries)) {
      b.writeln(dayLabel(section.day, now: now).toUpperCase());
      for (final e in section.entries) {
        final time = DateFormat('h:mm a').format(e.occurredAt);
        b.writeln('  $time  ${e.displayTitle}');
        final detail = _detailLine(e);
        if (detail.isNotEmpty) b.writeln('          $detail');
        final note = e.note.trim();
        if (note.isNotEmpty && e.kind != EntryKind.note) {
          b.writeln('          note: ${note.replaceAll('\n', ' ')}');
        }
      }
      b.writeln();
    }
    return b.toString().trimRight();
  }

  /// Writes the export to a temporary file and opens the OS share sheet.
  /// Returns false if there was nothing to share.
  static Future<bool> share(
    List<JournalEntry> entries,
    ExportFormat format, {
    DateTime? generatedAt,
  }) async {
    if (entries.isEmpty) return false;
    final now = generatedAt ?? DateTime.now();
    final content = format == ExportFormat.csv
        ? toCsv(entries, generatedAt: now)
        : toReadableText(entries, generatedAt: now);

    final stamp = DateFormat('yyyy-MM-dd').format(now);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/journal-$stamp.${format.extension}');
    await file.writeAsString(content);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: format.mime)],
      subject: 'PatternGeeks Journal export',
    );
    return true;
  }

  static String _detailLine(JournalEntry e) {
    switch (e.kind) {
      case EntryKind.event:
        return 'type: ${e.category ?? 'moment'}';
      case EntryKind.sleep:
        final parts = <String>[
          if (e.sleepHours != null) '${_trimHours(e.sleepHours!)}h',
          if (e.sleepDisrupted) 'routine disrupted',
        ];
        return parts.join(' · ');
      case EntryKind.feeling:
        final parts = <String>[
          if (e.mood != null) 'mood ${moodLabel(e.mood!).toLowerCase()}',
          if (e.energy != null) 'energy ${energyLabel(e.energy!)}',
        ];
        return parts.join(' · ');
      case EntryKind.medication:
        final status = e.medTaken == false ? 'missed' : 'taken';
        return e.medName != null && e.medName!.isNotEmpty
            ? '$status · ${e.medName}'
            : status;
      case EntryKind.note:
        return '';
    }
  }

  static String _trimHours(double h) =>
      h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);

  static String _csvEscape(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}

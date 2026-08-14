import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/day_section.dart';
import '../models/entry_kind.dart';
import '../models/journal_entry.dart';

enum ExportFormat { pdf, text, csv }

extension ExportFormatX on ExportFormat {
  String get label => switch (this) {
        ExportFormat.pdf => 'PDF document',
        ExportFormat.text => 'Readable text',
        ExportFormat.csv => 'Spreadsheet (CSV)',
      };
  String get extension => switch (this) {
        ExportFormat.pdf => 'pdf',
        ExportFormat.text => 'txt',
        ExportFormat.csv => 'csv',
      };
  String get mime => switch (this) {
        ExportFormat.pdf => 'application/pdf',
        ExportFormat.text => 'text/plain',
        ExportFormat.csv => 'text/csv',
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

  /// A typeset version of the readable report — the same day-grouped transcript
  /// of entered values, laid out for printing or sending to a clinician. Like
  /// the other formats it adds no averages, trends, or interpretation.
  ///
  /// Uses the built-in Helvetica family (no bundled font asset) and stays
  /// within Latin-1 punctuation so every glyph renders. `MultiPage` paginates a
  /// long journal automatically.
  static Future<Uint8List> toPdf(
    List<JournalEntry> entries, {
    DateTime? generatedAt,
  }) async {
    final now = generatedAt ?? DateTime.now();
    final doc = pw.Document();

    pw.Widget header() => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('PatternGeeks Journal', style: _pdfTitle),
            pw.SizedBox(height: 4),
            pw.Text(provenance, style: _pdfMuted9),
            pw.SizedBox(height: 10),
            pw.Divider(color: const PdfColor.fromInt(0xFFE7E9EF), thickness: 1),
          ],
        );

    if (entries.isEmpty) {
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            header(),
            pw.SizedBox(height: 16),
            pw.Text('No entries in this range.', style: _pdfInk11),
          ],
        ),
      ));
      return doc.save();
    }

    final fmt = DateFormat('MMM d, yyyy');
    final first = fmt.format(entries.last.occurredAt);
    final last = fmt.format(entries.first.occurredAt);

    final content = <pw.Widget>[
      header(),
      pw.SizedBox(height: 12),
      pw.Text(
        '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'}  ·  '
        '$first to $last',
        style: _pdfInk11,
      ),
      pw.Text('Generated ${DateFormat('MMM d, yyyy · h:mm a').format(now)}',
          style: _pdfMuted9),
      pw.SizedBox(height: 16),
    ];

    for (final section in groupEntriesByDay(entries)) {
      content.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8, bottom: 6),
        child: pw.Text(dayLabel(section.day, now: now).toUpperCase(),
            style: _pdfDayHeader),
      ));
      for (final e in section.entries) {
        content.add(_pdfEntryRow(e));
      }
    }

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (_) => content,
    ));
    return doc.save();
  }

  // Shared PDF text styles (built-in Helvetica; muted/ink mirror the app tokens).
  static const _pdfMuted = PdfColor.fromInt(0xFF616C7A);
  static const _pdfInk = PdfColor.fromInt(0xFF171B22);
  static const _pdfTitle =
      pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _pdfInk);
  static const _pdfMuted9 = pw.TextStyle(fontSize: 9, color: _pdfMuted);
  static const _pdfInk11 = pw.TextStyle(fontSize: 11, color: _pdfInk);
  static const _pdfDayHeader =
      pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _pdfMuted);
  static const _pdfEntryTitle =
      pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _pdfInk);
  static const _pdfEntryDetail = pw.TextStyle(fontSize: 9.5, color: _pdfMuted);

  static pw.Widget _pdfEntryRow(JournalEntry e) {
    final detail = _detailLine(e);
    final note = e.note.trim();
    final showNote = note.isNotEmpty && e.kind != EntryKind.note;
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 62,
            child: pw.Text(DateFormat('h:mm a').format(e.occurredAt), style: _pdfMuted9),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(e.displayTitle, style: _pdfEntryTitle),
                if (detail.isNotEmpty) pw.Text(detail, style: _pdfEntryDetail),
                if (showNote)
                  pw.Text('note: ${note.replaceAll('\n', ' ')}', style: _pdfEntryDetail),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Writes the export to a temporary file and opens the OS share sheet.
  /// Returns false if there was nothing to share.
  ///
  /// The actual document bytes are generated on a background isolate via
  /// [compute] — for "All time" on a diary that's grown to thousands of
  /// entries, PDF typesetting in particular is real CPU work, and running it
  /// on the UI isolate would freeze the app (including the busy indicator
  /// shown while this runs) until it finished.
  static Future<bool> share(
    List<JournalEntry> entries,
    ExportFormat format, {
    DateTime? generatedAt,
  }) async {
    if (entries.isEmpty) return false;
    final now = generatedAt ?? DateTime.now();

    final bytes = await compute(runExportJob, ExportJob(entries, format, now));

    final stamp = DateFormat('yyyy-MM-dd').format(now);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/journal-$stamp.${format.extension}');
    await file.writeAsBytes(bytes);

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

/// The [compute] payload for [JournalExport.share] — bundled into one object
/// since [compute] passes a single message across the isolate boundary.
@immutable
class ExportJob {
  const ExportJob(this.entries, this.format, this.generatedAt);
  final List<JournalEntry> entries;
  final ExportFormat format;
  final DateTime generatedAt;
}

/// The [compute] entry point for [JournalExport.share]. Must be a top-level
/// (or static) function — [compute] spawns it on a background isolate, so it
/// can't be a closure over instance or local state.
Future<Uint8List> runExportJob(ExportJob job) async {
  switch (job.format) {
    case ExportFormat.pdf:
      return JournalExport.toPdf(job.entries, generatedAt: job.generatedAt);
    case ExportFormat.csv:
      return Uint8List.fromList(
          utf8.encode(JournalExport.toCsv(job.entries, generatedAt: job.generatedAt)));
    case ExportFormat.text:
      return Uint8List.fromList(utf8
          .encode(JournalExport.toReadableText(job.entries, generatedAt: job.generatedAt)));
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:patterngeeks_diary_lite/models/entry_kind.dart';
import 'package:patterngeeks_diary_lite/models/journal_entry.dart';
import 'package:patterngeeks_diary_lite/services/journal_export.dart';

void main() {
  final generated = DateTime(2026, 8, 10, 14, 30);
  final entries = [
    JournalEntry(
      id: '1',
      kind: EntryKind.feeling,
      occurredAt: DateTime(2026, 8, 10, 9),
      mood: 4,
      energy: 3,
      note: 'steady, good day',
    ),
    JournalEntry(
      id: '2',
      kind: EntryKind.sleep,
      occurredAt: DateTime(2026, 8, 9, 23),
      sleepHours: 7.5,
      sleepDisrupted: true,
    ),
  ];

  group('CSV', () {
    test('starts with a provenance comment and a header row', () {
      final csv = JournalExport.toCsv(entries, generatedAt: generated);
      final lines = csv.split('\n');
      expect(lines.first, startsWith('# '));
      expect(lines.first, contains('not a medical document'));
      expect(lines[1], startsWith('Date,Time,Kind'));
    });

    test('has one data row per entry with the entered values', () {
      final csv = JournalExport.toCsv(entries, generatedAt: generated);
      final lines = csv.split('\n');
      expect(lines, hasLength(4)); // comment + header + 2 rows
      expect(lines[2], contains('Feeling'));
      expect(lines[2], contains('Good')); // mood label, not a raw number
      expect(lines[3], contains('7.5'));
    });

    test('escapes commas and quotes in notes', () {
      final tricky = [
        JournalEntry(
          id: '3',
          kind: EntryKind.note,
          occurredAt: DateTime(2026, 8, 10),
          note: 'felt "off", then better',
        ),
      ];
      final csv = JournalExport.toCsv(tricky, generatedAt: generated);
      expect(csv, contains('"felt ""off"", then better"'));
    });
  });

  group('Readable text', () {
    test('leads with the app name and provenance', () {
      final text = JournalExport.toReadableText(entries, generatedAt: generated);
      expect(text, startsWith('PatternGeeks Journal'));
      expect(text, contains('not a medical document'));
    });

    test('reports only what was entered — no averages or conclusions', () {
      final text = JournalExport.toReadableText(entries, generatedAt: generated);
      expect(text, contains('mood good'));
      expect(text, contains('7.5h'));
      expect(text, contains('routine disrupted'));
      // No derived/interpretive language.
      expect(text.toLowerCase(), isNot(contains('average')));
      expect(text.toLowerCase(), isNot(contains('trend')));
    });

    test('handles an empty range gracefully', () {
      final text = JournalExport.toReadableText(const [], generatedAt: generated);
      expect(text, contains('No entries in this range.'));
    });
  });

  group('PDF', () {
    test('produces a valid, non-trivial PDF document', () async {
      final bytes = await JournalExport.toPdf(entries, generatedAt: generated);
      // A real PDF starts with the "%PDF" magic bytes.
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      expect(bytes.length, greaterThan(1000));
    });

    test('an empty range still yields a valid PDF (no crash)', () async {
      final bytes = await JournalExport.toPdf(const [], generatedAt: generated);
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      expect(bytes, isNotEmpty);
    });
  });

  test('every export format has a distinct extension and mime type', () {
    final exts = ExportFormat.values.map((f) => f.extension).toSet();
    final mimes = ExportFormat.values.map((f) => f.mime).toSet();
    expect(exts, hasLength(ExportFormat.values.length));
    expect(mimes, hasLength(ExportFormat.values.length));
    expect(ExportFormat.pdf.extension, 'pdf');
    expect(ExportFormat.pdf.mime, 'application/pdf');
  });
}

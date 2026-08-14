// JournalExport.share() now generates document bytes on a background isolate
// via compute(runExportJob, ...) rather than the UI isolate, so a large "All
// time" export doesn't freeze the app. This verifies the isolate hop actually
// works — JournalEntry has to survive being copied across the isolate
// boundary — and that the bytes it produces match the direct, same-isolate
// calls exactly.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:patterngeeks_diary_lite/models/entry_kind.dart';
import 'package:patterngeeks_diary_lite/models/journal_entry.dart';
import 'package:patterngeeks_diary_lite/services/journal_export.dart';

void main() {
  final generated = DateTime(2026, 8, 10, 14, 30);
  final entries = List.generate(
    500,
    (i) => JournalEntry(
      id: 'e$i',
      kind: EntryKind.values[i % EntryKind.values.length],
      occurredAt: generated.subtract(Duration(hours: i)),
      note: 'entry number $i',
      mood: i % 5 + 1,
      sleepHours: 6.5,
      medTaken: i.isEven,
      medName: 'Med $i',
      category: 'headache',
    ),
  );

  test('PDF bytes generated off-isolate are a valid PDF of the same shape',
      () async {
    final direct = await JournalExport.toPdf(entries, generatedAt: generated);
    final viaIsolate = await compute(
        runExportJob, ExportJob(entries, ExportFormat.pdf, generated));

    // Byte-for-byte equality isn't guaranteed (the pdf package may embed a
    // generation timestamp/id), so check shape instead: a real, non-trivial
    // PDF of comparable size to the direct, same-isolate call.
    expect(String.fromCharCodes(viaIsolate.take(4)), '%PDF');
    expect(viaIsolate.length, greaterThan(1000));
    expect((viaIsolate.length - direct.length).abs(), lessThan(direct.length * 0.05));
  });

  test('CSV bytes generated off-isolate match the direct call', () async {
    final direct = JournalExport.toCsv(entries, generatedAt: generated);
    final viaIsolate = await compute(
        runExportJob, ExportJob(entries, ExportFormat.csv, generated));

    expect(utf8.decode(viaIsolate), direct);
  });

  test('readable-text bytes generated off-isolate match the direct call',
      () async {
    final direct = JournalExport.toReadableText(entries, generatedAt: generated);
    final viaIsolate = await compute(
        runExportJob, ExportJob(entries, ExportFormat.text, generated));

    expect(utf8.decode(viaIsolate), direct);
  });
}

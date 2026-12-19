import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';

import '../core/l10n/strings.dart';
import 'repository.dart';

Uint8List workbook(String name, List<List<String>> rows) {
  const relationships =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const package = 'http://schemas.openxmlformats.org/package/2006';
  const sheet = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  const mime = 'application/vnd.openxmlformats-officedocument.spreadsheetml';
  final archive = Archive();
  void add(String path, String xml) =>
      archive.addFile(ArchiveFile.string(path, xml));
  add(
    '[Content_Types].xml',
    '<Types xmlns="$package/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Override PartName="/xl/workbook.xml" ContentType="$mime.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="$mime.worksheet+xml"/></Types>',
  );
  void link(String path, String type, String to) => add(
    path,
    '<Relationships xmlns="$package/relationships"><Relationship Id="rId1" Type="$relationships/$type" Target="$to"/></Relationships>',
  );
  link('_rels/.rels', 'officeDocument', 'xl/workbook.xml');
  link('xl/_rels/workbook.xml.rels', 'worksheet', 'worksheets/sheet1.xml');
  add(
    'xl/workbook.xml',
    '<workbook xmlns="$sheet" xmlns:r="$relationships"><sheets><sheet name="${htmlEscape.convert(name)}" sheetId="1" r:id="rId1"/></sheets></workbook>',
  );
  final xml = StringBuffer(
    '<worksheet xmlns="$sheet"><cols><col min="1" max="6" width="22" customWidth="1"/></cols><sheetData>',
  );
  for (final (i, row) in rows.indexed) {
    xml.write('<row>');
    for (final (j, value) in row.indexed) {
      if (i > 0 && j == 4) {
        xml.write('<c><v>$value</v></c>');
      } else {
        xml.write(
          '<c t="inlineStr"><is><t>${htmlEscape.convert(value.replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]'), ''))}</t></is></c>',
        );
      }
    }
    xml.write('</row>');
  }
  add('xl/worksheets/sheet1.xml', '$xml</sheetData></worksheet>');
  return ZipEncoder().encodeBytes(archive);
}

String decimal(Entry e) => e.currency == 'KHR'
    ? e.amount.toString()
    : '${e.amount ~/ 100}.${(e.amount % 100).toString().padLeft(2, '0')}';
Future<bool> exportLedger(
  Strings l,
  Snapshot snapshot,
  Iterable<Entry> entries,
) async {
  final names = {for (final p in snapshot.people) p.id: p.name};
  final bytes = workbook(l.app, [
    [l.date, l.customer, l.type, l.currencies, l.amount, l.note],
    for (final e in entries)
      [
        e.created.toIso8601String(),
        names[e.customerId] ?? '',
        e.credit ? l.credit : l.payment,
        e.currency,
        decimal(e),
        e.note,
      ],
  ]);
  return await FilePicker.saveFile(
        fileName: 'Tally.xlsx',
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        bytes: bytes,
      ) !=
      null;
}

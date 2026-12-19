import 'package:intl/date_symbol_data_local.dart';

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tally/core/l10n/strings.dart';
import 'package:tally/data/export.dart';
import 'package:tally/features/ledger/ledger.dart';
import 'package:tally/features/statement/statement.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Excel workbook escapes text and stores numeric amounts', () {
    final archive = ZipDecoder().decodeBytes(
      workbook('Tally', [
        ['Header'],
        ['', 'A&B', '', '', '12.50', '=1'],
      ]),
    );
    final sheet = utf8.decode(
      archive.findFile('xl/worksheets/sheet1.xml')!.content,
    );
    expect(sheet, contains('A&amp;B'));
    expect(sheet, contains('<v>12.50</v>'));
    expect(sheet, contains('<t>=1</t>'));
  });
  testWidgets('Khmer statement embeds the font and renders a multi-page PDF', (
    t,
  ) async {
    final bytes = await t.runAsync(() async {
      await initializeDateFormatting('km');
      final loader = FontLoader('KantumruyPro')
        ..addFont(rootBundle.load('assets/KantumruyPro.ttf'));
      await loader.load();
      final l = await Strings.delegate.load(const Locale('km'));
      final now = DateTime(2026, 1, 1);
      final account = Account(
        const Customer(1, 'សុខ ដារ៉ា', '', ''),
        List.generate(
          26,
          (i) => Entry(i, 1, 5000, true, 'KHR', now, note: 'កត់បំណុល'),
        ),
        now,
      );
      return StatementData(l, l.shop, account).pdf();
    });
    final raw = latin1.decode(bytes!);
    expect(raw, startsWith('%PDF-'));
    expect(raw, contains('/FontFile2'));
    expect(RegExp(r'/Type\s*/Page\b').allMatches(raw).length, greaterThan(1));
  });
}

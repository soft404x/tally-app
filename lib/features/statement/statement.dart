import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../shared_widgets/common.dart';
import '../../core/khqr.dart';
import '../payments/payment.dart';

class StatementData {
  StatementData(
    this.l,
    this.shop,
    this.account, {
    Map<String, PaymentCode> codes = const {},
  }) : codes = [
         for (final unit in units)
           if (account.entries.balance(unit) > 0 && codes[unit] != null)
             codes[unit]!,
       ];
  final List<PaymentCode> codes;
  final Strings l;
  final String shop;
  final Account account;
  String get customer => account.person.name;
  String get balance => account.amount;
  List<String> get lines => [
    for (final e in account.entries.reversed)
      [
        DateFormat.yMMMd(l.localeName).format(e.created),
        e.credit ? l.credit : l.payment,
        '${e.credit ? '+' : '−'}${money(e.amount, e.currency)}',
        if (e.note.isNotEmpty) e.note,
      ].join('  ·  '),
  ];
  // Shape Khmer using Flutter's text engine before embedding the lines as images.
  Future<Uint8List> pdf() async {
    final document = pw.Document();
    final font = pw.Font.ttf(await rootBundle.load('assets/KantumruyPro.ttf'));
    final widgets = <pw.Widget>[];
    for (final (text, size) in [
      (shop, 23.0),
      ('${l.statement} · $customer', 17.0),
      for (final line in lines) (line, 12.0),
      ('${l.balance}\n$balance', 19.0),
    ]) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'KantumruyPro',
            fontSize: size * 3,
            color: ink,
            height: 1.6,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout(minWidth: 1440, maxWidth: 1440);
      final metrics = painter.computeLineMetrics();
      for (int i = 0; i < metrics.length; i += 18) {
        final top = metrics[i].baseline - metrics[i].ascent;
        final bottom = i + 18 < metrics.length
            ? metrics[i + 18].baseline - metrics[i + 18].ascent
            : painter.height;
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), Offset(0, 4 - top));
        final picture = recorder.endRecording();
        final image = await picture.toImage(1440, (bottom - top).ceil() + 10);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        picture.dispose();
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Image(
              pw.MemoryImage(bytes!.buffer.asUint8List()),
              width: 480,
            ),
          ),
        );
      }
      painter.dispose();
    }
    for (final code in codes) {
      widgets.add(
        pw.Center(
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(
                '${l.qrName} · ${code.currency}',
                style: pw.TextStyle(font: font, fontSize: 14),
              ),
              pw.Image(pw.MemoryImage(code.png), width: 176, height: 176),
            ],
          ),
        ),
      );
    }
    document.addPage(
      pw.MultiPage(
        maxPages: widgets.length + 1,
        footer: (c) => pw.Text(
          '${c.pageNumber} / ${c.pagesCount}',
          style: pw.TextStyle(font: font),
        ),
        build: (_) => widgets,
      ),
    );
    return document.save();
  }

  Future<bool> save() async {
    return await FilePicker.saveFile(
          fileName: 'Tally.pdf',
          mimeType: 'application/pdf',
          bytes: await pdf(),
        ) !=
        null;
  }

  Future<ShareResult> share(String message, Rect origin) async {
    return SharePlus.instance.share(
      ShareParams(
        text: message,
        files: [XFile.fromData(await pdf(), mimeType: 'application/pdf')],
        fileNameOverrides: ['Tally.pdf'],
        sharePositionOrigin: origin,
      ),
    );
  }
}

class Statement extends StatelessWidget {
  const Statement(this.id, {super.key});
  final int id;
  @override
  Widget build(BuildContext context) {
    final c = context, s = c.data, l = c.l;
    final account = s.accounts.where((a) => a.person.id == id).firstOrNull;
    if (account == null) return GradientScaffold([c.back(), c.empty]);
    final data = StatementData(l, c.shopName(s), account, codes: s.codes);
    return GradientScaffold(
      [
        CreamCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(data.shop, style: title, textAlign: TextAlign.center),
              Text(data.customer, style: heading, textAlign: TextAlign.center),
              gap,
              if (data.lines.isEmpty) c.empty,
              for (final line in data.lines) ...[const Divider(), Text(line)],
              const Divider(thickness: 2),
              Text(l.balance, style: heading),
              Text(data.balance, style: number),
              gap,
              for (final code in data.codes) ...[QrPanel(code), gap],
            ],
          ),
          color: light,
          padding: 20,
        ),
      ],
      secondary: [
        Text(l.selectTelegram, textAlign: TextAlign.center),
        AsyncAction(l.share, () async {
          final ledger = c.ledger;
          final box = c.findRenderObject()! as RenderBox;
          final result = await data.share(
            s.shop['message'] == '' ? l.reminder : s.shop['message'],
            box.localToGlobal(Offset.zero) & box.size,
          );
          if (result.status == ShareResultStatus.success) {
            await ledger.shared(id, 'statement');
          }
        }, icon: Icons.send),
        AsyncAction(
          l.pdf,
          () async {
            if (await data.save() && c.mounted) c.notify(l.success);
          },
          color: cream,
          icon: Icons.picture_as_pdf_outlined,
        ),
      ],
      pinnedHeader: header(l.statement, leading: c.back()),
    );
  }
}

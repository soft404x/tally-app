import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:qr/qr.dart';
import 'package:zxing_lib/common.dart' show HybridBinarizer;
import 'package:zxing_lib/qrcode.dart' show QRCodeReader;
import 'package:zxing_lib/zxing.dart'
    show BinaryBitmap, DecodeHint, RGBLuminanceSource;

enum CodeProblem { unreadable, invalid, fixed, currency }

class PaymentCode {
  final String currency, payee;
  final Uint8List png;
  const PaymentCode(this.currency, this.payee, this.png);
}

Map<String, String> _fields(String input) {
  final result = <String, String>{};
  var offset = 0;
  while (offset < input.length) {
    if (input.length - offset < 4) throw CodeProblem.invalid;
    final header = input.substring(offset, offset + 4);
    if (!RegExp(r'^[0-9]{4}$').hasMatch(header)) throw CodeProblem.invalid;
    final tag = header.substring(0, 2);
    final length = int.parse(header.substring(2));
    offset += 4;
    if (length == 0 ||
        offset + length > input.length ||
        result.containsKey(tag)) {
      throw CodeProblem.invalid;
    }
    result[tag] = input.substring(offset, offset + length);
    offset += length;
  }
  return result;
}

// EMV merchant-presented checksum includes the final 6304 header.
String khqrChecksum(String text) {
  int crc = 0xffff;
  for (final byte in utf8.encode(text)) {
    crc ^= byte << 8;
    for (int bit = 0; bit < 8; bit++) {
      crc = ((crc << 1) ^ ((crc & 0x8000) != 0 ? 0x1021 : 0)) & 0xffff;
    }
  }
  return crc.toRadixString(16).padLeft(4, '0').toUpperCase();
}

PaymentCode parseStaticCode(String text, String unit) {
  if (text.length > 1024 ||
      !text.startsWith('000201') ||
      !RegExp(r'6304[0-9a-fA-F]{4}$').hasMatch(text)) {
    throw CodeProblem.invalid;
  }
  final tags = _fields(text);
  if (tags['63']!.toUpperCase() !=
          khqrChecksum(text.substring(0, text.length - 4)) ||
      tags['58'] != 'KH' ||
      !RegExp(r'^\d{4}$').hasMatch(tags['52'] ?? '') ||
      (tags['60'] ?? '').trim().isEmpty) {
    throw CodeProblem.invalid;
  }
  if (tags['01'] != '11' || tags.containsKey('54') || tags.containsKey('55')) {
    throw CodeProblem.fixed;
  }
  final merchant = tags['59']?.trim() ?? '';
  final accounts = tags.keys
      .where((tag) => int.parse(tag) >= 2 && int.parse(tag) <= 51)
      .toList();
  if (merchant.isEmpty ||
      accounts.length != 1 ||
      !['29', '30'].contains(accounts.single)) {
    throw CodeProblem.invalid;
  }
  final account = _fields(tags[accounts.single]!);
  if (!RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(account['00'] ?? '')) {
    throw CodeProblem.invalid;
  }
  if (tags.containsKey('99') && _fields(tags['99']!).containsKey('01')) {
    throw CodeProblem.fixed;
  }
  final currency = switch (tags['53']) {
    '116' => 'KHR',
    '840' => 'USD',
    _ => throw CodeProblem.invalid,
  };
  if (currency != unit) throw CodeProblem.currency;
  // Preserve the original payload. Discard surrounding photo content and metadata.
  final qr = QrImage(
    QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.M),
  );
  const scale = 8;
  final side = (qr.moduleCount + 8) * scale;
  final image = img.Image(width: side, height: side);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  final black = img.ColorRgb8(0, 0, 0);
  for (int y = 0; y < qr.moduleCount; y++) {
    for (int x = 0; x < qr.moduleCount; x++) {
      if (!qr.isDark(y, x)) continue;
      final left = (x + 4) * scale, top = (y + 4) * scale;
      img.fillRect(
        image,
        x1: left,
        y1: top,
        x2: left + scale - 1,
        y2: top + scale - 1,
        color: black,
      );
    }
  }
  return PaymentCode(currency, merchant, img.encodePng(image));
}

PaymentCode _scan((Uint8List, int, int, String) input) {
  final (pixels, width, height, unit) = input;
  final luma = Uint8List(width * height);
  for (int i = 0; i < luma.length; i++) {
    final p = i * 4;
    luma[i] = (pixels[p] + 2 * pixels[p + 1] + pixels[p + 2]) ~/ 4;
  }
  final source = RGBLuminanceSource.orig(width, height, luma);
  final bitmap = BinaryBitmap(HybridBinarizer(source));
  final result = QRCodeReader().decode(
    bitmap,
    const DecodeHint(tryHarder: true, characterSet: 'UTF-8'),
  );
  return parseStaticCode(result.text, unit);
}

Future<PaymentCode> scanPaymentCode(Uint8List bytes, String unit) async {
  try {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 1600,
      allowUpscaling: false,
    );
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        return await compute(_scan, (
          data!.buffer.asUint8List(),
          image.width,
          image.height,
          unit,
        ));
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  } on CodeProblem {
    rethrow;
  } catch (_) {
    throw CodeProblem.unreadable;
  }
}

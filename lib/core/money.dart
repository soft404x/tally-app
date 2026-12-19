import 'package:intl/intl.dart';

const units = ['USD', 'KHR'];
String money(int value, String unit) {
  final n = value.abs();
  final dollars = unit == 'USD';
  final whole = NumberFormat('#,##0', 'en').format(dollars ? n ~/ 100 : n);
  final sign = value < 0 ? '-' : '';
  return dollars
      ? '$sign\$$whole.${(n % 100).toString().padLeft(2, '0')}'
      : '$sign៛$whole';
}

int minor(String raw, String unit) {
  if (!RegExp(unit == 'USD' ? r'^\d{1,10}(\.\d{0,2})?$' : r'^\d{1,10}$')
      .hasMatch(raw)) {
    return 0;
  }
  final parts = raw.split('.');
  return unit == 'USD'
      ? int.parse(parts.first) * 100 +
            (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')))
      : int.parse(raw);
}

String amounts(int Function(String) value, {String fallback = 'USD'}) {
  final lines = [
    for (final unit in units)
      if (value(unit) != 0) money(value(unit), unit),
  ];
  return lines.isEmpty ? money(0, fallback) : lines.join('\n');
}

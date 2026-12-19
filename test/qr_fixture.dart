import 'package:tally/core/khqr.dart';

// Fictional recipient for local round-trip tests.
String samplePayload(
  String unit, {
  String method = '11',
  String extra = '',
  String name = 'Test',
}) {
  const address = 'fixture@invalid';
  final data =
      '0002010102${method}29190015${address}520459995303${unit == 'USD' ? '840' : '116'}${extra}5802KH59${name.length.toString().padLeft(2, '0')}${name}6004Test6304';
  return data + khqrChecksum(data);
}

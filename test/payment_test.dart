import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tally/core/khqr.dart';
import 'package:tally/data/database.dart';
import 'package:tally/features/statement/statement.dart';
import 'package:tally/shared_widgets/common.dart';

import 'qr_fixture.dart';

void main() {
  test(
    'offline validation rejects corrupted, mismatched, dynamic and fixed codes',
    () {
      expect(khqrChecksum('123456789'), '29B1');
      expect(
        () => parseStaticCode(samplePayload('USD'), 'KHR'),
        throwsA(CodeProblem.currency),
      );
      expect(
        () => parseStaticCode(samplePayload('USD', method: '12'), 'USD'),
        throwsA(CodeProblem.fixed),
      );
      expect(
        () => parseStaticCode(samplePayload('USD', extra: '54011'), 'USD'),
        throwsA(CodeProblem.fixed),
      );
      expect(
        () => parseStaticCode(
          samplePayload('KHR').replaceFirst('Test', 'Tost'),
          'KHR',
        ),
        throwsA(CodeProblem.invalid),
      );
      expect(
        () => parseStaticCode('invalid', 'USD'),
        throwsA(CodeProblem.invalid),
      );
    },
  );
  testWidgets('QR image round-trip and statement selection', (t) async {
    await t.runAsync(() async {
      final usd = parseStaticCode(samplePayload('USD'), 'USD');
      final decoded = await scanPaymentCode(usd.png, 'USD');
      expect(decoded.currency, 'USD');
      expect(decoded.payee, 'Test');
      expect(decoded.png, orderedEquals(usd.png));
      await expectLater(
        scanPaymentCode(usd.png, 'KHR'),
        throwsA(CodeProblem.currency),
      );
      final l = await Strings.delegate.load(const Locale('en'));
      final now = DateTime.now();
      final account = Account(const Customer(1, 'Test', '', ''), [
        Entry(1, 1, 100, true, 'USD', now),
      ], now);
      final statement = StatementData(
        l,
        l.shop,
        account,
        codes: {
          'USD': usd,
          'KHR': parseStaticCode(samplePayload('KHR'), 'KHR'),
        },
      );
      expect(statement.codes.single.currency, 'USD');
    });
  });
  test('version 1 upgrade, receipt guard and local code lifecycle', () async {
    final dir = await Directory.systemTemp.createTemp('tally-migration-');
    final file = File('${dir.path}/test.db');
    final legacy = Database(NativeDatabase(file));
    await Repository(legacy).customer('Test', '', '');
    await legacy.customStatement('DROP TABLE payment_code');
    await legacy.customStatement('PRAGMA user_version=1');
    await legacy.close();
    final db = Database(NativeDatabase(file));
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
    final repo = Repository(db);
    final id = (await repo.read()).people.single.id;
    await repo.add(Entry(0, id, 500, true, 'USD', DateTime.now()));
    for (final unit in units) {
      await repo.saveCode(parseStaticCode(samplePayload(unit), unit));
    }
    await repo.saveCode(
      parseStaticCode(samplePayload('USD', name: 'Changed'), 'USD'),
    );
    expect((await repo.read()).codes['USD']!.payee, 'Changed');
    await repo.removeCode('KHR');
    expect((await repo.read()).codes.length, 1);
    final backup = await repo.backup();
    expect(backup.contains('Changed'), isFalse);
    await expectLater(repo.receive(id, 'USD', 600, 500), throwsStateError);
    await repo.receive(id, 'USD', 200, 500);
    await expectLater(repo.receive(id, 'USD', 200, 500), throwsStateError);
    expect((await repo.read()).entries.balance('USD'), 300);
    await repo.restore(backup);
    expect((await repo.read()).codes, isEmpty);
    expect((await repo.read()).entries.balance('USD'), 500);
  });
}

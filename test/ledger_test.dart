import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tally/data/database.dart';
import 'package:tally/features/customers/customers.dart';
import 'package:tally/features/ledger/ledger.dart';
import 'package:tally/features/ledger/add.dart';

void main() {
  final now = DateTime(2026, 6, 1, 9);
  final credit = Entry(1, 1, 1250, true, 'USD', now, due: midnight(now, -1));
  final payment = Entry(2, 1, 1250, false, 'USD', now);
  final riel = Entry(3, 1, 240000, true, 'KHR', now, due: midnight(now));
  test('integer display and keypad precision', () {
    expect(money(1250, 'USD'), r'$12.50');
    expect(money(240000, 'KHR'), '៛240,000');
    expect(money(-3, 'USD'), r'-$0.03');
    expect(minor('12.50', 'USD'), 1250);
    final d = Draft(1, true, 'USD');
    '0.019'.split('').forEach(d.press);
    expect(d.amount, 1);
    d.unit('KHR');
    d.press('.');
    expect(d.raw, '');
    d.dispose();
  });
  test('a due date today and settled USD with open KHR are current', () {
    expect([credit].overdue(now), isTrue);
    expect([credit, payment, riel].overdue(now), isFalse);
    expect([credit, payment, riel].balance('KHR'), 240000);
    expect([credit, payment].balance('USD'), 0);
    expect([payment].balance('USD'), -1250);
  });
  blocTest<CustomersCubit, ({String query, int filter})>(
    'search and overdue filter',
    build: CustomersCubit.new,
    act: (c) {
      c.search(' Shop ');
      c.filter(1);
    },
    expect: () => [(query: 'shop', filter: 0), (query: 'shop', filter: 1)],
    verify: (c) {
      expect(
        c
            .results([
              Account(const Customer(1, 'Shop', '', ''), [credit], now),
              Account(const Customer(2, 'Shop', '', ''), [], now),
            ])
            .single
            .person
            .id,
        1,
      );
    },
  );
  late Database db;
  setUp(() => db = Database(NativeDatabase.memory()));
  tearDown(() => db.close());
  blocTest<LedgerCubit, Snapshot?>(
    'soft delete and undo update balance',
    build: () => LedgerCubit(Repository(db)),
    act: (c) async {
      await c.customer('Test', '', '');
      await c.add(credit);
      await c.delete(1);
      await c.delete(1, undo: true);
    },
    expect: () => [
      for (final n in [0, 1250, 0, 1250])
        isA<Snapshot>().having((s) => s.entries.balance('USD'), 'USD', n),
    ],
  );
  test('backup restores rows and rolls back malformed data', () async {
    final r = Repository(db);
    await r.customer('Test', '', '');
    await r.add(credit);
    final backup = await r.backup();
    await r.deleted(1, true);
    await r.restore(backup);
    expect((await r.read()).entries.single.amount, 1250);
    await expectLater(
      r.restore(backup.replaceFirst('"amount":1250', '"amount":-1')),
      throwsA(anything),
    );
    expect((await r.read()).entries.single.amount, 1250);
  });

  test('backup carries photo bytes without exporting local paths', () async {
    final dir = await Directory.systemTemp.createTemp('tally-photos');
    await db.close();
    db = Database(NativeDatabase.memory(), dir);
    try {
      final source = await File('${dir.path}/fixture.jpg')
          .writeAsBytes([1, 2, 3]);
      final r = Repository(db);
      await r.customer('Test', '', '');
      await r.add(Entry(1, 1, 10, true, 'KHR', now, photo: source.path));
      final saved = await r.backup();
      expect(saved, isNot(contains(source.path)));
      await r.restore(saved);
      expect(await File((await r.read()).entries.single.photo!).readAsBytes(), [
        1,
        2,
        3,
      ]);
    } finally {
      await dir.delete(recursive: true);
    }
  });
}

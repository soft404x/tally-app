import 'package:intl/date_symbol_data_local.dart';

import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tally/data/database.dart';
import 'package:tally/features/customers/reminder.dart';
import 'package:tally/features/ledger/add.dart';
import 'package:tally/features/reports/reports.dart';
import 'package:tally/features/settings/security.dart';
import 'package:tally/shared_widgets/common.dart';

void main() {
  setUpAll(() => initializeDateFormatting('en'));
  test('editing currency, due date and note persists and keeps original transaction time', () async {
    final db = Database(NativeDatabase.memory());
    final ledger = LedgerCubit(Repository(db));
    addTearDown(() async {
      await ledger.close();
      await db.close();
    });
    final id = await ledger.customer('Test', '', '');
    final now = DateTime.now();
    await ledger.add(Entry(0, id, 1250, true, 'USD', now));
    final old = ledger.state!.entries.single;
    final draft = Draft(id, true, 'USD', original: old);
    draft.unit('KHR');
    draft.press('5');
    draft.note = 'Test';
    draft.setDue(midnight(now, -1));
    await draft.save(ledger);
    final account = ledger.state!.accounts.single;
    expect(account.late, isTrue);
    expect(account.entries.single.created, old.created);
    expect(account.entries.balance('USD'), 0);
    expect(account.entries.balance('KHR'), 5);
    await ledger.change(ledger.repo.settings({'message': 'Test message'}));
    final l = await Strings.delegate.load(const Locale('en'));
    expect(reminderText(l, ledger.state!, account), contains('Test message'));
    await ledger.shared(id, 'message');
    final backup = await ledger.repo.backup();
    await ledger.delete(old.id);
    await expectLater(draft.save(ledger), throwsStateError);
    await ledger.change(ledger.repo.restore(backup));
    expect(ledger.state!.entries.single.note, 'Test');
    expect(ledger.state!.shared[id], isNotNull);
    draft.dispose();
  });
  test(
    'period boundaries separate calendar months and start weeks on Monday',
    () {
      final today = DateTime(2026, 3, 1);
      final entries = [
        Entry(1, 1, 1200, true, 'USD', today),
        Entry(2, 1, 50, false, 'USD', midnight(today, -1)),
      ];
      final march = Period(entries, today, 2, 'en');
      expect(march.entries.single.id, 1);
      expect(Period(entries, march.previous(2), 2, 'en').entries.single.id, 2);
      final week = Period(entries, today, 1, 'en');
      expect(week.start.weekday, DateTime.monday);
      expect(week.entries.length, 2);
    },
  );
  testWidgets('PIN setup, relock, unlock and disable using isolated storage', (
    t,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final security = Security();
    late BuildContext c;
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: Strings.localizationsDelegates,
        supportedLocales: Strings.supportedLocales,
        locale: const Locale('en'),
        home: Builder(
          builder: (context) {
            c = context;
            return const Scaffold();
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    final input = List.generate(6, (_) => Random.secure().nextInt(10)).join();
    Future<void> submit(Future<void> action) async {
      await t.pumpAndSettle();
      final fields = find.byType(TextFormField);
      for (int i = 0; i < fields.evaluate().length; i++) {
        await t.enterText(fields.at(i), input);
      }
      await t.tap(find.text(c.l.save));
      await t.pumpAndSettle();
      await action;
    }

    await security.enter(c);
    await submit(security.togglePin(c));
    expect(security.enabled, isTrue);
    security.lock();
    expect(security.unlocked, isFalse);
    await submit(security.enter(c));
    expect(security.unlocked, isTrue);
    await submit(security.togglePin(c));
    expect(security.enabled, isFalse);
    security.dispose();
  });
}

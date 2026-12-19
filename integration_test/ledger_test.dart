import 'dart:io';

import 'package:tally/core/khqr.dart';
import 'package:tally/features/payments/payment.dart';

import '../test/qr_fixture.dart';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tally/data/database.dart';
import 'package:tally/features/settings/security.dart';
import 'package:tally/features/statement/statement.dart';
import 'package:tally/main.dart';
import 'package:tally/shared_widgets/common.dart';

class TestSecurity extends Security {
  @override
  Future<void> read() async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'create a customer, record credit and payment, verify persistence',
    (t) async {
      final dir = await (await getTemporaryDirectory()).createTemp('smoke-');
      final file = File('${dir.path}/test.sqlite');
      final db = Database(NativeDatabase(file), dir);
      final ledger = LedgerCubit(Repository(db));
      final security = TestSecurity();
      await t.pumpWidget(Tally(ledger, security));
      Future<void> waitFor(Finder f) async {
        for (int n = 0; n < 100 && f.evaluate().isEmpty; n++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(f, findsWidgets);
        await t.pumpAndSettle();
      }

      Future<void> tap(Finder f) async {
        await waitFor(f);
        await t.ensureVisible(f.first);
        await t.pumpAndSettle();
        await t.tap(f.first);
        await t.pumpAndSettle();
      }

      Future<void> text(String value) => tap(find.text(value));
      await waitFor(find.byType(ChunkyButton));
      final l = t.element(find.byType(GradientScaffold)).l;
      await text(l.start);
      await tap(find.byTooltip(l.add));
      await text(l.choose);
      await text(l.customer);
      await t.enterText(find.byType(TextFormField).first, 'Test លក់');
      await text(l.save);
      await waitFor(find.text('Test លក់'));
      await text('5');
      await text(l.saveCredit);
      await waitFor(find.byTooltip(l.customers));
      await tap(find.byTooltip(l.customers));
      await tap(find.byType(CustomerRow));
      await text(l.payment);
      await text('2');
      await text(l.savePayment);
      await waitFor(find.text(r'$3.00'));
      await tap(find.byTooltip(l.remove));
      await text(l.undo);
      await waitFor(find.text(r'$3.00'));
      await text(l.remind);
      await waitFor(find.byType(SelectableText));
      await text(l.cancel);
      await text(r'−$2.00');
      await waitFor(find.text(l.editEntry));
      for (int i = 0; i < 4; i++) {
        await tap(find.byIcon(Icons.backspace_outlined));
      }
      await text('1');
      await text(l.save);
      await waitFor(find.text(r'$4.00'));
      await text(l.credit);
      await text(l.khr);
      await text('5');
      await text('0');
      await text('0');
      await text(l.today);
      await text(l.saveCredit);
      await waitFor(find.text('+៛500'));
      final code = parseStaticCode(samplePayload('USD'), 'USD');
      final scanned = await scanPaymentCode(code.png, 'USD');
      await ledger.change(ledger.repo.saveCode(scanned));
      await t.pumpAndSettle();
      await text(l.receive);
      await waitFor(find.byType(QrPanel));
      await tap(
        find.descendant(of: find.byType(QrPanel), matching: find.byType(Image)),
      );
      await tap(find.byType(CloseButton));
      await text(l.confirmReceipt);
      await text(l.cancel);
      expect(ledger.state!.entries.balance('USD'), 400);
      await text(l.confirmReceipt);
      await t.enterText(find.byType(TextFormField), '1.50');
      await tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, l.confirmReceipt),
        ),
      );
      await waitFor(find.byTooltip(l.edit));
      expect(ledger.state!.entries.balance('USD'), 250);
      await t.scrollUntilVisible(
        find.text(l.send),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await text(l.send);
      await t.scrollUntilVisible(
        find.text(l.pdf),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await waitFor(find.text(l.pdf));
      final statement = StatementData(
        l,
        l.shop,
        ledger.state!.accounts.single,
        codes: ledger.state!.codes,
      );
      expect((await statement.pdf()).length, greaterThan(1000));
      await tap(find.byTooltip(l.back));
      await waitFor(find.byTooltip(l.edit));
      await tap(find.byTooltip(l.back));
      await tap(find.byTooltip(l.reports));
      await text(l.week);
      await text(l.khr);
      await waitFor(find.text('៛500'));
      await tap(find.byTooltip(l.previous));
      await waitFor(find.text(l.empty));
      await tap(find.byTooltip(l.next));
      await waitFor(find.text('៛500'));
      await tap(find.byTooltip(l.settings));
      await text(l.language);
      await waitFor(find.text('Settings'));
      await t.pumpWidget(const SizedBox());
      await ledger.close();
      await db.close();
      final reopened = Database(NativeDatabase(file), dir);
      final snapshot = await Repository(reopened).read();
      expect(snapshot.entries.balance('USD'), 250);
      expect(snapshot.codes['USD']?.payee, 'Test');
      expect(snapshot.entries.balance('KHR'), 500);
      expect(snapshot.entries.length, 4);
      expect(snapshot.shop['language'], 'en');
      await reopened.close();
      await dir.delete(recursive: true);
    },
  );
}

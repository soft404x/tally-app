import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tally/main.dart';
import 'package:tally/data/database.dart';
import 'package:tally/features/settings/security.dart';
import 'package:tally/shared_widgets/common.dart';

class OpenSecurity extends Security {
  @override
  Future<void> read() async {}
}

void main() {
  for (final lang in ['km', 'en']) {
    testWidgets('390 x 844 • $lang • splash to statement and tabs', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      final db = Database(NativeDatabase.memory());
      final ledger = LedgerCubit(Repository(db));
      await t.runAsync(() async {
        await ledger.repo.settings({'language': lang});
        await ledger.customer('សុខ ដារ៉ា', '', '');
      });
      final loaded = ledger.stream.first;
      final security = OpenSecurity();
      await t.pumpWidget(Tally(ledger, security));
      await t.runAsync(() async {
        await loaded;
      });
      await t.pumpAndSettle();
      final l = t.element(find.byType(GradientScaffold)).l;
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f.first);
        await t.pumpAndSettle();
        await t.tap(f.first);
        await t.pumpAndSettle();
      }

      await tap(find.text(l.start));
      await tap(find.byTooltip(l.customers));
      await t.enterText(find.byType(TextField), 'ដារ៉ា');
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      t.view.viewInsets = FakeViewPadding.zero;
      t.view.physicalSize = const Size(1024, 768);
      await t.pumpAndSettle();
      expect(t.widget<TabShell>(find.byType(TabShell)).vertical, isTrue);
      expect(find.text('ដារ៉ា'), findsOneWidget);
      expect(find.byType(ListView), findsNWidgets(2));
      await tap(find.byType(CustomerRow));
      await tap(find.text(l.credit));
      await tap(find.text('5'));
      t.view.physicalSize = const Size(800, 860);
      t.view.displayFeatures = [
        const ui.DisplayFeature(
          bounds: Rect.fromLTWH(390, 0, 20, 860),
          type: ui.DisplayFeatureType.hinge,
          state: ui.DisplayFeatureState.postureHalfOpened,
        ),
      ];
      await t.pumpAndSettle();
      expect(
        t.getRect(find.byType(AmountKeypad)).left,
        greaterThanOrEqualTo(410),
      );
      expect(find.text(r'$5'), findsOneWidget);
      t.view.displayFeatures = [];
      t.view.physicalSize = const Size(568, 320);
      t.view.padding = const FakeViewPadding(left: 32, right: 32, bottom: 12);
      await t.pumpAndSettle();
      expect(find.text(r'$5'), findsOneWidget);
      t.view.padding = FakeViewPadding.zero;
      t.view.physicalSize = const Size(390, 844);
      await t.pumpAndSettle();
      expect(find.text(r'$5'), findsOneWidget);
      final saved = ledger.stream.first;
      await t.tap(find.text(l.saveCredit));
      await t.runAsync(() async {
        await saved;
      });
      await t.pumpAndSettle();
      expect(ledger.state!.entries.single.amount, 500);
      await t.scrollUntilVisible(
        find.text(l.send),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(find.text(l.send));
      expect(find.text(l.pdf), findsOneWidget);
      await tap(find.byTooltip(l.back));
      await tap(find.byTooltip(l.back));
      await tap(find.byTooltip(l.reports));
      await tap(find.byTooltip(l.settings));
      security.automatic = true;
      security.lock();
      await t.pumpAndSettle();
      expect(find.text(l.start), findsOneWidget);
      await tap(find.text(l.start));
      expect(find.byType(TabShell), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(() async {
        await ledger.close();
        await db.close();
      });
    });
  }
}

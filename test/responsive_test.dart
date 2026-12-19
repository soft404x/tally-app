import 'dart:ui' as ui;

import 'package:tally/features/payments/payment.dart';
import 'package:tally/core/khqr.dart';

import 'qr_fixture.dart';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tally/data/database.dart';
import 'package:tally/features/splash/splash.dart';
import 'package:tally/features/customers/list.dart';
import 'package:tally/features/customers/detail.dart';
import 'package:tally/features/dashboard/dashboard.dart';
import 'package:tally/features/ledger/add.dart';
import 'package:tally/features/reports/reports.dart';
import 'package:tally/features/statement/statement.dart';
import 'package:tally/features/settings/security.dart';
import 'package:tally/features/settings/settings.dart';
import 'package:tally/shared_widgets/common.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final name in ['Fredoka', 'Nunito', 'KantumruyPro']) {
      final loader = FontLoader(name)
        ..addFont(rootBundle.load('assets/$name.ttf'));
      await loader.load();
    }
  });
  const book = Rect.fromLTWH(390, 0, 20, 860);

  for (final language in ['en', 'km']) {
    for (final (size, scale, hinge) in <(Size, double, Rect?)>[
      (const Size(240, 480), 1, null),
      (const Size(320, 640), 2, null),
      (const Size(280, 550), 1, null),
      (const Size(320, 568), 1.6, null),
      (const Size(390, 844), 1, null),
      (const Size(430, 932), 1, null),
      (const Size(568, 320), 1, null),
      (const Size(844, 390), 1, null),
      (const Size(600, 900), 1, null),
      (const Size(768, 1024), 1.3, null),
      (const Size(720, 800), 1, const Rect.fromLTWH(360, 0, 0, 800)),
      (const Size(800, 860), 1, book),
      (const Size(844, 800), 1, const Rect.fromLTWH(0, 390, 844, 20)),
      (const Size(1366, 1024), 1, null),
    ]) {
      testWidgets('$language • $size • scale $scale • hinge $hinge', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = size;
        if (hinge != null) {
          t.view.displayFeatures = [
            ui.DisplayFeature(
              bounds: hinge,
              type: hinge.width == 0
                  ? ui.DisplayFeatureType.fold
                  : ui.DisplayFeatureType.hinge,
              state: ui.DisplayFeatureState.postureHalfOpened,
            ),
          ];
        }
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(t.view.reset);
        final db = Database(NativeDatabase.memory());
        final ledger = LedgerCubit(Repository(db));
        final security = Security();
        await t.runAsync(() async {
          await ledger.customer('Test សុខ ដារ៉ា Sample Customer', '', '');
          await ledger.change(
            ledger.repo.saveCode(parseStaticCode(samplePayload('USD'), 'USD')),
          );
          for (final unit in units) {
            await ledger.add(
              Entry(
                0,
                1,
                9999999999,
                true,
                unit,
                DateTime.now(),
                due: midnight(DateTime.now(), -1),
              ),
            );
          }
        });
        final screens = [
          Splash(() async {}, () async {}),
          const Dashboard(),
          const Customers(),
          const Detail(1),
          const AddEntry(1, true),
          const Statement(1),
          const Reports(),
          Settings(security),
          const CodeSettings(),
          const Receive(1),
        ];
        for (final (i, page) in screens.indexed) {
          final tab = [1, 2, 6, 7].contains(i);
          await t.pumpWidget(
            BlocProvider.value(
              value: ledger,
              child: MaterialApp(
                theme: theme(),
                locale: Locale(language),
                supportedLocales: Strings.supportedLocales,
                localizationsDelegates: Strings.localizationsDelegates,
                builder: displayRegion,
                home: tab ? AdaptiveShell(page, 0, (_) {}) : page,
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(find.byType(GradientScaffold), findsOneWidget);
          expect(
            t.takeException(),
            isNull,
            reason: page.runtimeType.toString(),
          );
          if (hinge != null) {
            if (hinge.height == size.height) {
              expect(find.byType(ListView), findsNWidgets(2));
              expect(
                t.getRect(find.byType(ListView).first).right,
                lessThanOrEqualTo(hinge.left),
              );
              expect(
                t.getRect(find.byType(ListView).last).left,
                greaterThanOrEqualTo(hinge.right),
              );
            }
            for (final list in find.byType(ListView).evaluate()) {
              expect(
                hinge.overlaps(t.getRect(find.byWidget(list.widget))),
                isFalse,
                reason: page.runtimeType.toString(),
              );
            }
          }
          for (final scroll
              in t
                  .stateList<ScrollableState>(find.byType(Scrollable))
                  .toList()) {
            if (scroll.position.axis == Axis.vertical &&
                scroll.position.maxScrollExtent > 0) {
              scroll.position.jumpTo(scroll.position.maxScrollExtent);
            }
          }
          await t.pumpAndSettle();
          expect(
            t.takeException(),
            isNull,
            reason: page.runtimeType.toString(),
          );
        }
        await t.pumpWidget(const SizedBox());
        security.dispose();
        await t.runAsync(() async {
          await ledger.close();
          await db.close();
        });
      });
    }
  }
}

import 'dart:async';

import 'core/di.dart';
import 'features/payments/payment.dart';
import 'features/customers/detail.dart';
import 'features/customers/list.dart';
import 'features/dashboard/dashboard.dart';
import 'features/ledger/add.dart';
import 'features/reports/reports.dart';
import 'features/settings/security.dart';
import 'features/settings/settings.dart';
import 'features/splash/splash.dart';
import 'features/statement/statement.dart';
import 'shared_widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configure();
  runApp(Tally(services<LedgerCubit>(), services<Security>()));
}

class Tally extends StatefulWidget {
  const Tally(this.ledger, this.security, {super.key});
  final LedgerCubit ledger;
  final Security security;
  @override
  State<Tally> createState() => _TallyState();
}

class _TallyState extends State<Tally> with WidgetsBindingObserver {
  late Future<void> startup;
  bool opened = false;
  Timer? rollover;
  void scheduleRollover() {
    rollover?.cancel();
    final now = DateTime.now();
    rollover = Timer(midnight(now, 1).difference(now), () {
      widget.ledger.refreshDates();
      scheduleRollover();
    });
  }

  static const tabs = ['/home', '/customers', '/add', '/reports', '/settings'];
  late final router = GoRouter(
    initialLocation: tabs.first,
    overridePlatformDefaultLocation: true,
    routes: [
      ShellRoute(
        builder: (c, s, child) =>
            AdaptiveShell(child, tabs.indexOf(s.uri.path), (i) {
              if (i == 2) {
                c.push('/add');
              } else {
                c.go(tabs[i]);
              }
            }),
        routes: [
          GoRoute(path: tabs.first, builder: (_, _) => const Dashboard()),
          GoRoute(
            path: tabs[1],
            builder: (_, s) => Customers(
              key: ValueKey(s.uri.query),
              late: s.uri.queryParameters.containsKey('late'),
            ),
          ),
          GoRoute(
            path: tabs[3],
            builder: (_, s) => Reports(
              key: ValueKey(s.uri.query),
              initial: s.uri.queryParameters.containsKey('today') ? 0 : 2,
            ),
          ),
          GoRoute(
            path: tabs[4],
            builder: (_, _) => ListenableBuilder(
              listenable: widget.security,
              builder: (_, _) => Settings(widget.security),
            ),
          ),
        ],
      ),
      GoRoute(path: '/codes', builder: (_, _) => const CodeSettings()),
      GoRoute(
        path: '/receive/:id',
        builder: (_, s) => Receive(int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/customer/:id',
        builder: (_, s) => Detail(int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/statement/:id',
        builder: (_, s) => Statement(int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(path: '/pick', builder: (_, _) => const Customers(picker: true)),
      GoRoute(
        path: '/edit/:id',
        builder: (c, s) {
          final id = int.tryParse(s.pathParameters['id']!);
          final entry = c.data.entries.where((e) => e.id == id).firstOrNull;
          if (entry == null) return GradientScaffold([c.back(), c.empty]);
          return AddEntry(entry.customerId, entry.credit, original: entry);
        },
      ),
      GoRoute(
        path: '/add',
        builder: (_, s) => AddEntry(
          int.tryParse(s.uri.queryParameters['id'] ?? ''),
          !s.uri.queryParameters.containsKey('payment'),
        ),
      ),
    ],
  );
  Future<void> load() async {
    await widget.security.read();
    await widget.ledger.load();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    startup = load();
    scheduleRollover();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      widget.security.lock();
    }
    if (state == AppLifecycleState.resumed && widget.ledger.state != null) {
      widget.ledger.refreshDates();
      scheduleRollover();
    }
  }

  @override
  void dispose() {
    rollover?.cancel();
    router.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.ledger,
    child: FutureBuilder(
      future: startup,
      builder: (_, result) => BlocBuilder<LedgerCubit, Snapshot?>(
        builder: (_, data) => ListenableBuilder(
          listenable: widget.security,
          builder: (_, _) {
            final security = widget.security;
            final locale = Locale(data?.shop['language'] ?? 'km');
            if (security.unlocked && data != null) opened = true;
            return Stack(
              textDirection: TextDirection.ltr,
              children: [
                if (opened)
                  Offstage(
                    offstage: !security.unlocked,
                    child: ExcludeFocus(
                      excluding: !security.unlocked,
                      child: MaterialApp.router(
                        theme: theme(),
                        builder: displayRegion,
                        debugShowCheckedModeBanner: false,
                        routerConfig: router,
                        locale: locale,
                        supportedLocales: Strings.supportedLocales,
                        localizationsDelegates: Strings.localizationsDelegates,
                      ),
                    ),
                  ),
                if (!security.unlocked)
                  MaterialApp(
                    theme: theme(),
                    builder: displayRegion,
                    debugShowCheckedModeBanner: false,
                    locale: locale,
                    supportedLocales: Strings.supportedLocales,
                    localizationsDelegates: Strings.localizationsDelegates,
                    home: Builder(
                      builder: (c) {
                        if (result.hasError) {
                          return GradientScaffold([
                            Text(c.l.error),
                            ChunkyButton(
                              c.l.retry,
                              () => setState(() => startup = load()),
                            ),
                          ]);
                        }
                        if (data == null ||
                            result.connectionState != ConnectionState.done) {
                          return const GradientScaffold([
                            Center(child: CircularProgressIndicator()),
                          ]);
                        }
                        return Splash(
                          () => security.enter(c),
                          () => security.enter(c, biometric: true),
                          locked: security.enabled,
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

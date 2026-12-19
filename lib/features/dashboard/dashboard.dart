import '../../shared_widgets/common.dart';

class Overview {
  Overview(this.snapshot, this.now);
  final Snapshot snapshot;
  final DateTime now;
  late final today = snapshot.entries.where(
    (e) => !e.created.isBefore(midnight(now)),
  );
  late final month = snapshot.entries.where(
    (e) => e.created.year == now.year && e.created.month == now.month,
  );
  int collected(String unit) {
    final payments = month.sum(unit, false);
    final total = payments + snapshot.owed(unit);
    return total == 0 ? 0 : (payments * 100) ~/ total;
  }
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context, s = c.data, l = c.l;
    final overview = Overview(s, DateTime.now());
    final unit = s.currency;
    final percent = overview.collected(unit);
    final late = s.late;
    return GradientScaffold(
      [
        header(
          c.shopName(s),
          action: IconCircleButton(
            Icons.notifications_none_rounded,
            () => c.go('/customers?late=1'),
            tip: l.reminders,
          ),
        ),
        Text(c.date(overview.now), style: body.copyWith(color: Colors.white)),
        CreamCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.owed, style: heading),
              FittedBox(
                child: Text(money(s.owed('USD'), 'USD'), style: number),
              ),
              Text(money(s.owed('KHR'), 'KHR'), style: heading),
              gap,
              LinearProgressIndicator(
                value: percent / 100,
                minHeight: 12,
                borderRadius: BorderRadius.circular(20),
                backgroundColor: light,
                color: green,
              ),
              const SizedBox(height: 6),
              Text('$percent% ${l.monthly} ($unit)', style: caption),
            ],
          ),
          padding: 20,
        ),
        pair(
          GestureDetector(
            onTap: () => c.go('/reports?today=1'),
            child: metric(
              l.todayPaid,
              amounts((u) => overview.today.sum(u, false), fallback: unit),
              Icons.savings_outlined,
              color: green,
            ),
          ),
          GestureDetector(
            onTap: () => c.go('/customers?late=1'),
            child: metric(
              l.overdue,
              late.length.toString(),
              Icons.schedule,
              color: red,
            ),
          ),
        ),
      ],
      secondary: [
        Text(l.reminders, style: heading),
        if (s.people.isEmpty)
          ChunkyButton(
            l.addFirst,
            () => c.run(() async {
              final id = await editCustomer(c);
              if (id != null && c.mounted) c.push('/customer/$id');
            }),
            icon: Icons.person_add,
          )
        else if (late.isEmpty)
          c.empty,
        for (final a in late) c.row(a),
      ],
    );
  }
}

import 'package:intl/intl.dart' show DateFormat;

import '../../data/export.dart';
import '../../shared_widgets/common.dart';

class Period {
  Period(List<Entry> all, DateTime now, int index, String locale) {
    start = switch (index) {
      0 => midnight(now),
      1 => midnight(now, 1 - now.weekday),
      _ => DateTime(now.year, now.month),
    };
    final count = switch (index) {
      0 => 6,
      1 => 7,
      _ => (DateTime(now.year, now.month + 1, 0).day + 6) ~/ 7,
    };
    end = switch (index) {
      0 => midnight(now, 1),
      1 => midnight(start, 7),
      _ => DateTime(now.year, now.month + 1),
    };
    entries = all
        .where((e) => !e.created.isBefore(start) && e.created.isBefore(end))
        .toList();
    groups = List.generate(count, (_) => <Entry>[]);
    for (final e in entries) {
      final d = e.created;
      groups[switch (index) {
            0 => d.hour ~/ 4,
            1 => d.weekday - 1,
            _ => (d.day - 1) ~/ 7,
          }]
          .add(e);
    }
    labels = List.generate(
      count,
      (i) => switch (index) {
        0 => '${4 * i}h',
        1 => DateFormat.E(locale).format(midnight(start, i)),
        _ => '${i * 7 + 1}',
      },
    );
  }
  late final DateTime start, end;
  DateTime previous(int index) => index == 2
      ? DateTime(start.year, start.month - 1)
      : midnight(start, index == 1 ? -7 : -1);
  late final List<Entry> entries;
  late final List<List<Entry>> groups;
  late final List<String> labels;
}

class Reports extends StatefulWidget {
  const Reports({super.key, this.initial = 2});
  final int initial;
  @override
  State<Reports> createState() => _ReportsState();
}

class _ReportsState extends State<Reports> {
  late int index = widget.initial;
  DateTime? anchor;
  String? selected;
  @override
  Widget build(BuildContext context) {
    final c = context, l = c.l, s = c.data;
    final now = DateTime.now();
    final period = Period(s.entries, anchor ?? now, index, l.localeName);
    final unit = selected ?? s.currency;
    final late = s.late;
    final visible = period.entries.where((e) => e.currency == unit).toList();
    final customers = {for (final p in s.people) p.id: p.name};
    return GradientScaffold(
      [
        header(
          l.reports,
          action: IconCircleButton(
            Icons.file_download_outlined,
            () => c.run(() async {
              if (await exportLedger(l, s, visible) && c.mounted) {
                c.notify(l.success);
              }
            }),
            tip: l.exportExcel,
          ),
        ),
        SegmentedToggle(
          [l.day, l.week, l.month],
          index,
          (v) => setState(() => index = v),
        ),
        CreamCard(
          Row(
            children: [
              IconButton(
                tooltip: l.previous,
                onPressed: () =>
                    setState(() => anchor = period.previous(index)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () => setState(() => anchor = null),
                  child: Text(switch (index) {
                    0 => c.date(period.start),
                    1 =>
                      '${c.date(period.start)} – ${c.date(midnight(period.end, -1))}',
                    _ => DateFormat.yMMMM(l.localeName).format(period.start),
                  }, textAlign: TextAlign.center),
                ),
              ),
              IconButton(
                tooltip: l.next,
                onPressed: period.end.isAfter(now)
                    ? null
                    : () => setState(() => anchor = period.end),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          padding: 2,
        ),
        CreamCard(
          Column(
            children: [
              SegmentedToggle(
                units,
                units.indexOf(unit),
                (v) => setState(() => selected = units[v]),
              ),
              gap,
              if (period.entries.every((e) => e.currency != unit))
                c.empty
              else ...[
                CustomPaint(
                  size: const Size(double.infinity, 150),
                  painter: Bars([
                    for (final group in period.groups)
                      (group.sum(unit, true), group.sum(unit, false)),
                  ]),
                ),
                Row(
                  children: [
                    for (final label in period.labels)
                      Expanded(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: caption,
                        ),
                      ),
                  ],
                ),
              ],
              gap,
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(Icons.circle, size: 12, color: orange),
                  Text(l.credit),
                  gap,
                  const Icon(Icons.circle, size: 12, color: green),
                  Text(l.collected),
                ],
              ),
            ],
          ),
          color: light,
        ),
      ],
      secondary: [
        pair(
          metric(
            l.credit,
            money(period.entries.sum(unit, true), unit),
            Icons.north_east,
            color: orange,
          ),
          metric(
            l.collected,
            money(period.entries.sum(unit, false), unit),
            Icons.south_west,
            color: green,
          ),
        ),
        if (visible.isNotEmpty)
          CreamCard(
            ExpansionTile(
              title: Text('${l.transactions} (${visible.length})'),
              children: [
                for (final e in visible)
                  ListTile(
                    title: Text(customers[e.customerId] ?? l.customer),
                    subtitle: Text(
                      '${c.date(e.created)}\n${e.credit ? '+' : '−'}${money(e.amount, unit)}',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => c.push('/customer/${e.customerId}'),
                  ),
              ],
            ),
            padding: 0,
            color: light,
          ),
        Text(anchor == null ? l.top : l.currentLate, style: heading),
        if (late.isEmpty) c.empty,
        for (final a in late.take(5)) c.row(a),
      ],
    );
  }
}

class Bars extends CustomPainter {
  Bars(this.values);
  final List<(int, int)> values;
  @override
  void paint(Canvas canvas, Size size) {
    final peak = [
      1,
      for (final v in values) ...[v.$1, v.$2],
    ].reduce((a, b) => a > b ? a : b);
    final step = size.width / values.length;
    for (final (i, v) in values.indexed) {
      void bar(double x, int n, Color color) {
        final height = size.height * (n / peak);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, size.height - height, step * .28, height),
            const Radius.circular(6),
          ),
          Paint()..color = color,
        );
      }

      bar((i + .18) * step, v.$1, orange);
      bar((i + .54) * step, v.$2, green);
    }
  }

  @override
  bool shouldRepaint(Bars oldDelegate) => oldDelegate.values != values;
}

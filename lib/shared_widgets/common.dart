import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../features/ledger/ledger.dart';
import 'widgets.dart';
export 'widgets.dart';

export 'package:flutter_bloc/flutter_bloc.dart';
export 'package:go_router/go_router.dart';

export '../features/ledger/ledger.dart';

extension View on BuildContext {
  LedgerCubit get ledger => read<LedgerCubit>();
  Snapshot get data => watch<LedgerCubit>().state!;
  String date(DateTime d) => DateFormat.yMMMd(l.localeName).format(d);
  String shopName(Snapshot s) => s.shop['name'] == '' ? l.shop : s.shop['name'];
  Widget back() =>
      IconCircleButton(Icons.arrow_back_rounded, () => pop(), tip: l.back);
  void notify(String message, {SnackBarAction? action}) =>
      ScaffoldMessenger.of(this)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message), action: action));
  Widget status(Account a) => StatusChip(
    a.late
        ? l.overdue
        : a.paid
        ? l.paid
        : l.open,
    a.late
        ? red
        : a.paid
        ? green
        : orange,
  );
  Widget row(Account a, {VoidCallback? tap}) => CustomerRow(
    a.person.name,
    a.person.phone,
    a.amount,
    status(a),
    tap ?? () => push('/customer/${a.person.id}'),
  );
  Widget get empty => CreamCard(Center(child: Text(l.empty)), color: light);
  Future<void> run(Future<void> Function() work) async {
    try {
      await work();
    } catch (_) {
      if (mounted) notify(l.error);
    }
  }
}

class AsyncAction extends StatefulWidget {
  const AsyncAction(
    this.label,
    this.onTap, {
    super.key,
    this.color = orange,
    this.icon,
  });
  final String label;
  final Future<void> Function()? onTap;
  final Color color;
  final IconData? icon;
  @override
  State<AsyncAction> createState() => _ActionState();
}

class _ActionState extends State<AsyncAction> {
  bool busy = false;
  @override
  Widget build(BuildContext context) =>
      busy && (ModalRoute.isCurrentOf(context) ?? true)
      ? const Center(child: CircularProgressIndicator())
      : ChunkyButton(
          widget.label,
          busy || widget.onTap == null
              ? null
              : () async {
                  if (busy) return;
                  setState(() => busy = true);
                  await context.run(widget.onTap!);
                  if (mounted) setState(() => busy = false);
                },
          color: widget.color,
          icon: widget.icon,
        );
}

Future<List<String>?> fields(
  BuildContext context,
  String title,
  List<String> labels, {
  List<String>? initial,
  bool pin = false,
  bool allowEmpty = false,
}) async {
  final values = initial ?? List.filled(labels.length, '');
  final form = GlobalKey<FormState>();
  return showDialog<List<String>>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < labels.length; i++)
              TextFormField(
                initialValue: values[i],
                autofocus: i == 0,
                obscureText: pin,
                keyboardType: pin
                    ? TextInputType.number
                    : labels[i] == c.l.phone
                    ? TextInputType.phone
                    : TextInputType.text,
                decoration: InputDecoration(labelText: labels[i]),
                onChanged: (v) => values[i] = v.trim(),
                validator: (v) {
                  if (!allowEmpty && i == 0 && values[i].isEmpty) {
                    return c.l.invalid;
                  }
                  if (pin &&
                      (!RegExp(r'^[0-9]{6}$').hasMatch(values[i]) ||
                          values[i] != values.first)) {
                    return c.l.invalid;
                  }
                  return null;
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(c.l.cancel)),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(c, values);
          },
          child: Text(c.l.save),
        ),
      ],
    ),
  );
}

Future<int?> editCustomer(BuildContext c, [Customer? p]) async {
  final ledger = c.ledger;
  final values = await fields(c, c.l.customer, [
    c.l.name,
    c.l.phone,
    c.l.telegram,
  ], initial: p == null ? null : [p.name, p.phone, p.telegram]);
  if (values == null) return null;
  return ledger.customer(values[0], values[1], values[2], id: p?.id);
}

Widget metric(
  String label,
  String value,
  IconData icon, {
  Color color = brown,
}) => CreamCard(
  Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color),
      Text(label, style: caption),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(value, style: title),
      ),
    ],
  ),
  color: light,
);

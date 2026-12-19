import 'package:image_picker/image_picker.dart';

import '../../core/khqr.dart';
import '../../shared_widgets/common.dart';

class QrPanel extends StatelessWidget {
  const QrPanel(this.code, {super.key});
  final PaymentCode code;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('${context.l.qrName} · ${code.currency}', style: heading),
      Text(code.payee, style: body, textAlign: TextAlign.center),
      gap,
      GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (b) => Dialog.fullscreen(
            backgroundColor: Colors.white,
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    children: [
                      CloseButton(onPressed: () => Navigator.pop(b)),
                      Expanded(
                        child: Text(
                          '${context.l.qrName} · ${code.currency}',
                          style: heading,
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Image.memory(
                          code.png,
                          filterQuality: FilterQuality.none,
                          semanticLabel: context.l.paymentQr,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: AspectRatio(
            aspectRatio: 1,
            child: Image.memory(
              code.png,
              filterQuality: FilterQuality.none,
              semanticLabel: context.l.paymentQr,
            ),
          ),
        ),
      ),
    ],
  );
}

class CodeSettings extends StatelessWidget {
  const CodeSettings({super.key});
  Future<void> pick(BuildContext c, String unit) async {
    final l = c.l, ledger = c.ledger;
    final source = await showModalBottomSheet<ImageSource>(
      context: c,
      builder: (b) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.image),
              title: Text(l.choosePhoto),
              onTap: () => Navigator.pop(b, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text(l.takePhoto),
              onTap: () => Navigator.pop(b, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker().pickImage(
      source: source,
      maxHeight: 2400,
      maxWidth: 2400,
      requestFullMetadata: false,
    );
    if (file == null) return;
    final PaymentCode code;
    try {
      code = await scanPaymentCode(await file.readAsBytes(), unit);
    } on CodeProblem catch (problem) {
      if (c.mounted) {
        c.notify(switch (problem) {
          CodeProblem.unreadable => l.qrUnreadable,
          CodeProblem.invalid => l.qrInvalid,
          CodeProblem.fixed => l.qrFixed,
          CodeProblem.currency => l.qrMismatch,
        });
      }
      return;
    }
    if (!c.mounted) return;
    final accepted = await showDialog<bool>(
      context: c,
      builder: (b) => AlertDialog(
        scrollable: true,
        title: Text(l.paymentQr),
        content: SizedBox(
          width: 320,
          child: Column(children: [QrPanel(code), gap, Text(l.qrCheck)]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(b), child: Text(l.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(b, true),
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (accepted == true) {
      await ledger.change(ledger.repo.saveCode(code));
      if (c.mounted) c.notify(l.success);
    }
  }

  Future<void> remove(BuildContext c, String unit) async {
    final l = c.l, ledger = c.ledger;
    final yes = await showDialog<bool>(
      context: c,
      builder: (b) => AlertDialog(
        title: Text(l.qrRemove),
        content: Text(unit),
        actions: [
          TextButton(onPressed: () => Navigator.pop(b), child: Text(l.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(b, true),
            child: Text(l.remove),
          ),
        ],
      ),
    );
    if (yes == true) await ledger.change(ledger.repo.removeCode(unit));
  }

  @override
  Widget build(BuildContext context) {
    final c = context, l = c.l, codes = c.data.codes;
    Widget slot(String unit) {
      final code = codes[unit];
      return CreamCard(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (code == null) Text(unit, style: title) else QrPanel(code),
            gap,
            AsyncAction(
              code == null ? l.qrAdd : l.qrReplace,
              () => pick(c, unit),
              icon: Icons.qr_code_scanner,
            ),
            if (code != null)
              TextButton(
                onPressed: () => c.run(() => remove(c, unit)),
                child: Text(l.remove),
              ),
          ],
        ),
        color: light,
      );
    }

    return GradientScaffold(
      [CreamCard(Text(l.qrSetup)), slot('USD')],
      secondary: [slot('KHR')],
      pinnedHeader: header(l.paymentQr, leading: c.back()),
    );
  }
}

class Receive extends StatefulWidget {
  const Receive(this.id, {super.key});
  final int id;
  @override
  State<Receive> createState() => _ReceiveState();
}

class _ReceiveState extends State<Receive> {
  String? selected;
  Future<void> confirm(String unit, int due) async {
    final l = context.l, ledger = context.ledger;
    final form = GlobalKey<FormState>();
    var amount = due;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (b) => AlertDialog(
        scrollable: true,
        title: Text(l.confirmReceipt),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.qrReminder),
              gap,
              TextFormField(
                initialValue: unit == 'KHR'
                    ? due.toString()
                    : '${due ~/ 100}.${(due % 100).toString().padLeft(2, '0')}',
                keyboardType: TextInputType.numberWithOptions(
                  decimal: unit == 'USD',
                ),
                decoration: InputDecoration(
                  labelText: l.amountReceived,
                  suffixText: unit,
                ),
                validator: (value) {
                  amount = minor(value?.trim() ?? '', unit);
                  return amount > 0 && amount <= due ? null : l.invalid;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(b), child: Text(l.cancel)),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(b, true);
            },
            child: Text(l.confirmReceipt),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    await ledger.receive(widget.id, unit, amount, due);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context, l = c.l, s = c.data;
    final a = s.accounts.where((a) => a.person.id == widget.id).firstOrNull;
    if (a == null || a.paid) return GradientScaffold([c.back(), c.empty]);
    final owed = units.where((unit) => a.entries.balance(unit) > 0).toList();
    final unit = owed.contains(selected)
        ? selected!
        : owed.contains(s.currency)
        ? s.currency
        : owed.first;
    final due = a.entries.balance(unit);
    final code = s.codes[unit];
    return GradientScaffold(
      [
        if (owed.length > 1)
          SegmentedToggle(
            owed,
            owed.indexOf(unit),
            (i) => setState(() => selected = owed[i]),
          ),
        CreamCard(
          Column(
            children: [
              Text(a.person.name, style: heading),
              Text(l.balance),
              FittedBox(child: Text(money(due, unit), style: number)),
            ],
          ),
        ),
        if (code != null)
          CreamCard(QrPanel(code), color: light)
        else
          CreamCard(Text(l.qrMissing)),
      ],
      secondary: [
        if (code == null)
          ChunkyButton(l.paymentQr, () => c.push('/codes'), icon: Icons.qr_code)
        else ...[
          CreamCard(Text(l.qrReminder)),
          AsyncAction(
            l.confirmReceipt,
            () => confirm(unit, due),
            color: green,
            icon: Icons.check,
          ),
        ],
      ],
      pinnedHeader: header(l.receive, leading: c.back()),
    );
  }
}

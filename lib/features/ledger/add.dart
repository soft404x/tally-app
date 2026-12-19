import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../shared_widgets/common.dart';

class Draft extends ChangeNotifier {
  Draft(this.customer, this.credit, this.currency, {this.original}) {
    final entry = original;
    if (entry != null) {
      currency = entry.currency;
      raw = currency == 'KHR'
          ? entry.amount.toString()
          : '${entry.amount ~/ 100}.${(entry.amount % 100).toString().padLeft(2, '0')}';
      note = entry.note;
      savedPhoto = entry.photo;
      days = null;
      customDue = entry.due;
    }
  }
  final Entry? original;
  DateTime? customDue;
  String? savedPhoto;
  String? get preview => photo?.path ?? savedPhoto;
  void chooseDays(int value) {
    customDue = null;
    days = days == value ? null : value;
    notifyListeners();
  }

  void setDue(DateTime? value) {
    days = null;
    customDue = value;
    notifyListeners();
  }

  void attach(XFile? file) {
    savedPhoto = null;
    photo = file;
    notifyListeners();
  }

  int? customer, days = 7;
  bool credit;
  String currency, raw = '', note = '';
  XFile? photo;
  String get display => currency == 'KHR'
      ? money(amount, currency)
      : '\$${raw.isEmpty ? '0' : raw}';
  int get amount => minor(raw, currency);
  bool get ready => amount > 0 && customer != null;
  void press(String key) {
    if (key == '<') {
      if (raw.isNotEmpty) raw = raw.substring(0, raw.length - 1);
    } else {
      final next = raw.isEmpty && key == '.'
          ? '0.'
          : raw == '0' && key != '.'
          ? key
          : raw + key;
      if (RegExp(currency == 'USD' ? r'^\d{1,10}(\.\d{0,2})?$' : r'^\d{1,10}$')
          .hasMatch(next)) {
        raw = next;
      }
    }
    notifyListeners();
  }

  void unit(String value) {
    if (currency != value) {
      currency = value;
      raw = '';
      notifyListeners();
    }
  }

  Future<void> save(LedgerCubit ledger) async {
    if (!ready) return;
    final now = DateTime.now();
    String? path = savedPhoto;
    if (photo != null) {
      path =
          '${(await getApplicationDocumentsDirectory()).path}/${now.microsecondsSinceEpoch}.jpg';
      await photo!.saveTo(path);
    }
    final entry = Entry(
      original?.id ?? 0,
      customer!,
      amount,
      credit,
      currency,
      original?.created ?? now,
      note: note,
      due: credit ? (days == null ? customDue : midnight(now, days!)) : null,
      photo: path,
    );
    if (original == null) {
      await ledger.add(entry);
    } else {
      await ledger.edit(entry);
    }
  }
}

class AddEntry extends StatefulWidget {
  const AddEntry(this.id, this.credit, {this.original, super.key});
  final Entry? original;
  final int? id;
  final bool credit;
  @override
  State<AddEntry> createState() => _AddState();
}

class _AddState extends State<AddEntry> {
  late final draft = Draft(
    widget.id,
    widget.credit,
    context.ledger.state!.currency,
    original: widget.original,
  );
  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context, l = c.l, d = draft;
    final media = MediaQuery.of(c);
    final compact =
        media.size.width - media.padding.horizontal < 540 &&
        (media.size.height < 750 || media.textScaler.scale(15) > 18);
    final customer = c.data.people.where((p) => p.id == d.customer).firstOrNull;
    return ListenableBuilder(
      listenable: d,
      builder: (_, _) => GradientScaffold(
        [
          SegmentedToggle(
            [l.credit, l.payment],
            d.credit ? 0 : 1,
            (v) => setState(() => d.credit = v == 0),
          ),
          CreamCard(
            Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l.amount, style: heading),
                    Wrap(
                      children: [
                        for (final unit in units) ...[
                          const SizedBox(width: 5),
                          ChoiceChip(
                            shape: const StadiumBorder(),
                            showCheckmark: false,
                            label: Text(unit),
                            selected: d.currency == unit,
                            onSelected: (_) => d.unit(unit),
                            selectedColor: orange,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                if (!compact) FittedBox(child: Text(d.display, style: number)),
              ],
            ),
            padding: 10,
          ),
          CreamCard(
            ListTile(
              leading: const Icon(Icons.person),
              title: Text(customer?.name ?? l.choose),
              trailing: const Icon(Icons.expand_more),
              onTap: () async {
                final id = await c.push<int>('/pick');
                if (id != null && mounted) setState(() => d.customer = id);
              },
            ),
            color: light,
            padding: 0,
          ),
          LayoutBuilder(
            builder: (context, box) {
              final horizontal =
                  box.maxWidth >=
                  108 + MediaQuery.textScalerOf(context).scale(15) * 15;
              final dates = SegmentedToggle(
                [l.today, l.seven, l.thirty],
                [0, 7, 30].indexOf(d.days ?? -1),
                (i) => d.chooseDays([0, 7, 30][i]),
              );
              final tools = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (d.credit)
                    IconCircleButton(Icons.calendar_month, () async {
                      final now = DateTime.now();
                      final date = await showDatePicker(
                        context: c,
                        initialDate: d.customDue ?? now,
                        firstDate: DateTime(1900),
                        lastDate: DateTime(2200),
                      );
                      if (date != null && mounted) d.setDue(date);
                    }, tip: l.customDate),
                  if (d.credit) const SizedBox(width: 6),
                  IconCircleButton(
                    d.preview == null
                        ? Icons.add_a_photo_outlined
                        : Icons.check_circle,
                    () => c.run(() async {
                      final source = await showModalBottomSheet<ImageSource>(
                        context: c,
                        builder: (b) => SafeArea(
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              ListTile(
                                leading: const Icon(Icons.image),
                                title: Text(l.choosePhoto),
                                onTap: () =>
                                    Navigator.pop(b, ImageSource.gallery),
                              ),
                              ListTile(
                                leading: const Icon(Icons.camera_alt),
                                title: Text(l.takePhoto),
                                onTap: () =>
                                    Navigator.pop(b, ImageSource.camera),
                              ),
                            ],
                          ),
                        ),
                      );
                      if (source == null) return;
                      final image = await ImagePicker().pickImage(
                        source: source,
                        maxWidth: 1600,
                        requestFullMetadata: false,
                      );
                      if (image != null && mounted) d.attach(image);
                    }),
                    tip: l.photo,
                  ),
                ],
              );
              if (!d.credit) {
                return Align(alignment: Alignment.centerRight, child: tools);
              }
              if (horizontal) {
                return Row(
                  children: [
                    Expanded(child: dates),
                    const SizedBox(width: 6),
                    tools,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  dates,
                  const SizedBox(height: 6),
                  Align(alignment: Alignment.centerRight, child: tools),
                ],
              );
            },
          ),
          if (d.credit && d.days == null)
            CreamCard(
              Row(
                children: [
                  Expanded(
                    child: Text(
                      d.customDue == null
                          ? l.clearDate
                          : '${l.due} · ${c.date(d.customDue!)}',
                    ),
                  ),
                  if (d.customDue != null)
                    IconButton(
                      tooltip: l.clearDate,
                      onPressed: () => d.setDue(null),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
              padding: 8,
            ),
          if (d.preview != null)
            CreamCard(
              Row(
                children: [
                  Expanded(
                    child: Image.file(
                      File(d.preview!),
                      height: 110,
                      errorBuilder: (_, _, _) => Text(l.error),
                    ),
                  ),
                  IconButton(
                    tooltip: l.photoRemove,
                    onPressed: () => d.attach(null),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
        ],
        splitWidth: 540,
        pinnedHeader: header(
          compact
              ? d.display
              : d.original == null
              ? l.add
              : l.editEntry,
          fit: compact,
          leading: c.back(),
          action: IconCircleButton(
            d.note.isEmpty ? Icons.note_add_outlined : Icons.description,
            () async {
              final result = await fields(
                c,
                l.note,
                [l.note],
                initial: [d.note],
                allowEmpty: true,
              );
              if (result != null && mounted) {
                setState(() => d.note = result.first);
              }
            },
            tip: l.note,
          ),
        ),
        secondary: [
          AmountKeypad(d.press),
          AsyncAction(
            d.original != null
                ? l.save
                : d.credit
                ? l.saveCredit
                : l.savePayment,
            d.ready
                ? () async {
                    await d.save(c.ledger);
                    if (c.mounted) c.pop();
                  }
                : null,
            color: d.credit ? orange : green,
          ),
        ],
      ),
    );
  }
}

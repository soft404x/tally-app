import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

import '../../shared_widgets/common.dart';
import 'reminder.dart';

class Detail extends StatelessWidget {
  const Detail(this.id, {super.key});
  final int id;
  @override
  Widget build(BuildContext context) {
    final c = context, l = c.l;
    final snapshot = c.data;
    final account = snapshot.accounts
        .where((a) => a.person.id == id)
        .firstOrNull;
    if (account == null) return GradientScaffold([c.back(), c.empty]);
    final p = account.person;
    void contact() => c.run(() async {
      await editCustomer(c, p);
    });
    final last = snapshot.shared[id];
    return GradientScaffold(
      [
        Center(
          child: CircleAvatar(
            radius: 36,
            backgroundColor: cream,
            child: Text(p.name.characters.first, style: number),
          ),
        ),
        Text(p.name, style: title, textAlign: TextAlign.center),
        if (p.phone.isNotEmpty) Text(p.phone, textAlign: TextAlign.center),
        pair(
          ChunkyButton(
            l.call,
            p.digits.isEmpty ? contact : () => c.run(() => callCustomer(c, p)),
            icon: Icons.phone,
            color: cream,
          ),
          ChunkyButton(
            l.telegram,
            p.telegram.isEmpty && p.digits.isEmpty
                ? contact
                : () => c.run(() async {
                    if (!await launchUrl(
                      p.chat,
                      mode: LaunchMode.externalApplication,
                    )) {
                      throw StateError('chat');
                    }
                  }),
            icon: Icons.send,
            color: cream,
          ),
        ),
        if (p.digits.isEmpty && p.telegram.isEmpty)
          TextButton(onPressed: contact, child: Text(l.contact)),
        CreamCard(
          Column(
            children: [
              Row(
                children: [
                  Expanded(child: Text(l.balance)),
                  c.status(account),
                ],
              ),
              Text(account.amount, style: number, textAlign: TextAlign.center),
              if (!account.paid)
                TextButton.icon(
                  onPressed: () => c.run(() => reminder(c, snapshot, account)),
                  icon: const Icon(Icons.notifications_outlined),
                  label: Text(l.remind),
                ),
              if (last != null)
                Text('${l.lastShared} · ${c.date(last)}', style: caption),
            ],
          ),
        ),
        pair(
          ChunkyButton(l.credit, () => c.push('/add?id=$id')),
          ChunkyButton(
            l.payment,
            () => c.push('/add?id=$id&payment=1'),
            color: green,
          ),
        ),
        if (!account.paid)
          ChunkyButton(
            l.receive,
            () => c.push('/receive/$id'),
            icon: Icons.qr_code_rounded,
            color: cream,
          ),
      ],
      secondary: [
        CreamCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.history, style: heading),
              if (account.entries.isEmpty) c.empty,
              for (final e in account.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  horizontalTitleGap: 5,
                  minLeadingWidth: 20,
                  leading: Icon(
                    e.credit ? Icons.north_east : Icons.south_west,
                    color: e.credit ? red : green,
                  ),
                  title: Text(
                    '${e.credit ? '+' : '−'}${money(e.amount, e.currency)}',
                    style: heading,
                  ),
                  subtitle: Text(
                    [
                      c.date(e.created),
                      if (e.note.isNotEmpty) e.note,
                      if (e.photo != null) l.photo,
                      if (e.due != null) '${l.due} · ${c.date(e.due!)}',
                    ].join('\n'),
                    style: caption,
                  ),
                  trailing: IconButton(
                    tooltip: l.remove,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => c.run(() async {
                      final ledger = c.ledger;
                      await ledger.delete(e.id);
                      if (c.mounted) {
                        c.notify(
                          l.deleted,
                          action: SnackBarAction(
                            label: l.undo,
                            onPressed: () =>
                                c.run(() => ledger.delete(e.id, undo: true)),
                          ),
                        );
                      }
                    }),
                  ),
                  onTap: () => c.push('/edit/${e.id}'),
                  onLongPress: e.photo == null
                      ? null
                      : () => showDialog<void>(
                          context: c,
                          builder: (_) => Dialog(
                            child: Image.file(
                              File(e.photo!),
                              errorBuilder: (_, _, _) => Text(l.error),
                            ),
                          ),
                        ),
                ),
            ],
          ),
          color: light,
        ),
        ChunkyButton(
          l.send,
          () => c.push('/statement/$id'),
          icon: Icons.receipt_long,
        ),
      ],
      pinnedHeader: header(
        l.customer,
        leading: c.back(),
        action: IconCircleButton(
          Icons.edit_outlined,
          () => c.run(() async {
            await editCustomer(c, p);
          }),
          tip: l.edit,
        ),
      ),
    );
  }
}

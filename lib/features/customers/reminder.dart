import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared_widgets/common.dart';

extension CustomerContact on Customer {
  String get digits => phone.replaceAll(RegExp(r'[^0-9]'), '');
  Uri get chat {
    final username = telegram
        .replaceFirst(
          RegExp(r'^(?:https?://)?(?:www\.)?t\.me/', caseSensitive: false),
          '',
        )
        .replaceFirst(RegExp(r'^@'), '')
        .split(RegExp(r'[/?#]'))
        .first;
    final contact = username.isEmpty
        ? '+${digits.replaceFirst(RegExp(r'^0'), '855')}'
        : username;
    return Uri.https('t.me', '/$contact');
  }
}

Future<void> copyText(BuildContext c, String value) async {
  await Clipboard.setData(ClipboardData(text: value));
  if (c.mounted) c.notify(c.l.copied);
}

Future<void> callCustomer(BuildContext c, Customer p) async {
  final number = p.phone.startsWith('+') ? '+${p.digits}' : p.digits;
  try {
    if (await launchUrl(
      Uri(scheme: 'tel', path: number),
      mode: LaunchMode.externalApplication,
    )) {
      return;
    }
  } on PlatformException {
    // A simulator or tablet may have no dialer.
  }
  if (c.mounted) {
    c.notify(
      c.l.dialError,
      action: SnackBarAction(
        label: c.l.copy,
        onPressed: () => copyText(c, p.phone),
      ),
    );
  }
}

String reminderText(Strings l, Snapshot s, Account a) {
  final shop = s.shop;
  return [
    a.person.name,
    shop['message'] == '' ? l.reminder : shop['message'],
    '${l.balance} · ${a.amount}',
    if (shop['name'] != '') shop['name'],
    if (shop['phone'] != '') shop['phone'],
  ].join('\n');
}

Future<void> reminder(BuildContext c, Snapshot s, Account a) async {
  final l = c.l;
  final message = reminderText(l, s, a);
  final ledger = c.ledger;
  final box = c.findRenderObject()! as RenderBox;
  final origin = box.localToGlobal(Offset.zero) & box.size;
  final share = await showDialog<bool>(
    context: c,
    builder: (b) => AlertDialog(
      title: Text(l.remind),
      scrollable: true,
      content: SelectableText(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(b), child: Text(l.cancel)),
        TextButton(
          onPressed: () => Navigator.pop(b, false),
          child: Text(l.copy),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(b, true),
          child: Text(l.shareVia),
        ),
      ],
    ),
  );
  if (share == null || !c.mounted) return;
  if (!share) {
    await copyText(c, message);
    return;
  }
  final result = await SharePlus.instance.share(
    ShareParams(text: message, sharePositionOrigin: origin),
  );
  if (result.status == ShareResultStatus.success) {
    await ledger.shared(a.person.id, 'message');
  }
}

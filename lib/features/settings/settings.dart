import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../../data/export.dart';
import '../../shared_widgets/common.dart';
import 'security.dart';

Future<void> backupOptions(BuildContext c) async {
  final l = c.l, ledger = c.ledger;
  final restore = await showModalBottomSheet<bool>(
    context: c,
    builder: (b) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text(l.backup), onTap: () => b.pop(false)),
          ListTile(title: Text(l.restore), onTap: () => b.pop(true)),
        ],
      ),
    ),
  );
  if (restore == null) return;
  if (!restore) {
    final saved = await FilePicker.saveFile(
      mimeType: 'application/json',
      fileName: 'Tally.json',
      bytes: utf8.encode(await ledger.repo.backup()),
    );
    if (saved != null && c.mounted) c.notify(l.success);
    return;
  }
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['json'],
  );
  if (file == null || !c.mounted) return;
  final yes = await showDialog<bool>(
    context: c,
    builder: (b) => AlertDialog(
      title: Text(l.restore),
      content: ledger.state!.codes.isEmpty ? null : Text(l.qrRestore),
      actions: [
        TextButton(onPressed: () => b.pop(false), child: Text(l.cancel)),
        FilledButton(onPressed: () => b.pop(true), child: Text(l.restore)),
      ],
    ),
  );
  if (yes == true && c.mounted) {
    try {
      await ledger.change(
        ledger.repo.restore(utf8.decode(await file.readAsBytes())),
      );
      if (c.mounted) c.notify(l.success);
    } catch (_) {
      if (c.mounted) c.notify(l.invalidBackup);
    }
  }
}

class Settings extends StatelessWidget {
  const Settings(this.security, {super.key});
  final Security security;
  @override
  Widget build(BuildContext context) {
    final c = context, s = c.data, l = c.l;
    final ledger = c.ledger;
    Future<void> update(Map<String, dynamic> changes) =>
        ledger.change(ledger.repo.settings(changes));
    Widget row(
      IconData icon,
      String label,
      Future<void> Function() action, {
      String? value,
      bool? on,
    }) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: CircleAvatar(
        backgroundColor: cream,
        foregroundColor: brown,
        child: Icon(icon),
      ),
      title: Text(label, style: body),
      subtitle: value == null ? null : Text(value, style: caption),
      trailing: on == null
          ? const Icon(Icons.chevron_right)
          : Switch(value: on, onChanged: (_) => c.run(action)),
      onTap: () => c.run(action),
    );
    Widget group(List<Widget> children) =>
        CreamCard(Column(children: children), color: light, padding: 6);
    return GradientScaffold(
      [
        header(l.settings),
        CreamCard(
          row(Icons.storefront, c.shopName(s), () async {
            final v = await fields(
              c,
              l.shop,
              [l.name, l.phone],
              initial: [s.shop['name'], s.shop['phone']],
            );
            if (v != null) await update({'name': v.first, 'phone': v.last});
          }, value: s.shop['phone'] == '' ? null : s.shop['phone']),
        ),
        group([
          row(
            Icons.translate,
            l.language,
            () => update({'language': l.localeName == 'km' ? 'en' : 'km'}),
            value: l.localeName == 'km' ? l.khmer : l.english,
          ),
          row(
            Icons.currency_exchange,
            l.currencies,
            () => update({
              'default_currency': s.currency == 'USD' ? 'KHR' : 'USD',
            }),
            value: s.currency,
          ),
          row(Icons.qr_code_rounded, l.paymentQr, () async {
            await c.push('/codes');
          }, value: s.codes.isEmpty ? l.qrAdd : s.codes.keys.join(' · ')),
          row(Icons.chat_outlined, l.message, () async {
            final v = await fields(
              c,
              l.message,
              [l.message],
              initial: [
                s.shop['message'] == '' ? l.reminder : s.shop['message'],
              ],
            );
            if (v != null) await update({'message': v.first});
          }),
        ]),
      ],
      secondary: [
        group([
          row(
            Icons.lock_outline,
            l.pin,
            () => security.togglePin(c),
            on: security.enabled,
          ),
          row(
            Icons.fingerprint,
            l.bio,
            () => security.toggle(c, true),
            on: security.bio,
          ),
          row(
            Icons.timer_outlined,
            l.autoLock,
            () => security.toggle(c, false),
            on: security.automatic,
          ),
        ]),
        group([
          row(Icons.backup_outlined, l.backupRestore, () => backupOptions(c)),
          row(Icons.table_chart_outlined, l.exportExcel, () async {
            if (await exportLedger(l, s, s.entries) && c.mounted) {
              c.notify(l.success);
            }
          }),
        ]),
      ],
    );
  }
}

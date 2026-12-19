import 'database.dart';
import '../core/khqr.dart';

import 'package:drift/drift.dart' show Variable;

class Customer {
  final int id;
  final String name, phone, telegram;
  const Customer(this.id, this.name, this.phone, this.telegram);
  Customer.from(RecordMap r)
    : this(r['id'], r['name'], r['phone'], r['telegram_id']);
}

class Entry {
  final int id, customerId, amount;
  final bool credit;
  final String currency, note;
  final DateTime created;
  final DateTime? due;
  final String? photo;
  const Entry(
    this.id,
    this.customerId,
    this.amount,
    this.credit,
    this.currency,
    this.created, {
    this.note = '',
    this.due,
    this.photo,
  });
  Entry.from(RecordMap r)
    : this(
        r['id'],
        r['customer_id'],
        r['amount'],
        r['type'] == 'credit',
        r['currency'],
        DateTime.fromMillisecondsSinceEpoch(r['created_at']),
        due: r['due_date'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(r['due_date']),
        note: r['note'],
        photo: r['photo_path'],
      );
}

class Snapshot {
  final RecordMap shop;
  final List<Customer> people;
  final List<Entry> entries;
  final Map<int, DateTime> shared;
  final Map<String, PaymentCode> codes;
  const Snapshot(
    this.shop,
    this.people,
    this.entries, [
    this.shared = const {},
    this.codes = const {},
  ]);
}

class Repository {
  final Database db;
  Repository(this.db);
  Future<Snapshot> read() => db.transaction(
    () async => Snapshot(
      (await db.rows('shop')).single,
      (await db.rows(
        'customer',
        suffix: 'WHERE is_archived=0 ORDER BY name',
      )).map(Customer.from).toList(),
      (await db.rows(
        'ledger_entry',
        suffix: 'WHERE deleted_at IS NULL ORDER BY created_at DESC,id DESC',
      )).map(Entry.from).toList(),
      {
        for (final row
            in await db
                .customSelect(
                  "SELECT customer_id,max(sent_at) AS last_time FROM reminder_log WHERE status='shared' GROUP BY customer_id",
                )
                .get())
          row.read<int>('customer_id'): DateTime.fromMillisecondsSinceEpoch(
            row.read<int>('last_time'),
          ),
      },
      {
        for (final r in await db.rows('payment_code'))
          r['currency'] as String: PaymentCode(
            r['currency'],
            r['payee'],
            r['png'],
          ),
      },
    ),
  );
  Future<void> saveCode(PaymentCode code) => db.customStatement(
    'INSERT INTO payment_code(currency,payee,png) VALUES(?,?,?) ON CONFLICT(currency) DO UPDATE SET payee=excluded.payee,png=excluded.png',
    [code.currency, code.payee, code.png],
  );
  Future<void> removeCode(String unit) =>
      db.customStatement('DELETE FROM payment_code WHERE currency=?', [unit]);

  Future<void> receive(int customerId, String unit, int amount, int expected) =>
      db.transaction(() async {
        final result = await db
            .customSelect(
              "SELECT COALESCE(SUM(CASE type WHEN 'credit' THEN amount ELSE -amount END),0) AS balance FROM ledger_entry WHERE customer_id=? AND currency=? AND deleted_at IS NULL",
              variables: [Variable(customerId), Variable(unit)],
            )
            .getSingle();
        if (amount <= 0 ||
            amount > expected ||
            result.read<int>('balance') != expected) {
          throw StateError('Invalid receipt');
        }
        await add(
          Entry(
            0,
            customerId,
            amount,
            false,
            unit,
            DateTime.now(),
            note: 'KHQR',
          ),
        );
      });
  Future<int> customer(String name, String phone, String telegram, {int? id}) =>
      db.customInsert(
        'INSERT INTO customer(id,name,phone,telegram_id,created_at) VALUES(?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,phone=excluded.phone,telegram_id=excluded.telegram_id',
        variables: [
          Variable<int>(id),
          Variable(name.trim()),
          Variable(phone.trim()),
          Variable(telegram.trim()),
          Variable(DateTime.now().millisecondsSinceEpoch),
        ],
      );
  Future<void> add(Entry e) => db.customStatement(
    'INSERT INTO ledger_entry(customer_id,type,amount,currency,due_date,note,created_at,photo_path) VALUES(?,?,?,?,?,?,?,?)',
    [
      e.customerId,
      e.credit ? 'credit' : 'payment',
      e.amount,
      e.currency,
      e.due?.millisecondsSinceEpoch,
      e.note,
      e.created.millisecondsSinceEpoch,
      e.photo,
    ],
  );
  Future<void> recordShare(int customerId, String channel) =>
      db.customStatement(
        "INSERT INTO reminder_log(customer_id,channel,sent_at,status) VALUES(?,?,?,'shared')",
        [customerId, channel, DateTime.now().millisecondsSinceEpoch],
      );
  Future<void> updateEntry(Entry e) async {
    final count = await db.customUpdate(
      'UPDATE ledger_entry SET customer_id=?,type=?,amount=?,currency=?,due_date=?,note=?,photo_path=? WHERE id=? AND deleted_at IS NULL',
      variables: [
        Variable(e.customerId),
        Variable(e.credit ? 'credit' : 'payment'),
        Variable(e.amount),
        Variable(e.currency),
        Variable<int>(e.due?.millisecondsSinceEpoch),
        Variable(e.note),
        Variable<String>(e.photo),
        Variable(e.id),
      ],
    );
    if (count != 1) throw StateError('Missing entry');
  }

  Future<void> deleted(int id, bool value) => db.customStatement(
    'UPDATE ledger_entry SET deleted_at=? WHERE id=?',
    [value ? DateTime.now().millisecondsSinceEpoch : null, id],
  );
  Future<void> settings(RecordMap changes) async {
    const keys = ['name', 'phone', 'default_currency', 'language', 'message'];
    if (!changes.keys.every(keys.contains)) {
      throw ArgumentError();
    }
    await db.customStatement(
      'UPDATE shop SET ${changes.keys.map((k) => '$k=?').join(',')}',
      changes.values.toList(),
    );
  }

  Future<String> backup() => db.backup();
  Future<void> restore(String data) => db.restore(data);
}

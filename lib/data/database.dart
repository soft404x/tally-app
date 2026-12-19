import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';

typedef RecordMap = Map<String, dynamic>;

class Database extends GeneratedDatabase {
  final Directory? attachments;
  Database([QueryExecutor? executor, this.attachments])
    : super(executor ?? driftDatabase(name: 'tally'));
  @override
  int get schemaVersion => 2;
  static const paymentSchema =
      "CREATE TABLE payment_code(currency TEXT PRIMARY KEY CHECK(currency IN ('USD','KHR')),payee TEXT NOT NULL,png BLOB NOT NULL) STRICT";
  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (_, from, to) async {
      if (from < 2) {
        await customStatement(paymentSchema);
      }
    },
    beforeOpen: (_) async => customStatement('PRAGMA foreign_keys=ON'),
    onCreate: (_) async {
      for (final sql in schema) {
        await customStatement(sql);
      }
      await customStatement("INSERT INTO shop(id,created_at) VALUES(1,?)", [
        DateTime.now().millisecondsSinceEpoch,
      ]);
      if (kDebugMode && const bool.fromEnvironment('DEMO')) {
        await seed();
      }
    },
  );
  static const schema = [
    paymentSchema,
    """CREATE TABLE shop(id INTEGER PRIMARY KEY CHECK(id=1),name TEXT NOT NULL DEFAULT '',phone TEXT NOT NULL DEFAULT '',default_currency TEXT NOT NULL DEFAULT 'USD' CHECK(default_currency IN ('USD','KHR')),language TEXT NOT NULL DEFAULT 'km' CHECK(language IN ('km','en')),created_at INTEGER NOT NULL,message TEXT NOT NULL DEFAULT '') STRICT""",
    """CREATE TABLE customer(id INTEGER PRIMARY KEY,name TEXT NOT NULL CHECK(length(trim(name))>0),phone TEXT NOT NULL DEFAULT '',telegram_id TEXT NOT NULL DEFAULT '',photo_path TEXT,note TEXT NOT NULL DEFAULT '',credit_limit INTEGER,is_archived INTEGER NOT NULL DEFAULT 0,created_at INTEGER NOT NULL) STRICT""",
    """CREATE TABLE ledger_entry(id INTEGER PRIMARY KEY,customer_id INTEGER NOT NULL REFERENCES customer(id),type TEXT NOT NULL CHECK(type IN ('credit','payment')),amount INTEGER NOT NULL CHECK(amount>0),currency TEXT NOT NULL CHECK(currency IN ('USD','KHR')),due_date INTEGER,note TEXT NOT NULL DEFAULT '',photo_path TEXT,created_at INTEGER NOT NULL,deleted_at INTEGER) STRICT""",
    """CREATE TABLE reminder_log(id INTEGER PRIMARY KEY,customer_id INTEGER NOT NULL REFERENCES customer(id),channel TEXT NOT NULL,sent_at INTEGER NOT NULL,status TEXT NOT NULL) STRICT""",
    'CREATE INDEX entries_by_customer ON ledger_entry(customer_id,created_at)',
    'CREATE INDEX customer_name ON customer(name)',
  ];
  Future<void> seed() async {
    final now = DateTime.now();
    for (final (i, name) in [
      'សុខ ដារ៉ា',
      'ចាន់ ស្រីពៅ',
      'លី វណ្ណា',
      'កែវ សុភា',
    ].indexed) {
      await customStatement(
        'INSERT INTO customer(name,created_at) VALUES(?,?)',
        [name, now.millisecondsSinceEpoch],
      );
      for (final payment in [false, true]) {
        final amount = i.isEven ? 1250 : 240000;
        await customStatement(
          'INSERT INTO ledger_entry(customer_id,type,amount,currency,due_date,created_at) VALUES(?,?,?,?,?,?)',
          [
            i + 1,
            payment ? 'payment' : 'credit',
            payment && i != 2 ? amount ~/ 2 : amount,
            i.isEven ? 'USD' : 'KHR',
            payment
                ? null
                : DateTime(
                    now.year,
                    now.month,
                    now.day + i - 2,
                  ).millisecondsSinceEpoch,
            now
                .subtract(Duration(days: payment ? 0 : 5))
                .millisecondsSinceEpoch,
          ],
        );
      }
    }
  }

  Future<List<RecordMap>> rows(String table, {String suffix = ''}) async {
    final result = await customSelect('SELECT * FROM $table $suffix').get();
    final records = result.map((r) => r.data).toList();
    if (!Platform.isIOS ||
        attachments != null ||
        !records.any((r) => r['photo_path'] != null)) {
      return records;
    }
    // iOS may move the sandbox on app updates. Rebase older document paths.
    final root = await getApplicationDocumentsDirectory();
    for (final record in records) {
      final path = record['photo_path'] as String?;
      if (path == null) continue;
      const marker = '/Documents/';
      final offset = path.lastIndexOf(marker);
      if (offset >= 0) {
        record['photo_path'] =
            '${root.path}/${path.substring(offset + marker.length)}';
      }
    }
    return records;
  }

  static const tables = ['shop', 'customer', 'ledger_entry', 'reminder_log'];
  Future<String> backup() => transaction(() async {
    final backup = <String, dynamic>{'version': 1};
    for (final table in tables) {
      final records = <RecordMap>[];
      for (final row in await rows(table)) {
        final copy = RecordMap.of(row);
        final path = copy['photo_path'];
        if (path != null) {
          copy['photo_path'] = null;
          copy['image'] = base64Encode(await File(path).readAsBytes());
        }
        records.add(copy);
      }
      backup[table] = records;
    }
    return jsonEncode(backup);
  });
  Future<void> restore(String raw) async {
    Directory? created;
    int imageIndex = 0;
    try {
      await transaction(() async {
        final data = jsonDecode(raw) as RecordMap;
        if (data['version'] != 1 || (data['shop'] as List).length != 1) {
          throw const FormatException();
        }
        // Restored ledgers require local confirmation of their payment destination.
        await customStatement('DELETE FROM payment_code');
        for (final table in tables.reversed) {
          await customStatement('DELETE FROM $table');
        }
        for (final table in tables) {
          final columns = (await customSelect(
            'PRAGMA table_info($table)',
          ).get()).map((r) => r.read<String>('name')).toList();
          for (final RecordMap row in data[table] as List) {
            if (!columns.every(row.containsKey)) {
              throw const FormatException();
            }
            for (final key in ['created_at', 'due_date', 'deleted_at']) {
              if (row[key] != null) {
                DateTime.fromMillisecondsSinceEpoch(row[key]);
              }
            }
            String? photo;
            if (row['image'] != null && columns.contains('photo_path')) {
              final base =
                  attachments ?? await getApplicationDocumentsDirectory();
              created ??= await base.createTemp('photos-');
              final image = File('${created!.path}/$table-${imageIndex++}.jpg');
              await image.writeAsBytes(base64Decode(row['image']), flush: true);
              photo = image.path;
            }
            await customStatement(
              'INSERT INTO $table VALUES (${columns.map((_) => '?').join(',')})',
              [
                for (final key in columns)
                  key == 'photo_path' ? photo : row[key],
              ],
            );
          }
        }
      });
    } catch (_) {
      await created?.delete(recursive: true);
      rethrow;
    }
  }
}

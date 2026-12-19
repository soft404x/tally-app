import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repository.dart';
import '../../core/money.dart';
export '../../data/repository.dart';
export '../../core/money.dart';

DateTime midnight(DateTime d, [int delta = 0]) =>
    DateTime(d.year, d.month, d.day + delta);

extension Totals on Iterable<Entry> {
  int sum(String currency, bool credit) =>
      where((e) => e.credit == credit && e.currency == currency)
          .fold(0, (total, e) => total + e.amount);
  int balance(String unit) => sum(unit, true) - sum(unit, false);
  bool overdue(DateTime now) {
    final today = midnight(now);
    final dueCurrencies = <String>{
      for (final e in this)
        if (e.credit && e.due != null && e.due!.isBefore(today)) e.currency,
    };
    return dueCurrencies.any((unit) => balance(unit) > 0);
  }
}

class Account {
  final Customer person;
  final List<Entry> entries;
  final DateTime today;
  Account(
    this.person,
    this.entries,
    this.today, {
    this.defaultCurrency = 'USD',
  });
  final String defaultCurrency;
  bool get late => entries.overdue(today);
  bool get paid => units.every((u) => entries.balance(u) <= 0);
  String get amount => amounts(entries.balance, fallback: defaultCurrency);
}

extension Accounts on Snapshot {
  List<Account> get accounts {
    final grouped = <int, List<Entry>>{};
    for (final e in entries) {
      (grouped[e.customerId] ??= []).add(e);
    }
    final today = DateTime.now();
    return [
      for (final p in people)
        Account(p, grouped[p.id] ?? [], today, defaultCurrency: currency),
    ];
  }

  String get currency => shop['default_currency'];
  int owed(String u) => accounts.fold(
    0,
    (sum, a) => sum + a.entries.balance(u).clamp(0, 0x7fffffffffffffff).toInt(),
  );
  List<Account> get late => accounts.where((a) => a.late).toList()
    ..sort((a, b) {
      for (final unit in [currency, ...units.where((u) => u != currency)]) {
        final order = b.entries
            .balance(unit)
            .compareTo(a.entries.balance(unit));
        if (order != 0) return order;
      }
      return 0;
    });
}

class LedgerCubit extends Cubit<Snapshot?> {
  LedgerCubit(this.repo) : super(null);
  final Repository repo;
  void refreshDates() {
    final current = state;
    if (current != null) {
      emit(
        Snapshot(
          current.shop,
          current.people,
          current.entries,
          current.shared,
          current.codes,
        ),
      );
    }
  }

  Future<void> load() async => emit(await repo.read());
  Future<void> change(Future<void> operation) async {
    await operation;
    await load();
  }

  Future<void> receive(int id, String unit, int amount, int expected) =>
      change(repo.receive(id, unit, amount, expected));
  Future<void> add(Entry entry) => change(repo.add(entry));
  Future<void> edit(Entry e) => change(repo.updateEntry(e));
  Future<void> shared(int id, String channel) =>
      change(repo.recordShare(id, channel));
  Future<void> delete(int id, {bool undo = false}) =>
      change(repo.deleted(id, !undo));
  Future<int> customer(
    String name,
    String phone,
    String telegram, {
    int? id,
  }) async {
    final saved = await repo.customer(name, phone, telegram, id: id);
    await load();
    return id ?? saved;
  }
}

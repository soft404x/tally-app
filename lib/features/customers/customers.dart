import 'package:flutter_bloc/flutter_bloc.dart';

import '../ledger/ledger.dart';

class CustomersCubit extends Cubit<({String query, int filter})> {
  CustomersCubit() : super((query: '', filter: 0));
  void search(String query) =>
      emit((query: query.trim().toLowerCase(), filter: state.filter));
  void filter(int index) => emit((query: state.query, filter: index));
  List<Account> results(List<Account> accounts, [int? filter]) =>
      accounts.where((a) {
        final p = a.person;
        return ('${p.name} ${p.phone}'.toLowerCase().contains(state.query)) &&
            switch (filter ?? state.filter) {
              1 => a.late,
              2 => a.paid,
              _ => true,
            };
      }).toList();
}

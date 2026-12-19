import 'package:get_it/get_it.dart';

import '../data/database.dart';
import '../features/ledger/ledger.dart';
import '../features/settings/security.dart';

final services = GetIt.instance;
void configure() {
  services.registerLazySingleton(() => Database());
  services.registerLazySingleton(() => Repository(services<Database>()));
  services.registerLazySingleton(() => LedgerCubit(services<Repository>()));
  services.registerLazySingleton(() => Security());
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/account_model.dart';
import '../data/account_repository.dart';

final accountRepositoryProvider =
    Provider<AccountRepository>((ref) => AccountRepository());

final accountsProvider = StreamProvider<List<AccountModel>>((ref) {
  return ref.watch(accountRepositoryProvider).watchAccounts();
});

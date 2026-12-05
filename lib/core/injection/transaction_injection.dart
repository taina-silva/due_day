import 'package:due_day/features/transactions/data/datasources/transaction_remote_data_source.dart';
import 'package:due_day/features/transactions/data/repositories/last_used_account_settings_impl.dart';
import 'package:due_day/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:due_day/features/transactions/domain/repositories/last_used_account_settings.dart';
import 'package:due_day/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:due_day/features/transactions/domain/usecases/classify_transaction_reminders.dart';
import 'package:due_day/features/transactions/domain/usecases/filter_transactions.dart';
import 'package:due_day/features/transactions/domain/usecases/plan_recurring_occurrences.dart';
import 'package:due_day/features/transactions/domain/usecases/sync_recurring_transactions.dart';
import 'package:due_day/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_action_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_bloc.dart';
import 'package:get_it/get_it.dart';

void initTransactions() {
  final sl = GetIt.instance;

  // Blocs
  sl.registerFactory(
    () => TransactionLoadBloc(
      getTransactions: sl(),
      syncRecurringTransactions: sl(),
    ),
  );
  sl.registerFactory(
    () => TransactionHistoryBloc(
      getTransactions: sl(),
      getCategories: sl(),
      filterTransactions: sl(),
    ),
  );
  sl.registerFactory(
    () => TransactionFormBloc(
      suggestCategory: sl(),
      lastUsedAccountSettings: sl(),
    ),
  );
  sl.registerFactory(
    () => TransactionActionBloc(
      addTransaction: sl(),
      updateTransaction: sl(),
      deleteTransaction: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => AddTransaction(sl()));
  sl.registerLazySingleton(() => UpdateTransaction(sl()));
  sl.registerLazySingleton(() => DeleteTransaction(sl()));
  sl.registerLazySingleton(() => GetTransactions(sl()));
  sl.registerLazySingleton(() => FilterTransactions());
  sl.registerLazySingleton(() => ClassifyTransactionReminders());
  sl.registerLazySingleton(() => PlanRecurringOccurrences());
  sl.registerLazySingleton(
    () => SyncRecurringTransactions(
      transactionRepository: sl(),
      planOccurrences: sl(),
    ),
  );

  // Device preference: the account of the last manual save (TRX-012)
  sl.registerLazySingleton<LastUsedAccountSettings>(
    () => LastUsedAccountSettingsImpl(sl()),
  );

  // Repository
  sl.registerLazySingleton<TransactionRepository>(
    () =>
        TransactionRepositoryImpl(remoteDataSource: sl(), observability: sl()),
  );

  // Data sources
  sl.registerLazySingleton<TransactionRemoteDataSource>(
    () => TransactionRemoteDataSourceImpl(firestore: sl(), firebaseAuth: sl()),
  );
}

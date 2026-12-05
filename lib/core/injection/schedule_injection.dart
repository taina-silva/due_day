import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/features/accounts/domain/usecases/plan_card_bill_reminders.dart';
import 'package:due_day/features/schedule/data/repositories/import_reminder_settings_impl.dart';
import 'package:due_day/features/schedule/domain/repositories/import_reminder_settings.dart';
import 'package:due_day/features/schedule/domain/usecases/get_schedule_data.dart';
import 'package:due_day/features/schedule/domain/usecases/import_reminder_usecases.dart';
import 'package:due_day/features/schedule/presentation/bloc/reminders_bloc.dart';
import 'package:due_day/features/schedule/presentation/bloc/schedule_action_bloc.dart';
import 'package:due_day/features/schedule/presentation/bloc/schedule_load_bloc.dart';

/// Weekly import reminder (SCH-001): registered before `SettingsBloc`, which
/// schedules it on start.
void initImportReminder() {
  sl.registerLazySingleton<ImportReminderSettings>(
    () => ImportReminderSettingsImpl(sl()),
  );
  sl.registerLazySingleton(() => ScheduleImportReminder(sl()));
  sl.registerLazySingleton(() => CancelImportReminder(sl()));
  sl.registerLazySingleton(() => RequestNotificationPermission(sl()));
}

void initSchedule() {
  // Use cases
  sl.registerLazySingleton(() => GetScheduleData(sl()));
  sl.registerLazySingleton(() => PlanCardBillReminders());

  // Blocs
  sl.registerFactory(
    () => RemindersBloc(
      getTransactions: sl(),
      getAccounts: sl(),
      getCategories: sl(),
      settingsBloc: sl(),
      authBloc: sl(),
      notificationService: sl(),
      addNotification: sl(),
      classifyTransactionReminders: sl(),
      planCardBillReminders: sl(),
    ),
  );
  sl.registerFactory(() => ScheduleLoadBloc(getScheduleData: sl()));
  sl.registerFactory(() => ScheduleActionBloc(updateTransaction: sl()));
}

import 'package:due_day/core/injection/account_injection.dart';
import 'package:due_day/core/injection/auth_injection.dart';
import 'package:due_day/core/injection/category_injection.dart';
import 'package:due_day/core/injection/dashboard_injection.dart';
import 'package:due_day/core/injection/notifications_injection.dart';
import 'package:due_day/core/injection/profile_injection.dart';
import 'package:due_day/core/injection/schedule_injection.dart';
import 'package:due_day/core/injection/statement_import_injection.dart';
import 'package:due_day/core/injection/transaction_injection.dart';
import 'package:due_day/core/navigation/pending_import_coordinator.dart';
import 'package:due_day/core/services/image_picker_service.dart';
import 'package:due_day/core/services/incoming_file_service.dart';
import 'package:due_day/core/services/notification_service.dart';
import 'package:due_day/core/services/security_service.dart';
import 'package:due_day/core/settings/settings_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';

final sl = GetIt.instance; // sl stands for Service Locator

Future<void> init() async {
  // --- Core & Services ---
  sl.registerLazySingleton<NotificationService>(() => NotificationService());
  // Inicializamos na hora
  await sl<NotificationService>().init();

  // --- Local storage (Hive) ---
  await Hive.initFlutter();
  final notificationsBox = await Hive.openBox<Map>('notifications_box');
  sl.registerLazySingleton<Box<Map>>(() => notificationsBox);
  // Preferences that live on the device only (weekly import reminder).
  final settingsBox = await Hive.openBox<dynamic>('settings_box');
  sl.registerLazySingleton<Box<dynamic>>(() => settingsBox);

  // --- Security ---
  sl.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(),
  );
  sl.registerLazySingleton<LocalAuthentication>(() => LocalAuthentication());
  sl.registerLazySingleton<SecurityService>(
    () => SecurityServiceImpl(
      secureStorage: sl(),
      localAuth: sl(),
      observability: sl(),
    ),
  );

  // Image picker (profile picture)
  sl.registerLazySingleton<ImagePickerService>(
    () => ImagePickerServiceImpl(picker: ImagePicker(), observability: sl()),
  );

  // Statement files opened or shared with the app, and notification taps
  sl.registerLazySingleton<IncomingFileService>(
    () => IncomingFileServiceImpl(observability: sl()),
  );
  sl.registerLazySingleton(
    () => PendingImportCoordinator(
      notificationService: sl(),
      incomingFileService: sl(),
    ),
  );

  // Features
  initAuth();

  // Profile
  initProfile();

  // Weekly import reminder (needed by SettingsBloc)
  initImportReminder();

  sl.registerSingleton<SettingsBloc>(
    SettingsBloc(
      updateUser: sl(),
      authBloc: sl(),
      securityService: sl(),
      importReminderSettings: sl(),
      scheduleImportReminder: sl(),
      cancelImportReminder: sl(),
      requestNotificationPermission: sl(),
    ),
  );

  // Accounts
  initAccounts();

  // Categories
  initCategories();

  // Transactions
  initTransactions();

  // Statement Import
  initStatementImport();

  // Notifications
  initNotifications();

  // Schedule
  initSchedule();

  // Dashboard
  initDashboard();
}

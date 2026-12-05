# Dependency Injection

GetIt service locator (`sl`), set up in `lib/core/injection/`.

## Init order

1. `main.dart` registers `ObservabilityService` **before** Firebase and `di.init()` (captures bootstrap errors). See [observability.md](observability.md).
2. `di.init()` (`injection_container.dart`): core services → Hive (`notifications_box`, `settings_box`) → incoming file service and `PendingImportCoordinator` → `initAuth` → `initProfile` → `initImportReminder` → `SettingsBloc` → `initAccounts`, `initCategories`, `initTransactions`, `initStatementImport`, `initNotifications`, `initSchedule`, `initDashboard`.
3. `main.dart` then calls `PendingImportCoordinator.start()` before `runApp`.

`SettingsBloc` is a `registerSingleton` built eagerly, so everything it takes (`initImportReminder`'s use cases and settings) must be registered **before** it.

## Core services

| Service | Lifetime |
| :--- | :--- |
| `ObservabilityService` | `registerSingleton` (in `main.dart`) |
| `NotificationService`, `SecurityService`, `FlutterSecureStorage`, `LocalAuthentication`, `IncomingFileService`, `PendingImportCoordinator` | `registerLazySingleton` |
| Hive boxes (`Box<Map>` inbox, `Box<dynamic>` settings) | `registerLazySingleton` |
| `SettingsBloc` | `registerSingleton` |

## Lifetimes

- **BLoCs:** `registerFactory` (both Load and Action blocs).
- **Use cases, repositories, datasources:** `registerLazySingleton` (stateless).
- Every repository receives `observability: sl()`.

## Feature module

One `*_injection.dart` per feature. Reference: `categories`.

```dart
void initCategories() {
  sl.registerFactory(() => CategoryLoadBloc(getCategories: sl()));
  sl.registerFactory(() => CategoryActionBloc(addCategory: sl(), updateCategory: sl(), deleteCategory: sl()));

  sl.registerLazySingleton(() => GetCategories(sl()));
  sl.registerLazySingleton(() => AddCategory(sl()));
  // ...

  sl.registerLazySingleton<CategoryRepository>(() => CategoryRepositoryImpl(remoteDataSource: sl(), observability: sl()));
  sl.registerLazySingleton<CategoryRemoteDataSource>(() => CategoryRemoteDataSourceImpl(firestore: sl(), firebaseAuth: sl()));
}
```

Feature blocs are provided globally in `main.dart`'s root `MultiBlocProvider`, except page-scoped BLoCs (`ScheduleLoadBloc`, `CategoryDetailBloc`, `TransactionHistoryBloc`, and `TransactionFormBloc`, which the add/edit transaction sheet creates), which their page or sheet creates with `BlocProvider(create: (_) => sl<…>())`. `RemindersBloc` is provided globally with `lazy: false` so bill and card reminders follow the data for the whole session (it takes `SettingsBloc` and `AuthBloc`, so `initSchedule` runs after both). A tab page lives as long as its branch, so its bloc keeps the tab's state (NAV-001):

```dart
BlocProvider(create: (_) => di.sl<CategoryLoadBloc>()),
BlocProvider(create: (_) => di.sl<CategoryActionBloc>()),
```

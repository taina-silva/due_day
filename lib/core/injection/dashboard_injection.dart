import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/features/dashboard/domain/usecases/get_category_detail.dart';
import 'package:due_day/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:due_day/features/dashboard/domain/usecases/project_recurring_occurrences.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_bloc.dart';
import 'package:due_day/features/dashboard/presentation/bloc/dashboard_bloc.dart';

void initDashboard() {
  // UseCases
  sl.registerLazySingleton(() => ProjectRecurringOccurrences());
  sl.registerLazySingleton(() => GetDashboardSummary(projectOccurrences: sl()));
  sl.registerLazySingleton(() => GetCategoryDetail());

  // Blocs
  sl.registerFactory(
    () => DashboardBloc(
      getDashboardSummary: sl(),
      getTransactions: sl(),
      getCategories: sl(),
    ),
  );
  sl.registerFactory(
    () => CategoryDetailBloc(
      getCategoryDetail: sl(),
      getTransactions: sl(),
      getCategories: sl(),
    ),
  );
}

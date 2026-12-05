import 'package:due_day/features/categories/data/datasources/category_remote_data_source.dart';
import 'package:due_day/features/categories/data/datasources/category_rule_remote_data_source.dart';
import 'package:due_day/features/categories/data/repositories/category_repository_impl.dart';
import 'package:due_day/features/categories/data/repositories/category_rule_repository_impl.dart';
import 'package:due_day/features/categories/domain/repositories/category_repository.dart';
import 'package:due_day/features/categories/domain/repositories/category_rule_repository.dart';
import 'package:due_day/features/categories/domain/usecases/category_usecases.dart';
import 'package:due_day/features/categories/domain/usecases/ensure_categories.dart';
import 'package:due_day/features/categories/domain/usecases/suggest_category.dart';
import 'package:due_day/features/categories/presentation/bloc/category_action_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:get_it/get_it.dart';

void initCategories() {
  final sl = GetIt.instance;

  // Blocs
  sl.registerFactory(
    () => CategoryLoadBloc(getCategories: sl(), ensureCategories: sl()),
  );
  sl.registerFactory(
    () => CategoryActionBloc(
      addCategory: sl(),
      updateCategory: sl(),
      deleteCategory: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => AddCategory(sl()));
  sl.registerLazySingleton(() => UpdateCategory(sl()));
  sl.registerLazySingleton(() => DeleteCategory(sl()));
  sl.registerLazySingleton(() => GetCategories(sl()));
  sl.registerLazySingleton(() => EnsureCategories(sl()));
  sl.registerLazySingleton(
    () => SuggestCategory(ruleRepository: sl(), categoryRepository: sl()),
  );

  // Repository
  sl.registerLazySingleton<CategoryRepository>(
    () => CategoryRepositoryImpl(remoteDataSource: sl(), observability: sl()),
  );

  // Learned categorization rules (CAT-006)
  sl.registerLazySingleton<CategoryRuleRepository>(
    () =>
        CategoryRuleRepositoryImpl(remoteDataSource: sl(), observability: sl()),
  );
  sl.registerLazySingleton<CategoryRuleRemoteDataSource>(
    () => CategoryRuleRemoteDataSourceImpl(firestore: sl(), firebaseAuth: sl()),
  );

  // Data sources
  sl.registerLazySingleton<CategoryRemoteDataSource>(
    () => CategoryRemoteDataSourceImpl(firestore: sl(), firebaseAuth: sl()),
  );
}

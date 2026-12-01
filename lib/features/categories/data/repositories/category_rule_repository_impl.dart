import 'package:due_day/core/errors/exceptions.dart';
import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/core/observability/observability_service.dart';
import 'package:due_day/features/categories/data/datasources/category_rule_remote_data_source.dart';
import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:due_day/features/categories/domain/repositories/category_rule_repository.dart';
import 'package:fpdart/fpdart.dart';

class CategoryRuleRepositoryImpl implements CategoryRuleRepository {
  final CategoryRuleRemoteDataSource remoteDataSource;
  final ObservabilityService observability;

  static const String _tag = 'category_rules';

  CategoryRuleRepositoryImpl({
    required this.remoteDataSource,
    required this.observability,
  });

  @override
  Future<Either<Failure, List<CategoryRuleEntity>>> getRules() async {
    try {
      final models = await remoteDataSource.getRules();
      return Right(models.map((m) => m.toEntity()).toList());
    } on ServerException catch (e) {
      observability.error(
        'getRules failed',
        tag: _tag,
        error: e,
        stackTrace: StackTrace.current,
      );
      return Left(ServerFailure(e.message));
    } catch (e, stackTrace) {
      observability.error(
        'getRules unexpected failure',
        tag: _tag,
        error: e,
        stackTrace: stackTrace,
      );
      return Left(ServerFailure(e.toString()));
    }
  }
}

import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:fpdart/fpdart.dart';

/// Reads learned categorization rules (CAT-006). Rules are written only by
/// the import batch (IMP-012), so there is no write method here.
abstract class CategoryRuleRepository {
  Future<Either<Failure, List<CategoryRuleEntity>>> getRules();
}

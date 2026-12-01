import 'package:equatable/equatable.dart';

/// A learned rule mapping a normalized memo key (CAT-005) to a category
/// (CAT-006).
class CategoryRuleEntity extends Equatable {
  /// `expense:<merchant>` or `income:<merchant>`.
  final String key;
  final String categoryId;
  final DateTime updatedAt;

  const CategoryRuleEntity({
    required this.key,
    required this.categoryId,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [key, categoryId, updatedAt];
}

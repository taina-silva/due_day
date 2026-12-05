import 'package:due_day/core/utils/converters/timestamp_converter.dart';
import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'category_rule_model.freezed.dart';
part 'category_rule_model.g.dart';

@freezed
abstract class CategoryRuleModel with _$CategoryRuleModel {
  const CategoryRuleModel._();

  const factory CategoryRuleModel({
    required String key,
    required String categoryId,
    @TimestampConverter() required DateTime updatedAt,
  }) = _CategoryRuleModel;

  factory CategoryRuleModel.fromJson(Map<String, dynamic> json) =>
      _$CategoryRuleModelFromJson(json);

  factory CategoryRuleModel.fromEntity(CategoryRuleEntity entity) {
    return CategoryRuleModel(
      key: entity.key,
      categoryId: entity.categoryId,
      updatedAt: entity.updatedAt,
    );
  }

  CategoryRuleEntity toEntity() {
    return CategoryRuleEntity(
      key: key,
      categoryId: categoryId,
      updatedAt: updatedAt,
    );
  }

  /// Firestore document id for a rule key. Keys hold only lowercase letters
  /// and single spaces after the `expense:` / `income:` prefix (CAT-005), so
  /// swapping `:` and spaces for `_` is collision-free and `/`-free.
  static String docIdFor(String key) => key.replaceAll(RegExp(r'[: ]'), '_');
}

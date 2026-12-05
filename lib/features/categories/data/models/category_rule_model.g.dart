// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_rule_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CategoryRuleModel _$CategoryRuleModelFromJson(Map<String, dynamic> json) =>
    _CategoryRuleModel(
      key: json['key'] as String,
      categoryId: json['categoryId'] as String,
      updatedAt: const TimestampConverter().fromJson(json['updatedAt']),
    );

Map<String, dynamic> _$CategoryRuleModelToJson(_CategoryRuleModel instance) =>
    <String, dynamic>{
      'key': instance.key,
      'categoryId': instance.categoryId,
      'updatedAt': const TimestampConverter().toJson(instance.updatedAt),
    };

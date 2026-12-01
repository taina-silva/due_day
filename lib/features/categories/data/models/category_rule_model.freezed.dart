// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'category_rule_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CategoryRuleModel {

 String get key; String get categoryId;@TimestampConverter() DateTime get updatedAt;
/// Create a copy of CategoryRuleModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CategoryRuleModelCopyWith<CategoryRuleModel> get copyWith => _$CategoryRuleModelCopyWithImpl<CategoryRuleModel>(this as CategoryRuleModel, _$identity);

  /// Serializes this CategoryRuleModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CategoryRuleModel&&(identical(other.key, key) || other.key == key)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,key,categoryId,updatedAt);

@override
String toString() {
  return 'CategoryRuleModel(key: $key, categoryId: $categoryId, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $CategoryRuleModelCopyWith<$Res>  {
  factory $CategoryRuleModelCopyWith(CategoryRuleModel value, $Res Function(CategoryRuleModel) _then) = _$CategoryRuleModelCopyWithImpl;
@useResult
$Res call({
 String key, String categoryId,@TimestampConverter() DateTime updatedAt
});




}
/// @nodoc
class _$CategoryRuleModelCopyWithImpl<$Res>
    implements $CategoryRuleModelCopyWith<$Res> {
  _$CategoryRuleModelCopyWithImpl(this._self, this._then);

  final CategoryRuleModel _self;
  final $Res Function(CategoryRuleModel) _then;

/// Create a copy of CategoryRuleModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? key = null,Object? categoryId = null,Object? updatedAt = null,}) {
  return _then(_self.copyWith(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CategoryRuleModel].
extension CategoryRuleModelPatterns on CategoryRuleModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CategoryRuleModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CategoryRuleModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CategoryRuleModel value)  $default,){
final _that = this;
switch (_that) {
case _CategoryRuleModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CategoryRuleModel value)?  $default,){
final _that = this;
switch (_that) {
case _CategoryRuleModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String key,  String categoryId, @TimestampConverter()  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CategoryRuleModel() when $default != null:
return $default(_that.key,_that.categoryId,_that.updatedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String key,  String categoryId, @TimestampConverter()  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _CategoryRuleModel():
return $default(_that.key,_that.categoryId,_that.updatedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String key,  String categoryId, @TimestampConverter()  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _CategoryRuleModel() when $default != null:
return $default(_that.key,_that.categoryId,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CategoryRuleModel extends CategoryRuleModel {
  const _CategoryRuleModel({required this.key, required this.categoryId, @TimestampConverter() required this.updatedAt}): super._();
  factory _CategoryRuleModel.fromJson(Map<String, dynamic> json) => _$CategoryRuleModelFromJson(json);

@override final  String key;
@override final  String categoryId;
@override@TimestampConverter() final  DateTime updatedAt;

/// Create a copy of CategoryRuleModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CategoryRuleModelCopyWith<_CategoryRuleModel> get copyWith => __$CategoryRuleModelCopyWithImpl<_CategoryRuleModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CategoryRuleModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CategoryRuleModel&&(identical(other.key, key) || other.key == key)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,key,categoryId,updatedAt);

@override
String toString() {
  return 'CategoryRuleModel(key: $key, categoryId: $categoryId, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$CategoryRuleModelCopyWith<$Res> implements $CategoryRuleModelCopyWith<$Res> {
  factory _$CategoryRuleModelCopyWith(_CategoryRuleModel value, $Res Function(_CategoryRuleModel) _then) = __$CategoryRuleModelCopyWithImpl;
@override @useResult
$Res call({
 String key, String categoryId,@TimestampConverter() DateTime updatedAt
});




}
/// @nodoc
class __$CategoryRuleModelCopyWithImpl<$Res>
    implements _$CategoryRuleModelCopyWith<$Res> {
  __$CategoryRuleModelCopyWithImpl(this._self, this._then);

  final _CategoryRuleModel _self;
  final $Res Function(_CategoryRuleModel) _then;

/// Create a copy of CategoryRuleModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? key = null,Object? categoryId = null,Object? updatedAt = null,}) {
  return _then(_CategoryRuleModel(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on

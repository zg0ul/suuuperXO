// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cell_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CellState {

 Player? get owner;
/// Create a copy of CellState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CellStateCopyWith<CellState> get copyWith => _$CellStateCopyWithImpl<CellState>(this as CellState, _$identity);

  /// Serializes this CellState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CellState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CellState&&(identical(other.owner, _this.owner) || other.owner == _this.owner));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CellState;
  return Object.hash(runtimeType,_this.owner);
}

@override
String toString() {
  final _this = this as CellState;
  return 'CellState(owner: ${_this.owner})';
}


}

/// @nodoc
abstract mixin class $CellStateCopyWith<$Res>  {
  factory $CellStateCopyWith(CellState value, $Res Function(CellState) _then) = _$CellStateCopyWithImpl;
@useResult
$Res call({
 Player? owner
});




}
/// @nodoc
class _$CellStateCopyWithImpl<$Res>
    implements $CellStateCopyWith<$Res> {
  _$CellStateCopyWithImpl(this._self, this._then);

  final CellState _self;
  final $Res Function(CellState) _then;

/// Create a copy of CellState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? owner = freezed,}) {
  return _then(CellState(
owner: freezed == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as Player?,
  ));
}

}


/// Adds pattern-matching-related methods to [CellState].
extension CellStatePatterns on CellState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CellState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CellState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CellState value)  $default,){
final _that = this;
switch (_that) {
case _CellState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CellState value)?  $default,){
final _that = this;
switch (_that) {
case _CellState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Player? owner)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CellState() when $default != null:
return $default(_that.owner);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Player? owner)  $default,) {final _that = this;
switch (_that) {
case _CellState():
return $default(_that.owner);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Player? owner)?  $default,) {final _that = this;
switch (_that) {
case _CellState() when $default != null:
return $default(_that.owner);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CellState implements CellState {
  const _CellState({required this.owner});
  factory _CellState.fromJson(Map<String, dynamic> json) => _$CellStateFromJson(json);

@override final  Player? owner;

/// Create a copy of CellState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CellStateCopyWith<_CellState> get copyWith => __$CellStateCopyWithImpl<_CellState>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CellStateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CellState&&(identical(other.owner, owner) || other.owner == owner));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,owner);
}

@override
String toString() {
    return 'CellState(owner: $owner)';
}


}

/// @nodoc
abstract mixin class _$CellStateCopyWith<$Res> implements $CellStateCopyWith<$Res> {
  factory _$CellStateCopyWith(_CellState value, $Res Function(_CellState) _then) = __$CellStateCopyWithImpl;
@override @useResult
$Res call({
 Player? owner
});




}
/// @nodoc
class __$CellStateCopyWithImpl<$Res>
    implements _$CellStateCopyWith<$Res> {
  __$CellStateCopyWithImpl(this._self, this._then);

  final _CellState _self;
  final $Res Function(_CellState) _then;

/// Create a copy of CellState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? owner = freezed,}) {
  return _then(_CellState(
owner: freezed == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as Player?,
  ));
}


}

// dart format on

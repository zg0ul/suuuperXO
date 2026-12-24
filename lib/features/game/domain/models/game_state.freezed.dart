// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'game_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GameState {

 List<BoardState> get boards; Player get currentPlayer; int? get nextBoardIndex; GameStatus get status; GameResult get result; DateTime get createdAt; DateTime? get lastMoveAt; GameVariant get variant; bool get isOnline;/// Moves played. Reset Rush clears marks, so counting marks is not the same.
 int get moveCount;/// Reset Rush: how many captures have cleared the open boards.
 int get resets;/// Set when [result] is decided on the board.
 ResultReason? get reason;
/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GameStateCopyWith<GameState> get copyWith => _$GameStateCopyWithImpl<GameState>(this as GameState, _$identity);

  /// Serializes this GameState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GameState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GameState&&const DeepCollectionEquality().equals(other.boards, _this.boards)&&(identical(other.currentPlayer, _this.currentPlayer) || other.currentPlayer == _this.currentPlayer)&&(identical(other.nextBoardIndex, _this.nextBoardIndex) || other.nextBoardIndex == _this.nextBoardIndex)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.result, _this.result) || other.result == _this.result)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.lastMoveAt, _this.lastMoveAt) || other.lastMoveAt == _this.lastMoveAt)&&(identical(other.variant, _this.variant) || other.variant == _this.variant)&&(identical(other.isOnline, _this.isOnline) || other.isOnline == _this.isOnline)&&(identical(other.moveCount, _this.moveCount) || other.moveCount == _this.moveCount)&&(identical(other.resets, _this.resets) || other.resets == _this.resets)&&(identical(other.reason, _this.reason) || other.reason == _this.reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GameState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.boards),_this.currentPlayer,_this.nextBoardIndex,_this.status,_this.result,_this.createdAt,_this.lastMoveAt,_this.variant,_this.isOnline,_this.moveCount,_this.resets,_this.reason);
}

@override
String toString() {
  final _this = this as GameState;
  return 'GameState(boards: ${_this.boards}, currentPlayer: ${_this.currentPlayer}, nextBoardIndex: ${_this.nextBoardIndex}, status: ${_this.status}, result: ${_this.result}, createdAt: ${_this.createdAt}, lastMoveAt: ${_this.lastMoveAt}, variant: ${_this.variant}, isOnline: ${_this.isOnline}, moveCount: ${_this.moveCount}, resets: ${_this.resets}, reason: ${_this.reason})';
}


}

/// @nodoc
abstract mixin class $GameStateCopyWith<$Res>  {
  factory $GameStateCopyWith(GameState value, $Res Function(GameState) _then) = _$GameStateCopyWithImpl;
@useResult
$Res call({
 List<BoardState> boards, Player currentPlayer, int? nextBoardIndex, GameStatus status, GameResult result, DateTime createdAt, DateTime? lastMoveAt, GameVariant variant, bool isOnline, int moveCount, int resets, ResultReason? reason
});




}
/// @nodoc
class _$GameStateCopyWithImpl<$Res>
    implements $GameStateCopyWith<$Res> {
  _$GameStateCopyWithImpl(this._self, this._then);

  final GameState _self;
  final $Res Function(GameState) _then;

/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? boards = null,Object? currentPlayer = null,Object? nextBoardIndex = freezed,Object? status = null,Object? result = null,Object? createdAt = null,Object? lastMoveAt = freezed,Object? variant = null,Object? isOnline = null,Object? moveCount = null,Object? resets = null,Object? reason = freezed,}) {
  return _then(GameState(
boards: null == boards ? _self.boards : boards // ignore: cast_nullable_to_non_nullable
as List<BoardState>,currentPlayer: null == currentPlayer ? _self.currentPlayer : currentPlayer // ignore: cast_nullable_to_non_nullable
as Player,nextBoardIndex: freezed == nextBoardIndex ? _self.nextBoardIndex : nextBoardIndex // ignore: cast_nullable_to_non_nullable
as int?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GameStatus,result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as GameResult,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastMoveAt: freezed == lastMoveAt ? _self.lastMoveAt : lastMoveAt // ignore: cast_nullable_to_non_nullable
as DateTime?,variant: null == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as GameVariant,isOnline: null == isOnline ? _self.isOnline : isOnline // ignore: cast_nullable_to_non_nullable
as bool,moveCount: null == moveCount ? _self.moveCount : moveCount // ignore: cast_nullable_to_non_nullable
as int,resets: null == resets ? _self.resets : resets // ignore: cast_nullable_to_non_nullable
as int,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as ResultReason?,
  ));
}

}


/// Adds pattern-matching-related methods to [GameState].
extension GameStatePatterns on GameState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GameState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GameState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GameState value)  $default,){
final _that = this;
switch (_that) {
case _GameState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GameState value)?  $default,){
final _that = this;
switch (_that) {
case _GameState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<BoardState> boards,  Player currentPlayer,  int? nextBoardIndex,  GameStatus status,  GameResult result,  DateTime createdAt,  DateTime? lastMoveAt,  GameVariant variant,  bool isOnline,  int moveCount,  int resets,  ResultReason? reason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GameState() when $default != null:
return $default(_that.boards,_that.currentPlayer,_that.nextBoardIndex,_that.status,_that.result,_that.createdAt,_that.lastMoveAt,_that.variant,_that.isOnline,_that.moveCount,_that.resets,_that.reason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<BoardState> boards,  Player currentPlayer,  int? nextBoardIndex,  GameStatus status,  GameResult result,  DateTime createdAt,  DateTime? lastMoveAt,  GameVariant variant,  bool isOnline,  int moveCount,  int resets,  ResultReason? reason)  $default,) {final _that = this;
switch (_that) {
case _GameState():
return $default(_that.boards,_that.currentPlayer,_that.nextBoardIndex,_that.status,_that.result,_that.createdAt,_that.lastMoveAt,_that.variant,_that.isOnline,_that.moveCount,_that.resets,_that.reason);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<BoardState> boards,  Player currentPlayer,  int? nextBoardIndex,  GameStatus status,  GameResult result,  DateTime createdAt,  DateTime? lastMoveAt,  GameVariant variant,  bool isOnline,  int moveCount,  int resets,  ResultReason? reason)?  $default,) {final _that = this;
switch (_that) {
case _GameState() when $default != null:
return $default(_that.boards,_that.currentPlayer,_that.nextBoardIndex,_that.status,_that.result,_that.createdAt,_that.lastMoveAt,_that.variant,_that.isOnline,_that.moveCount,_that.resets,_that.reason);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GameState implements GameState {
  const _GameState({required  List<BoardState> boards, required this.currentPlayer, required this.nextBoardIndex, required this.status, required this.result, required this.createdAt, required this.lastMoveAt, this.variant = GameVariant.classic, this.isOnline = false, this.moveCount = 0, this.resets = 0, this.reason}): _boards = boards;
  factory _GameState.fromJson(Map<String, dynamic> json) => _$GameStateFromJson(json);

 final  List<BoardState> _boards;
@override List<BoardState> get boards {
  if (_boards is EqualUnmodifiableListView) return _boards;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_boards);
}

@override final  Player currentPlayer;
@override final  int? nextBoardIndex;
@override final  GameStatus status;
@override final  GameResult result;
@override final  DateTime createdAt;
@override final  DateTime? lastMoveAt;
@override@JsonKey() final  GameVariant variant;
@override@JsonKey() final  bool isOnline;
/// Moves played. Reset Rush clears marks, so counting marks is not the same.
@override@JsonKey() final  int moveCount;
/// Reset Rush: how many captures have cleared the open boards.
@override@JsonKey() final  int resets;
/// Set when [result] is decided on the board.
@override final  ResultReason? reason;

/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GameStateCopyWith<_GameState> get copyWith => __$GameStateCopyWithImpl<_GameState>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GameStateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GameState&&const DeepCollectionEquality().equals(other.boards, _boards)&&(identical(other.currentPlayer, currentPlayer) || other.currentPlayer == currentPlayer)&&(identical(other.nextBoardIndex, nextBoardIndex) || other.nextBoardIndex == nextBoardIndex)&&(identical(other.status, status) || other.status == status)&&(identical(other.result, result) || other.result == result)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.lastMoveAt, lastMoveAt) || other.lastMoveAt == lastMoveAt)&&(identical(other.variant, variant) || other.variant == variant)&&(identical(other.isOnline, isOnline) || other.isOnline == isOnline)&&(identical(other.moveCount, moveCount) || other.moveCount == moveCount)&&(identical(other.resets, resets) || other.resets == resets)&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_boards),currentPlayer,nextBoardIndex,status,result,createdAt,lastMoveAt,variant,isOnline,moveCount,resets,reason);
}

@override
String toString() {
    return 'GameState(boards: $boards, currentPlayer: $currentPlayer, nextBoardIndex: $nextBoardIndex, status: $status, result: $result, createdAt: $createdAt, lastMoveAt: $lastMoveAt, variant: $variant, isOnline: $isOnline, moveCount: $moveCount, resets: $resets, reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$GameStateCopyWith<$Res> implements $GameStateCopyWith<$Res> {
  factory _$GameStateCopyWith(_GameState value, $Res Function(_GameState) _then) = __$GameStateCopyWithImpl;
@override @useResult
$Res call({
 List<BoardState> boards, Player currentPlayer, int? nextBoardIndex, GameStatus status, GameResult result, DateTime createdAt, DateTime? lastMoveAt, GameVariant variant, bool isOnline, int moveCount, int resets, ResultReason? reason
});




}
/// @nodoc
class __$GameStateCopyWithImpl<$Res>
    implements _$GameStateCopyWith<$Res> {
  __$GameStateCopyWithImpl(this._self, this._then);

  final _GameState _self;
  final $Res Function(_GameState) _then;

/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? boards = null,Object? currentPlayer = null,Object? nextBoardIndex = freezed,Object? status = null,Object? result = null,Object? createdAt = null,Object? lastMoveAt = freezed,Object? variant = null,Object? isOnline = null,Object? moveCount = null,Object? resets = null,Object? reason = freezed,}) {
  return _then(_GameState(
boards: null == boards ? _self._boards : boards // ignore: cast_nullable_to_non_nullable
as List<BoardState>,currentPlayer: null == currentPlayer ? _self.currentPlayer : currentPlayer // ignore: cast_nullable_to_non_nullable
as Player,nextBoardIndex: freezed == nextBoardIndex ? _self.nextBoardIndex : nextBoardIndex // ignore: cast_nullable_to_non_nullable
as int?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GameStatus,result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as GameResult,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastMoveAt: freezed == lastMoveAt ? _self.lastMoveAt : lastMoveAt // ignore: cast_nullable_to_non_nullable
as DateTime?,variant: null == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as GameVariant,isOnline: null == isOnline ? _self.isOnline : isOnline // ignore: cast_nullable_to_non_nullable
as bool,moveCount: null == moveCount ? _self.moveCount : moveCount // ignore: cast_nullable_to_non_nullable
as int,resets: null == resets ? _self.resets : resets // ignore: cast_nullable_to_non_nullable
as int,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as ResultReason?,
  ));
}


}

// dart format on

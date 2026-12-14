// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'game_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GameState _$GameStateFromJson(Map<String, dynamic> json) => _GameState(
  boards: (json['boards'] as List<dynamic>).map((e) => BoardState.fromJson(e as Map<String, dynamic>)).toList(),
  currentPlayer: $enumDecode(_$PlayerEnumMap, json['currentPlayer']),
  nextBoardIndex: (json['nextBoardIndex'] as num?)?.toInt(),
  status: $enumDecode(_$GameStatusEnumMap, json['status']),
  result: $enumDecode(_$GameResultEnumMap, json['result']),
  createdAt: DateTime.parse(json['createdAt'] as String),
  lastMoveAt: json['lastMoveAt'] == null ? null : DateTime.parse(json['lastMoveAt'] as String),
  variant: $enumDecodeNullable(_$GameVariantEnumMap, json['variant']) ?? GameVariant.classic,
  isOnline: json['isOnline'] as bool? ?? false,
  moveCount: (json['moveCount'] as num?)?.toInt() ?? 0,
  resets: (json['resets'] as num?)?.toInt() ?? 0,
  reason: $enumDecodeNullable(_$ResultReasonEnumMap, json['reason']),
);

Map<String, dynamic> _$GameStateToJson(_GameState instance) => <String, dynamic>{
  'boards': instance.boards,
  'currentPlayer': _$PlayerEnumMap[instance.currentPlayer]!,
  'nextBoardIndex': instance.nextBoardIndex,
  'status': _$GameStatusEnumMap[instance.status]!,
  'result': _$GameResultEnumMap[instance.result]!,
  'createdAt': instance.createdAt.toIso8601String(),
  'lastMoveAt': instance.lastMoveAt?.toIso8601String(),
  'variant': _$GameVariantEnumMap[instance.variant]!,
  'isOnline': instance.isOnline,
  'moveCount': instance.moveCount,
  'resets': instance.resets,
  'reason': _$ResultReasonEnumMap[instance.reason],
};

const _$PlayerEnumMap = {Player.playerOne: 'playerOne', Player.playerTwo: 'playerTwo'};

const _$GameStatusEnumMap = {
  GameStatus.waiting: 'waiting',
  GameStatus.playing: 'playing',
  GameStatus.abandoned: 'abandoned',
};

const _$GameResultEnumMap = {
  GameResult.inProgress: 'inProgress',
  GameResult.wonByPlayerOne: 'wonByPlayerOne',
  GameResult.wonByPlayerTwo: 'wonByPlayerTwo',
  GameResult.tied: 'tied',
};

const _$GameVariantEnumMap = {GameVariant.classic: 'classic', GameVariant.resetRush: 'resetRush'};

const _$ResultReasonEnumMap = {
  ResultReason.line: 'line',
  ResultReason.majority: 'majority',
  ResultReason.mostBoards: 'mostBoards',
  ResultReason.boardsFull: 'boardsFull',
};

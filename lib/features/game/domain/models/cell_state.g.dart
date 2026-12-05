// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cell_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CellState _$CellStateFromJson(Map<String, dynamic> json) =>
    _CellState(owner: $enumDecodeNullable(_$PlayerEnumMap, json['owner']));

Map<String, dynamic> _$CellStateToJson(_CellState instance) =>
    <String, dynamic>{'owner': _$PlayerEnumMap[instance.owner]};

const _$PlayerEnumMap = {
  Player.playerOne: 'playerOne',
  Player.playerTwo: 'playerTwo',
};

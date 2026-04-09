// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'game_action_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GameActionDto _$GameActionDtoFromJson(Map<String, dynamic> json) =>
    GameActionDto(
      kind: $enumDecode(_$GameActionKindDtoEnumMap, json['kind']),
      targetUid: json['targetUid'] as String,
      chargesUsed: (json['chargesUsed'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$GameActionDtoToJson(GameActionDto instance) =>
    <String, dynamic>{
      'kind': _$GameActionKindDtoEnumMap[instance.kind]!,
      'targetUid': instance.targetUid,
      'chargesUsed': instance.chargesUsed,
    };

const _$GameActionKindDtoEnumMap = {
  GameActionKindDto.changeShield: 'changeShield',
  GameActionKindDto.attack: 'attack',
  GameActionKindDto.charge: 'charge',
};

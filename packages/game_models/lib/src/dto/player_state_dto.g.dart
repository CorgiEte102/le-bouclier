// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_state_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlayerStateDto _$PlayerStateDtoFromJson(Map<String, dynamic> json) =>
    PlayerStateDto(
      uid: json['uid'] as String,
      nickname: json['nickname'] as String,
      seat: (json['seat'] as num).toInt(),
      pvCards: (json['pvCards'] as List<dynamic>)
          .map((e) => GameCardDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      shield: json['shield'] == null
          ? null
          : GameCardDto.fromJson(json['shield'] as Map<String, dynamic>),
      charges: (json['charges'] as List<dynamic>)
          .map((e) => GameCardDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      consecutiveAutoPlayTurns: (json['consecutiveAutoPlayTurns'] as num)
          .toInt(),
    );

Map<String, dynamic> _$PlayerStateDtoToJson(PlayerStateDto instance) =>
    <String, dynamic>{
      'uid': instance.uid,
      'nickname': instance.nickname,
      'seat': instance.seat,
      'pvCards': instance.pvCards.map((e) => e.toJson()).toList(),
      'shield': instance.shield?.toJson(),
      'charges': instance.charges.map((e) => e.toJson()).toList(),
      'consecutiveAutoPlayTurns': instance.consecutiveAutoPlayTurns,
    };

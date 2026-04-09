// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'game_card_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GameCardDto _$GameCardDtoFromJson(Map<String, dynamic> json) => GameCardDto(
  value: (json['value'] as num).toInt(),
  suit: json['suit'] as String,
);

Map<String, dynamic> _$GameCardDtoToJson(GameCardDto instance) =>
    <String, dynamic>{'value': instance.value, 'suit': instance.suit};

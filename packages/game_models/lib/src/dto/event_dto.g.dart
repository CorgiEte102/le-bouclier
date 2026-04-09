// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'event_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EventDto _$EventDtoFromJson(Map<String, dynamic> json) => EventDto(
  matchId: json['matchId'] as String,
  seq: (json['seq'] as num).toInt(),
  type: json['type'] as String,
  payload: json['payload'] as Map<String, dynamic>,
  timestamp: DateTime.parse(json['timestamp'] as String),
);

Map<String, dynamic> _$EventDtoToJson(EventDto instance) => <String, dynamic>{
  'matchId': instance.matchId,
  'seq': instance.seq,
  'type': instance.type,
  'payload': instance.payload,
  'timestamp': instance.timestamp.toIso8601String(),
};

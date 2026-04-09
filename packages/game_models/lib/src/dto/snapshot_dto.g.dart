// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SnapshotDto _$SnapshotDtoFromJson(Map<String, dynamic> json) => SnapshotDto(
  matchId: json['matchId'] as String,
  seq: (json['seq'] as num).toInt(),
  matchState: MatchStateDto.fromJson(
    json['matchState'] as Map<String, dynamic>,
  ),
  timestamp: DateTime.parse(json['timestamp'] as String),
);

Map<String, dynamic> _$SnapshotDtoToJson(SnapshotDto instance) =>
    <String, dynamic>{
      'matchId': instance.matchId,
      'seq': instance.seq,
      'matchState': instance.matchState.toJson(),
      'timestamp': instance.timestamp.toIso8601String(),
    };

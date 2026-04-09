import 'package:json_annotation/json_annotation.dart';

import 'match_state_dto.dart';

part 'snapshot_dto.g.dart';

@JsonSerializable(explicitToJson: true)
class SnapshotDto {
  final String matchId;
  final int seq;
  final MatchStateDto matchState;
  final DateTime timestamp;

  const SnapshotDto({
    required this.matchId,
    required this.seq,
    required this.matchState,
    required this.timestamp,
  });

  factory SnapshotDto.fromJson(Map<String, dynamic> json) =>
      _$SnapshotDtoFromJson(json);

  Map<String, dynamic> toJson() => _$SnapshotDtoToJson(this);
}

import 'package:game_models/game_models.dart';

class MatchSnapshot {
  final String matchId;
  final int seq;
  final MatchStateDto matchState;
  final DateTime timestamp;

  const MatchSnapshot({
    required this.matchId,
    required this.seq,
    required this.matchState,
    required this.timestamp,
  });

  SnapshotDto toDto() {
    return SnapshotDto(
      matchId: matchId,
      seq: seq,
      matchState: matchState,
      timestamp: timestamp,
    );
  }

  factory MatchSnapshot.fromDto(SnapshotDto dto) {
    return MatchSnapshot(
      matchId: dto.matchId,
      seq: dto.seq,
      matchState: dto.matchState,
      timestamp: dto.timestamp,
    );
  }
}

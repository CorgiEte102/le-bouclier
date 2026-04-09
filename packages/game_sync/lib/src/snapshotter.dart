import 'package:game_core/game_core.dart';
import 'package:game_models/game_models.dart';

import 'match_snapshot.dart';

class Snapshotter {
  const Snapshotter();

  MatchSnapshot createSnapshot({
    required String matchId,
    required int seq,
    required MatchState state,
    DateTime? timestamp,
  }) {
    return MatchSnapshot(
      matchId: matchId,
      seq: seq,
      matchState: MatchStateDto.fromDomain(state),
      timestamp: timestamp ?? DateTime.now().toUtc(),
    );
  }
}

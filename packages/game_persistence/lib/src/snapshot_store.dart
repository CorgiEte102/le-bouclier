import 'package:game_sync/game_sync.dart';

abstract interface class SnapshotStore {
  Future<void> writeSnapshot(MatchSnapshot snapshot);
  Future<MatchSnapshot?> readLatest(String matchId);
}

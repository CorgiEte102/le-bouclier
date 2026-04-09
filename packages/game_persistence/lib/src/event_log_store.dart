import 'package:game_sync/game_sync.dart';

abstract interface class EventLogStore {
  Future<void> append(LoggedGameEvent event);
  Future<List<LoggedGameEvent>> readFrom(
    String matchId, {
    required int afterSeq,
  });
}

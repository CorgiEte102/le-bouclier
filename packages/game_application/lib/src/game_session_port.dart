import 'package:game_core/game_core.dart';

import 'game_session_state.dart';

abstract interface class GameSessionPort {
  GameSessionState get state;
  Stream<GameSessionState> get states;

  Future<void> startLocalMatch(List<String> playerNames, {int humanIndex = 0});
  Future<void> startMatch();
  Future<void> registerVote(String voterUid, String targetUid);
  Future<void> resolveVotes({String? randomFallback});
  Future<void> drawSetupCard();
  Future<void> placeSetupCard(SetupPlacement placement);
  Future<void> beginTurn();
  Future<void> commitAction(GameAction action);
  Future<void> commitBotTurn();
  Future<void> resetGame();
  Future<void> dispose();
  String randomVoteTargetFor(String voterUid, {String? preselectedUid});
}

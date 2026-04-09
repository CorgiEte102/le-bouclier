import 'package:game_core/game_core.dart';

import 'game_session_state.dart';

abstract interface class GameSessionPort {
  GameSessionState get state;

  void startLocalMatch(List<String> playerNames, {int humanIndex = 0});
  void registerVote(String voterUid, String targetUid);
  void resolveVotes({String? randomFallback});
  void drawSetupCard();
  void placeSetupCard(SetupPlacement placement);
  void beginTurn();
  void commitAction(GameAction action);
  void commitBotTurn();
  void resetGame();
  String randomVoteTargetFor(String voterUid, {String? preselectedUid});
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_application/game_application.dart';
import 'package:game_core/game_core.dart';

import '../bootstrap/session_port_provider.dart';

final gameProvider = NotifierProvider<GameNotifier, MatchState?>(
  GameNotifier.new,
);

final pendingCardProvider = StateProvider<GameCard?>((ref) => null);
final setupCardProvider = StateProvider<GameCard?>((ref) => null);
final humanUidProvider = StateProvider<String?>((ref) => null);

class GameNotifier extends Notifier<MatchState?> {
  late final GameSessionPort _session;

  @override
  MatchState? build() {
    _session = ref.read(gameSessionPortProvider);
    return _session.state.matchState;
  }

  void startGame(List<String> playerNames, {int humanIndex = 0}) {
    _session.startLocalMatch(playerNames, humanIndex: humanIndex);
    _syncFromSession();
  }

  void registerVote(String voterUid, String targetUid) {
    _session.registerVote(voterUid, targetUid);
    _syncFromSession();
  }

  void resolveVotes({String? randomFallback}) {
    _session.resolveVotes(randomFallback: randomFallback);
    _syncFromSession();
  }

  void drawSetupCard() {
    _session.drawSetupCard();
    _syncFromSession();
  }

  void placeSetupCard(SetupPlacement placement) {
    _session.placeSetupCard(placement);
    _syncFromSession();
  }

  void beginTurn() {
    _session.beginTurn();
    _syncFromSession();
  }

  void commitAction(GameAction action) {
    _session.commitAction(action);
    _syncFromSession();
  }

  void commitBotTurn() {
    _session.commitBotTurn();
    _syncFromSession();
  }

  void resetGame() {
    _session.resetGame();
    _syncFromSession();
  }

  String randomVoteTargetFor(String voterUid, {String? preselectedUid}) {
    return _session.randomVoteTargetFor(
      voterUid,
      preselectedUid: preselectedUid,
    );
  }

  void _syncFromSession() {
    final sessionState = _session.state;
    state = sessionState.matchState;
    ref.read(pendingCardProvider.notifier).state = sessionState.pendingCard;
    ref.read(setupCardProvider.notifier).state = sessionState.setupCard;
    ref.read(humanUidProvider.notifier).state = sessionState.humanUid;
  }
}

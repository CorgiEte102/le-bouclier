import 'dart:math';

import 'package:game_core/game_core.dart';

import 'game_session_port.dart';
import 'game_session_state.dart';
import 'session_mode.dart';

class LocalGameSessionController implements GameSessionPort {
  late final RuleEngine _engine;
  late final Random _rng;
  GameSessionState _state = GameSessionState.empty;

  @override
  GameSessionState get state => _state;

  @override
  void startLocalMatch(List<String> playerNames, {int humanIndex = 0}) {
    final seed = DateTime.now().millisecondsSinceEpoch;
    _engine = RuleEngine(seed: seed);
    _rng = Random(seed);

    final players = [
      for (int index = 0; index < playerNames.length; index++)
        (uid: 'player_$index', nickname: playerNames[index]),
    ];
    final deck = buildStandardDeck()..shuffle(_rng);
    final matchState = _engine.createMatch(players: players, shuffledDeck: deck);

    _state = GameSessionState(
      mode: SessionMode.local,
      matchState: matchState,
      humanUid: players[humanIndex.clamp(0, players.length - 1)].uid,
    );
  }

  @override
  void registerVote(String voterUid, String targetUid) {
    final current = _state.matchState;
    if (current == null) return;
    _state = _state.copyWith(
      matchState: () => _engine.registerVote(current, voterUid, targetUid),
    );
  }

  @override
  void resolveVotes({String? randomFallback}) {
    final current = _state.matchState;
    if (current == null) return;
    _state = _state.copyWith(
      matchState: () => _engine.resolveVotes(
        current,
        randomFallback: randomFallback ?? _randomUid(excluding: const {}),
      ),
      setupCard: () => null,
    );
  }

  @override
  void drawSetupCard() {
    final current = _state.matchState;
    if (current == null || current.phase != MatchPhase.setup) return;
    if (_state.setupCard != null || current.activePlayerUid == null) return;

    final draw = _engine.drawCard(current);
    _state = _state.copyWith(
      matchState: () => draw.state,
      setupCard: () => draw.card,
    );
  }

  @override
  void placeSetupCard(SetupPlacement placement) {
    final current = _state.matchState;
    final card = _state.setupCard;
    if (current == null || card == null) return;
    if (current.phase != MatchPhase.setup || current.activePlayerUid == null) {
      return;
    }

    _state = _state.copyWith(
      matchState: () => _engine.placeSetupCard(
        state: current,
        playerUid: current.activePlayerUid!,
        drawnCard: card,
        placement: placement,
      ),
      setupCard: () => null,
    );
  }

  @override
  void beginTurn() {
    final current = _state.matchState;
    if (current == null) return;

    final draw = _engine.drawCard(current);
    _state = _state.copyWith(
      matchState: () => draw.state,
      pendingCard: () => draw.card,
    );
  }

  @override
  void commitAction(GameAction action) {
    final current = _state.matchState;
    final card = _state.pendingCard;
    if (current == null || card == null || current.phase != MatchPhase.playing) {
      return;
    }

    final error = _engine.validateAction(
      current,
      current.activePlayerUid!,
      action,
    );
    if (error != null) return;

    _state = _state.copyWith(
      pendingCard: () => null,
      matchState: () => _engine.resolveTurn(
        state: current,
        action: action,
        drawnCard: card,
      ),
    );
  }

  @override
  void commitBotTurn() {
    final current = _state.matchState;
    final card = _state.pendingCard;
    if (current == null || card == null || current.phase != MatchPhase.playing) {
      return;
    }

    _state = _state.copyWith(
      pendingCard: () => null,
      matchState: () => _engine.resolveAutoPlay(current, card),
    );
  }

  @override
  void resetGame() {
    _state = GameSessionState.empty;
  }

  @override
  String randomVoteTargetFor(String voterUid, {String? preselectedUid}) {
    if (preselectedUid != null && preselectedUid != voterUid) {
      return preselectedUid;
    }
    return _randomUid(excluding: {voterUid});
  }

  String _randomUid({required Set<String> excluding}) {
    final current = _state.matchState;
    if (current == null) {
      throw StateError('Aucun etat de partie.');
    }
    final choices = current.players
        .where((player) => !excluding.contains(player.uid))
        .toList(growable: false);
    return choices[_rng.nextInt(choices.length)].uid;
  }
}

import 'dart:async';
import 'dart:math';

import 'package:game_core/game_core.dart';

import 'game_session_port.dart';
import 'game_session_state.dart';
import 'session_mode.dart';

abstract class BaseGameSessionController implements GameSessionPort {
  final StreamController<GameSessionState> _states =
      StreamController<GameSessionState>.broadcast();
  GameSessionState _state = GameSessionState.empty;

  @override
  GameSessionState get state => _state;

  @override
  Stream<GameSessionState> get states => _states.stream;

  void emit(GameSessionState nextState) {
    _state = nextState;
    if (!_states.isClosed) {
      _states.add(nextState);
    }
  }

  @override
  Future<void> startLocalMatch(List<String> playerNames, {int humanIndex = 0}) {
    throw UnsupportedError('startLocalMatch indisponible pour cette session.');
  }

  @override
  Future<void> startMatch() {
    throw UnsupportedError('startMatch indisponible pour cette session.');
  }

  @override
  Future<void> registerVote(String voterUid, String targetUid) async {}

  @override
  Future<void> resolveVotes({String? randomFallback}) async {}

  @override
  Future<void> drawSetupCard() async {}

  @override
  Future<void> placeSetupCard(SetupPlacement placement) async {}

  @override
  Future<void> beginTurn() async {}

  @override
  Future<void> commitAction(GameAction action) async {}

  @override
  Future<void> commitBotTurn() async {}

  @override
  Future<void> resetGame() async {
    emit(GameSessionState.empty);
  }

  @override
  Future<void> dispose() async {
    await _states.close();
  }
}

class LocalGameSessionController extends BaseGameSessionController {
  late final RuleEngine _engine;
  late final Random _rng;

  @override
  Future<void> startLocalMatch(
    List<String> playerNames, {
    int humanIndex = 0,
  }) async {
    final players = [
      for (int index = 0; index < playerNames.length; index++)
        (uid: 'player_$index', nickname: playerNames[index]),
    ];
    startMatchWithPlayers(
      players,
      humanUid: players[humanIndex.clamp(0, players.length - 1)].uid,
      mode: SessionMode.local,
    );
  }

  void startMatchWithPlayers(
    List<({String uid, String nickname})> players, {
    required String humanUid,
    SessionMode mode = SessionMode.local,
  }) {
    final seed = DateTime.now().millisecondsSinceEpoch;
    _engine = RuleEngine(seed: seed);
    _rng = Random(seed);

    final deck = buildStandardDeck()..shuffle(_rng);
    final matchState = _engine.createMatch(players: players, shuffledDeck: deck);

    emit(
      GameSessionState(
        mode: mode,
        matchState: matchState,
        humanUid: humanUid,
        isConnected: true,
      ),
    );
  }

  @override
  Future<void> registerVote(String voterUid, String targetUid) async {
    final current = state.matchState;
    if (current == null) return;
    emit(
      state.copyWith(
        matchState: () => _engine.registerVote(current, voterUid, targetUid),
      ),
    );
  }

  @override
  Future<void> resolveVotes({String? randomFallback}) async {
    final current = state.matchState;
    if (current == null) return;
    emit(
      state.copyWith(
        matchState: () => _engine.resolveVotes(
          current,
          randomFallback: randomFallback ?? _randomUid(excluding: const {}),
        ),
        setupCard: () => null,
      ),
    );
  }

  @override
  Future<void> drawSetupCard() async {
    final current = state.matchState;
    if (current == null || current.phase != MatchPhase.setup) return;
    if (state.setupCard != null || current.activePlayerUid == null) return;

    final draw = _engine.drawCard(current);
    emit(
      state.copyWith(
        matchState: () => draw.state,
        setupCard: () => draw.card,
      ),
    );
  }

  @override
  Future<void> placeSetupCard(SetupPlacement placement) async {
    final current = state.matchState;
    final card = state.setupCard;
    if (current == null || card == null) return;
    if (current.phase != MatchPhase.setup || current.activePlayerUid == null) {
      return;
    }

    emit(
      state.copyWith(
        matchState: () => _engine.placeSetupCard(
          state: current,
          playerUid: current.activePlayerUid!,
          drawnCard: card,
          placement: placement,
        ),
        setupCard: () => null,
      ),
    );
  }

  @override
  Future<void> beginTurn() async {
    final current = state.matchState;
    if (current == null) return;

    final draw = _engine.drawCard(current);
    emit(
      state.copyWith(
        matchState: () => draw.state,
        pendingCard: () => draw.card,
      ),
    );
  }

  @override
  Future<void> commitAction(GameAction action) async {
    final current = state.matchState;
    final card = state.pendingCard;
    if (current == null || card == null || current.phase != MatchPhase.playing) {
      return;
    }

    final error = _engine.validateAction(
      current,
      current.activePlayerUid!,
      action,
    );
    if (error != null) return;

    emit(
      state.copyWith(
        pendingCard: () => null,
        matchState: () => _engine.resolveTurn(
          state: current,
          action: action,
          drawnCard: card,
        ),
      ),
    );
  }

  String? validatePendingAction(GameAction action) {
    final current = state.matchState;
    if (current == null || current.phase != MatchPhase.playing) {
      return 'no_playing_match';
    }
    final activeUid = current.activePlayerUid;
    if (activeUid == null) return 'no_active_player';
    return _engine.validateAction(current, activeUid, action);
  }

  @override
  Future<void> commitBotTurn() async {
    final current = state.matchState;
    final card = state.pendingCard;
    if (current == null || card == null || current.phase != MatchPhase.playing) {
      return;
    }

    emit(
      state.copyWith(
        pendingCard: () => null,
        matchState: () => _engine.resolveAutoPlay(current, card),
      ),
    );
  }

  @override
  Future<void> resetGame() async {
    emit(GameSessionState.empty);
  }

  @override
  String randomVoteTargetFor(String voterUid, {String? preselectedUid}) {
    if (preselectedUid != null && preselectedUid != voterUid) {
      return preselectedUid;
    }
    return _randomUid(excluding: {voterUid});
  }

  String _randomUid({required Set<String> excluding}) {
    final current = state.matchState;
    if (current == null) {
      throw StateError('Aucun etat de partie.');
    }
    final choices = current.players
        .where((player) => !excluding.contains(player.uid))
        .toList(growable: false);
    return choices[_rng.nextInt(choices.length)].uid;
  }
}

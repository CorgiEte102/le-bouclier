import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_application/game_application.dart';
import 'package:game_core/game_core.dart';

import '../bootstrap/game_session_factory.dart';

final gameSessionProvider = NotifierProvider<GameNotifier, GameSessionState>(
  GameNotifier.new,
);

final gameProvider = Provider<MatchState?>((ref) {
  return ref.watch(gameSessionProvider).matchState;
});

final pendingCardProvider = Provider<GameCard?>((ref) {
  return ref.watch(gameSessionProvider).pendingCard;
});

final setupCardProvider = Provider<GameCard?>((ref) {
  return ref.watch(gameSessionProvider).setupCard;
});

final humanUidProvider = Provider<String?>((ref) {
  return ref.watch(gameSessionProvider).humanUid;
});

final lobbyStateProvider = Provider<LobbyState?>((ref) {
  return ref.watch(gameSessionProvider).lobbyState;
});

final sessionModeProvider = Provider<SessionMode>((ref) {
  return ref.watch(gameSessionProvider).mode;
});

final sessionIsAuthoritativeProvider = Provider<bool>((ref) {
  return ref.watch(gameSessionProvider).isAuthoritative;
});

final sessionErrorProvider = Provider<String?>((ref) {
  return ref.watch(gameSessionProvider).errorMessage;
});

final sessionConnectedProvider = Provider<bool>((ref) {
  return ref.watch(gameSessionProvider).isConnected;
});

class GameNotifier extends Notifier<GameSessionState> {
  GameSessionPort? _session;
  StreamSubscription<GameSessionState>? _subscription;

  @override
  GameSessionState build() {
    ref.onDispose(() async {
      await _subscription?.cancel();
      await _session?.dispose();
    });
    return GameSessionState.empty;
  }

  Future<void> startGame(List<String> playerNames, {int humanIndex = 0}) async {
    final session = await ref.read(gameSessionFactoryProvider).createLocal();
    await _bindSession(session);
    await _session!.startLocalMatch(playerNames, humanIndex: humanIndex);
    state = _session!.state;
  }

  Future<void> createLobby({
    required String nickname,
    required int maxPlayers,
  }) async {
    final session = await ref.read(gameSessionFactoryProvider).createHost(
          nickname: nickname,
          maxPlayers: maxPlayers,
        );
    await _bindSession(session);
    state = _session!.state;
  }

  Future<void> joinLobby({
    required String nickname,
    required String hostAddress,
    required int hostPort,
    required String code,
  }) async {
    final session = await ref.read(gameSessionFactoryProvider).createClient(
          nickname: nickname,
          hostAddress: hostAddress,
          hostPort: hostPort,
          code: code,
        );
    await _bindSession(session);
    state = _session!.state;
  }

  Future<void> startMatch() async {
    await _session?.startMatch();
  }

  void registerVote(String voterUid, String targetUid) {
    unawaited(_session?.registerVote(voterUid, targetUid));
  }

  void resolveVotes({String? randomFallback}) {
    unawaited(_session?.resolveVotes(randomFallback: randomFallback));
  }

  void drawSetupCard() {
    unawaited(_session?.drawSetupCard());
  }

  void placeSetupCard(SetupPlacement placement) {
    unawaited(_session?.placeSetupCard(placement));
  }

  void beginTurn() {
    unawaited(_session?.beginTurn());
  }

  void commitAction(GameAction action) {
    unawaited(_session?.commitAction(action));
  }

  void commitBotTurn() {
    unawaited(_session?.commitBotTurn());
  }

  Future<void> resetGame() async {
    await _subscription?.cancel();
    _subscription = null;
    await _session?.dispose();
    _session = null;
    state = GameSessionState.empty;
  }

  String randomVoteTargetFor(String voterUid, {String? preselectedUid}) {
    return _session?.randomVoteTargetFor(
          voterUid,
          preselectedUid: preselectedUid,
        ) ??
        voterUid;
  }

  Future<void> _bindSession(GameSessionPort session) async {
    await _subscription?.cancel();
    await _session?.dispose();
    _session = session;
    state = session.state;
    _subscription = session.states.listen((sessionState) {
      state = sessionState;
    });
  }
}

import 'package:game_core/game_core.dart';

import 'lobby_state.dart';
import 'session_mode.dart';

class GameSessionState {
  final SessionMode mode;
  final MatchState? matchState;
  final GameCard? pendingCard;
  final GameCard? setupCard;
  final String? humanUid;
  final LobbyState? lobbyState;
  final bool isConnected;
  final String? errorMessage;
  final int seq;
  final int term;

  const GameSessionState({
    required this.mode,
    required this.matchState,
    this.pendingCard,
    this.setupCard,
    this.humanUid,
    this.lobbyState,
    this.isConnected = false,
    this.errorMessage,
    this.seq = 0,
    this.term = 0,
  });

  static const empty = GameSessionState(mode: SessionMode.local, matchState: null);

  bool get isAuthoritative => mode != SessionMode.client;
  String? get selfUid => lobbyState?.selfUid ?? humanUid;

  GameSessionState copyWith({
    SessionMode? mode,
    MatchState? Function()? matchState,
    GameCard? Function()? pendingCard,
    GameCard? Function()? setupCard,
    String? Function()? humanUid,
    LobbyState? Function()? lobbyState,
    bool? isConnected,
    String? Function()? errorMessage,
    int? seq,
    int? term,
  }) {
    return GameSessionState(
      mode: mode ?? this.mode,
      matchState: matchState != null ? matchState() : this.matchState,
      pendingCard: pendingCard != null ? pendingCard() : this.pendingCard,
      setupCard: setupCard != null ? setupCard() : this.setupCard,
      humanUid: humanUid != null ? humanUid() : this.humanUid,
      lobbyState: lobbyState != null ? lobbyState() : this.lobbyState,
      isConnected: isConnected ?? this.isConnected,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      seq: seq ?? this.seq,
      term: term ?? this.term,
    );
  }
}

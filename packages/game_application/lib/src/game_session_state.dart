import 'package:game_core/game_core.dart';

import 'session_mode.dart';

class GameSessionState {
  final SessionMode mode;
  final MatchState? matchState;
  final GameCard? pendingCard;
  final GameCard? setupCard;
  final String? humanUid;

  const GameSessionState({
    required this.mode,
    required this.matchState,
    this.pendingCard,
    this.setupCard,
    this.humanUid,
  });

  static const empty = GameSessionState(mode: SessionMode.local, matchState: null);

  GameSessionState copyWith({
    SessionMode? mode,
    MatchState? Function()? matchState,
    GameCard? Function()? pendingCard,
    GameCard? Function()? setupCard,
    String? Function()? humanUid,
  }) {
    return GameSessionState(
      mode: mode ?? this.mode,
      matchState: matchState != null ? matchState() : this.matchState,
      pendingCard: pendingCard != null ? pendingCard() : this.pendingCard,
      setupCard: setupCard != null ? setupCard() : this.setupCard,
      humanUid: humanUid != null ? humanUid() : this.humanUid,
    );
  }
}

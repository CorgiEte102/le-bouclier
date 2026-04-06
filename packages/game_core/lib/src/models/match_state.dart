import 'card.dart';
import 'player_state.dart';

enum MatchPhase {
  /// Phase de setup : les joueurs piochent leurs cartes initiales.
  setup,

  /// Vote pour déterminer qui commence.
  voting,

  /// Partie en cours.
  playing,

  /// Partie terminée.
  finished,
}

enum SetupPlacement {
  shield,
  pv,
}

/// Votes pour le premier joueur.
class VoteState {
  /// uid votant → uid voté
  final Map<String, String> votes;
  const VoteState({required this.votes});

  VoteState withVote(String voterUid, String targetUid) {
    return VoteState(votes: {...votes, voterUid: targetUid});
  }
}

/// État complet d'une partie à un instant T.
/// Immuable — toute modification retourne une nouvelle instance.
class MatchState {
  final MatchPhase phase;

  /// Joueurs dans l'ordre de leur siège (index = seat).
  final List<PlayerState> players;

  /// Pioche (tête = prochaine carte à tirer).
  final List<GameCard> deck;

  /// Pile de défausse (tête = carte la plus récente).
  final List<GameCard> discardPile;

  /// UID du joueur dont c'est le tour (null pendant setup/voting).
  final String? activePlayerUid;

  /// Numéro du tour courant (commence à 1).
  final int turnNumber;

  /// Votes en cours (phase voting seulement).
  final VoteState? voteState;

  /// UIDs des joueurs qui ont complété leur setup initial.
  final Set<String> setupCompletedUids;

  /// UID du gagnant (phase finished seulement).
  final String? winnerUid;

  const MatchState({
    required this.phase,
    required this.players,
    required this.deck,
    required this.discardPile,
    required this.activePlayerUid,
    required this.turnNumber,
    this.voteState,
    this.setupCompletedUids = const {},
    this.winnerUid,
  });

  /// Joueurs encore en vie (non éliminés).
  List<PlayerState> get alivePlayers =>
      players.where((p) => !p.isEliminated).toList();

  /// Récupère un joueur par uid (null si absent/éliminé).
  PlayerState? playerByUid(String uid) {
    try {
      return players.firstWhere((p) => p.uid == uid);
    } catch (_) {
      return null;
    }
  }

  /// Retourne le joueur actif courant.
  PlayerState? get activePlayer =>
      activePlayerUid != null ? playerByUid(activePlayerUid!) : null;

  MatchState copyWith({
    MatchPhase? phase,
    List<PlayerState>? players,
    List<GameCard>? deck,
    List<GameCard>? discardPile,
    String? Function()? activePlayerUid,
    int? turnNumber,
    VoteState? Function()? voteState,
    Set<String>? setupCompletedUids,
    String? Function()? winnerUid,
  }) {
    return MatchState(
      phase: phase ?? this.phase,
      players: players ?? this.players,
      deck: deck ?? this.deck,
      discardPile: discardPile ?? this.discardPile,
      activePlayerUid:
          activePlayerUid != null ? activePlayerUid() : this.activePlayerUid,
      turnNumber: turnNumber ?? this.turnNumber,
      voteState: voteState != null ? voteState() : this.voteState,
      setupCompletedUids: setupCompletedUids ?? this.setupCompletedUids,
      winnerUid: winnerUid != null ? winnerUid() : this.winnerUid,
    );
  }
}

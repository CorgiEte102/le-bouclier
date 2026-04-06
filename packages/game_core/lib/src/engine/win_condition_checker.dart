import '../models/match_state.dart';
import '../models/player_state.dart';

/// Vérifie les conditions de fin de partie.
class WinConditionChecker {
  /// Retourne le gagnant si la partie est terminée, null sinon.
  /// Condition : un seul joueur encore en vie.
  PlayerState? check(MatchState state) {
    final alive = state.alivePlayers;
    if (alive.length == 1) return alive.first;
    if (alive.isEmpty) return null; // cas dégénéré (ne devrait pas arriver)
    return null;
  }
}

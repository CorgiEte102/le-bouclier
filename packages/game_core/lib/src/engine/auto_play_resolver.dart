import '../models/game_action.dart';
import '../models/match_state.dart';
import '../models/player_state.dart';

/// Détermine l'action automatique à jouer pour un joueur inactif.
///
/// Règles auto-play :
/// - Bouclier ≤ 6 → changer son propre bouclier
/// - Bouclier ≥ 7 ET pas de charge → charger le joueur le plus défavorisé
///   (le moins de PV, ou non chargé en priorité ; jamais quelqu'un qui a déjà une charge si possible)
/// - Bouclier ≥ 7 ET a au moins une charge → attaquer le joueur avec le plus de PV
class AutoPlayResolver {
  /// [rng] : fonction retournant un index aléatoire dans [0, count[.
  /// Injectée pour permettre les tests déterministes.
  final int Function(int count) rng;

  const AutoPlayResolver({required this.rng});

  GameAction resolve(MatchState state, String actorUid) {
    final actor = state.playerByUid(actorUid);
    if (actor == null) throw StateError('Joueur actif introuvable.');

    final others = state.alivePlayers
        .where((p) => p.uid != actorUid)
        .toList();

    if (actor.shieldValue <= 6) {
      return ChangeShieldAction(targetUid: actorUid);
    }

    if (!actor.hasCharge) {
      // Charger le joueur le plus défavorisé
      final target = _pickChargeTarget(others);
      return ChargeAction(targetUid: target.uid);
    }

    // Attaquer le joueur avec le plus de PV (toutes les charges)
    final target = _pickAttackTarget(others);
    return AttackAction(
      targetUid: target.uid,
      chargesUsed: actor.charges.length,
    );
  }

  /// Cible à charger : préfère quelqu'un sans charge, sinon le moins de PV.
  /// Égalité → aléatoire.
  PlayerState _pickChargeTarget(List<PlayerState> others) {
    final uncharged = others.where((p) => !p.hasCharge).toList();
    final pool = uncharged.isNotEmpty ? uncharged : others;

    final minPv = pool.map((p) => p.totalPv).reduce((a, b) => a < b ? a : b);
    final candidates = pool.where((p) => p.totalPv == minPv).toList();

    return candidates[rng(candidates.length)];
  }

  /// Cible à attaquer : le joueur avec le plus de PV.
  /// Égalité → aléatoire.
  PlayerState _pickAttackTarget(List<PlayerState> others) {
    final maxPv = others.map((p) => p.totalPv).reduce((a, b) => a > b ? a : b);
    final candidates = others.where((p) => p.totalPv == maxPv).toList();

    return candidates[rng(candidates.length)];
  }
}

import '../models/card.dart';
import '../models/game_action.dart';
import '../models/match_state.dart';
import '../models/player_state.dart';
import 'damage_calculator.dart';
import 'pv_resolver.dart';
import 'win_condition_checker.dart';

/// Erreurs métier lors de la résolution d'un tour.
class TurnError implements Exception {
  final String message;
  const TurnError(this.message);

  @override
  String toString() => 'TurnError: $message';
}

/// Résout un tour complet.
/// Entrée : état courant + action annoncée + carte piochée.
/// Sortie : nouvel état (ou TurnError si action invalide).
class TurnResolver {
  final DamageCalculator _damageCalc = DamageCalculator();
  final PvResolver _pvResolver = PvResolver();
  final WinConditionChecker _winChecker = WinConditionChecker();

  MatchState resolve({
    required MatchState state,
    required GameAction action,
    required GameCard drawnCard,
    /// true si ce tour a été joué en auto-play
    bool isAutoPlay = false,
  }) {
    if (state.phase != MatchPhase.playing) {
      throw TurnError('La partie n\'est pas en phase playing.');
    }

    final activeUid = state.activePlayerUid;
    if (activeUid == null) throw TurnError('Aucun joueur actif.');

    final actor = state.playerByUid(activeUid);
    if (actor == null) throw TurnError('Joueur actif introuvable.');
    if (actor.isEliminated) throw TurnError('Le joueur actif est éliminé.');

    MatchState next;

    switch (action) {
      case ChangeShieldAction(:final targetUid):
        next = _resolveChangeShield(state, actor, drawnCard, targetUid);
      case AttackAction(:final targetUid, :final chargesUsed):
        next = _resolveAttack(state, actor, drawnCard, targetUid, chargesUsed);
      case ChargeAction(:final targetUid):
        next = _resolveCharge(state, actor, drawnCard, targetUid);
    }

    // Mise à jour du compteur auto-play
    next = _updateAutoPlayCounter(next, activeUid, isAutoPlay);

    // Vérifier condition de victoire
    final winner = _winChecker.check(next);
    if (winner != null) {
      return next.copyWith(
        phase: MatchPhase.finished,
        winnerUid: () => winner.uid,
        activePlayerUid: () => null,
      );
    }

    // Passer au joueur suivant
    return _advanceTurn(next);
  }

  // ---------------------------------------------------------------------------
  // Résolution des actions
  // ---------------------------------------------------------------------------

  MatchState _resolveChangeShield(
    MatchState state,
    PlayerState actor,
    GameCard drawnCard,
    String targetUid,
  ) {
    final target = state.playerByUid(targetUid);
    if (target == null || target.isEliminated) {
      throw TurnError('Cible introuvable ou éliminée.');
    }

    var discard = state.discardPile.toList();

    // L'ancien bouclier de la cible va en défausse
    if (target.shield != null) discard = [target.shield!, ...discard];

    final updatedTarget = target.copyWith(shield: () => drawnCard);
    final updatedPlayers = _replacePlayer(state.players, updatedTarget);

    return state.copyWith(players: updatedPlayers, discardPile: discard);
  }

  MatchState _resolveAttack(
    MatchState state,
    PlayerState actor,
    GameCard drawnCard,
    String targetUid,
    int chargesUsed,
  ) {
    final target = state.playerByUid(targetUid);
    if (target == null || target.isEliminated) {
      throw TurnError('Cible introuvable ou éliminée.');
    }
    if (chargesUsed < 0 || chargesUsed > actor.charges.length) {
      throw TurnError(
          'Nombre de charges invalide ($chargesUsed / ${actor.charges.length} disponibles).');
    }

    final usedCharges = actor.charges.take(chargesUsed).toList();
    final remainingActorCharges = actor.charges.skip(chargesUsed).toList();

    final result = _damageCalc.calculate(
      drawnCard: drawnCard,
      usedCharges: usedCharges,
      target: target,
    );

    var discard = state.discardPile.toList();

    // Les charges utilisées vont en défausse (qu'on perce ou non)
    discard = [...usedCharges, ...discard];

    PlayerState updatedTarget = target;
    PlayerState updatedActor = actor.copyWith(charges: remainingActorCharges);

    if (result.pierced) {
      final newPvTotal = target.totalPv - result.damage;

      if (newPvTotal <= 0) {
        // Joueur éliminé : toutes ses cartes vont en défausse
        discard = [
          ...target.pvCards,
          if (target.shield != null) target.shield!,
          ...target.charges,
          ...discard,
        ];
        updatedTarget = target.copyWith(pvCards: [], shield: () => null, charges: []);
      } else {
        // Mise à jour des PV
        final oldPvCards = target.pvCards;
        final pvResult = _pvResolver.resolve(
          newTotal: newPvTotal,
          discardPile: discard,
        );

        // Construire la nouvelle défausse :
        // charges utilisées (déjà dans discard) + charges cible + anciennes cartes PV + reste défausse
        discard = [
          ...target.charges,
          ...oldPvCards,
          ...pvResult.remainingDiscard,
        ];

        updatedTarget = target.copyWith(
          pvCards: pvResult.selectedCards,
          charges: [],
        );
      }
    }

    final updatedPlayers = _replacePlayer(
      _replacePlayer(state.players, updatedActor),
      updatedTarget,
    );

    return state.copyWith(players: updatedPlayers, discardPile: discard);
  }

  MatchState _resolveCharge(
    MatchState state,
    PlayerState actor,
    GameCard drawnCard,
    String targetUid,
  ) {
    final target = state.playerByUid(targetUid);
    if (target == null || target.isEliminated) {
      throw TurnError('Cible introuvable ou éliminée.');
    }

    final updatedTarget = target.copyWith(
      charges: [...target.charges, drawnCard],
    );
    final updatedPlayers = _replacePlayer(state.players, updatedTarget);

    return state.copyWith(players: updatedPlayers);
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Remplace un joueur dans la liste par uid.
  List<PlayerState> _replacePlayer(
      List<PlayerState> players, PlayerState updated) {
    return [
      for (final p in players) p.uid == updated.uid ? updated : p,
    ];
  }

  /// Avance au joueur suivant en vie (sens horaire par seat).
  MatchState _advanceTurn(MatchState state) {
    final alive = state.alivePlayers;
    if (alive.isEmpty) return state;

    final currentSeat = state.activePlayer?.seat ?? -1;

    // Trier les joueurs vivants par seat
    final sorted = [...alive]..sort((a, b) => a.seat.compareTo(b.seat));

    // Trouver le prochain seat > currentSeat, sinon reprendre au début
    final next = sorted.firstWhere(
      (p) => p.seat > currentSeat,
      orElse: () => sorted.first,
    );

    return state.copyWith(
      activePlayerUid: () => next.uid,
      turnNumber: state.turnNumber + 1,
    );
  }

  MatchState _updateAutoPlayCounter(
      MatchState state, String uid, bool isAutoPlay) {
    final player = state.playerByUid(uid);
    if (player == null) return state;

    final updated = player.copyWith(
      consecutiveAutoPlayTurns:
          isAutoPlay ? player.consecutiveAutoPlayTurns + 1 : 0,
    );
    return state.copyWith(players: _replacePlayer(state.players, updated));
  }

}

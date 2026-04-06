/// Actions possibles lors d'un tour.
/// Chaque action est annoncée avant de piocher (sauf en mode berserk).

sealed class GameAction {
  const GameAction();
}

/// Changer le bouclier d'un joueur (soi ou autre).
class ChangeShieldAction extends GameAction {
  final String targetUid;
  const ChangeShieldAction({required this.targetUid});
}

/// Attaquer un joueur avec la carte piochée + un nombre choisi de charges.
class AttackAction extends GameAction {
  final String targetUid;

  /// Nombre de charges à utiliser parmi celles de l'attaquant (0 = attaque simple).
  final int chargesUsed;

  const AttackAction({required this.targetUid, this.chargesUsed = 0});
}

/// Poser une charge sur un joueur (soi ou autre).
class ChargeAction extends GameAction {
  final String targetUid;
  const ChargeAction({required this.targetUid});
}

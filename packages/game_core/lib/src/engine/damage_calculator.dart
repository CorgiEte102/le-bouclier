import '../models/card.dart';
import '../models/player_state.dart';

/// Résultat d'un calcul d'attaque.
class AttackResult {
  /// L'attaque a-t-elle percé le bouclier ?
  final bool pierced;

  /// Dégâts infligés (0 si l'attaque est bloquée).
  final int damage;

  /// Valeur totale de l'attaque (carte piochée + charges utilisées).
  final int attackValue;

  /// Valeur du bouclier de la cible.
  final int shieldValue;

  const AttackResult({
    required this.pierced,
    required this.damage,
    required this.attackValue,
    required this.shieldValue,
  });
}

/// Calcule le résultat d'une attaque.
class DamageCalculator {
  /// [drawnCard] : carte piochée par l'attaquant.
  /// [usedCharges] : charges de l'attaquant utilisées dans cette attaque.
  /// [target] : joueur ciblé.
  AttackResult calculate({
    required GameCard drawnCard,
    required List<GameCard> usedCharges,
    required PlayerState target,
  }) {
    final attackValue =
        drawnCard.value + usedCharges.fold<int>(0, (s, c) => s + c.value);
    final shieldValue = target.shieldValue;

    if (attackValue > shieldValue) {
      return AttackResult(
        pierced: true,
        damage: attackValue - shieldValue,
        attackValue: attackValue,
        shieldValue: shieldValue,
      );
    }

    return AttackResult(
      pierced: false,
      damage: 0,
      attackValue: attackValue,
      shieldValue: shieldValue,
    );
  }
}

import '../models/card.dart';

/// Résout la mise à jour des cartes PV après des dégâts.
///
/// Règle : trouver le minimum de cartes dans la défausse dont la somme
/// égale EXACTEMENT le nouveau total de PV.
/// Si impossible : prendre le maximum atteignable sans dépasser ce total.
class PvResolver {
  /// [newTotal] : nouveau total de PV à représenter.
  /// [discardPile] : pile de défausse disponible (ordre préservé).
  ///
  /// Retourne :
  /// - [selectedCards] : cartes à utiliser comme nouvelles cartes PV.
  /// - [remainingDiscard] : pile de défausse après retrait des cartes sélectionnées.
  PvResolutionResult resolve({
    required int newTotal,
    required List<GameCard> discardPile,
  }) {
    assert(newTotal > 0, 'newTotal doit être > 0 (sinon le joueur est éliminé)');

    // Priorité 1 : combinaison exacte avec le minimum de cartes.
    final exact = _findMinCards(newTotal, discardPile, exact: true);
    if (exact != null) {
      final remaining = _removeCards(discardPile, exact);
      return PvResolutionResult(selectedCards: exact, remainingDiscard: remaining);
    }

    // Priorité 2 : maximum atteignable sans dépasser newTotal.
    final best = _findMaxBelow(newTotal, discardPile);
    if (best != null) {
      final remaining = _removeCards(discardPile, best);
      return PvResolutionResult(selectedCards: best, remainingDiscard: remaining);
    }

    // Défausse vide ou toutes les cartes dépassent newTotal seules.
    return PvResolutionResult(selectedCards: [], remainingDiscard: discardPile);
  }

  /// Cherche la combinaison avec le minimum de cartes pour atteindre [target].
  /// Utilise BFS par nombre de cartes croissant (1, 2, 3...).
  List<GameCard>? _findMinCards(
    int target,
    List<GameCard> available, {
    required bool exact,
  }) {
    final cards = available.toList();

    // Essai à 1 carte
    for (int i = 0; i < cards.length; i++) {
      if (cards[i].value == target) return [cards[i]];
    }

    // Essai à 2 cartes
    for (int i = 0; i < cards.length; i++) {
      for (int j = i + 1; j < cards.length; j++) {
        if (cards[i].value + cards[j].value == target) {
          return [cards[i], cards[j]];
        }
      }
    }

    // Essai à 3 cartes (max 3 slots PV)
    for (int i = 0; i < cards.length; i++) {
      for (int j = i + 1; j < cards.length; j++) {
        for (int k = j + 1; k < cards.length; k++) {
          if (cards[i].value + cards[j].value + cards[k].value == target) {
            return [cards[i], cards[j], cards[k]];
          }
        }
      }
    }

    return null;
  }

  /// Trouve la combinaison (1-3 cartes) dont la somme est maximale sans dépasser [target].
  List<GameCard>? _findMaxBelow(int target, List<GameCard> available) {
    final cards = available.toList();
    List<GameCard>? best;
    int bestSum = 0;

    void consider(List<GameCard> combo) {
      final sum = combo.fold(0, (s, c) => s + c.value);
      if (sum <= target && sum > bestSum) {
        bestSum = sum;
        best = List.of(combo);
      }
    }

    for (int i = 0; i < cards.length; i++) {
      consider([cards[i]]);
      for (int j = i + 1; j < cards.length; j++) {
        consider([cards[i], cards[j]]);
        for (int k = j + 1; k < cards.length; k++) {
          consider([cards[i], cards[j], cards[k]]);
        }
      }
    }

    return best;
  }

  List<GameCard> _removeCards(List<GameCard> pile, List<GameCard> toRemove) {
    final result = pile.toList();
    for (final card in toRemove) {
      result.remove(card);
    }
    return result;
  }
}

class PvResolutionResult {
  final List<GameCard> selectedCards;
  final List<GameCard> remainingDiscard;

  const PvResolutionResult({
    required this.selectedCards,
    required this.remainingDiscard,
  });

  int get totalPv => selectedCards.fold(0, (s, c) => s + c.value);
}

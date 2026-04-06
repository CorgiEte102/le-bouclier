/// Représente une carte du jeu de 52 cartes standard.
/// A=1, 2-10 valeur nominale, J=11, D=12, R=13.

enum Suit { coeur, carreau, trefle, pique }

class GameCard {
  final int value; // 1 à 13
  final Suit suit;

  const GameCard({required this.value, required this.suit});

  /// Valeur affichée (A, 2-10, J, D, R)
  String get label {
    switch (value) {
      case 1:
        return 'A';
      case 11:
        return 'J';
      case 12:
        return 'D';
      case 13:
        return 'R';
      default:
        return '$value';
    }
  }

  @override
  String toString() => '$label${suit.name[0].toUpperCase()}';

  @override
  bool operator ==(Object other) =>
      other is GameCard && other.value == value && other.suit == suit;

  @override
  int get hashCode => Object.hash(value, suit);
}

/// Génère un deck standard de 52 cartes.
List<GameCard> buildStandardDeck() {
  return [
    for (final suit in Suit.values)
      for (int v = 1; v <= 13; v++) GameCard(value: v, suit: suit),
  ];
}

import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  final resolver = PvResolver();

  GameCard c(int v) => GameCard(value: v, suit: Suit.coeur);

  group('PvResolver — correspondance exacte', () {
    test('1 carte exacte', () {
      final result = resolver.resolve(
        newTotal: 6,
        discardPile: [c(2), c(6), c(8)],
      );
      expect(result.totalPv, 6);
      expect(result.selectedCards.length, 1);
    });

    test('2 cartes exactes (minimum)', () {
      // 2+4=6, pas de carte 6 dispo
      final result = resolver.resolve(
        newTotal: 6,
        discardPile: [c(2), c(4), c(3), c(3)],
      );
      expect(result.totalPv, 6);
      expect(result.selectedCards.length, 2);
    });

    test('3 cartes exactes', () {
      final result = resolver.resolve(
        newTotal: 6,
        discardPile: [c(1), c(2), c(3)],
      );
      expect(result.totalPv, 6);
      expect(result.selectedCards.length, 3);
    });

    test('cas de l\'exemple du doc : 15 PV → 6 PV (pioche 2+4)', () {
      // Défausse contient un 2 et un 4 parmi d'autres
      final result = resolver.resolve(
        newTotal: 6,
        discardPile: [c(13), c(2), c(4), c(7)],
      );
      expect(result.totalPv, 6);
      expect(result.selectedCards.length, 2);
    });
  });

  group('PvResolver — fallback maximum', () {
    test('impossible exact → prend le maximum disponible sans dépasser', () {
      // On veut 6, mais on n'a que des 7, 8, 9 → impossible
      // On cherche le max ≤ 6 → impossible avec ces cartes
      final result = resolver.resolve(
        newTotal: 6,
        discardPile: [c(7), c(8)],
      );
      expect(result.selectedCards, isEmpty);
      expect(result.totalPv, 0);
    });

    test('fallback à 5 si 6 impossible', () {
      final result = resolver.resolve(
        newTotal: 6,
        discardPile: [c(3), c(2)], // 3+2=5, pas de 6 ni combo=6
      );
      expect(result.totalPv, 5);
    });
  });

  group('PvResolver — défausse vide', () {
    test('retourne vide si défausse vide', () {
      final result = resolver.resolve(newTotal: 5, discardPile: []);
      expect(result.selectedCards, isEmpty);
    });
  });

  group('PvResolver — la défausse restante est correcte', () {
    test('les cartes utilisées sont retirées de la défausse', () {
      final result = resolver.resolve(
        newTotal: 6,
        discardPile: [c(2), c(4), c(8)],
      );
      expect(result.remainingDiscard.length, 1);
      expect(result.remainingDiscard.first.value, 8);
    });
  });
}

import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  group('GameCard', () {
    test('valeurs correctes', () {
      expect(GameCard(value: 1, suit: Suit.coeur).label, 'A');
      expect(GameCard(value: 11, suit: Suit.pique).label, 'J');
      expect(GameCard(value: 12, suit: Suit.carreau).label, 'D');
      expect(GameCard(value: 13, suit: Suit.trefle).label, 'R');
      expect(GameCard(value: 7, suit: Suit.coeur).label, '7');
    });

    test('deck standard contient 52 cartes', () {
      final deck = buildStandardDeck();
      expect(deck.length, 52);
    });

    test('deck contient 4 as', () {
      final deck = buildStandardDeck();
      expect(deck.where((c) => c.value == 1).length, 4);
    });

    test('deck contient 4 rois', () {
      final deck = buildStandardDeck();
      expect(deck.where((c) => c.value == 13).length, 4);
    });
  });
}

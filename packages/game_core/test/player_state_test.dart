import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  GameCard c(int v) => GameCard(value: v, suit: Suit.coeur);

  PlayerState makePlayer({
    required List<int> pvValues,
    int shield = 5,
    List<int> charges = const [],
  }) {
    return PlayerState(
      uid: 'p1',
      nickname: 'Test',
      seat: 0,
      pvCards: pvValues.map(c).toList(),
      shield: c(shield),
      charges: charges.map(c).toList(),
    );
  }

  group('PlayerState — totalPv', () {
    test('somme correcte', () {
      expect(makePlayer(pvValues: [2, 13]).totalPv, 15);
    });

    test('un seul as = 1 PV', () {
      expect(makePlayer(pvValues: [1]).totalPv, 1);
    });
  });

  group('PlayerState — berserk', () {
    test('berserk si totalPv == 2', () {
      expect(makePlayer(pvValues: [1, 1]).isBerserk, isTrue);
    });

    test('berserk si totalPv == 1', () {
      expect(makePlayer(pvValues: [1]).isBerserk, isTrue);
    });

    test('pas berserk si totalPv == 3', () {
      expect(makePlayer(pvValues: [3]).isBerserk, isFalse);
    });

    test('deux as = berserk', () {
      // Cas mentionné explicitement dans les règles
      expect(makePlayer(pvValues: [1, 1]).isBerserk, isTrue);
    });
  });

  group('PlayerState — isEliminated', () {
    test('éliminé si pvCards vide', () {
      expect(makePlayer(pvValues: []).isEliminated, isTrue);
    });
  });

  group('PlayerState — shieldValue', () {
    test('valeur correcte', () {
      expect(makePlayer(pvValues: [5], shield: 7).shieldValue, 7);
    });

    test('0 si pas de bouclier', () {
      final p = PlayerState(
        uid: 'p',
        nickname: 'T',
        seat: 0,
        pvCards: [c(5)],
        shield: null,
        charges: [],
      );
      expect(p.shieldValue, 0);
    });
  });

  group('PlayerState — charges', () {
    test('hasCharge si au moins une charge', () {
      expect(makePlayer(pvValues: [5], charges: [3]).hasCharge, isTrue);
    });

    test('totalChargeValue correct', () {
      expect(makePlayer(pvValues: [5], charges: [3, 4]).totalChargeValue, 7);
    });
  });
}

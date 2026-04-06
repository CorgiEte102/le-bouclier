import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  final calc = DamageCalculator();

  GameCard c(int v) => GameCard(value: v, suit: Suit.coeur);

  PlayerState player({required int shield, int pv1 = 10, int pv2 = 3}) {
    return PlayerState(
      uid: 'p1',
      nickname: 'Test',
      seat: 0,
      pvCards: [c(pv1), c(pv2)],
      shield: c(shield),
      charges: [],
    );
  }

  group('DamageCalculator — attaque simple', () {
    test('attaque > bouclier → perce', () {
      // Dame (12) + As (1) = 13 > bouclier 4 → dégâts = 9
      final result = calc.calculate(
        drawnCard: c(12),
        usedCharges: [c(1)],
        target: player(shield: 4),
      );
      expect(result.pierced, isTrue);
      expect(result.damage, 9);
      expect(result.attackValue, 13);
    });

    test('attaque == bouclier → bloquée', () {
      final result = calc.calculate(
        drawnCard: c(7),
        usedCharges: [],
        target: player(shield: 7),
      );
      expect(result.pierced, isFalse);
      expect(result.damage, 0);
    });

    test('attaque < bouclier → bloquée', () {
      final result = calc.calculate(
        drawnCard: c(3),
        usedCharges: [],
        target: player(shield: 7),
      );
      expect(result.pierced, isFalse);
      expect(result.damage, 0);
    });

    test('plusieurs charges cumulées', () {
      // 5 + 3 + 4 = 12 > 7 → dégâts = 5
      final result = calc.calculate(
        drawnCard: c(5),
        usedCharges: [c(3), c(4)],
        target: player(shield: 7),
      );
      expect(result.pierced, isTrue);
      expect(result.damage, 5);
      expect(result.attackValue, 12);
    });

    test('as vaut 1', () {
      final result = calc.calculate(
        drawnCard: c(1),
        usedCharges: [],
        target: player(shield: 2),
      );
      expect(result.pierced, isFalse);
      expect(result.attackValue, 1);
    });
  });
}

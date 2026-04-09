import 'package:game_core/game_core.dart';
import 'package:game_models/game_models.dart';
import 'package:test/test.dart';

void main() {
  test('round-trips match state through json dto', () {
    final engine = RuleEngine(seed: 42);
    final match = engine.createMatch(
      players: const [
        (uid: 'p1', nickname: 'Alice'),
        (uid: 'p2', nickname: 'Bob'),
      ],
      shuffledDeck: buildStandardDeck(),
    );

    final dto = MatchStateDto.fromDomain(match);
    final decoded = MatchStateDto.fromJson(dto.toJson()).toDomain();

    expect(decoded.phase, match.phase);
    expect(decoded.players.length, match.players.length);
    expect(decoded.deck.length, match.deck.length);
    expect(decoded.discardPile.length, match.discardPile.length);
    expect(decoded.turnNumber, match.turnNumber);
  });

  test('round-trips game action through json dto', () {
    final dto = GameActionDto.fromDomain(
      AttackAction(targetUid: 'target', chargesUsed: 2),
    );

    final decoded = GameActionDto.fromJson(dto.toJson()).toDomain();

    expect(decoded, isA<AttackAction>());
    expect((decoded as AttackAction).targetUid, 'target');
    expect(decoded.chargesUsed, 2);
  });
}

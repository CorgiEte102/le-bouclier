import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  // rng déterministe : toujours prend le premier
  final resolver = AutoPlayResolver(rng: (_) => 0);

  GameCard c(int v) => GameCard(value: v, suit: Suit.coeur);

  PlayerState makePlayer({
    required String uid,
    required int seat,
    required int shield,
    required List<int> pvValues,
    List<int> charges = const [],
  }) {
    return PlayerState(
      uid: uid,
      nickname: uid,
      seat: seat,
      pvCards: pvValues.map(c).toList(),
      shield: c(shield),
      charges: charges.map(c).toList(),
    );
  }

  MatchState makeState(List<PlayerState> players, String activeUid) {
    return MatchState(
      phase: MatchPhase.playing,
      players: players,
      deck: [],
      discardPile: [],
      activePlayerUid: activeUid,
      turnNumber: 1,
    );
  }

  group('AutoPlayResolver — bouclier ≤ 6', () {
    test('change son propre bouclier', () {
      final actor = makePlayer(uid: 'a', seat: 0, shield: 6, pvValues: [10]);
      final other = makePlayer(uid: 'b', seat: 1, shield: 8, pvValues: [8]);
      final state = makeState([actor, other], 'a');

      final action = resolver.resolve(state, 'a');
      expect(action, isA<ChangeShieldAction>());
      expect((action as ChangeShieldAction).targetUid, 'a');
    });
  });

  group('AutoPlayResolver — bouclier ≥ 7, pas de charge', () {
    test('charge le joueur sans charge le moins de PV', () {
      final actor = makePlayer(uid: 'a', seat: 0, shield: 7, pvValues: [10]);
      final b = makePlayer(uid: 'b', seat: 1, shield: 8, pvValues: [5]);
      final c2 = makePlayer(uid: 'c', seat: 2, shield: 8, pvValues: [3]);
      final state = makeState([actor, b, c2], 'a');

      final action = resolver.resolve(state, 'a');
      expect(action, isA<ChargeAction>());
      expect((action as ChargeAction).targetUid, 'c');
    });

    test('préfère charger quelqu\'un sans charge', () {
      final actor = makePlayer(uid: 'a', seat: 0, shield: 7, pvValues: [10]);
      final b = makePlayer(
          uid: 'b', seat: 1, shield: 8, pvValues: [3], charges: [5]);
      final c2 = makePlayer(uid: 'c', seat: 2, shield: 8, pvValues: [5]);
      final state = makeState([actor, b, c2], 'a');

      final action = resolver.resolve(state, 'a');
      expect(action, isA<ChargeAction>());
      // c n'a pas de charge, même si b a moins de PV
      expect((action as ChargeAction).targetUid, 'c');
    });
  });

  group('AutoPlayResolver — bouclier ≥ 7, avec charge', () {
    test('attaque le joueur avec le plus de PV', () {
      final actor = makePlayer(
          uid: 'a', seat: 0, shield: 7, pvValues: [10], charges: [6]);
      final b = makePlayer(uid: 'b', seat: 1, shield: 8, pvValues: [5]);
      final c2 = makePlayer(uid: 'c', seat: 2, shield: 8, pvValues: [12]);
      final state = makeState([actor, b, c2], 'a');

      final action = resolver.resolve(state, 'a');
      expect(action, isA<AttackAction>());
      expect((action as AttackAction).targetUid, 'c');
    });

    test('utilise toutes les charges', () {
      final actor = makePlayer(
          uid: 'a', seat: 0, shield: 7, pvValues: [10], charges: [3, 5]);
      final b = makePlayer(uid: 'b', seat: 1, shield: 8, pvValues: [8]);
      final state = makeState([actor, b], 'a');

      final action = resolver.resolve(state, 'a');
      expect(action, isA<AttackAction>());
      expect((action as AttackAction).chargesUsed, 2);
    });
  });
}

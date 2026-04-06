import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  GameCard c(int value, [Suit suit = Suit.coeur]) =>
      GameCard(value: value, suit: suit);

  List<GameCard> deck52() => buildStandardDeck();

  final players = [
    (uid: 'alice', nickname: 'Alice'),
    (uid: 'bob', nickname: 'Bob'),
  ];

  group('RuleEngine createMatch', () {
    test('starts in voting phase with no active player', () {
      final engine = RuleEngine(seed: 42);
      final state =
          engine.createMatch(players: players, shuffledDeck: deck52());

      expect(state.phase, MatchPhase.voting);
      expect(state.activePlayerUid, isNull);
      expect(state.voteState?.votes, isEmpty);
    });
  });

  group('RuleEngine voting', () {
    MatchState freshMatch() {
      return RuleEngine(seed: 42).createMatch(
        players: players,
        shuffledDeck: deck52(),
      );
    }

    test('records a vote correctly', () {
      var state = freshMatch();
      state = RuleEngine(seed: 42).registerVote(state, 'alice', 'bob');
      expect(state.voteState!.votes['alice'], 'bob');
    });

    test('rejects self vote', () {
      final state = freshMatch();
      expect(
        () => RuleEngine(seed: 42).registerVote(state, 'alice', 'alice'),
        throwsA(isA<TurnError>()),
      );
    });

    test('resolveVotes starts setup with chosen first player', () {
      final engine = RuleEngine(seed: 42);
      var state = freshMatch();
      state = engine.registerVote(state, 'alice', 'bob');
      state = engine.registerVote(state, 'bob', 'alice');
      state = engine.resolveVotes(state, randomFallback: 'alice');

      expect(state.phase, MatchPhase.setup);
      expect(state.activePlayerUid, 'alice');
      expect(state.turnNumber, 0);
    });
  });

  group('RuleEngine setup', () {
    MatchState setupStarted({String firstUid = 'alice'}) {
      final engine = RuleEngine(seed: 42);
      var state = engine.createMatch(players: players, shuffledDeck: deck52());
      state = engine.registerVote(state, 'alice', 'bob');
      state = engine.registerVote(state, 'bob', 'alice');
      return engine.resolveVotes(state, randomFallback: firstUid);
    }

    test('allows placing a PV before the shield', () {
      final engine = RuleEngine(seed: 42);
      var state = setupStarted();

      state = state.copyWith(deck: [c(9), ...state.deck]);
      final drawn = state.deck.first;
      state = state.copyWith(deck: state.deck.skip(1).toList());
      state = engine.placeSetupCard(
        state: state,
        playerUid: 'alice',
        drawnCard: drawn,
        placement: SetupPlacement.pv,
      );

      final player = state.playerByUid('alice')!;
      expect(player.shield, isNull);
      expect(player.pvCards.length, 1);
      expect(player.pvCards.first.value, 9);
    });

    test('drawSetupCard still auto-places when needed', () {
      final engine = RuleEngine(seed: 42);
      var state = setupStarted();
      state = engine.drawSetupCard(state, 'alice');

      final player = state.playerByUid('alice')!;
      expect(player.shield, isNotNull);
    });

    test('full setup enters playing and returns to first player', () {
      final engine = RuleEngine(seed: 42);
      var state = setupStarted(firstUid: 'bob');

      for (int i = 0; i < 8; i++) {
        state = engine.drawSetupCard(state, state.activePlayerUid!);
      }

      expect(state.phase, MatchPhase.playing);
      expect(state.activePlayerUid, 'bob');
      expect(state.turnNumber, 1);
    });
  });

  group('RuleEngine gameplay', () {
    MatchState readyToPlay() {
      final engine = RuleEngine(seed: 42);
      var state = engine.createMatch(players: players, shuffledDeck: deck52());
      state = engine.registerVote(state, 'alice', 'bob');
      state = engine.registerVote(state, 'bob', 'alice');
      state = engine.resolveVotes(state, randomFallback: 'alice');
      for (int i = 0; i < 8; i++) {
        state = engine.drawSetupCard(state, state.activePlayerUid!);
      }
      return state;
    }

    test('validateAction rejects an action out of turn', () {
      final state = readyToPlay();
      final notActive = state.players.firstWhere(
        (player) => player.uid != state.activePlayerUid,
      );
      final error = RuleEngine(seed: 42).validateAction(
        state,
        notActive.uid,
        ChangeShieldAction(targetUid: notActive.uid),
      );
      expect(error, isNotNull);
    });

    test('change shield updates the target shield', () {
      final engine = RuleEngine(seed: 42);
      var state = readyToPlay();
      final activeUid = state.activePlayerUid!;

      state = engine.resolveTurn(
        state: state,
        action: ChangeShieldAction(targetUid: activeUid),
        drawnCard: c(9),
      );

      expect(state.playerByUid(activeUid)!.shield?.value, 9);
    });

    test('charge adds a charge to the target', () {
      final engine = RuleEngine(seed: 42);
      var state = readyToPlay();
      final activeUid = state.activePlayerUid!;
      final targetUid =
          state.players.firstWhere((player) => player.uid != activeUid).uid;

      state = engine.resolveTurn(
        state: state,
        action: ChargeAction(targetUid: targetUid),
        drawnCard: c(5),
      );

      final target = state.playerByUid(targetUid)!;
      expect(target.charges.length, 1);
      expect(target.charges.first.value, 5);
    });

    test('piercing attack reduces target PV', () {
      final engine = RuleEngine(seed: 42);
      var state = readyToPlay();
      final activeUid = state.activePlayerUid!;
      final target =
          state.players.firstWhere((player) => player.uid != activeUid);

      final weakTarget = target.copyWith(shield: () => c(1));
      state = state.copyWith(
        players: [
          for (final player in state.players)
            player.uid == weakTarget.uid ? weakTarget : player,
        ],
      );

      final pvBefore = weakTarget.totalPv;
      state = engine.resolveTurn(
        state: state,
        action: AttackAction(targetUid: target.uid),
        drawnCard: c(13),
      );

      final updatedTarget = state.playerByUid(target.uid);
      if (updatedTarget == null) {
        expect(pvBefore - 12 <= 0, isTrue);
      } else {
        expect(updatedTarget.totalPv, lessThan(pvBefore));
      }
    });

    test('auto-play increments the inactivity counter', () {
      final engine = RuleEngine(seed: 42);
      var state = readyToPlay();
      state = engine.resolveAutoPlay(state, c(6));
      final player = state.players.firstWhere(
        (candidate) => candidate.consecutiveAutoPlayTurns > 0,
      );
      expect(player.consecutiveAutoPlayTurns, 1);
    });

    test('kick after two auto-play turns', () {
      final engine = RuleEngine(seed: 42);
      var state = readyToPlay();
      final activeUid = state.activePlayerUid!;

      state = engine.resolveAutoPlay(state, c(6));
      final otherUid =
          state.players.firstWhere((player) => player.uid != activeUid).uid;
      if (state.activePlayerUid == otherUid) {
        state = engine.resolveTurn(
          state: state,
          action: ChangeShieldAction(targetUid: otherUid),
          drawnCard: c(3),
        );
      }
      state = engine.resolveAutoPlay(state, c(6));

      expect(engine.shouldKick(state, activeUid), isTrue);
    });

    test('drawCard remelange la defausse quand la pioche est vide', () {
      final engine = RuleEngine(seed: 42);
      final state = MatchState(
        phase: MatchPhase.playing,
        players: const [],
        deck: const [],
        discardPile: [c(4), c(9, Suit.pique)],
        activePlayerUid: null,
        turnNumber: 1,
      );

      final draw = engine.drawCard(state);
      final remainingValues = [
        draw.card.value,
        ...draw.state.deck.map((card) => card.value)
      ]..sort();

      expect(draw.state.discardPile, isEmpty);
      expect(draw.state.deck.length, 1);
      expect(remainingValues, [4, 9]);
    });
  });

  group('RuleEngine victory', () {
    test('finishes the match when only one player remains', () {
      final engine = RuleEngine(seed: 42);
      var state = engine.createMatch(players: players, shuffledDeck: deck52());
      state = engine.registerVote(state, 'alice', 'bob');
      state = engine.registerVote(state, 'bob', 'alice');
      state = engine.resolveVotes(state, randomFallback: 'alice');
      for (int i = 0; i < 8; i++) {
        state = engine.drawSetupCard(state, state.activePlayerUid!);
      }

      state = engine.kickPlayer(state, 'bob');

      expect(state.phase, MatchPhase.finished);
      expect(state.winnerUid, 'alice');
    });
  });
}

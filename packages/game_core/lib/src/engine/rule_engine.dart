import 'dart:math';

import '../models/card.dart';
import '../models/game_action.dart';
import '../models/match_state.dart';
import '../models/player_state.dart';
import 'auto_play_resolver.dart';
import 'turn_resolver.dart';

class RuleEngine {
  final TurnResolver _turnResolver = TurnResolver();
  late final AutoPlayResolver _autoPlayResolver;
  late final Random _random;

  RuleEngine({int? seed}) {
    _random = seed != null ? Random(seed) : Random();
    _autoPlayResolver = AutoPlayResolver(
      rng: (count) => _random.nextInt(count),
    );
  }

  MatchState createMatch({
    required List<({String uid, String nickname})> players,
    required List<GameCard> shuffledDeck,
  }) {
    assert(players.length >= 2 && players.length <= 8);
    assert(shuffledDeck.length == 52);

    final playerStates = [
      for (int i = 0; i < players.length; i++)
        PlayerState(
          uid: players[i].uid,
          nickname: players[i].nickname,
          seat: i,
          pvCards: [],
          shield: null,
          charges: [],
        ),
    ];

    return MatchState(
      phase: MatchPhase.voting,
      players: playerStates,
      deck: shuffledDeck,
      discardPile: [],
      activePlayerUid: null,
      turnNumber: 0,
      voteState: const VoteState(votes: {}),
      setupCompletedUids: {},
    );
  }

  MatchState drawSetupCard(MatchState state, String playerUid) {
    if (state.phase != MatchPhase.setup) {
      throw TurnError('Pas en phase setup.');
    }

    final player = state.playerByUid(playerUid);
    if (player == null) throw TurnError('Joueur introuvable.');
    if (state.activePlayerUid != playerUid) {
      throw TurnError('Ce n\'est pas au tour de ce joueur pour le setup.');
    }

    final filledSlots = (player.shield != null ? 1 : 0) + player.pvCards.length;
    if (filledSlots >= 4) {
      throw TurnError('Joueur $playerUid a deja toutes ses cartes.');
    }

    final draw = drawCard(state);
    final placement =
        player.shield == null ? SetupPlacement.shield : SetupPlacement.pv;

    return placeSetupCard(
      state: draw.state,
      playerUid: playerUid,
      drawnCard: draw.card,
      placement: placement,
    );
  }

  ({MatchState state, GameCard card}) drawCard(MatchState state) {
    final replenished = _replenishDeckIfNeeded(state);
    final deck = replenished.deck.toList();
    if (deck.isEmpty) {
      throw TurnError('Deck vide.');
    }

    final card = deck.removeAt(0);
    return (
      state: replenished.copyWith(deck: deck),
      card: card,
    );
  }

  MatchState placeSetupCard({
    required MatchState state,
    required String playerUid,
    required GameCard drawnCard,
    required SetupPlacement placement,
  }) {
    if (state.phase != MatchPhase.setup) {
      throw TurnError('Pas en phase setup.');
    }

    final player = state.playerByUid(playerUid);
    if (player == null) throw TurnError('Joueur introuvable.');
    if (state.activePlayerUid != playerUid) {
      throw TurnError('Ce n\'est pas au tour de ce joueur pour le setup.');
    }

    final filledSlots = (player.shield != null ? 1 : 0) + player.pvCards.length;
    if (filledSlots >= 4) {
      throw TurnError('Joueur $playerUid a deja toutes ses cartes.');
    }

    final updated = switch (placement) {
      SetupPlacement.shield when player.shield == null =>
        player.copyWith(shield: () => drawnCard),
      SetupPlacement.shield => throw TurnError('Le bouclier est deja rempli.'),
      SetupPlacement.pv when player.pvCards.length < 3 =>
        player.copyWith(pvCards: [...player.pvCards, drawnCard]),
      SetupPlacement.pv =>
        throw TurnError('Tous les emplacements PV sont remplis.'),
    };

    final filledNow = (updated.shield != null ? 1 : 0) + updated.pvCards.length;
    final isComplete = filledNow >= 4;
    final newCompleted = isComplete
        ? {...state.setupCompletedUids, playerUid}
        : state.setupCompletedUids;

    final updatedPlayers = _replacePlayer(state.players, updated);
    var newState = state.copyWith(
      players: updatedPlayers,
      setupCompletedUids: newCompleted,
    );

    if (newCompleted.length == state.players.length) {
      newState = newState.copyWith(
        phase: MatchPhase.playing,
        activePlayerUid: () => _nextSeatUid(updatedPlayers, updated.seat),
        turnNumber: 1,
      );
    } else {
      newState = _advanceSetupTurn(newState);
    }

    return newState;
  }

  MatchState registerVote(MatchState state, String voterUid, String targetUid) {
    if (state.phase != MatchPhase.voting) {
      throw TurnError('Pas en phase voting.');
    }
    if (voterUid == targetUid) {
      throw TurnError('On ne peut pas voter pour soi-meme.');
    }
    if (state.playerByUid(voterUid) == null) {
      throw TurnError('Votant introuvable.');
    }
    if (state.playerByUid(targetUid) == null) {
      throw TurnError('Cible de vote introuvable.');
    }

    final newVoteState = state.voteState!.withVote(voterUid, targetUid);
    return state.copyWith(voteState: () => newVoteState);
  }

  MatchState resolveVotes(MatchState state, {String? randomFallback}) {
    if (state.phase != MatchPhase.voting) {
      throw TurnError('Pas en phase voting.');
    }

    final votes = state.voteState?.votes ?? {};
    final players = state.players;

    final counts = <String, int>{};
    for (final uid in votes.values) {
      counts[uid] = (counts[uid] ?? 0) + 1;
    }

    String firstUid;
    if (counts.isEmpty) {
      firstUid = randomFallback ?? players.first.uid;
    } else {
      final maxVotes = counts.values.reduce((a, b) => a > b ? a : b);
      final winners = counts.entries
          .where((entry) => entry.value == maxVotes)
          .map((entry) => entry.key)
          .toList();
      firstUid = winners.length == 1
          ? winners.first
          : (randomFallback ?? winners.first);
    }

    return state.copyWith(
      phase: MatchPhase.setup,
      activePlayerUid: () => firstUid,
      voteState: () => null,
      setupCompletedUids: {},
      turnNumber: 0,
    );
  }

  String? validateAction(MatchState state, String actorUid, GameAction action) {
    if (state.phase != MatchPhase.playing) return 'Partie non en cours.';
    if (state.activePlayerUid != actorUid) return 'Ce n\'est pas ton tour.';

    final actor = state.playerByUid(actorUid);
    if (actor == null || actor.isEliminated) return 'Joueur invalide.';

    switch (action) {
      case AttackAction(:final targetUid, :final chargesUsed):
        if (targetUid == actorUid)
          return 'On ne peut pas s\'attaquer soi-meme.';
        final target = state.playerByUid(targetUid);
        if (target == null || target.isEliminated) return 'Cible invalide.';
        if (chargesUsed < 0 || chargesUsed > actor.charges.length) {
          return 'Nombre de charges invalide.';
        }
      case ChangeShieldAction(:final targetUid):
        final target = state.playerByUid(targetUid);
        if (target == null || target.isEliminated) return 'Cible invalide.';
      case ChargeAction(:final targetUid):
        final target = state.playerByUid(targetUid);
        if (target == null || target.isEliminated) return 'Cible invalide.';
    }

    return null;
  }

  MatchState resolveTurn({
    required MatchState state,
    required GameAction action,
    required GameCard drawnCard,
    bool isAutoPlay = false,
  }) {
    return _turnResolver.resolve(
      state: state,
      action: action,
      drawnCard: drawnCard,
      isAutoPlay: isAutoPlay,
    );
  }

  MatchState resolveAutoPlay(MatchState state, GameCard drawnCard) {
    final uid = state.activePlayerUid;
    if (uid == null) throw TurnError('Aucun joueur actif.');

    final action = _autoPlayResolver.resolve(state, uid);
    return resolveTurn(
      state: state,
      action: action,
      drawnCard: drawnCard,
      isAutoPlay: true,
    );
  }

  bool shouldKick(MatchState state, String uid) {
    final player = state.playerByUid(uid);
    return player != null && player.consecutiveAutoPlayTurns >= 2;
  }

  MatchState kickPlayer(MatchState state, String uid) {
    final player = state.playerByUid(uid);
    if (player == null) return state;

    var discard = state.discardPile.toList();
    discard = [
      ...player.pvCards,
      if (player.shield != null) player.shield!,
      ...player.charges,
      ...discard,
    ];

    final updated = player.copyWith(
      pvCards: [],
      shield: () => null,
      charges: [],
    );
    var newState = state.copyWith(
      players: _replacePlayer(state.players, updated),
      discardPile: discard,
    );

    final alive = newState.alivePlayers;
    if (alive.length == 1) {
      return newState.copyWith(
        phase: MatchPhase.finished,
        winnerUid: () => alive.first.uid,
        activePlayerUid: () => null,
      );
    }

    if (state.activePlayerUid == uid) {
      newState = _advancePlayTurn(newState);
    }

    return newState;
  }

  List<PlayerState> _replacePlayer(
    List<PlayerState> players,
    PlayerState updated,
  ) {
    return [
      for (final player in players) player.uid == updated.uid ? updated : player
    ];
  }

  MatchState _advanceSetupTurn(MatchState state) {
    final players = state.players;
    final currentSeat = state.activePlayer?.seat ?? -1;
    return state.copyWith(
      activePlayerUid: () => _nextSeatUid(players, currentSeat),
    );
  }

  MatchState _advancePlayTurn(MatchState state) {
    final alive = state.alivePlayers;
    if (alive.isEmpty) return state;
    final currentSeat = state.activePlayer?.seat ?? -1;
    return state.copyWith(
      activePlayerUid: () => _nextSeatUid(alive, currentSeat),
      turnNumber: state.turnNumber + 1,
    );
  }

  String _nextSeatUid(List<PlayerState> players, int currentSeat) {
    final sorted = [...players]..sort((a, b) => a.seat.compareTo(b.seat));
    final next = sorted.firstWhere(
      (player) => player.seat > currentSeat,
      orElse: () => sorted.first,
    );
    return next.uid;
  }

  MatchState _replenishDeckIfNeeded(MatchState state) {
    if (state.deck.isNotEmpty || state.discardPile.isEmpty) return state;

    final replenishedDeck = state.discardPile.toList()..shuffle(_random);
    return state.copyWith(
      deck: replenishedDeck,
      discardPile: const [],
    );
  }
}

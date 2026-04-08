import 'dart:math';

import 'package:game_core/game_core.dart';

enum AnimationScenarioKind {
  draw,
  charge,
  shieldReplace,
  attackBlocked,
  attackPierce,
  heavyImpact,
}

class AnimationScenario {
  final AnimationScenarioKind kind;
  final String id;
  final String label;
  final String description;

  const AnimationScenario({
    required this.kind,
    required this.id,
    required this.label,
    required this.description,
  });

  static const presets = <AnimationScenario>[
    AnimationScenario(
      kind: AnimationScenarioKind.draw,
      id: 'draw',
      label: 'Pioche simple',
      description:
          'Carte face cachee qui part de la pioche vers le slot en attente.',
    ),
    AnimationScenario(
      kind: AnimationScenarioKind.charge,
      id: 'charge',
      label: 'Charge on ally',
      description:
          'Carte piochee qui vient se poser en charge sur un autre joueur.',
    ),
    AnimationScenario(
      kind: AnimationScenarioKind.shieldReplace,
      id: 'shield',
      label: 'Shield replace',
      description: 'Carte piochee qui remplace un bouclier et pousse l ancien.',
    ),
    AnimationScenario(
      kind: AnimationScenarioKind.attackBlocked,
      id: 'attack-blocked',
      label: 'Attack 8 blocked',
      description: 'Attaque lisible sans percer le bouclier.',
    ),
    AnimationScenario(
      kind: AnimationScenarioKind.attackPierce,
      id: 'attack-pierce',
      label: 'Attack 16 pierce',
      description: 'Attaque qui perce, montre les PV touches et le craquement.',
    ),
    AnimationScenario(
      kind: AnimationScenarioKind.heavyImpact,
      id: 'attack-heavy',
      label: 'Attack 19 heavy',
      description: 'Attaque lourde avec slam sur la table et onde de choc.',
    ),
  ];
}

class AnimationLabFixture {
  final MatchState state;
  final MatchState settledState;
  final String bottomPlayerUid;
  final String attackerUid;
  final String? targetUid;
  final GameAction? action;
  final GameCard? drawnCard;
  final List<GameCard> usedCharges;
  final int attackValue;
  final bool pierced;
  final GameCard? replacedShield;
  final bool showPendingFaceUp;
  final GameCard? settledPendingCard;
  final bool settledShowPendingFaceUp;

  const AnimationLabFixture({
    required this.state,
    required this.settledState,
    required this.bottomPlayerUid,
    required this.attackerUid,
    required this.targetUid,
    required this.action,
    required this.drawnCard,
    required this.usedCharges,
    required this.attackValue,
    required this.pierced,
    required this.replacedShield,
    this.showPendingFaceUp = false,
    this.settledPendingCard,
    this.settledShowPendingFaceUp = false,
  });
}

AnimationLabFixture buildAnimationLabFixture({
  required AnimationScenarioKind scenario,
  required int seed,
  required int playerCount,
  required int chargeCount,
  required int attackValue,
  required bool pierced,
}) {
  final safePlayerCount = playerCount.clamp(3, 8);
  final rng = Random(seed);
  final deck = buildStandardDeck()..shuffle(rng);
  final claimed = <GameCard>{};

  List<GameCard> availableCards() => [
    for (final card in deck)
      if (!claimed.contains(card)) card,
  ];

  GameCard takeCard({int? value, Suit? suit}) {
    final available = availableCards();
    if (available.isEmpty) {
      throw StateError('Aucune carte disponible pour le labo.');
    }

    final exact = available.where(
      (candidate) =>
          (value == null || candidate.value == value) &&
          (suit == null || candidate.suit == suit),
    );
    final card = exact.isNotEmpty
        ? exact.first
        : available.reduce((best, candidate) {
            final bestScore = value == null ? 0 : (best.value - value).abs();
            final candidateScore = value == null
                ? 0
                : (candidate.value - value).abs();
            return candidateScore < bestScore ? candidate : best;
          });
    claimed.add(card);
    return card;
  }

  List<GameCard> takeCardsForTotal({
    required int count,
    required int targetTotal,
  }) {
    final available = availableCards();
    List<GameCard>? best;
    var bestDiff = 1 << 30;

    void search(int start, List<GameCard> chosen, int sum) {
      if (chosen.length == count) {
        final diff = (sum - targetTotal).abs();
        if (diff < bestDiff ||
            (diff == bestDiff &&
                best != null &&
                sum > best!.fold<int>(0, (acc, card) => acc + card.value))) {
          bestDiff = diff;
          best = List<GameCard>.from(chosen);
        }
        return;
      }

      for (int i = start; i < available.length; i++) {
        chosen.add(available[i]);
        search(i + 1, chosen, sum + available[i].value);
        chosen.removeLast();
        if (bestDiff == 0) return;
      }
    }

    search(0, <GameCard>[], 0);
    if (best == null) {
      return [for (int i = 0; i < count; i++) takeCard()];
    }

    for (final card in best!) {
      claimed.add(card);
    }
    return best!;
  }

  final players = List<PlayerState>.generate(safePlayerCount, (index) {
    final shieldValue = 5 + (index % 5);
    final pvBase = 2 + index;
    return PlayerState(
      uid: 'player_$index',
      nickname: index == 0 ? 'Joueur 1' : 'Bot $index',
      seat: index,
      pvCards: [
        takeCard(value: ((pvBase - 1) % 13) + 1),
        takeCard(value: (pvBase % 13) + 1),
        takeCard(value: ((pvBase + 1) % 13) + 1),
      ],
      shield: takeCard(value: shieldValue),
      charges: const [],
    );
  });

  final bottomPlayerUid = players.first.uid;
  final attackerIndex = safePlayerCount > 4 ? 2 : 1;
  final targetIndex = safePlayerCount > 4 ? 4 : safePlayerCount - 1;
  final attackerUid = switch (scenario) {
    AnimationScenarioKind.draw => bottomPlayerUid,
    AnimationScenarioKind.charge => bottomPlayerUid,
    AnimationScenarioKind.shieldReplace => bottomPlayerUid,
    _ => players[attackerIndex].uid,
  };
  final targetUid = switch (scenario) {
    AnimationScenarioKind.draw => attackerUid,
    AnimationScenarioKind.charge => players[min(1, safePlayerCount - 1)].uid,
    AnimationScenarioKind.shieldReplace =>
      players[min(1, safePlayerCount - 1)].uid,
    _ => players[targetIndex].uid,
  };

  GameCard? drawnCard;
  List<GameCard> usedCharges = const [];
  GameAction? action;
  var resolvedAttackValue = 0;
  var resolvedPierced = false;
  GameCard? replacedShield;
  var updatedPlayers = players;
  GameCard? settledPendingCard;
  var settledShowPendingFaceUp = false;
  final safeChargeCount = chargeCount.clamp(0, 3);

  switch (scenario) {
    case AnimationScenarioKind.draw:
      drawnCard = takeCard(value: 9);
      settledPendingCard = drawnCard;
      action = null;
      break;
    case AnimationScenarioKind.charge:
      drawnCard = takeCard(value: 9);
      action = ChargeAction(targetUid: targetUid);
      break;
    case AnimationScenarioKind.shieldReplace:
      drawnCard = takeCard(value: 12);
      replacedShield = updatedPlayers
          .firstWhere((player) => player.uid == targetUid)
          .shield;
      action = ChangeShieldAction(targetUid: targetUid);
      break;
    case AnimationScenarioKind.attackBlocked:
      final blockedCards = takeCardsForTotal(
        count: safeChargeCount + 1,
        targetTotal: attackValue.clamp(max(1, safeChargeCount + 1), 18),
      );
      drawnCard = blockedCards.first;
      usedCharges = blockedCards.skip(1).toList(growable: false);
      resolvedAttackValue = blockedCards.fold(
        0,
        (sum, card) => sum + card.value,
      );
      resolvedPierced = false;
      action = AttackAction(
        targetUid: targetUid,
        chargesUsed: usedCharges.length,
      );
      updatedPlayers = updatedPlayers
          .map((player) {
            if (player.uid != attackerUid) return player;
            return player.copyWith(charges: usedCharges);
          })
          .toList(growable: false);
      updatedPlayers = updatedPlayers
          .map((player) {
            if (player.uid != targetUid) return player;
            return player.copyWith(
              shield: () => takeCard(value: min(13, resolvedAttackValue + 2)),
            );
          })
          .toList(growable: false);
      break;
    case AnimationScenarioKind.attackPierce:
      final piercingCards = takeCardsForTotal(
        count: safeChargeCount + 1,
        targetTotal: attackValue.clamp(max(1, safeChargeCount + 1), 24),
      );
      drawnCard = piercingCards.first;
      usedCharges = piercingCards.skip(1).toList(growable: false);
      resolvedAttackValue = piercingCards.fold(
        0,
        (sum, card) => sum + card.value,
      );
      resolvedPierced = pierced;
      action = AttackAction(
        targetUid: targetUid,
        chargesUsed: usedCharges.length,
      );
      updatedPlayers = updatedPlayers
          .map((player) {
            if (player.uid != attackerUid) return player;
            return player.copyWith(charges: usedCharges);
          })
          .toList(growable: false);
      updatedPlayers = updatedPlayers
          .map((player) {
            if (player.uid != targetUid) return player;
            return player.copyWith(
              shield: () => takeCard(
                value: resolvedPierced
                    ? max(1, min(13, resolvedAttackValue - 8))
                    : min(13, resolvedAttackValue + 2),
              ),
            );
          })
          .toList(growable: false);
      break;
    case AnimationScenarioKind.heavyImpact:
      final heavyCards = takeCardsForTotal(
        count: max(1, safeChargeCount) + 1,
        targetTotal: max(
          15,
          attackValue.clamp(max(1, safeChargeCount + 1), 24),
        ),
      );
      drawnCard = heavyCards.first;
      usedCharges = heavyCards.skip(1).toList(growable: false);
      resolvedAttackValue = heavyCards.fold(0, (sum, card) => sum + card.value);
      resolvedPierced = true;
      action = AttackAction(
        targetUid: targetUid,
        chargesUsed: usedCharges.length,
      );
      updatedPlayers = updatedPlayers
          .map((player) {
            if (player.uid != attackerUid) return player;
            return player.copyWith(charges: usedCharges);
          })
          .toList(growable: false);
      updatedPlayers = updatedPlayers
          .map((player) {
            if (player.uid != targetUid) return player;
            return player.copyWith(shield: () => takeCard(value: 4));
          })
          .toList(growable: false);
      break;
  }

  final discardPile = [
    takeCard(value: 1),
    takeCard(value: 10),
    takeCard(value: 11),
  ];
  final remainingDeck = [
    for (final card in deck)
      if (!claimed.contains(card)) card,
  ].take(28).toList(growable: false);

  final state = MatchState(
    phase: MatchPhase.playing,
    players: updatedPlayers,
    deck: remainingDeck,
    discardPile: discardPile,
    activePlayerUid: attackerUid,
    turnNumber: 8,
  );

  MatchState settledState = state;
  if (action != null) {
    final resolved = TurnResolver().resolve(
      state: state,
      action: action,
      drawnCard: drawnCard,
    );
    settledState = resolved.copyWith(
      phase: MatchPhase.playing,
      activePlayerUid: () => state.activePlayerUid,
      turnNumber: state.turnNumber,
      winnerUid: () => null,
    );
  }

  return AnimationLabFixture(
    state: state,
    settledState: settledState,
    bottomPlayerUid: bottomPlayerUid,
    attackerUid: attackerUid,
    targetUid: targetUid,
    action: action,
    drawnCard: drawnCard,
    usedCharges: usedCharges,
    attackValue: resolvedAttackValue,
    pierced: resolvedPierced,
    replacedShield: replacedShield,
    showPendingFaceUp: false,
    settledPendingCard: settledPendingCard,
    settledShowPendingFaceUp: settledShowPendingFaceUp,
  );
}

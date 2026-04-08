import 'package:game_core/game_core.dart';

import 'animation_profile.dart';
import 'attack_timeline.dart';
import 'player_zone_visual_effects.dart';

class AttackVisualPlan {
  final AttackResult result;
  final List<GameCard> usedCharges;
  final List<int> touchedPvSlots;
  final List<GameCard> replacementPvCards;

  const AttackVisualPlan({
    required this.result,
    required this.usedCharges,
    required this.touchedPvSlots,
    required this.replacementPvCards,
  });

  bool get pierced => result.pierced;

  int get attackValue => result.attackValue;
}

AttackVisualPlan? buildAttackVisualPlan({
  required MatchState state,
  required AttackAction action,
  required GameCard drawnCard,
  DamageCalculator? damageCalculator,
  PvResolver? pvResolver,
}) {
  final target = state.playerByUid(action.targetUid);
  final actor = state.activePlayer;
  if (target == null || actor == null) return null;

  final usedCharges = actor.charges
      .take(action.chargesUsed)
      .toList(growable: false);
  final calculator = damageCalculator ?? DamageCalculator();
  final result = calculator.calculate(
    drawnCard: drawnCard,
    usedCharges: usedCharges,
    target: target,
  );

  var replacementPvCards = const <GameCard>[];
  var touchedPvSlots = const <int>[];
  if (result.pierced) {
    final newPvTotal = target.totalPv - result.damage;
    if (newPvTotal > 0) {
      final resolver = pvResolver ?? PvResolver();
      final resolvedPvCards = resolver
          .resolve(
            newTotal: newPvTotal,
            discardPile: [...usedCharges, ...state.discardPile],
          )
          .selectedCards;
      final slotDiff = _buildPvSlotDiff(
        oldCards: target.pvCards,
        newCards: resolvedPvCards,
      );
      replacementPvCards = slotDiff.replacementCards;
      touchedPvSlots = slotDiff.touchedSlots;
    } else {
      touchedPvSlots = List<int>.generate(target.pvCards.length, (i) => i);
    }
  }

  return AttackVisualPlan(
    result: result,
    usedCharges: usedCharges,
    touchedPvSlots: touchedPvSlots,
    replacementPvCards: replacementPvCards,
  );
}

PlayerZoneVisualEffects buildAttackPlayerZoneEffects({
  required AttackVisualPlan plan,
  required double progress,
  required AnimationProfile profile,
}) {
  final timeline = AttackPhaseTimeline(
    profile: profile,
    touchedPvCount: plan.touchedPvSlots.length,
    replacementCount: plan.replacementPvCards.length,
  );

  final shield = ShieldEffectState(
    progress: timeline.shieldImpactProgress(progress),
    cracked: plan.pierced,
  );
  final pv = <int, PvEffectState>{};

  for (int index = 0; index < plan.touchedPvSlots.length; index++) {
    final pulseProgress = timeline.pvImpactProgress(progress, index);
    double slotProgress = pulseProgress;

    if (slotProgress <= 0 &&
        index < plan.replacementPvCards.length &&
        progress >= timeline.pvEndFor(index) &&
        progress < timeline.replacementStartFor(index)) {
      slotProgress = 1.0;
    }

    if (slotProgress <= 0) continue;
    pv[plan.touchedPvSlots[index]] = PvEffectState(progress: slotProgress);
  }

  final effects = PlayerZoneVisualEffects(shield: shield, pv: pv);
  return effects.isEmpty ? PlayerZoneVisualEffects.none : effects;
}

_PvSlotDiff _buildPvSlotDiff({
  required List<GameCard> oldCards,
  required List<GameCard> newCards,
}) {
  final matchedNew = List<bool>.filled(newCards.length, false);
  final touchedSlots = <int>[];

  for (int oldIndex = 0; oldIndex < oldCards.length; oldIndex++) {
    final oldCard = oldCards[oldIndex];
    var resolvedIndex = -1;
    for (int newIndex = 0; newIndex < newCards.length; newIndex++) {
      if (!matchedNew[newIndex] && newCards[newIndex] == oldCard) {
        resolvedIndex = newIndex;
        break;
      }
    }

    if (resolvedIndex == -1) {
      touchedSlots.add(oldIndex);
      continue;
    }

    matchedNew[resolvedIndex] = true;
  }

  final replacementCards = <GameCard>[
    for (int newIndex = 0; newIndex < newCards.length; newIndex++)
      if (!matchedNew[newIndex]) newCards[newIndex],
  ];

  return _PvSlotDiff(
    touchedSlots: touchedSlots,
    replacementCards: replacementCards,
  );
}

class _PvSlotDiff {
  final List<int> touchedSlots;
  final List<GameCard> replacementCards;

  const _PvSlotDiff({
    required this.touchedSlots,
    required this.replacementCards,
  });
}

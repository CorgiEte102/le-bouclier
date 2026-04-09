import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import 'charge_pile_layout.dart';
import 'scene_anchor_registry.dart';
import '../widgets/flying_card.dart';
import 'animation_profile.dart';

class CardAnimator {
  final TickerProvider vsync;
  final AnimationProfile profile;
  OverlayEntry? _entry;
  AnimationController? _controller;

  CardAnimator({
    required this.vsync,
    this.profile = AnimationProfile.production,
  });

  void dispose() {
    _controller?.dispose();
    _entry?.remove();
  }

  Future<void> animateDrawToCharge({
    required BuildContext context,
    required GameCard card,
    required SceneAnchorRegistry anchors,
    required SceneAnchorId fromAnchor,
    required SceneAnchorId targetAnchor,
    required int finalChargeCount,
    BuildContext? sceneRootContext,
    ValueChanged<double>? onProgress,
  }) async {
    final overlay = Overlay.of(context);
    final from = anchors.rectFor(
      fromAnchor,
      sceneRootContext: sceneRootContext,
    );
    final to = anchors.rectFor(
      targetAnchor,
      sceneRootContext: sceneRootContext,
    );
    if (from == null || to == null) return;
    final layout = ChargePileLayout.fromLandingRect(
      landingRectInScene: to,
      count: finalChargeCount,
    );
    final targetRect = layout.rectForNewCardInScene(to);

    await _playOverlay(
      overlay: overlay,
      duration: profile.drawDuration,
      onProgress: onProgress,
      builder: (animation) => ChargeInsertionFlight(
        animation: animation,
        from: from,
        to: targetRect,
        finalAngle: layout.newCardPlacement.angle,
        profile: profile,
      ),
    );
  }

  Future<void> animateDrawToShield({
    required BuildContext context,
    required GameCard card,
    required SceneAnchorRegistry anchors,
    required SceneAnchorId fromAnchor,
    required SceneAnchorId targetAnchor,
    GameCard? replacedShield,
    BuildContext? sceneRootContext,
  }) async {
    final overlay = Overlay.of(context);
    final from = anchors.rectFor(
      fromAnchor,
      sceneRootContext: sceneRootContext,
    );
    final to = anchors.rectFor(
      targetAnchor,
      sceneRootContext: sceneRootContext,
    );
    if (from == null || to == null) return;

    await _playOverlay(
      overlay: overlay,
      duration: profile.drawDuration,
      builder: (animation) => ShieldReplaceFlyingCard(
        animation: animation,
        from: from,
        to: to,
        incomingCard: card,
        outgoingCard: replacedShield,
        profile: profile,
      ),
    );
  }

  Future<void> animateSetupPlacement({
    required BuildContext context,
    required GameCard card,
    required SetupPlacement placement,
    required SceneAnchorRegistry anchors,
    required SceneAnchorId fromAnchor,
    required SceneAnchorId targetAnchor,
    BuildContext? sceneRootContext,
  }) async {
    final overlay = Overlay.of(context);
    final from = anchors.rectFor(
      fromAnchor,
      sceneRootContext: sceneRootContext,
    );
    final to = anchors.rectFor(
      targetAnchor,
      sceneRootContext: sceneRootContext,
    );
    if (from == null || to == null) return;

    await _playOverlay(
      overlay: overlay,
      duration: profile.drawDuration,
      builder: (animation) => SetupPlacementFlyingCard(
        animation: animation,
        from: from,
        to: to,
        card: card,
        placement: placement,
        profile: profile,
      ),
    );
  }

  Future<void> animateAttackReveal({
    required BuildContext context,
    required SceneAnchorRegistry anchors,
    required GameCard card,
    required List<GameCard> usedCharges,
    required SceneAnchorId deckAnchor,
    required SceneAnchorId targetAnchor,
    required bool pierced,
    required int attackValue,
    SceneAnchorId? shieldTargetAnchor,
    List<SceneAnchorId> pvTargetAnchors = const [],
    SceneAnchorId? discardAnchor,
    List<GameCard> replacementPvCards = const [],
    SceneAnchorId? chargesSourceAnchor,
    BuildContext? sceneRootContext,
    ValueChanged<double>? onProgress,
  }) async {
    final overlay = Overlay.of(context);
    final sceneRootBox = sceneRootContext?.findRenderObject() as RenderBox?;

    await WidgetsBinding.instance.endOfFrame;

    final deckFrom = anchors.rectFor(deckAnchor, sceneRootBox: sceneRootBox);
    final to = anchors.rectFor(targetAnchor, sceneRootBox: sceneRootBox);
    if (deckFrom == null || to == null) return;

    final chargesFrom = chargesSourceAnchor == null
        ? deckFrom
        : (anchors.rectFor(chargesSourceAnchor, sceneRootBox: sceneRootBox) ??
              deckFrom);
    final discardFrom = discardAnchor == null
        ? null
        : anchors.rectFor(discardAnchor, sceneRootBox: sceneRootBox);
    final shieldTo = shieldTargetAnchor == null
        ? null
        : anchors.rectFor(shieldTargetAnchor, sceneRootBox: sceneRootBox);
    final pvTargets = [
      for (final anchor in pvTargetAnchors)
        ?anchors.rectFor(anchor, sceneRootBox: sceneRootBox),
    ];

    await _playOverlay(
      overlay: overlay,
      duration: profile.attackDuration,
      onProgress: onProgress,
      builder: (animation) => AttackSequenceFlyingCard(
        animation: animation,
        deckFrom: deckFrom,
        chargesFrom: chargesFrom,
        to: to,
        shieldTo: shieldTo,
        drawnCard: card,
        charges: usedCharges,
        pierced: pierced,
        attackValue: attackValue,
        pvImpactRects: pvTargets,
        discardFrom: discardFrom,
        replacementPvCards: replacementPvCards,
        profile: profile,
      ),
    );
  }

  Future<void> _playOverlay({
    required OverlayState overlay,
    required Duration duration,
    required Widget Function(Animation<double> animation) builder,
    ValueChanged<double>? onProgress,
  }) async {
    _controller?.dispose();
    _controller = AnimationController(vsync: vsync, duration: duration);

    final animation = CurvedAnimation(
      parent: _controller!,
      curve: Curves.linear,
    );
    void listener() => onProgress?.call(_controller!.value);
    _controller!.addListener(listener);

    _entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Stack(fit: StackFit.expand, children: [builder(animation)]),
      ),
    );

    overlay.insert(_entry!);
    await _controller!.forward();
    _controller!.removeListener(listener);
    _entry?.remove();
    _entry = null;
  }
}

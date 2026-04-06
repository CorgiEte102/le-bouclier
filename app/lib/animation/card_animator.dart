import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import '../widgets/flying_card.dart';

const kCardAnimationDuration = Duration(seconds: 2);
const kAttackAnimationDuration = Duration(milliseconds: 5500);

Rect? _globalRect(GlobalKey key) {
  final context = key.currentContext;
  if (context == null) return null;

  final box = context.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return null;

  final offset = box.localToGlobal(Offset.zero);
  return offset & box.size;
}

class CardAnimator {
  final TickerProvider vsync;
  OverlayEntry? _entry;
  AnimationController? _controller;

  CardAnimator({required this.vsync});

  void dispose() {
    _controller?.dispose();
    _entry?.remove();
  }

  Future<void> animateDrawToPending({
    required BuildContext context,
    required GlobalKey deckKey,
    required GlobalKey targetKey,
  }) async {
    final from = _globalRect(deckKey);
    final to = _globalRect(targetKey);
    if (from == null || to == null) return;

    await _playOverlay(
      context: context,
      duration: kCardAnimationDuration,
      builder: (animation) =>
          DrawingCard(animation: animation, from: from, to: to),
    );
  }

  Future<void> animateDrawToCharge({
    required BuildContext context,
    required GameCard card,
    required GlobalKey deckKey,
    required GlobalKey targetKey,
  }) async {
    final from = _globalRect(deckKey);
    final to = _globalRect(targetKey);
    if (from == null || to == null) return;

    await _playOverlay(
      context: context,
      duration: kCardAnimationDuration,
      builder: (animation) =>
          DrawingCard(animation: animation, from: from, to: to),
    );
  }

  Future<void> animateDrawToShield({
    required BuildContext context,
    required GameCard card,
    required GlobalKey deckKey,
    required GlobalKey targetKey,
    GameCard? replacedShield,
  }) async {
    final from = _globalRect(deckKey);
    final to = _globalRect(targetKey);
    if (from == null || to == null) return;

    await _playOverlay(
      context: context,
      duration: kCardAnimationDuration,
      builder: (animation) => ShieldReplaceFlyingCard(
        animation: animation,
        from: from,
        to: to,
        incomingCard: card,
        outgoingCard: replacedShield,
      ),
    );
  }

  Future<void> animateSetupPlacement({
    required BuildContext context,
    required GameCard card,
    required SetupPlacement placement,
    required GlobalKey deckKey,
    required GlobalKey targetKey,
  }) async {
    final from = _globalRect(deckKey);
    final to = _globalRect(targetKey);
    if (from == null || to == null) return;

    await _playOverlay(
      context: context,
      duration: kCardAnimationDuration,
      builder: (animation) => SetupPlacementFlyingCard(
        animation: animation,
        from: from,
        to: to,
        card: card,
        placement: placement,
      ),
    );
  }

  Future<void> animateAttackReveal({
    required BuildContext context,
    required GameCard card,
    required List<GameCard> usedCharges,
    required GlobalKey deckKey,
    required GlobalKey targetKey,
    required bool pierced,
    required int attackValue,
    GlobalKey? shieldTargetKey,
    List<GlobalKey> pvTargetKeys = const [],
    GlobalKey? chargesSourceKey,
    List<GlobalKey> shockwaveTargetKeys = const [],
  }) async {
    final deckFrom = _globalRect(deckKey);
    final to = _globalRect(targetKey);
    if (deckFrom == null || to == null) return;

    final chargesFrom = chargesSourceKey == null
        ? deckFrom
        : (_globalRect(chargesSourceKey) ?? deckFrom);
    final shieldTo = shieldTargetKey == null
        ? null
        : _globalRect(shieldTargetKey);
    final pvTargets = [for (final key in pvTargetKeys) ?_globalRect(key)];
    final shockwaveTargets = [
      for (final key in shockwaveTargetKeys) ?_globalRect(key),
    ];

    await _playOverlay(
      context: context,
      duration: kAttackAnimationDuration,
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
        shockwaveRects: shockwaveTargets,
      ),
    );
  }

  Future<void> _playOverlay({
    required BuildContext context,
    required Duration duration,
    required Widget Function(Animation<double> animation) builder,
  }) async {
    _controller?.dispose();
    _controller = AnimationController(vsync: vsync, duration: duration);

    final animation = CurvedAnimation(
      parent: _controller!,
      curve: Curves.linear,
    );

    // StackFit.expand est critique : il donne des contraintes tight (taille écran)
    // aux enfants non-positionnés, ce qui permet à Positioned.fill de fonctionner.
    _entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [builder(animation)],
        ),
      ),
    );

    Overlay.of(context).insert(_entry!);
    await _controller!.forward();
    _entry?.remove();
    _entry = null;
  }
}

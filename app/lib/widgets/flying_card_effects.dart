part of 'flying_card.dart';

class _AttackImpactTransform extends StatelessWidget {
  final bool enabled;
  final double verticalOffset;
  final double scaleX;
  final double scaleY;
  final double rotateX;
  final Widget child;

  const _AttackImpactTransform({
    required this.enabled,
    required this.verticalOffset,
    required this.scaleX,
    required this.scaleY,
    required this.rotateX,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    return Transform.translate(
      offset: Offset(0, verticalOffset),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateX(rotateX)
          ..scaleByDouble(scaleX, scaleY, 1, 1),
        child: child,
      ),
    );
  }
}

class _AttackChargeCard extends StatelessWidget {
  final double animationValue;
  final Rect from;
  final Rect revealTo;
  final Rect stackTo;
  final Rect impactTo;
  final GameCard card;
  final double start;
  final double end;
  final double gatherT;
  final double impactT;
  final double opacity;
  final bool heavyImpact;
  final double verticalKick;
  final double slamScaleX;
  final double slamScaleY;
  final double slamTiltX;

  const _AttackChargeCard({
    required this.animationValue,
    required this.from,
    required this.revealTo,
    required this.stackTo,
    required this.impactTo,
    required this.card,
    required this.start,
    required this.end,
    required this.gatherT,
    required this.impactT,
    required this.opacity,
    required this.heavyImpact,
    required this.verticalKick,
    required this.slamScaleX,
    required this.slamScaleY,
    required this.slamTiltX,
  });

  double _progress(double start, double end) {
    if (animationValue <= start) return 0;
    if (animationValue >= end) return 1;
    return Curves.easeInOut.transform((animationValue - start) / (end - start));
  }

  @override
  Widget build(BuildContext context) {
    final moveT = _progress(start, end);
    if (moveT == 0) return const SizedBox.shrink();

    var rect = Rect.lerp(from, revealTo, moveT)!;
    rect = Rect.lerp(rect, stackTo, gatherT)!;
    rect = Rect.lerp(rect, impactTo, impactT)!;
    final flipT = _progress(start + 0.08, end);

    return Positioned(
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
      child: Opacity(
        opacity: opacity,
        child: RepaintBoundary(
          child: _AttackImpactTransform(
            enabled: heavyImpact,
            verticalOffset: verticalKick,
            scaleX: slamScaleX,
            scaleY: slamScaleY,
            rotateX: slamTiltX,
            child: _flipCard(
              progress: flipT,
              faceDown: _fillBox(FaceDownCardWidget(width: revealTo.width)),
              faceUp: _fillBox(CardWidget(card: card, width: revealTo.width)),
            ),
          ),
        ),
      ),
    );
  }
}

class _PvReplacementCard extends StatelessWidget {
  final Rect from;
  final Rect to;
  final GameCard card;
  final double progress;
  final int stackIndex;

  const _PvReplacementCard({
    required this.from,
    required this.to,
    required this.card,
    required this.progress,
    this.stackIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    if (progress <= 0) return const SizedBox.shrink();

    const liftPhase = 0.28;
    final liftRect = from.shift(
      Offset(14 + stackIndex * 4.0, -18 - stackIndex * 3.0),
    );
    late final Rect rect;
    late final double angle;

    if (progress < liftPhase) {
      final liftT = Curves.easeOutCubic.transform(progress / liftPhase);
      rect = Rect.lerp(from, liftRect, liftT)!;
      angle = (-0.10 + stackIndex * 0.02) * (1 - liftT);
    } else {
      final travelT = Curves.easeInOutCubic.transform(
        (progress - liftPhase) / (1 - liftPhase),
      );
      rect = Rect.lerp(liftRect, to, travelT)!;
      angle = (-0.04 + stackIndex * 0.015) * (1 - travelT);
    }

    final opacity = (0.15 + progress * 0.85).clamp(0.0, 1.0);

    return Positioned(
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: RepaintBoundary(
            child: Transform.rotate(
              angle: angle,
              child: _fillBox(CardWidget(card: card, width: rect.width)),
            ),
          ),
        ),
      ),
    );
  }
}

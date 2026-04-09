import 'dart:math';

import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import '../animation/attack_timeline.dart';
import '../animation/animation_profile.dart';
import 'card_widget.dart';

part 'flying_card_attack.dart';
part 'flying_card_effects.dart';

class _TableTopThrowFrame {
  final Rect rect;
  final double angle;

  const _TableTopThrowFrame({required this.rect, required this.angle});
}

double _fadeOutOpacity(double value, {double start = 0.88}) {
  if (value <= start) return 1.0;
  final fadeT = ((value - start) / (1 - start)).clamp(0.0, 1.0);
  return (1 - fadeT).clamp(0.0, 1.0);
}

Rect _stackedRect(Rect base, int index) {
  final dx = index * 6.0;
  final dy = index * -8.0;
  return Rect.fromLTWH(base.left + dx, base.top + dy, base.width, base.height);
}

_TableTopThrowFrame _tableTopThrowFrame({
  required Rect from,
  required Rect to,
  required double progress,
  Size? travelSize,
  double extractionPortion = 0.18,
  double liftHeight = 26,
}) {
  final clamped = progress.clamp(0.0, 1.0);
  final size =
      travelSize ??
      Size(min(from.width, to.width), min(from.height, to.height));
  final startCenter = from.center;
  final endCenter = to.center;
  final delta = endCenter - startCenter;
  final distance = max(delta.distance, 1.0);
  final direction = delta / distance;
  final extractionDistance = min(22.0, distance * 0.12);
  final extractionRise = min(8.0, distance * 0.03);
  final extractionPoint =
      startCenter +
      Offset(
        direction.dx * extractionDistance,
        direction.dy * extractionDistance - extractionRise,
      );

  late final Offset center;
  late final double flightT;
  if (clamped < extractionPortion) {
    final pickupT = Curves.easeOutCubic.transform(clamped / extractionPortion);
    center = Offset.lerp(startCenter, extractionPoint, pickupT)!;
    flightT = 0.0;
  } else {
    flightT = Curves.easeInOutCubic.transform(
      (clamped - extractionPortion) / (1 - extractionPortion),
    );
    final baseCenter = Offset.lerp(extractionPoint, endCenter, flightT)!;
    center = baseCenter.translate(0, -liftHeight * sin(pi * flightT));
  }

  final angle = direction.dx * 0.16 * sin(pi * (0.12 + flightT * 0.88));
  return _TableTopThrowFrame(
    rect: Rect.fromCenter(
      center: center,
      width: size.width,
      height: size.height,
    ),
    angle: angle,
  );
}

List<Rect> _spreadRects(Rect base, int count) {
  if (count <= 1) return [base];

  final gap = base.width * 0.18;
  final totalWidth = count * base.width + (count - 1) * gap;
  final startLeft = base.center.dx - totalWidth / 2;

  return List.generate(
    count,
    (index) => Rect.fromLTWH(
      startLeft + index * (base.width + gap),
      base.top,
      base.width,
      base.height,
    ),
  );
}

Widget _fillBox(Widget child) {
  return SizedBox.expand(
    child: FittedBox(fit: BoxFit.fill, child: child),
  );
}

Widget _flipCard({
  required double progress,
  required Widget faceDown,
  required Widget faceUp,
}) {
  if (progress < 0.5) {
    final t = Curves.easeIn.transform(progress / 0.5);
    final scaleX = (1.0 - t).clamp(0.12, 1.0);
    return Transform.scale(
      alignment: Alignment.center,
      scaleX: scaleX,
      child: faceDown,
    );
  }

  if (progress < 0.64) {
    return const SizedBox.expand();
  }

  final revealT = Curves.easeOut.transform((progress - 0.64) / 0.36);
  final scaleX = 0.84 + (0.16 * revealT);

  return Transform.scale(
    alignment: Alignment.center,
    scaleX: scaleX,
    child: faceUp,
  );
}

class DrawingCard extends StatelessWidget {
  final Animation<double> animation;
  final Rect from;
  final Rect to;
  final AnimationProfile profile;

  const DrawingCard({
    super.key,
    required this.animation,
    required this.from,
    required this.to,
    this.profile = AnimationProfile.production,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final frame = _tableTopThrowFrame(
          from: from,
          to: to,
          progress: animation.value,
        );

        return Positioned(
          left: frame.rect.left,
          top: frame.rect.top,
          width: frame.rect.width,
          height: frame.rect.height,
          child: Transform.rotate(
            angle: frame.angle,
            child: RepaintBoundary(
              child: _fillBox(FaceDownCardWidget(width: frame.rect.width)),
            ),
          ),
        );
      },
    );
  }
}

class ChargeInsertionFlight extends StatelessWidget {
  final Animation<double> animation;
  final Rect from;
  final Rect to;
  final double finalAngle;
  final AnimationProfile profile;

  const ChargeInsertionFlight({
    super.key,
    required this.animation,
    required this.from,
    required this.to,
    required this.finalAngle,
    this.profile = AnimationProfile.production,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final frame = _tableTopThrowFrame(
          from: from,
          to: to,
          progress: animation.value,
          travelSize: Size(to.width, to.height),
          liftHeight: 24,
        );
        final settleT = Curves.easeOut.transform(
          ((animation.value - 0.78) / 0.22).clamp(0.0, 1.0),
        );
        final angle = frame.angle + (finalAngle - frame.angle) * settleT;

        return Positioned(
          left: frame.rect.left,
          top: frame.rect.top,
          width: frame.rect.width,
          height: frame.rect.height,
          child: Transform.rotate(
            angle: angle,
            child: RepaintBoundary(
              child: _fillBox(FaceDownCardWidget(width: frame.rect.width)),
            ),
          ),
        );
      },
    );
  }
}

class SetupPlacementFlyingCard extends StatelessWidget {
  final Animation<double> animation;
  final Rect from;
  final Rect to;
  final GameCard card;
  final SetupPlacement placement;
  final AnimationProfile profile;

  const SetupPlacementFlyingCard({
    super.key,
    required this.animation,
    required this.from,
    required this.to,
    required this.card,
    required this.placement,
    this.profile = AnimationProfile.production,
  });

  Rect get _travelTarget {
    if (placement == SetupPlacement.pv) return to;

    return Rect.fromCenter(
      center: to.center,
      width: from.width,
      height: from.height,
    );
  }

  Widget _faceUp(double width) => switch (placement) {
    SetupPlacement.shield => ShieldCardWidget(card: card, width: width),
    SetupPlacement.pv => CardWidget(card: card, width: width),
  };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final value = animation.value;
        final flipStart = profile.setupFlipWindow.start;
        final flipEnd = profile.setupFlipWindow.end;
        final opacity = _fadeOutOpacity(value, start: 0.97);

        if (value < flipStart) {
          final moveT = Curves.easeInOutCubic.transform(value / flipStart);
          final frame = _tableTopThrowFrame(
            from: from,
            to: _travelTarget,
            progress: moveT,
            travelSize: Size(from.width, from.height),
          );
          return Positioned(
            left: frame.rect.left,
            top: frame.rect.top,
            width: frame.rect.width,
            height: frame.rect.height,
            child: Opacity(
              opacity: opacity,
              child: Transform.rotate(
                angle: frame.angle,
                child: RepaintBoundary(
                  child: _fillBox(FaceDownCardWidget(width: frame.rect.width)),
                ),
              ),
            ),
          );
        }

        final flipT = Curves.easeInOut.transform(
          ((value - flipStart) / (flipEnd - flipStart)).clamp(0.0, 1.0),
        );
        final rect = Rect.lerp(_travelTarget, to, flipT)!;
        final targetWidth = placement == SetupPlacement.shield
            ? to.height
            : to.width;

        return Positioned(
          left: rect.left,
          top: rect.top,
          width: rect.width,
          height: rect.height,
          child: Opacity(
            opacity: opacity,
            child: RepaintBoundary(
              child: _flipCard(
                progress: flipT,
                faceDown: _fillBox(FaceDownCardWidget(width: from.width)),
                faceUp: _fillBox(_faceUp(targetWidth)),
              ),
            ),
          ),
        );
      },
    );
  }
}

class ShieldReplaceFlyingCard extends StatelessWidget {
  final Animation<double> animation;
  final Rect from;
  final Rect to;
  final GameCard incomingCard;
  final GameCard? outgoingCard;
  final AnimationProfile profile;

  const ShieldReplaceFlyingCard({
    super.key,
    required this.animation,
    required this.from,
    required this.to,
    required this.incomingCard,
    this.outgoingCard,
    this.profile = AnimationProfile.production,
  });

  Offset get _pushVector {
    final delta = to.center - from.center;
    final distance = delta.distance;
    if (distance < 1) return Offset(to.width * 0.8, 0);
    return (delta / distance) * (to.width * 0.9);
  }

  @override
  Widget build(BuildContext context) {
    final flipAnimation = CurvedAnimation(
      parent: animation,
      curve: Interval(
        profile.shieldFlipWindow.start,
        profile.shieldFlipWindow.end,
        curve: Curves.easeInOut,
      ),
    );
    final pushAnimation = CurvedAnimation(
      parent: animation,
      curve: Interval(
        (profile.shieldFlipWindow.start + 0.08).clamp(0.0, 1.0),
        1.0,
        curve: Curves.easeOutCubic,
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final travelT = (animation.value / profile.shieldFlipWindow.start)
            .clamp(0.0, 1.0);
        final travelFrame = _tableTopThrowFrame(
          from: from,
          to: to,
          progress: travelT,
          travelSize: Size(from.width, from.height),
          liftHeight: 22,
        );
        final pushT = pushAnimation.value;
        final pushVector = _pushVector * pushT;

        return Stack(
          children: [
            if (outgoingCard != null)
              Positioned(
                left: to.left + pushVector.dx,
                top: to.top + pushVector.dy,
                width: to.width,
                height: to.height,
                child: Opacity(
                  opacity: (1 - pushT).clamp(0.0, 1.0),
                  child: RepaintBoundary(
                    child: ShieldCardWidget(
                      card: outgoingCard!,
                      width: to.height,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: travelFrame.rect.left,
              top: travelFrame.rect.top,
              width: travelFrame.rect.width,
              height: travelFrame.rect.height,
              child: Opacity(
                opacity: _fadeOutOpacity(animation.value, start: 0.94),
                child: Transform.rotate(
                  angle: travelFrame.angle * (1 - flipAnimation.value),
                  child: RepaintBoundary(
                    child: _flipCard(
                      progress: flipAnimation.value,
                      faceDown: _fillBox(
                        FaceDownCardWidget(width: travelFrame.rect.width),
                      ),
                      faceUp: _fillBox(
                        ShieldCardWidget(card: incomingCard, width: to.height),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

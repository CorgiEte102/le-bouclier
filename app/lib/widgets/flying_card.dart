import 'dart:math';

import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import 'card_widget.dart';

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

  // Dead zone around the edge-on moment: avoids squashed glyphs that look
  // like yellow underlines during the reveal.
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

  const DrawingCard({
    super.key,
    required this.animation,
    required this.from,
    required this.to,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final t = Curves.easeInOut.transform(animation.value);
        final rect = Rect.lerp(from, to, t)!;

        return Positioned(
          left: rect.left,
          top: rect.top,
          width: rect.width,
          height: rect.height,
          child: RepaintBoundary(
            child: _fillBox(FaceDownCardWidget(width: from.width)),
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

  const SetupPlacementFlyingCard({
    super.key,
    required this.animation,
    required this.from,
    required this.to,
    required this.card,
    required this.placement,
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
        const flipStart = 0.74;
        final opacity = _fadeOutOpacity(value, start: 0.97);

        if (value < flipStart) {
          final moveT = Curves.easeInOutCubic.transform(value / flipStart);
          final rect = Rect.lerp(from, _travelTarget, moveT)!;
          return Positioned(
            left: rect.left,
            top: rect.top,
            width: rect.width,
            height: rect.height,
            child: Opacity(
              opacity: opacity,
              child: RepaintBoundary(
                child: _fillBox(FaceDownCardWidget(width: from.width)),
              ),
            ),
          );
        }

        final flipT = Curves.easeInOut.transform(
          (value - flipStart) / (1 - flipStart),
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

  const ShieldReplaceFlyingCard({
    super.key,
    required this.animation,
    required this.from,
    required this.to,
    required this.incomingCard,
    this.outgoingCard,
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
      curve: const Interval(0.72, 0.9, curve: Curves.easeInOut),
    );
    final pushAnimation = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.78, 1.0, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final moveT = Curves.easeInOut.transform(animation.value);
        final incomingRect = Rect.lerp(from, to, moveT)!;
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
              left: incomingRect.left,
              top: incomingRect.top,
              width: incomingRect.width,
              height: incomingRect.height,
              child: Opacity(
                opacity: _fadeOutOpacity(animation.value, start: 0.94),
                child: RepaintBoundary(
                  child: _flipCard(
                    progress: flipAnimation.value,
                    faceDown: _fillBox(FaceDownCardWidget(width: from.width)),
                    faceUp: _fillBox(
                      ShieldCardWidget(card: incomingCard, width: to.height),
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

class AttackSequenceFlyingCard extends StatelessWidget {
  final Animation<double> animation;
  final Rect deckFrom;
  final Rect chargesFrom;
  final Rect to;
  final Rect? shieldTo;
  final GameCard drawnCard;
  final List<GameCard> charges;
  final bool pierced;
  final int attackValue;
  final List<Rect> pvImpactRects;
  final List<Rect> shockwaveRects;

  const AttackSequenceFlyingCard({
    super.key,
    required this.animation,
    required this.deckFrom,
    required this.chargesFrom,
    required this.to,
    required this.shieldTo,
    required this.drawnCard,
    required this.charges,
    required this.pierced,
    required this.attackValue,
    required this.pvImpactRects,
    this.shockwaveRects = const [],
  });

  // Progressions temporelles — toutes les valeurs sont normalisées sur [0,1].
  //
  // Séquence cinématique (5.5 s total) :
  //   0.00-0.22  pioche depuis le deck              (1.2 s)
  //   0.20-0.44  retournement face visible           (1.3 s)
  //   0.44-…     charges (stagger 0.09 par charge)
  //   0.72-0.84  rassemblement + pause d'anticipation
  //   0.84-0.96  envol vers la cible (accélération)
  //   0.90-1.00  effets d'impact + onde de choc
  //   0.97-1.00  fondu final
  double _ip(double value, double start, double end,
      [Curve curve = Curves.easeInOutCubic]) {
    if (value <= start) return 0;
    if (value >= end) return 1;
    return curve.transform((value - start) / (end - start));
  }

  double _chargeStart(int index) {
    if (charges.isEmpty) return 1;
    return 0.44 + index * 0.09;
  }

  double _chargeEnd(int index) {
    return (_chargeStart(index) + 0.21).clamp(0.0, 0.82);
  }

  int _currentAttackValue(double value) {
    var total = value >= 0.38 ? drawnCard.value : 0;
    for (int i = 0; i < charges.length; i++) {
      if (_ip(value, _chargeStart(i), _chargeEnd(i)) >= 0.60) {
        total += charges[i].value;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final rowRects = _spreadRects(to, charges.length + 1);
    final chargeSourceRect = Rect.fromCenter(
      center: chargesFrom.center,
      width: to.width,
      height: to.height,
    );
    final stackBase = Rect.fromCenter(
      center: to.center,
      width: to.width,
      height: to.height,
    );
    final impactBase = Rect.fromCenter(
      center: (shieldTo ?? to).center,
      width: to.width,
      height: to.height,
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final value = animation.value;
        final fadeOpacity = _fadeOutOpacity(value, start: 0.97);

        // Phase rassemblement : easeInOut → début lent = "anticipation hold"
        final gatherT = _ip(value, 0.72, 0.84);
        // Phase envol vers cible : easeInCubic → accélération dramatique
        final impactT = _ip(value, 0.84, 0.96, Curves.easeInCubic);

        final currentAttack = _currentAttackValue(value);
        final badgeAnchor = Rect.lerp(to, impactBase, impactT) ?? to;

        final drawnRevealRect = rowRects.first;
        var drawnRect = Rect.lerp(
          deckFrom,
          drawnRevealRect,
          _ip(value, 0.00, 0.22),
        )!;
        drawnRect = Rect.lerp(drawnRect, _stackedRect(stackBase, 0), gatherT)!;
        drawnRect = Rect.lerp(drawnRect, _stackedRect(impactBase, 0), impactT)!;

        final shockT = _ip(value, 0.89, 1.00);
        final shockOrigin = (shieldTo ?? to).center;

        return Stack(
          children: [
            // ── Carte piochée ─────────────────────────────────────────────
            Positioned(
              left: drawnRect.left,
              top: drawnRect.top,
              width: drawnRect.width,
              height: drawnRect.height,
              child: Opacity(
                opacity: fadeOpacity,
                child: RepaintBoundary(
                  child: _flipCard(
                    progress: _ip(value, 0.20, 0.44),
                    faceDown: _fillBox(FaceDownCardWidget(width: deckFrom.width)),
                    faceUp: _fillBox(CardWidget(card: drawnCard, width: to.width)),
                  ),
                ),
              ),
            ),
            // ── Charges ───────────────────────────────────────────────────
            for (int i = 0; i < charges.length; i++)
              _AttackChargeCard(
                animationValue: value,
                from: chargeSourceRect,
                revealTo: rowRects[i + 1],
                stackTo: _stackedRect(stackBase, i + 1),
                impactTo: _stackedRect(impactBase, i + 1),
                card: charges[i],
                start: _chargeStart(i),
                end: _chargeEnd(i),
                gatherT: gatherT,
                impactT: impactT,
                opacity: fadeOpacity,
              ),
            // ── Badge valeur d'attaque ────────────────────────────────────
            if (currentAttack > 0)
              Positioned(
                left: badgeAnchor.right + 12,
                top: badgeAnchor.center.dy - 14,
                child: Opacity(
                  opacity: fadeOpacity,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xF00d1b2a),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFf4a261).withValues(alpha: 0.35),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: VectorGlyphText(
                      text: '$currentAttack',
                      color: const Color(0xFFf4a261),
                      height: 18,
                    ),
                  ),
                ),
              ),
            // ── Impact bouclier ───────────────────────────────────────────
            if (shieldTo != null)
              Positioned(
                left: shieldTo!.left,
                top: shieldTo!.top,
                width: shieldTo!.width,
                height: shieldTo!.height,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: pierced
                        ? _ip(value, 0.90, 1.0)
                        : _ip(value, 0.90, 0.96) * 0.35,
                    child: CustomPaint(
                      painter: _ShieldImpactPainter(
                        color: pierced
                            ? const Color(0xFFef4444)
                            : const Color(0xFFf8fafc),
                        cracked: pierced,
                      ),
                    ),
                  ),
                ),
              ),
            // ── Flash PV ──────────────────────────────────────────────────
            if (pierced)
              for (final rect in pvImpactRects)
                Positioned(
                  left: rect.left,
                  top: rect.top,
                  width: rect.width,
                  height: rect.height,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: _ip(value, 0.92, 1.0) * 0.72,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0x66ef4444),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFef4444)),
                          boxShadow: const [
                            BoxShadow(color: Color(0x66ef4444), blurRadius: 10),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            // ── Onde de choc (attaque >= 15, perçant) ────────────────────
            if (pierced && attackValue >= 15 && shockT > 0) ...[
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ShockwaveRingPainter(
                      origin: shockOrigin,
                      t: shockT,
                    ),
                  ),
                ),
              ),
              for (final rect in shockwaveRects)
                _ShockwaveCardFlash(
                  rect: rect,
                  shockwaveT: shockT,
                  impactOrigin: shockOrigin,
                ),
            ],
          ],
        );
      },
    );
  }
}

/// Anneau rouge qui se dilate depuis le point d'impact sur tout l'écran.
/// Fonctionne uniquement si son parent Stack a une taille définie
/// (Positioned.fill requiert StackFit.expand dans _playOverlay).
class _ShockwaveRingPainter extends CustomPainter {
  final Offset origin;
  final double t; // 0 → 1

  const _ShockwaveRingPainter({required this.origin, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || size.isEmpty) return;

    final maxRadius = sqrt(size.width * size.width + size.height * size.height);

    // Anneau principal — large, qui s'étale
    {
      final eased = Curves.easeOut.transform(t);
      final radius = eased * maxRadius;
      final fade = (1 - t).clamp(0.0, 1.0);
      final strokeW = (22.0 * (1 - t) + 3).clamp(3.0, 22.0);

      canvas.drawCircle(
        origin,
        radius,
        Paint()
          ..color = const Color(0xFFef4444).withValues(alpha: fade * 0.70)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * fade + 1),
      );
    }

    // Anneau intérieur décalé — plus chaud (orange), légèrement en retard
    if (t > 0.06) {
      final t2 = ((t - 0.06) / 0.94).clamp(0.0, 1.0);
      final eased2 = Curves.easeOut.transform(t2);
      final radius2 = eased2 * maxRadius * 0.88;
      final fade2 = (1 - t2).clamp(0.0, 1.0);
      final strokeW2 = (12.0 * (1 - t2) + 2).clamp(2.0, 12.0);

      canvas.drawCircle(
        origin,
        radius2,
        Paint()
          ..color = const Color(0xFFf97316).withValues(alpha: fade2 * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW2
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
  }

  @override
  bool shouldRepaint(_ShockwaveRingPainter old) =>
      old.t != t || old.origin != origin;
}

/// Flash sur une carte voisine au moment précis où l'onde la traverse.
/// Le délai est proportionnel à la distance depuis l'origine.
class _ShockwaveCardFlash extends StatelessWidget {
  final Rect rect;
  final double shockwaveT;
  final Offset impactOrigin;

  const _ShockwaveCardFlash({
    required this.rect,
    required this.shockwaveT,
    required this.impactOrigin,
  });

  @override
  Widget build(BuildContext context) {
    if (shockwaveT <= 0) return const SizedBox.shrink();

    final dist = (rect.center - impactOrigin).distance;
    // L'anneau se dilate avec easeOut → il arrive plus tôt que dist/maxR linéaire.
    // Approximation : t_arrivée ≈ dist / 700 (typique pour une fenêtre ~800px).
    final arrivalT = (dist / 700).clamp(0.0, 0.88);

    // Fenêtre de flash : 0.12 de large centrée sur l'arrivée du ring.
    final localT = ((shockwaveT - arrivalT + 0.06) / 0.12).clamp(0.0, 1.0);
    // Courbe en sinus : flash net qui monte et redescend proprement.
    final flash = sin(localT * pi).clamp(0.0, 1.0);
    if (flash <= 0) return const SizedBox.shrink();

    return Positioned(
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
      child: IgnorePointer(
        child: Opacity(
          opacity: flash * 0.70,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x55ef4444),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFef4444).withValues(alpha: flash * 0.9),
                  blurRadius: 18 * flash,
                  spreadRadius: 3 * flash,
                ),
              ],
            ),
          ),
        ),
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
          child: _flipCard(
            progress: flipT,
            faceDown: _fillBox(FaceDownCardWidget(width: revealTo.width)),
            faceUp: _fillBox(CardWidget(card: card, width: revealTo.width)),
          ),
        ),
      ),
    );
  }
}

class _ShieldImpactPainter extends CustomPainter {
  final Color color;
  final bool cracked;

  const _ShieldImpactPainter({required this.color, required this.cracked});

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: size.width, height: size.height),
        const Radius.circular(8),
      ),
      glowPaint,
    );

    final burst = Path()
      ..moveTo(center.dx - size.width * 0.18, center.dy - size.height * 0.14)
      ..lineTo(center.dx + size.width * 0.22, center.dy + size.height * 0.10)
      ..moveTo(center.dx + size.width * 0.04, center.dy - size.height * 0.24)
      ..lineTo(center.dx - size.width * 0.10, center.dy + size.height * 0.26);

    canvas.drawPath(burst, strokePaint);

    if (!cracked) return;

    final crack = Path()
      ..moveTo(center.dx - size.width * 0.06, size.height * 0.08)
      ..lineTo(center.dx + size.width * 0.04, size.height * 0.30)
      ..lineTo(center.dx - size.width * 0.02, size.height * 0.50)
      ..lineTo(center.dx + size.width * 0.10, size.height * 0.72)
      ..lineTo(center.dx - size.width * 0.04, size.height * 0.92)
      ..moveTo(center.dx + size.width * 0.04, size.height * 0.30)
      ..lineTo(center.dx + size.width * 0.18, size.height * 0.18)
      ..moveTo(center.dx - size.width * 0.02, size.height * 0.50)
      ..lineTo(center.dx - size.width * 0.20, size.height * 0.56)
      ..moveTo(center.dx + size.width * 0.10, size.height * 0.72)
      ..lineTo(center.dx + size.width * 0.24, size.height * 0.82);

    canvas.drawPath(crack, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _ShieldImpactPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.cracked != cracked;
  }
}

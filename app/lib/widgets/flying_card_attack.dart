part of 'flying_card.dart';

class AttackSequenceFlyingCard extends StatelessWidget {
  final Animation<double> animation;
  final Rect deckFrom;
  final Rect? discardFrom;
  final Rect chargesFrom;
  final Rect to;
  final Rect? shieldTo;
  final GameCard drawnCard;
  final List<GameCard> charges;
  final bool pierced;
  final int attackValue;
  final List<Rect> pvImpactRects;
  final List<GameCard> replacementPvCards;
  final AnimationProfile profile;

  const AttackSequenceFlyingCard({
    super.key,
    required this.animation,
    required this.deckFrom,
    this.discardFrom,
    required this.chargesFrom,
    required this.to,
    required this.shieldTo,
    required this.drawnCard,
    required this.charges,
    required this.pierced,
    required this.attackValue,
    required this.pvImpactRects,
    this.replacementPvCards = const [],
    this.profile = AnimationProfile.production,
  });

  Rect _discardDrawRect(Rect discardRect, Rect targetRect, int index) {
    final center = Offset(
      discardRect.center.dx + 2 + index * 2.0,
      discardRect.center.dy - 4 - index * 1.5,
    );
    return Rect.fromCenter(
      center: center,
      width: targetRect.width,
      height: targetRect.height,
    );
  }

  double _ip(
    double value,
    double start,
    double end, [
    Curve curve = Curves.easeInOutCubic,
  ]) {
    if (value <= start) return 0;
    if (value >= end) return 1;
    return curve.transform((value - start) / (end - start));
  }

  double _chargeStart(int index) {
    if (charges.isEmpty) return 1;
    return profile.flipWindow.end + index * profile.chargeStagger;
  }

  double _chargeEnd(int index) {
    return (_chargeStart(index) + profile.chargeRevealSpan).clamp(0.0, 0.86);
  }

  int _currentAttackValue(double value) {
    final revealThreshold =
        profile.flipWindow.start +
        (profile.flipWindow.end - profile.flipWindow.start) * 0.72;
    var total = value >= revealThreshold ? drawnCard.value : 0;

    for (int index = 0; index < charges.length; index++) {
      if (_ip(value, _chargeStart(index), _chargeEnd(index)) >= 0.60) {
        total += charges[index].value;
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
    final timeline = AttackPhaseTimeline(
      profile: profile,
      touchedPvCount: pvImpactRects.length,
      replacementCount: replacementPvCards.length,
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final value = animation.value;
        final fadeOpacity = _fadeOutOpacity(value, start: 0.992);
        final gatherT = _ip(
          value,
          profile.gatherWindow.start,
          profile.gatherWindow.end,
        );
        final impactT = _ip(
          value,
          profile.impactWindow.start,
          profile.impactWindow.end,
          Curves.easeInCubic,
        );
        final currentAttack = _currentAttackValue(value);
        final heavyImpact = pierced && profile.isHeavyImpact(attackValue);
        final badgeAnchor = Rect.lerp(to, impactBase, impactT) ?? to;
        final drawnRevealRect = rowRects.first;
        final travelFrame = _tableTopThrowFrame(
          from: deckFrom,
          to: drawnRevealRect,
          progress: _ip(
            value,
            profile.attackTravelWindow.start,
            profile.attackTravelWindow.end,
          ),
          travelSize: Size(drawnRevealRect.width, drawnRevealRect.height),
          liftHeight: 24,
        );
        var drawnRect = travelFrame.rect;
        drawnRect = Rect.lerp(drawnRect, _stackedRect(stackBase, 0), gatherT)!;
        drawnRect = Rect.lerp(drawnRect, _stackedRect(impactBase, 0), impactT)!;
        final drawnAngle = travelFrame.angle * (1 - gatherT) * (1 - impactT);

        final anticipationT = heavyImpact
            ? _ip(
                value,
                (profile.impactWindow.start - 0.05).clamp(0.0, 1.0),
                profile.impactWindow.start,
              )
            : 0.0;
        final slamWindowEnd = min(
          profile.impactWindow.end,
          profile.impactWindow.start + 0.16,
        );
        final reboundWindowEnd = min(1.0, profile.impactWindow.end + 0.08);
        final slamT = heavyImpact
            ? _ip(
                value,
                profile.impactWindow.start,
                slamWindowEnd,
                Curves.easeInExpo,
              )
            : 0.0;
        final reboundT = heavyImpact
            ? _ip(value, slamWindowEnd, reboundWindowEnd, Curves.easeOutCubic)
            : 0.0;
        final slamPulse = heavyImpact ? sin(slamT * pi) : 0.0;
        final verticalKick =
            (-anticipationT * 12) + (slamPulse * 22) - (reboundT * 7);
        final slamScaleX =
            1 + (profile.heavyImpactStretch * slamPulse) - (reboundT * 0.02);
        final slamScaleY =
            1 - (profile.heavyImpactSquash * slamPulse) + (reboundT * 0.03);
        final slamTiltX = -profile.heavyImpactTilt * slamPulse;

        return Stack(
          children: [
            Positioned(
              left: drawnRect.left,
              top: drawnRect.top,
              width: drawnRect.width,
              height: drawnRect.height,
              child: Opacity(
                opacity: fadeOpacity,
                child: RepaintBoundary(
                  child: _AttackImpactTransform(
                    enabled: heavyImpact,
                    verticalOffset: verticalKick,
                    scaleX: slamScaleX,
                    scaleY: slamScaleY,
                    rotateX: slamTiltX,
                    child: Transform.rotate(
                      angle: drawnAngle,
                      child: _flipCard(
                        progress: _ip(
                          value,
                          profile.flipWindow.start,
                          profile.flipWindow.end,
                        ),
                        faceDown: _fillBox(
                          FaceDownCardWidget(width: drawnRect.width),
                        ),
                        faceUp: _fillBox(
                          CardWidget(card: drawnCard, width: to.width),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            for (int index = 0; index < charges.length; index++)
              _AttackChargeCard(
                animationValue: value,
                from: chargeSourceRect,
                revealTo: rowRects[index + 1],
                stackTo: _stackedRect(stackBase, index + 1),
                impactTo: _stackedRect(impactBase, index + 1),
                card: charges[index],
                start: _chargeStart(index),
                end: _chargeEnd(index),
                gatherT: gatherT,
                impactT: impactT,
                opacity: fadeOpacity,
                heavyImpact: heavyImpact,
                verticalKick: verticalKick,
                slamScaleX: slamScaleX,
                slamScaleY: slamScaleY,
                slamTiltX: slamTiltX,
              ),
            if (currentAttack > 0)
              Positioned(
                left: badgeAnchor.right + 12,
                top: badgeAnchor.center.dy - 14,
                child: Opacity(
                  opacity: fadeOpacity,
                  child: _AttackImpactTransform(
                    enabled: heavyImpact,
                    verticalOffset: verticalKick,
                    scaleX: slamScaleX,
                    scaleY: slamScaleY,
                    rotateX: slamTiltX * 0.55,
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
                            color: const Color(
                              0xFFf4a261,
                            ).withValues(alpha: 0.35),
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
              ),
            if (discardFrom != null)
              for (
                int index = 0;
                index < min(replacementPvCards.length, pvImpactRects.length);
                index++
              )
                _PvReplacementCard(
                  from: _discardDrawRect(
                    discardFrom!,
                    pvImpactRects[index],
                    index,
                  ),
                  to: pvImpactRects[index],
                  card: replacementPvCards[index],
                  progress: timeline.replacementProgress(value, index),
                  stackIndex: index,
                ),
            if (heavyImpact)
              const Positioned(
                key: ValueKey('attack-heavy-impact-wave'),
                left: 0,
                top: 0,
                width: 0,
                height: 0,
                child: SizedBox.shrink(),
              ),
          ],
        );
      },
    );
  }
}

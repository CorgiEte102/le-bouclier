import 'package:flutter/material.dart';

@immutable
class AnimationProfile {
  final Duration drawDuration;
  final Duration attackDuration;
  final RangeValues setupFlipWindow;
  final RangeValues shieldFlipWindow;
  final double chargeHandoffProgress;
  final RangeValues chargeCounterWindow;
  final RangeValues attackTravelWindow;
  final RangeValues flipWindow;
  final double chargeStagger;
  final double chargeRevealSpan;
  final RangeValues gatherWindow;
  final RangeValues impactWindow;
  final RangeValues shockwaveWindow;
  final int heavyImpactThreshold;
  final double shockwavePushDistance;
  final double heavyImpactTilt;
  final double heavyImpactSquash;
  final double heavyImpactStretch;

  const AnimationProfile({
    required this.drawDuration,
    required this.attackDuration,
    required this.setupFlipWindow,
    required this.shieldFlipWindow,
    required this.chargeHandoffProgress,
    required this.chargeCounterWindow,
    required this.attackTravelWindow,
    required this.flipWindow,
    required this.chargeStagger,
    required this.chargeRevealSpan,
    required this.gatherWindow,
    required this.impactWindow,
    required this.shockwaveWindow,
    required this.heavyImpactThreshold,
    required this.shockwavePushDistance,
    required this.heavyImpactTilt,
    required this.heavyImpactSquash,
    required this.heavyImpactStretch,
  });

  static const production = AnimationProfile(
    drawDuration: Duration(seconds: 2),
    attackDuration: Duration(milliseconds: 6000),
    setupFlipWindow: RangeValues(0.74, 1.0),
    shieldFlipWindow: RangeValues(0.72, 0.90),
    chargeHandoffProgress: 0.96,
    chargeCounterWindow: RangeValues(0.97, 1.00),
    attackTravelWindow: RangeValues(0.00, 0.22),
    flipWindow: RangeValues(0.20, 0.44),
    chargeStagger: 0.09,
    chargeRevealSpan: 0.21,
    gatherWindow: RangeValues(0.62, 0.74),
    impactWindow: RangeValues(0.74, 0.84),
    shockwaveWindow: RangeValues(0.86, 1.00),
    heavyImpactThreshold: 14,
    shockwavePushDistance: 24,
    heavyImpactTilt: 0.30,
    heavyImpactSquash: 0.18,
    heavyImpactStretch: 0.10,
  );

  bool isHeavyImpact(int attackValue) => attackValue > heavyImpactThreshold;

  AnimationProfile copyWith({
    Duration? drawDuration,
    Duration? attackDuration,
    RangeValues? setupFlipWindow,
    RangeValues? shieldFlipWindow,
    double? chargeHandoffProgress,
    RangeValues? chargeCounterWindow,
    RangeValues? attackTravelWindow,
    RangeValues? flipWindow,
    double? chargeStagger,
    double? chargeRevealSpan,
    RangeValues? gatherWindow,
    RangeValues? impactWindow,
    RangeValues? shockwaveWindow,
    int? heavyImpactThreshold,
    double? shockwavePushDistance,
    double? heavyImpactTilt,
    double? heavyImpactSquash,
    double? heavyImpactStretch,
  }) {
    return AnimationProfile(
      drawDuration: drawDuration ?? this.drawDuration,
      attackDuration: attackDuration ?? this.attackDuration,
      setupFlipWindow: setupFlipWindow ?? this.setupFlipWindow,
      shieldFlipWindow: shieldFlipWindow ?? this.shieldFlipWindow,
      chargeHandoffProgress:
          chargeHandoffProgress ?? this.chargeHandoffProgress,
      chargeCounterWindow: chargeCounterWindow ?? this.chargeCounterWindow,
      attackTravelWindow: attackTravelWindow ?? this.attackTravelWindow,
      flipWindow: flipWindow ?? this.flipWindow,
      chargeStagger: chargeStagger ?? this.chargeStagger,
      chargeRevealSpan: chargeRevealSpan ?? this.chargeRevealSpan,
      gatherWindow: gatherWindow ?? this.gatherWindow,
      impactWindow: impactWindow ?? this.impactWindow,
      shockwaveWindow: shockwaveWindow ?? this.shockwaveWindow,
      heavyImpactThreshold: heavyImpactThreshold ?? this.heavyImpactThreshold,
      shockwavePushDistance:
          shockwavePushDistance ?? this.shockwavePushDistance,
      heavyImpactTilt: heavyImpactTilt ?? this.heavyImpactTilt,
      heavyImpactSquash: heavyImpactSquash ?? this.heavyImpactSquash,
      heavyImpactStretch: heavyImpactStretch ?? this.heavyImpactStretch,
    );
  }
}

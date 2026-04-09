import 'package:flutter/material.dart';

@immutable
class PlayerZoneVisualEffects {
  final ShieldEffectState shield;
  final Map<int, PvEffectState> pv;
  final ChargeEffectState charge;

  const PlayerZoneVisualEffects({
    this.shield = ShieldEffectState.none,
    this.pv = const <int, PvEffectState>{},
    this.charge = ChargeEffectState.none,
  });

  static const none = PlayerZoneVisualEffects();

  bool get isEmpty =>
      !shield.isVisible &&
      pv.values.every((effect) => !effect.isVisible) &&
      !charge.isVisible;
}

@immutable
class ShieldEffectState {
  final double progress;
  final bool cracked;

  const ShieldEffectState({this.progress = 0, this.cracked = false});

  static const none = ShieldEffectState();

  bool get isVisible => progress > 0.001;
}

@immutable
class PvEffectState {
  final double progress;

  const PvEffectState({this.progress = 0});

  static const none = PvEffectState();

  bool get isVisible => progress > 0.001;
}

@immutable
class ChargeEffectState {
  final bool managesCounter;
  final double counterProgress;

  const ChargeEffectState({
    this.managesCounter = false,
    this.counterProgress = 0,
  });

  static const none = ChargeEffectState();

  bool get isVisible => managesCounter || counterProgress > 0.001;

  factory ChargeEffectState.counterReveal({
    required double progress,
    required RangeValues window,
  }) {
    final counterProgress = Curves.easeOut.transform(
      ((progress - window.start) / (window.end - window.start)).clamp(0.0, 1.0),
    );

    return ChargeEffectState(
      managesCounter: true,
      counterProgress: counterProgress,
    );
  }
}

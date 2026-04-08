import 'package:flutter/material.dart';

@immutable
class PlayerZoneVisualEffects {
  final ShieldEffectState shield;
  final Map<int, PvEffectState> pv;

  const PlayerZoneVisualEffects({
    this.shield = ShieldEffectState.none,
    this.pv = const <int, PvEffectState>{},
  });

  static const none = PlayerZoneVisualEffects();

  bool get isEmpty =>
      !shield.isVisible && pv.values.every((effect) => !effect.isVisible);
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

import 'dart:math';

import 'package:flutter/material.dart';

import 'animation_profile.dart';

class AttackPhaseTimeline {
  final AnimationProfile profile;
  final int touchedPvCount;
  final int replacementCount;

  const AttackPhaseTimeline({
    required this.profile,
    required this.touchedPvCount,
    required this.replacementCount,
  });

  double _fraction(Duration duration) {
    return duration.inMicroseconds /
        max(1, profile.attackDuration.inMicroseconds).toDouble();
  }

  double _progress(
    double value,
    double start,
    double end, [
    Curve curve = Curves.easeInOutCubic,
  ]) {
    if (value <= start) return 0;
    if (value >= end) return 1;
    return curve.transform((value - start) / (end - start));
  }

  double get shieldStart => profile.impactWindow.start;

  double get shieldEnd =>
      min(1.0, shieldStart + _fraction(const Duration(milliseconds: 260)));

  double get pvStart =>
      min(1.0, shieldEnd + _fraction(const Duration(milliseconds: 90)));

  double get pvCascadeGap => _fraction(const Duration(milliseconds: 100));

  double get pvPulseSpan => _fraction(const Duration(milliseconds: 260));

  double get pvEnd {
    if (touchedPvCount == 0) return pvStart;
    return min(
      1.0,
      pvStart + (touchedPvCount - 1) * pvCascadeGap + pvPulseSpan,
    );
  }

  double get replacementDelay => _fraction(const Duration(milliseconds: 260));

  double get replacementTravel => _fraction(const Duration(milliseconds: 500));

  double get replacementGap => _fraction(const Duration(milliseconds: 120));

  double get replacementTailPadding =>
      _fraction(const Duration(milliseconds: 120));

  double shieldImpactProgress(double value) {
    return _progress(value, shieldStart, shieldEnd, Curves.easeOutCubic);
  }

  double pvStartFor(int index) => min(1.0, pvStart + index * pvCascadeGap);

  double pvEndFor(int index) => min(1.0, pvStartFor(index) + pvPulseSpan);

  double pvImpactProgress(double value, int index) {
    final start = pvStartFor(index);
    final end = pvEndFor(index);
    return _progress(value, start, end, Curves.easeOutCubic);
  }

  double replacementStartFor(int index) {
    final remainingAfter = max(0, replacementCount - index - 1);
    final desiredStart = pvEnd + replacementDelay + index * replacementGap;
    final latestStart =
        1.0 -
        replacementTailPadding -
        replacementTravel -
        remainingAfter * replacementGap;
    return min(max(0.0, latestStart), min(1.0, desiredStart));
  }

  double replacementProgress(double value, int index) {
    if (replacementCount == 0) return 0;

    final start = replacementStartFor(index);
    final end = min(1.0, start + replacementTravel);
    if (end <= start) return value >= 1.0 ? 1.0 : 0.0;
    return _progress(value, start, end, Curves.easeInOutCubic);
  }
}

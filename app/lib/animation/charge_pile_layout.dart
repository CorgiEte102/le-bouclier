import 'package:flutter/material.dart';

@immutable
class ChargePileCardPlacement {
  final Rect rect;
  final double angle;

  const ChargePileCardPlacement({required this.rect, required this.angle});
}

@immutable
class ChargePileLayout {
  static const int maxVisibleCards = 4;

  final double cardWidth;
  final double cardHeight;
  final Size size;
  final Rect landingRect;
  final List<ChargePileCardPlacement> visibleCards;
  final Offset counterOffset;
  final double counterWidth;

  const ChargePileLayout({
    required this.cardWidth,
    required this.cardHeight,
    required this.size,
    required this.landingRect,
    required this.visibleCards,
    required this.counterOffset,
    required this.counterWidth,
  });

  factory ChargePileLayout.build({
    required int count,
    required bool compact,
    required double scale,
  }) {
    final cardWidth = (compact ? 28.0 : 36.0) * scale;
    final cardHeight = cardWidth * 1.4;
    final placements = _basePlacements(scale);
    final minTop = placements
        .map((placement) => placement.$1.dy)
        .reduce((a, b) => a < b ? a : b);
    final maxRight = placements
        .map((placement) => placement.$1.dx + cardWidth)
        .reduce((a, b) => a > b ? a : b);
    final maxBottom = placements
        .map((placement) => placement.$1.dy + cardHeight)
        .reduce((a, b) => a > b ? a : b);

    const visibleBaseCount = 1;
    final visibleCount = count.clamp(
      visibleBaseCount,
      ChargePileLayout.maxVisibleCards,
    );
    final normalizedPlacements = [
      for (int index = 0; index < visibleCount; index++)
        ChargePileCardPlacement(
          rect: Rect.fromLTWH(
            placements[index].$1.dx,
            placements[index].$1.dy - minTop,
            cardWidth,
            cardHeight,
          ),
          angle: placements[index].$2,
        ),
    ];

    final stackWidth = maxRight;
    final stackHeight = maxBottom - minTop;
    final counterGap = 4.0 * scale;
    final counterWidth = 28.0 * scale;
    final size = Size(
      stackWidth + counterGap + counterWidth,
      stackHeight,
    );

    return ChargePileLayout(
      cardWidth: cardWidth,
      cardHeight: cardHeight,
      size: size,
      landingRect: normalizedPlacements.first.rect,
      visibleCards: normalizedPlacements,
      counterOffset: Offset(
        stackWidth + counterGap,
        (stackHeight - (compact ? 11.0 : 12.0) * scale) / 2,
      ),
      counterWidth: counterWidth,
    );
  }

  static List<(Offset, double)> _basePlacements(double scale) => <(Offset, double)>[
    (Offset.zero, 0.0),
    (Offset(8.0 * scale, 1.2 * scale), -0.045),
    (Offset(15.5 * scale, -0.8 * scale), 0.038),
    (Offset(22.0 * scale, 0.9 * scale), -0.03),
  ];
}

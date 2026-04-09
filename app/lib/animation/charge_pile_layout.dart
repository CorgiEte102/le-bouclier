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
  static const double _compactBaseCardWidth = 28.0;
  static const double _counterGapRatio = 4.0 / _compactBaseCardWidth;
  static const double _counterWidthRatio = 28.0 / _compactBaseCardWidth;

  final int totalCount;
  final double cardWidth;
  final double cardHeight;
  final Size size;
  final Rect landingRect;
  final List<ChargePileCardPlacement> visibleCards;
  final Offset counterOffset;
  final double counterWidth;

  const ChargePileLayout({
    required this.totalCount,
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
    return _buildForCardWidth(
      totalCount: count,
      cardWidth: cardWidth,
      counterHeight: (compact ? 11.0 : 12.0) * scale,
    );
  }

  factory ChargePileLayout.fromLandingRect({
    required Rect landingRectInScene,
    required int count,
  }) {
    return _buildForCardWidth(
      totalCount: count,
      cardWidth: landingRectInScene.width,
      counterHeight: landingRectInScene.width * 0.36,
    );
  }

  int get visibleCount => visibleCards.length;

  ChargePileCardPlacement get newCardPlacement => visibleCards.last;

  Rect rectForVisibleIndexInScene(Rect landingRectInScene, int index) {
    final resolvedIndex = index.clamp(0, visibleCards.length - 1);
    final sceneOrigin = landingRectInScene.topLeft - landingRect.topLeft;
    return visibleCards[resolvedIndex].rect.shift(sceneOrigin);
  }

  Rect rectForNewCardInScene(Rect landingRectInScene) {
    return rectForVisibleIndexInScene(landingRectInScene, visibleCards.length - 1);
  }

  static ChargePileLayout _buildForCardWidth({
    required int totalCount,
    required double cardWidth,
    required double counterHeight,
  }) {
    final cardHeight = cardWidth * 1.4;
    final placements = _basePlacements(cardWidth);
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
    final visibleCount = totalCount.clamp(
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
    final counterGap = cardWidth * _counterGapRatio;
    final counterWidth = cardWidth * _counterWidthRatio;

    return ChargePileLayout(
      totalCount: totalCount,
      cardWidth: cardWidth,
      cardHeight: cardHeight,
      size: Size(stackWidth + counterGap + counterWidth, stackHeight),
      landingRect: normalizedPlacements.first.rect,
      visibleCards: normalizedPlacements,
      counterOffset: Offset(
        stackWidth + counterGap,
        (stackHeight - counterHeight) / 2,
      ),
      counterWidth: counterWidth,
    );
  }

  static List<(Offset, double)> _basePlacements(double cardWidth) => <(Offset, double)>[
    (Offset.zero, 0.0),
    (Offset(cardWidth * 0.286, cardWidth * 0.043), -0.045),
    (Offset(cardWidth * 0.554, cardWidth * -0.029), 0.038),
    (Offset(cardWidth * 0.786, cardWidth * 0.032), -0.03),
  ];
}

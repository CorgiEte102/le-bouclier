import 'dart:math';

import 'package:flutter/material.dart';

class TableSceneGeometryConfig {
  final double naturalWidth;
  final double naturalHeight;
  final double minScale;
  final double gap;
  final double sidePadding;
  final double topPadding;
  final double tableGap;
  final double tableWidthFactor;

  const TableSceneGeometryConfig({
    required this.naturalWidth,
    required this.naturalHeight,
    required this.minScale,
    required this.gap,
    required this.sidePadding,
    required this.topPadding,
    required this.tableGap,
    required this.tableWidthFactor,
  });
}

class TableSceneLayoutData {
  final double cx;
  final double cy;
  final double scale;
  final double tableWidth;
  final double tableHeight;
  final List<TableSeatPlacement> placements;

  const TableSceneLayoutData({
    required this.cx,
    required this.cy,
    required this.scale,
    required this.tableWidth,
    required this.tableHeight,
    required this.placements,
  });
}

class TableSeatPlacement {
  final double left;
  final double top;
  final double width;
  final double height;

  const TableSeatPlacement({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  double get right => left + width;

  Rect get rect => Rect.fromLTWH(left, top, width, height);
}

TableSceneLayoutData computeTableSceneLayout({
  required Size size,
  required int opponentCount,
  required TableSceneGeometryConfig config,
}) {
  final angles = _computeAngles(opponentCount);
  final cx = size.width / 2;
  final tableWidth = _tableWidthFor(size.width, config);
  final tableHeight = _tableHeightFor(size.height);

  TableSceneLayoutData? fallback;

  for (double scale = 1.0; scale >= config.minScale; scale -= 0.04) {
    final width = config.naturalWidth * scale;
    final height = config.naturalHeight * scale;
    final cy = min(
      size.height - 12.0 - tableHeight / 2,
      max(
        size.height * 0.60,
        config.topPadding + tableHeight / 2 + height + 18,
      ),
    );
    final rx = min(
      size.width / 2 - config.sidePadding - width / 2,
      tableWidth / 2 + width / 2 + 52,
    );
    final ry = min(
      cy - config.topPadding - height / 2,
      tableHeight / 2 + height / 2 + config.tableGap,
    );

    final placements = [
      for (final angle in angles)
        TableSeatPlacement(
          width: width,
          height: height,
          left: cx + rx * cos(angle) - width / 2,
          top: cy - ry * sin(angle) - height / 2,
        ),
    ];

    fallback ??= TableSceneLayoutData(
      cx: cx,
      cy: cy,
      scale: scale,
      tableWidth: tableWidth,
      tableHeight: tableHeight,
      placements: placements,
    );

    final hasOverflow = placements.any(
      (placement) =>
          placement.left < config.sidePadding ||
          placement.right > size.width - config.sidePadding ||
          placement.top < config.topPadding,
    );

    final tableRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: tableWidth,
      height: tableHeight,
    );
    final hasTableOverlap = placements.any(
      (placement) => placement.rect.overlaps(tableRect),
    );

    if (hasOverflow || _hasOverlap(placements, config.gap) || hasTableOverlap) {
      continue;
    }

    return TableSceneLayoutData(
      cx: cx,
      cy: cy,
      scale: scale,
      tableWidth: tableWidth,
      tableHeight: tableHeight,
      placements: placements,
    );
  }

  return fallback ??
      TableSceneLayoutData(
        cx: cx,
        cy: size.height * 0.58,
        scale: config.minScale,
        tableWidth: tableWidth,
        tableHeight: tableHeight,
        placements: const [],
      );
}

bool _hasOverlap(List<TableSeatPlacement> placements, double gap) {
  for (int i = 0; i < placements.length; i++) {
    for (int j = i + 1; j < placements.length; j++) {
      if (placements[i].rect
          .inflate(gap / 2)
          .overlaps(placements[j].rect.inflate(gap / 2))) {
        return true;
      }
    }
  }
  return false;
}

double _tableWidthFor(double width, TableSceneGeometryConfig config) {
  final maxWidth = max(320.0, width - config.sidePadding * 2);
  return min(width * config.tableWidthFactor, maxWidth);
}

double _tableHeightFor(double height) {
  return min(max(120.0, height * 0.34), 212.0);
}

List<double> _computeAngles(int count) {
  if (count == 0) return const [];
  if (count == 1) return const [pi / 2];
  if (count == 2) return const [pi * 0.84, pi * 0.16];

  final span = switch (count) {
    3 => pi,
    4 => pi * 1.10,
    _ => pi * 1.20,
  };
  final start = pi / 2 + span / 2;
  final end = pi / 2 - span / 2;

  return List.generate(
    count,
    (index) => start + (end - start) * (index / (count - 1)),
  );
}

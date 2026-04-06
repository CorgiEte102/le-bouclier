import 'dart:math';

import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import 'card_widget.dart';

const double _setupOpponentNaturalWidth = 200.0;
const double _setupOpponentNaturalHeight = 148.0;
const double _setupOpponentMinScale = 0.68;
const double _setupOpponentGap = 12.0;
const double _setupSidePadding = 16.0;
const double _setupTopPadding = 12.0;
const double _setupTableGap = 22.0;

class SetupTableLayout extends StatelessWidget {
  final List<PlayerState> players;
  final int seatCount;
  final String activePlayerUid;
  final String bottomPlayerUid;
  final List<GameCard> deck;
  final GlobalKey? deckKey;
  final Map<String, GlobalKey> shieldSlotKeys;
  final Map<String, List<GlobalKey>> pvSlotKeys;
  final String? interactivePlayerUid;
  final bool isAnimating;
  final ValueChanged<SetupPlacement>? onTapPlacement;

  const SetupTableLayout({
    super.key,
    required this.players,
    required this.seatCount,
    required this.activePlayerUid,
    required this.bottomPlayerUid,
    required this.deck,
    this.deckKey,
    this.shieldSlotKeys = const {},
    this.pvSlotKeys = const {},
    this.interactivePlayerUid,
    this.isAnimating = false,
    this.onTapPlacement,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPlayer = players.firstWhere((p) => p.uid == bottomPlayerUid);
    final opponents = _sortOpponents(bottomPlayer);

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final layout = _computeSceneLayout(
                constraints.biggest,
                opponents.length,
              );

              return ClipRect(
                child: Stack(
                  children: [
                    Positioned(
                      left: layout.cx - layout.tableWidth / 2,
                      top: layout.cy - layout.tableHeight / 2,
                      width: layout.tableWidth,
                      height: layout.tableHeight,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF0d2137),
                          borderRadius: BorderRadius.circular(120),
                          border: Border.all(color: Colors.white10, width: 2),
                        ),
                      ),
                    ),
                    Positioned(
                      left: layout.cx - 23,
                      top: layout.cy - 34,
                      child: _DeckPile(key: deckKey, count: deck.length),
                    ),
                    for (int i = 0; i < opponents.length; i++)
                      Positioned(
                        left: layout.placements[i].left,
                        top: layout.placements[i].top,
                        width: layout.placements[i].width,
                        child: _buildSeat(
                          player: opponents[i],
                          compact: true,
                          scale: layout.scale,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: _buildSeat(player: bottomPlayer, compact: false, scale: 1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSeat({
    required PlayerState player,
    required bool compact,
    required double scale,
  }) {
    final canInteract = player.uid == interactivePlayerUid && !isAnimating;
    final nextPvIndex = player.pvCards.length.clamp(0, 2);

    return _SetupPlayerZone(
      player: player,
      isActive: player.uid == activePlayerUid,
      isCurrentUser: player.uid == bottomPlayerUid,
      compact: compact,
      scale: scale,
      shieldSlotKey: shieldSlotKeys[player.uid],
      pvKeys: pvSlotKeys[player.uid] ?? const <GlobalKey>[],
      highlightedShield: canInteract && player.shield == null,
      highlightedPvIndex: canInteract && player.shield != null && player.pvCards.length < 3
          ? nextPvIndex
          : null,
      onTapShield: canInteract && player.shield == null
          ? () => onTapPlacement?.call(SetupPlacement.shield)
          : null,
      onTapPv: canInteract && player.shield != null && player.pvCards.length < 3
          ? () => onTapPlacement?.call(SetupPlacement.pv)
          : null,
    );
  }

  List<PlayerState> _sortOpponents(PlayerState bottomPlayer) {
    final opponents = players.where((p) => p.uid != bottomPlayer.uid).toList();
    opponents.sort((a, b) {
      final aDistance = _seatDistance(bottomPlayer.seat, a.seat);
      final bDistance = _seatDistance(bottomPlayer.seat, b.seat);
      return aDistance.compareTo(bDistance);
    });
    return opponents;
  }

  int _seatDistance(int fromSeat, int toSeat) {
    return (toSeat - fromSeat + seatCount) % seatCount;
  }

  _SetupSceneLayout _computeSceneLayout(Size size, int opponentCount) {
    final angles = _computeAngles(opponentCount);
    final cx = size.width / 2;
    final tableWidth = _tableWidthFor(size.width);
    final tableHeight = _tableHeightFor(size.height);

    _SetupSceneLayout? fallback;

    for (double scale = 1.0; scale >= _setupOpponentMinScale; scale -= 0.04) {
      final width = _setupOpponentNaturalWidth * scale;
      final height = _setupOpponentNaturalHeight * scale;
      final cy = min(
        size.height - 12.0 - tableHeight / 2,
        max(
          size.height * 0.60,
          _setupTopPadding + tableHeight / 2 + height + 18,
        ),
      );
      final rx = min(
        size.width / 2 - _setupSidePadding - width / 2,
        tableWidth / 2 + width / 2 + 46,
      );
      final ry = min(
        cy - _setupTopPadding - height / 2,
        tableHeight / 2 + height / 2 + _setupTableGap,
      );

      final placements = [
        for (final angle in angles)
          _OpponentPlacement(
            width: width,
            height: height,
            left: cx + rx * cos(angle) - width / 2,
            top: cy - ry * sin(angle) - height / 2,
          ),
      ];

      fallback ??= _SetupSceneLayout(
        cx: cx,
        cy: cy,
        scale: scale,
        tableWidth: tableWidth,
        tableHeight: tableHeight,
        placements: placements,
      );

      final hasOverflow = placements.any(
        (placement) =>
            placement.left < _setupSidePadding ||
            placement.right > size.width - _setupSidePadding ||
            placement.top < _setupTopPadding,
      );

      final tableRect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: tableWidth,
        height: tableHeight,
      );
      final hasTableOverlap = placements.any((p) => p.rect.overlaps(tableRect));

      if (hasOverflow || _hasOverlap(placements) || hasTableOverlap) {
        continue;
      }

      return _SetupSceneLayout(
        cx: cx,
        cy: cy,
        scale: scale,
        tableWidth: tableWidth,
        tableHeight: tableHeight,
        placements: placements,
      );
    }

    return fallback ??
        _SetupSceneLayout(
          cx: cx,
          cy: size.height * 0.58,
          scale: _setupOpponentMinScale,
          tableWidth: tableWidth,
          tableHeight: tableHeight,
          placements: const [],
        );
  }

  bool _hasOverlap(List<_OpponentPlacement> placements) {
    for (int i = 0; i < placements.length; i++) {
      for (int j = i + 1; j < placements.length; j++) {
        if (placements[i].rect
            .inflate(_setupOpponentGap / 2)
            .overlaps(placements[j].rect.inflate(_setupOpponentGap / 2))) {
          return true;
        }
      }
    }
    return false;
  }

  double _tableWidthFor(double width) {
    final maxWidth = max(320.0, width - _setupSidePadding * 2);
    return min(width * 0.54, maxWidth);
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
}

class _SetupPlayerZone extends StatelessWidget {
  final PlayerState player;
  final bool isActive;
  final bool isCurrentUser;
  final bool compact;
  final double scale;
  final GlobalKey? shieldSlotKey;
  final List<GlobalKey> pvKeys;
  final bool highlightedShield;
  final int? highlightedPvIndex;
  final VoidCallback? onTapShield;
  final VoidCallback? onTapPv;

  const _SetupPlayerZone({
    required this.player,
    required this.isActive,
    required this.isCurrentUser,
    required this.compact,
    required this.scale,
    this.shieldSlotKey,
    this.pvKeys = const <GlobalKey>[],
    this.highlightedShield = false,
    this.highlightedPvIndex,
    this.onTapShield,
    this.onTapPv,
  });

  double get _uiScale => scale.clamp(0.72, 1.0);

  @override
  Widget build(BuildContext context) {
    final cardW = (compact ? 34.0 : 46.0) * _uiScale;
    final pad = (compact ? 8.0 : 12.0) * _uiScale;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFF0f3460).withValues(alpha: 0.95)
            : const Color(0xFF16213e).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12 * _uiScale),
        border: Border.all(
          color: isActive
              ? const Color(0xFFe63946)
              : isCurrentUser
              ? const Color(0xFF457b9d)
              : Colors.white12,
          width: isActive ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  player.nickname,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: (compact ? 11 : 13) * _uiScale,
                  ),
                ),
              ),
              if (isActive)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 6 * _uiScale,
                    vertical: 2 * _uiScale,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFe63946).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'PIOCHE',
                    style: TextStyle(
                      color: const Color(0xFFf8fafc),
                      fontWeight: FontWeight.w800,
                      fontSize: (compact ? 8 : 9) * _uiScale,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: (compact ? 6 : 10) * _uiScale),
          _ShieldSlot(
            slotKey: shieldSlotKey,
            width: cardW,
            card: player.shield,
            highlighted: highlightedShield,
            onTap: onTapShield,
          ),
          SizedBox(height: (compact ? 6 : 10) * _uiScale),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < 3; i++) ...[
                _PvSlot(
                  slotKey: i < pvKeys.length ? pvKeys[i] : null,
                  width: cardW,
                  card: i < player.pvCards.length ? player.pvCards[i] : null,
                  highlighted: highlightedPvIndex == i,
                  onTap: highlightedPvIndex == i ? onTapPv : null,
                ),
                if (i < 2) SizedBox(width: 4 * _uiScale),
              ],
            ],
          ),
          SizedBox(height: (compact ? 6 : 9) * _uiScale),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'PV ',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: (compact ? 10 : 11) * _uiScale,
                    ),
                  ),
                  VectorGlyphText(
                    text: '${player.totalPv}',
                    color: Colors.white54,
                    height: (compact ? 10 : 11) * _uiScale,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShieldSlot extends StatelessWidget {
  final GlobalKey? slotKey;
  final double width;
  final GameCard? card;
  final bool highlighted;
  final VoidCallback? onTap;

  const _ShieldSlot({
    required this.slotKey,
    required this.width,
    required this.card,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = SizedBox(
      key: slotKey,
      width: width * 1.4,
      height: width,
      child: card != null
          ? ShieldCardWidget(card: card!, width: width)
          : _EmptySetupSlot(
              highlighted: highlighted,
              label: 'Bouclier',
              width: width * 1.4,
              height: width,
            ),
    );

    if (onTap == null) return child;
    return GestureDetector(onTap: onTap, child: child);
  }
}

class _PvSlot extends StatelessWidget {
  final GlobalKey? slotKey;
  final double width;
  final GameCard? card;
  final bool highlighted;
  final VoidCallback? onTap;

  const _PvSlot({
    required this.slotKey,
    required this.width,
    required this.card,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = SizedBox(
      key: slotKey,
      width: width,
      height: width * 1.4,
      child: card != null
          ? CardWidget(card: card!, width: width)
          : _EmptySetupSlot(
              highlighted: highlighted,
              label: 'PV',
              width: width,
              height: width * 1.4,
            ),
    );

    if (onTap == null) return child;
    return GestureDetector(onTap: onTap, child: child);
  }
}

class _EmptySetupSlot extends StatelessWidget {
  final bool highlighted;
  final String label;
  final double width;
  final double height;

  const _EmptySetupSlot({
    required this.highlighted,
    required this.label,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: highlighted
            ? const Color(0xFFf4a261).withValues(alpha: 0.12)
            : const Color(0xFF111827).withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: highlighted ? const Color(0xFFf4a261) : Colors.white12,
          width: highlighted ? 1.6 : 1,
        ),
      ),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: highlighted ? const Color(0xFFf8fafc) : Colors.white24,
            fontSize: min(width, height) * 0.24,
            fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _DeckPile extends StatelessWidget {
  final int count;

  const _DeckPile({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 46,
          height: 68,
          child: Stack(
            children: [
              for (int i = 0; i < min(4, count); i++)
                Positioned(
                  bottom: i * 1.5,
                  left: 0,
                  right: 0,
                  child: const FaceDownCardWidget(width: 44),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        VectorGlyphText(text: '$count', color: Colors.white38, height: 11),
      ],
    );
  }
}

class _SetupSceneLayout {
  final double cx;
  final double cy;
  final double scale;
  final double tableWidth;
  final double tableHeight;
  final List<_OpponentPlacement> placements;

  const _SetupSceneLayout({
    required this.cx,
    required this.cy,
    required this.scale,
    required this.tableWidth,
    required this.tableHeight,
    required this.placements,
  });
}

class _OpponentPlacement {
  final double left;
  final double top;
  final double width;
  final double height;

  const _OpponentPlacement({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  double get right => left + width;

  Rect get rect => Rect.fromLTWH(left, top, width, height);
}

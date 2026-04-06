import 'dart:math';

import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import 'card_widget.dart';
import 'player_zone.dart';

const double kCardW = 44.0;
const double kCardH = 62.0;

const double _opponentNaturalWidth = 196.0;
const double _opponentNaturalHeight = 168.0;
const double _opponentMinScale = 0.68;
const double _opponentGap = 12.0;
const double _tableSidePadding = 16.0;
const double _tableTopPadding = 12.0;
const double _opponentTableGap = 26.0;

class TableLayout extends StatelessWidget {
  final List<PlayerState> players;
  final int seatCount;
  final String activePlayerUid;
  final String bottomPlayerUid;
  final List<GameCard> deck;
  final List<GameCard> discardPile;
  final String? selectedTargetUid;
  final bool isSelectingTarget;
  final bool canTargetSelf;
  final void Function(String uid) onTapPlayer;
  final GameCard? pendingCard;
  final bool showPendingFaceUp;
  final GlobalKey? deckKey;
  final Map<String, GlobalKey> playerZoneKeys;
  final Map<String, GlobalKey> pendingCardSlotKeys;
  final Map<String, GlobalKey> shieldKeys;
  final Map<String, GlobalKey> chargeKeys;
  final Map<String, List<GlobalKey>> pvKeys;
  final String? hiddenShieldUid;
  final String? hiddenChargesUid;

  const TableLayout({
    super.key,
    required this.players,
    required this.seatCount,
    required this.activePlayerUid,
    required this.bottomPlayerUid,
    required this.deck,
    required this.discardPile,
    required this.selectedTargetUid,
    required this.isSelectingTarget,
    required this.canTargetSelf,
    required this.onTapPlayer,
    this.pendingCard,
    this.showPendingFaceUp = false,
    this.deckKey,
    this.playerZoneKeys = const {},
    this.pendingCardSlotKeys = const {},
    this.shieldKeys = const {},
    this.chargeKeys = const {},
    this.pvKeys = const {},
    this.hiddenShieldUid,
    this.hiddenChargesUid,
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
                      left: layout.cx - 80,
                      top: layout.cy - 44,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _DeckPile(key: deckKey, count: deck.length),
                          const SizedBox(width: 20),
                          _DiscardPile(cards: discardPile),
                        ],
                      ),
                    ),
                    for (int i = 0; i < opponents.length; i++)
                      Positioned(
                        left: layout.placements[i].left,
                        top: layout.placements[i].top,
                        width: layout.placements[i].width,
                        child: _buildOpponentTile(
                          player: opponents[i],
                          tileWidth: layout.placements[i].width,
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
          padding: const EdgeInsets.only(top: 6),
          child: Center(
            child: _PendingCardSlot(
              slotKey: pendingCardSlotKeys[bottomPlayer.uid],
              card: pendingCard,
              showFaceUp: showPendingFaceUp,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: GestureDetector(
                onTap: (isSelectingTarget && canTargetSelf)
                    ? () => onTapPlayer(bottomPlayer.uid)
                    : null,
                child: PlayerZone(
                  key: playerZoneKeys[bottomPlayer.uid],
                  player: bottomPlayer,
                  isActive: bottomPlayer.uid == activePlayerUid,
                  isCurrentUser: true,
                  compact: true,
                  isSelected: selectedTargetUid == bottomPlayer.uid,
                  shieldKey: shieldKeys[bottomPlayer.uid],
                  pvKeys: pvKeys[bottomPlayer.uid] ?? const <GlobalKey>[],
                  hideShield: hiddenShieldUid == bottomPlayer.uid,
                  chargesKey: chargeKeys[bottomPlayer.uid],
                  hideCharges: hiddenChargesUid == bottomPlayer.uid,
                ),
              ),
            ),
          ),
        ),
      ],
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

  _TableSceneLayout _computeSceneLayout(Size size, int opponentCount) {
    final angles = _computeAngles(opponentCount);
    final cx = size.width / 2;
    final tableWidth = _tableWidthFor(size.width);
    final tableHeight = _tableHeightFor(size.height);

    _TableSceneLayout? fallback;

    for (double scale = 1.0; scale >= _opponentMinScale; scale -= 0.04) {
      final width = _opponentNaturalWidth * scale;
      final panelHeight = _opponentNaturalHeight * scale;
      final height = panelHeight + (kCardH * scale) + (8 * scale);
      final cy = min(
        size.height - 12.0 - tableHeight / 2,
        max(
          size.height * 0.60,
          _tableTopPadding + tableHeight / 2 + height + 16,
        ),
      );
      final rx = min(
        size.width / 2 - _tableSidePadding - width / 2,
        tableWidth / 2 + width / 2 + 52,
      );
      final ry = min(
        cy - _tableTopPadding - height / 2,
        tableHeight / 2 + height / 2 + _opponentTableGap,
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

      fallback ??= _TableSceneLayout(
        cx: cx,
        cy: cy,
        scale: scale,
        tableWidth: tableWidth,
        tableHeight: tableHeight,
        placements: placements,
      );

      final hasOverflow = placements.any(
        (placement) =>
            placement.left < _tableSidePadding ||
            placement.right > size.width - _tableSidePadding ||
            placement.top < _tableTopPadding,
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

      return _TableSceneLayout(
        cx: cx,
        cy: cy,
        scale: scale,
        tableWidth: tableWidth,
        tableHeight: tableHeight,
        placements: placements,
      );
    }

    return fallback ??
        _TableSceneLayout(
          cx: cx,
          cy: size.height * 0.58,
          scale: _opponentMinScale,
          tableWidth: tableWidth,
          tableHeight: tableHeight,
          placements: const [],
        );
  }

  bool _hasOverlap(List<_OpponentPlacement> placements) {
    for (int i = 0; i < placements.length; i++) {
      for (int j = i + 1; j < placements.length; j++) {
        if (placements[i].rect
            .inflate(_opponentGap / 2)
            .overlaps(placements[j].rect.inflate(_opponentGap / 2))) {
          return true;
        }
      }
    }
    return false;
  }

  double _tableWidthFor(double width) {
    final maxWidth = max(320.0, width - _tableSidePadding * 2);
    return min(width * 0.52, maxWidth);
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

  Widget _buildOpponentTile({
    required PlayerState player,
    required double tileWidth,
    required double scale,
  }) {
    final isSelected = player.uid == selectedTargetUid;

    return SizedBox(
      width: tileWidth,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: isSelectingTarget ? () => onTapPlayer(player.uid) : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlayerZone(
              key: playerZoneKeys[player.uid],
              player: player,
              isActive: player.uid == activePlayerUid,
              isCurrentUser: false,
              compact: true,
              isSelected: isSelected,
              scale: scale,
              shieldKey: shieldKeys[player.uid],
              pvKeys: pvKeys[player.uid] ?? const <GlobalKey>[],
              hideShield: hiddenShieldUid == player.uid,
              chargesKey: chargeKeys[player.uid],
              hideCharges: hiddenChargesUid == player.uid,
            ),
            SizedBox(height: 4 * scale),
            _PendingCardSlot(
              slotKey: pendingCardSlotKeys[player.uid],
              scale: scale,
              card: null,
              showFaceUp: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingCardSlot extends StatelessWidget {
  final GlobalKey? slotKey;
  final GameCard? card;
  final bool showFaceUp;
  final double scale;

  const _PendingCardSlot({
    this.slotKey,
    this.card,
    this.showFaceUp = false,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final slotWidth = kCardW * scale;
    final slotHeight = kCardH * scale;

    return SizedBox(
      key: slotKey,
      width: slotWidth,
      height: slotHeight,
      child: card == null
          ? const SizedBox.shrink()
          : showFaceUp
          ? CardWidget(card: card!, width: slotWidth)
          : Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFf4a261), width: 1.5),
                borderRadius: BorderRadius.circular(8 * scale),
              ),
              child: FaceDownCardWidget(width: slotWidth),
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
                  child: FaceDownCardWidget(width: kCardW),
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

class _DiscardPile extends StatelessWidget {
  final List<GameCard> cards;

  const _DiscardPile({required this.cards});

  static const _rotations = [-0.12, 0.18, -0.06, 0.22, -0.15];
  static const _offsets = [
    Offset(2, 1),
    Offset(-3, 2),
    Offset(1, -2),
    Offset(-1, 3),
    Offset(3, -1),
  ];

  @override
  Widget build(BuildContext context) {
    final visible = cards.take(5).toList();
    if (visible.isEmpty) {
      return SizedBox(
        width: 54,
        height: 76,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white12),
            borderRadius: BorderRadius.circular(7),
          ),
          child: const Center(
            child: Text(
              '\u2205',
              style: TextStyle(color: Colors.white12, fontSize: 18),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: 58,
      height: 76,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (int i = 0; i < visible.length; i++)
            Transform.translate(
              offset: _offsets[i % _offsets.length],
              child: Transform.rotate(
                angle: _rotations[i % _rotations.length],
                child: CardWidget(card: visible[i], width: kCardW),
              ),
            ),
        ],
      ),
    );
  }
}

class _TableSceneLayout {
  final double cx;
  final double cy;
  final double scale;
  final double tableWidth;
  final double tableHeight;
  final List<_OpponentPlacement> placements;

  const _TableSceneLayout({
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

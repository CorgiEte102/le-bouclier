import 'dart:math';

import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import '../animation/player_zone_visual_effects.dart';
import '../animation/scene_anchor_registry.dart';
import 'card_widget.dart';
import 'player_zone.dart';
import 'table_scene_layout.dart';

const double kCardW = 44.0;
const double kCardH = 62.0;

const _tableGeometry = TableSceneGeometryConfig(
  naturalWidth: 196.0,
  naturalHeight: 238.0,
  minScale: 0.68,
  gap: 12.0,
  sidePadding: 16.0,
  topPadding: 12.0,
  tableGap: 26.0,
  tableWidthFactor: 0.52,
);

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
  final SceneAnchorRegistry anchors;
  final Map<String, PlayerZoneVisualEffects> playerEffects;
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
    required this.anchors,
    this.playerEffects = const {},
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
                          _DeckPile(key: anchors.deckKey, count: deck.length),
                          const SizedBox(width: 20),
                          _DiscardPile(
                            key: anchors.discardKey,
                            cards: discardPile,
                          ),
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
              slotKey: anchors.pendingKeyFor(bottomPlayer.uid),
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
                  key: ValueKey('zone_${bottomPlayer.uid}'),
                  player: bottomPlayer,
                  isActive: bottomPlayer.uid == activePlayerUid,
                  isCurrentUser: true,
                  compact: true,
                  isSelected: selectedTargetUid == bottomPlayer.uid,
                  anchors: anchors.playingAnchorsFor(bottomPlayer),
                  visualEffects:
                      playerEffects[bottomPlayer.uid] ??
                      PlayerZoneVisualEffects.none,
                  hideShield: hiddenShieldUid == bottomPlayer.uid,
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
    final layout = computeTableSceneLayout(
      size: size,
      opponentCount: opponentCount,
      config: _tableGeometry,
    );

    return _TableSceneLayout(
      cx: layout.cx,
      cy: layout.cy,
      scale: layout.scale,
      tableWidth: layout.tableWidth,
      tableHeight: layout.tableHeight,
      placements: [
        for (final placement in layout.placements)
          _OpponentPlacement(
            left: placement.left,
            top: placement.top,
            width: placement.width,
            height: placement.height,
          ),
      ],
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
              key: ValueKey('zone_${player.uid}'),
              player: player,
              isActive: player.uid == activePlayerUid,
              isCurrentUser: false,
              compact: true,
              isSelected: isSelected,
              scale: scale,
              anchors: anchors.playingAnchorsFor(player),
              visualEffects:
                  playerEffects[player.uid] ?? PlayerZoneVisualEffects.none,
              hideShield: hiddenShieldUid == player.uid,
              hideCharges: hiddenChargesUid == player.uid,
            ),
            SizedBox(height: 4 * scale),
            _PendingCardSlot(
              slotKey: anchors.pendingKeyFor(player.uid),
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

  const _DiscardPile({super.key, required this.cards});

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

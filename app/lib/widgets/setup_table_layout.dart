import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import '../animation/scene_anchor_registry.dart';
import 'card_widget.dart';
import 'table_scene_layout.dart';

const _setupGeometry = TableSceneGeometryConfig(
  naturalWidth: 200.0,
  naturalHeight: 148.0,
  minScale: 0.68,
  gap: 12.0,
  sidePadding: 16.0,
  topPadding: 12.0,
  tableGap: 22.0,
  tableWidthFactor: 0.54,
);

class SetupTableLayout extends StatelessWidget {
  final List<PlayerState> players;
  final int seatCount;
  final String activePlayerUid;
  final String bottomPlayerUid;
  final List<GameCard> deck;
  final SceneAnchorRegistry anchors;

  const SetupTableLayout({
    super.key,
    required this.players,
    required this.seatCount,
    required this.activePlayerUid,
    required this.bottomPlayerUid,
    required this.deck,
    required this.anchors,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPlayer = players.firstWhere(
      (player) => player.uid == bottomPlayerUid,
    );
    final opponents = _sortOpponents(bottomPlayer);

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final layout = computeTableSceneLayout(
                size: constraints.biggest,
                opponentCount: opponents.length,
                config: _setupGeometry,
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
                      child: _DeckPile(
                        key: anchors.deckKey,
                        count: deck.length,
                      ),
                    ),
                    for (int index = 0; index < opponents.length; index++)
                      Positioned(
                        left: layout.placements[index].left,
                        top: layout.placements[index].top,
                        width: layout.placements[index].width,
                        child: _SetupPlayerZone(
                          player: opponents[index],
                          isActive: opponents[index].uid == activePlayerUid,
                          isCurrentUser: false,
                          compact: true,
                          scale: layout.scale,
                          anchors: anchors.setupAnchorsFor(opponents[index]),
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
              child: _SetupPlayerZone(
                player: bottomPlayer,
                isActive: bottomPlayer.uid == activePlayerUid,
                isCurrentUser: true,
                compact: false,
                scale: 1,
                anchors: anchors.setupAnchorsFor(bottomPlayer),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<PlayerState> _sortOpponents(PlayerState bottomPlayer) {
    final opponents = players
        .where((player) => player.uid != bottomPlayer.uid)
        .toList();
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
}

class _SetupPlayerZone extends StatelessWidget {
  final PlayerState player;
  final bool isActive;
  final bool isCurrentUser;
  final bool compact;
  final double scale;
  final PlayerZoneAnchors anchors;

  const _SetupPlayerZone({
    required this.player,
    required this.isActive,
    required this.isCurrentUser,
    required this.compact,
    required this.scale,
    required this.anchors,
  });

  double get _uiScale => scale.clamp(0.72, 1.0);

  @override
  Widget build(BuildContext context) {
    final cardWidth = (compact ? 34.0 : 46.0) * _uiScale;
    final padding = (compact ? 8.0 : 12.0) * _uiScale;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.all(padding),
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
            slotKey: anchors.shieldKey,
            width: cardWidth,
            card: player.shield,
          ),
          SizedBox(height: (compact ? 6 : 10) * _uiScale),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int index = 0; index < 3; index++) ...[
                _PvSlot(
                  slotKey: index < anchors.pvKeys.length
                      ? anchors.pvKeys[index]
                      : null,
                  width: cardWidth,
                  card: index < player.pvCards.length
                      ? player.pvCards[index]
                      : null,
                ),
                if (index < 2) SizedBox(width: 4 * _uiScale),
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

  const _ShieldSlot({
    required this.slotKey,
    required this.width,
    required this.card,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: slotKey,
      width: width * 1.4,
      height: width,
      child: card != null
          ? ShieldCardWidget(card: card!, width: width)
          : _EmptySetupSlot(
              label: 'Bouclier',
              width: width * 1.4,
              height: width,
            ),
    );
  }
}

class _PvSlot extends StatelessWidget {
  final GlobalKey? slotKey;
  final double width;
  final GameCard? card;

  const _PvSlot({
    required this.slotKey,
    required this.width,
    required this.card,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: slotKey,
      width: width,
      height: width * 1.4,
      child: card != null
          ? CardWidget(card: card!, width: width)
          : _EmptySetupSlot(label: 'PV', width: width, height: width * 1.4),
    );
  }
}

class _EmptySetupSlot extends StatelessWidget {
  final String label;
  final double width;
  final double height;

  const _EmptySetupSlot({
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
        color: const Color(0xFF111827).withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white12),
      ),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white24,
            fontSize: width < height ? width * 0.24 : height * 0.24,
            fontWeight: FontWeight.w500,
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
              for (int index = 0; index < (count > 4 ? 4 : count); index++)
                Positioned(
                  bottom: index * 1.5,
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

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import 'card_widget.dart';

class PlayerZone extends StatelessWidget {
  final PlayerState player;
  final bool isActive;
  final bool isCurrentUser;
  final bool compact;
  final bool isSelected;
  final double scale;
  final GlobalKey? shieldKey;
  final bool hideShield;
  final GlobalKey? chargesKey;
  final bool hideCharges;
  final List<GlobalKey> pvKeys;

  const PlayerZone({
    super.key,
    required this.player,
    required this.isActive,
    required this.isCurrentUser,
    this.compact = false,
    this.isSelected = false,
    this.scale = 1.0,
    this.shieldKey,
    this.hideShield = false,
    this.chargesKey,
    this.hideCharges = false,
    this.pvKeys = const <GlobalKey>[],
  });

  double get _uiScale => scale.clamp(0.72, 1.0);

  @override
  Widget build(BuildContext context) {
    final cardW = (compact ? 36.0 : 48.0) * _uiScale;
    final pad = (compact ? 8.0 : 12.0) * _uiScale;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFF0f3460).withValues(alpha: 0.95)
            : const Color(0xFF16213e).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12 * _uiScale),
        border: Border.all(
          color: isSelected
              ? const Color(0xFFf4a261)
              : isActive
              ? const Color(0xFFe63946)
              : Colors.white12,
          width: (isSelected || isActive ? 2 : 1) * _uiScale,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: const Color(0x55f4a261),
                  blurRadius: 8 * _uiScale,
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  player.nickname,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isActive ? Colors.white : Colors.white70,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    fontSize: (compact ? 11 : 13) * _uiScale,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (player.isBerserk)
                    _badge('\u26A1', const Color(0xFFe63946)),
                  if (isActive && !compact) _badge('JOUE', Colors.white12),
                ],
              ),
            ],
          ),
          SizedBox(height: (compact ? 6 : 8) * _uiScale),
          if (player.shield != null) ...[
            Center(
              child: Opacity(
                opacity: hideShield ? 0 : 1,
                child: Column(
                  children: [
                    SizedBox(
                      key: shieldKey,
                      child: ShieldCardWidget(
                        card: player.shield!,
                        width: cardW,
                      ),
                    ),
                    SizedBox(height: 2 * _uiScale),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: (compact ? 10 : 11) * _uiScale,
                          color: Colors.white54,
                        ),
                        SizedBox(width: 3 * _uiScale),
                        VectorGlyphText(
                          text: '${player.shieldValue}',
                          color: Colors.white54,
                          height: (compact ? 9 : 10) * _uiScale,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: (compact ? 4 : 6) * _uiScale),
          ],
          Wrap(
            alignment: WrapAlignment.center,
            runAlignment: WrapAlignment.center,
            spacing: 4 * _uiScale,
            runSpacing: 4 * _uiScale,
            children: [
              for (int i = 0; i < player.pvCards.length; i++)
                SizedBox(
                  key: i < pvKeys.length ? pvKeys[i] : null,
                  child: CardWidget(card: player.pvCards[i], width: cardW),
                ),
              if (player.charges.isNotEmpty)
                Opacity(
                  opacity: hideCharges ? 0 : 1,
                  child: _ChargesStack(
                    key: chargesKey,
                    count: player.charges.length,
                    compact: compact,
                    scale: _uiScale,
                  ),
                ),
            ],
          ),
          SizedBox(height: (compact ? 4 : 6) * _uiScale),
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
                      color: player.isBerserk
                          ? const Color(0xFFe63946)
                          : Colors.white54,
                      fontSize: (compact ? 10 : 11) * _uiScale,
                      fontWeight: player.isBerserk
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  VectorGlyphText(
                    text: '${player.totalPv}',
                    color: player.isBerserk
                        ? const Color(0xFFe63946)
                        : Colors.white54,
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

  Widget _badge(String label, Color color) {
    return Container(
      margin: EdgeInsets.only(left: 4 * _uiScale),
      padding: EdgeInsets.symmetric(
        horizontal: (compact ? 4 : 6) * _uiScale,
        vertical: 2 * _uiScale,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4 * _uiScale),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontSize: (compact ? 8 : 9) * _uiScale,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _ChargesStack extends StatelessWidget {
  final int count;
  final bool compact;
  final double scale;

  const _ChargesStack({
    super.key,
    required this.count,
    required this.compact,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final cw = (compact ? 28.0 : 36.0) * scale;
    final overlap = 8.0 * scale;
    final visibleCount = min(count, 4);
    final totalW = cw + (visibleCount - 1) * overlap;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: totalW,
          height: cw * 1.4,
          child: Stack(
            children: [
              for (int i = 0; i < visibleCount; i++)
                Positioned(
                  left: i * overlap,
                  child: FaceDownCardWidget(width: cw),
                ),
            ],
          ),
        ),
        SizedBox(width: 3 * scale),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '\u00D7',
              style: TextStyle(
                color: Colors.white38,
                fontSize: (compact ? 9 : 10) * scale,
              ),
            ),
            VectorGlyphText(
              text: '$count',
              color: Colors.white38,
              height: (compact ? 9 : 10) * scale,
            ),
          ],
        ),
      ],
    );
  }
}

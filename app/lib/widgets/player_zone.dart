import 'dart:math';

import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import '../animation/charge_pile_layout.dart';
import '../animation/player_zone_visual_effects.dart';
import '../animation/scene_anchor_registry.dart';
import 'card_widget.dart';

class PlayerZone extends StatelessWidget {
  final PlayerState player;
  final bool isActive;
  final bool isCurrentUser;
  final bool compact;
  final bool isSelected;
  final double scale;
  final PlayerZoneAnchors anchors;
  final PlayerZoneVisualEffects visualEffects;
  final bool hideShield;
  final bool hideCharges;

  const PlayerZone({
    super.key,
    required this.player,
    required this.isActive,
    required this.isCurrentUser,
    this.compact = false,
    this.isSelected = false,
    this.scale = 1.0,
    this.anchors = PlayerZoneAnchors.empty,
    this.visualEffects = PlayerZoneVisualEffects.none,
    this.hideShield = false,
    this.hideCharges = false,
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
                      key: anchors.shieldKey,
                      width: cardW * 1.4,
                      height: cardW,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ShieldCardWidget(card: player.shield!, width: cardW),
                          if (visualEffects.shield.isVisible)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: _ShieldImpactOverlay(
                                  effect: visualEffects.shield,
                                ),
                              ),
                            ),
                        ],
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
                  key: i < anchors.pvKeys.length ? anchors.pvKeys[i] : null,
                  width: cardW,
                  height: cardW * 1.4,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CardWidget(card: player.pvCards[i], width: cardW),
                      if ((visualEffects.pv[i] ?? PvEffectState.none).isVisible)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: _PvImpactOverlay(
                              effect: visualEffects.pv[i]!,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              _ChargeAnchorSlot(
                landingKey: anchors.chargeLandingKey,
                actualCount: player.charges.length,
                effect: visualEffects.charge,
                compact: compact,
                scale: _uiScale,
                visible: player.charges.isNotEmpty,
                hidden: hideCharges,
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

class _ShieldImpactOverlay extends StatelessWidget {
  final ShieldEffectState effect;

  const _ShieldImpactOverlay({required this.effect});

  @override
  Widget build(BuildContext context) {
    final pulse = sin(effect.progress * pi).clamp(0.0, 1.0);
    final opacity = effect.cracked
        ? (0.18 + effect.progress * 0.82).clamp(0.0, 1.0)
        : (pulse * 0.45).clamp(0.0, 1.0);

    return Opacity(
      opacity: opacity,
      child: CustomPaint(
        painter: _ShieldImpactPainter(
          color: effect.cracked
              ? const Color(0xFFef4444)
              : const Color(0xFFf8fafc),
          cracked: effect.cracked,
        ),
      ),
    );
  }
}

class _PvImpactOverlay extends StatelessWidget {
  final PvEffectState effect;

  const _PvImpactOverlay({required this.effect});

  @override
  Widget build(BuildContext context) {
    final pulse = sin(effect.progress * pi).clamp(0.0, 1.0);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFef4444).withValues(alpha: 0.10 + pulse * 0.20),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFef4444).withValues(alpha: 0.28 + pulse * 0.42),
          width: 1.4,
        ),
      ),
    );
  }
}

class _ShieldImpactPainter extends CustomPainter {
  final Color color;
  final bool cracked;

  const _ShieldImpactPainter({required this.color, required this.cracked});

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final center = Offset(size.width / 2, size.height / 2);
    final burst = Path()
      ..moveTo(center.dx - size.width * 0.22, center.dy - size.height * 0.18)
      ..lineTo(center.dx + size.width * 0.22, center.dy + size.height * 0.12)
      ..moveTo(center.dx + size.width * 0.10, center.dy - size.height * 0.26)
      ..lineTo(center.dx - size.width * 0.14, center.dy + size.height * 0.26);

    canvas.drawPath(burst, strokePaint);

    if (!cracked) return;

    final crack = Path()
      ..moveTo(center.dx - size.width * 0.06, size.height * 0.08)
      ..lineTo(center.dx + size.width * 0.04, size.height * 0.30)
      ..lineTo(center.dx - size.width * 0.02, size.height * 0.50)
      ..lineTo(center.dx + size.width * 0.10, size.height * 0.72)
      ..lineTo(center.dx - size.width * 0.04, size.height * 0.92)
      ..moveTo(center.dx + size.width * 0.04, size.height * 0.30)
      ..lineTo(center.dx + size.width * 0.18, size.height * 0.18)
      ..moveTo(center.dx - size.width * 0.02, size.height * 0.50)
      ..lineTo(center.dx - size.width * 0.20, size.height * 0.56)
      ..moveTo(center.dx + size.width * 0.10, size.height * 0.72)
      ..lineTo(center.dx + size.width * 0.24, size.height * 0.82);

    canvas.drawPath(crack, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _ShieldImpactPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.cracked != cracked;
  }
}

class _ChargesStack extends StatelessWidget {
  final int actualCount;
  final ChargeEffectState effect;
  final bool compact;
  final double scale;

  const _ChargesStack({
    required this.actualCount,
    required this.effect,
    required this.compact,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final layout = ChargePileLayout.build(
      count: actualCount,
      compact: compact,
      scale: scale,
    );
    final actualVisibleCount = actualCount.clamp(0, ChargePileLayout.maxVisibleCards);
    final counterProgress = effect.managesCounter ? effect.counterProgress : 1.0;

    return SizedBox(
      width: layout.size.width,
      height: layout.size.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (int index = 0; index < actualVisibleCount; index++)
            Positioned(
              left: layout.visibleCards[index].rect.left,
              top: layout.visibleCards[index].rect.top,
              child: Opacity(
                opacity: 1,
                child: Transform.rotate(
                  angle: layout.visibleCards[index].angle,
                  child: FaceDownCardWidget(width: layout.cardWidth),
                ),
              ),
            ),
          Positioned(
            left: layout.counterOffset.dx,
            top: layout.counterOffset.dy,
            width: layout.counterWidth,
            child: _ChargeCounter(
              actualCount: actualCount,
              progress: counterProgress,
              compact: compact,
              scale: scale,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChargeAnchorSlot extends StatelessWidget {
  final GlobalKey? landingKey;
  final int actualCount;
  final ChargeEffectState effect;
  final bool compact;
  final double scale;
  final bool visible;
  final bool hidden;

  const _ChargeAnchorSlot({
    required this.landingKey,
    required this.actualCount,
    required this.effect,
    required this.compact,
    required this.scale,
    required this.visible,
    required this.hidden,
  });

  @override
  Widget build(BuildContext context) {
    final layout = ChargePileLayout.build(
      count: actualCount,
      compact: compact,
      scale: scale,
    );

    return SizedBox(
      width: layout.size.width,
      height: layout.size.height,
      child: IgnorePointer(
        ignoring: !visible,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: layout.landingRect.left,
              top: layout.landingRect.top,
              width: layout.landingRect.width,
              height: layout.landingRect.height,
              child: Opacity(
                opacity: visible && !hidden ? 1 : 0,
                child: SizedBox.expand(key: landingKey),
              ),
            ),
            Opacity(
              opacity: visible && !hidden ? 1 : 0,
              child: _ChargesStack(
                actualCount: actualCount,
                effect: effect,
                compact: compact,
                scale: scale,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChargeCounter extends StatelessWidget {
  final int actualCount;
  final double progress;
  final bool compact;
  final double scale;

  const _ChargeCounter({
    required this.actualCount,
    required this.progress,
    required this.compact,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final textHeight = (compact ? 9 : 10) * scale;
    final style = TextStyle(
      color: Colors.white38,
      fontSize: textHeight,
    );

    Widget counterText(int count, double opacity) {
      return Opacity(
        opacity: opacity,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('\u00D7', style: style),
            VectorGlyphText(
              text: '$count',
              color: Colors.white38,
              height: textHeight,
            ),
          ],
        ),
      );
    }

    if (actualCount <= 0) {
      return const SizedBox.shrink();
    }

    return counterText(actualCount, progress.clamp(0.0, 1.0));
  }
}

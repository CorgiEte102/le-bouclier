import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_core/game_core.dart';
import 'package:le_bouclier_app/animation/charge_pile_layout.dart';
import 'package:le_bouclier_app/animation/player_zone_visual_effects.dart';
import 'package:le_bouclier_app/animation/scene_anchor_registry.dart';
import 'package:le_bouclier_app/widgets/card_widget.dart';
import 'package:le_bouclier_app/widgets/player_zone.dart';

void main() {
  testWidgets('charge landing anchor stays stable as charges grow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 700));

    final sceneKey = GlobalKey();
    final anchors = SceneAnchorRegistry();

    Future<Rect> pumpPlayer(List<GameCard> charges) async {
      final player = PlayerState(
        uid: 'player_1',
        nickname: 'Bot 1',
        seat: 0,
        pvCards: const [
          GameCard(value: 3, suit: Suit.pique),
          GameCard(value: 4, suit: Suit.coeur),
          GameCard(value: 5, suit: Suit.trefle),
        ],
        shield: const GameCard(value: 7, suit: Suit.carreau),
        charges: charges,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: KeyedSubtree(
                key: sceneKey,
                child: PlayerZone(
                  player: player,
                  isActive: false,
                  isCurrentUser: false,
                  anchors: anchors.playingAnchorsFor(player),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      return anchors.rectFor(
            const SceneAnchorId.chargeLanding('player_1'),
            sceneRootContext: sceneKey.currentContext,
          ) ??
          Rect.zero;
    }

    final zeroRect = await pumpPlayer(const []);
    final oneRect = await pumpPlayer(const [
      GameCard(value: 8, suit: Suit.pique),
    ]);
    final threeRect = await pumpPlayer(const [
      GameCard(value: 8, suit: Suit.pique),
      GameCard(value: 6, suit: Suit.coeur),
      GameCard(value: 2, suit: Suit.trefle),
    ]);

    expect(zeroRect, isNot(Rect.zero));
    expect((zeroRect.left - oneRect.left).abs(), lessThan(0.1));
    expect((zeroRect.top - oneRect.top).abs(), lessThan(0.1));
    expect((zeroRect.left - threeRect.left).abs(), lessThan(0.1));
    expect((zeroRect.top - threeRect.top).abs(), lessThan(0.1));
  });

  test('charge pile layout reserves a stable landing rect', () {
    final empty = ChargePileLayout.build(count: 0, compact: false, scale: 1.0);
    final one = ChargePileLayout.build(count: 1, compact: false, scale: 1.0);
    final three = ChargePileLayout.build(count: 3, compact: false, scale: 1.0);

    expect(empty.size, one.size);
    expect(one.size, three.size);
    expect(empty.landingRect, one.landingRect);
    expect(one.landingRect, three.landingRect);
  });

  testWidgets('player zone does not render a preview charge card', (
    tester,
  ) async {
    final player = PlayerState(
      uid: 'player_1',
      nickname: 'Bot 1',
      seat: 0,
      pvCards: const [
        GameCard(value: 3, suit: Suit.pique),
        GameCard(value: 4, suit: Suit.coeur),
        GameCard(value: 5, suit: Suit.trefle),
      ],
      shield: const GameCard(value: 7, suit: Suit.carreau),
      charges: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayerZone(
            player: player,
            isActive: false,
            isCurrentUser: false,
            visualEffects: PlayerZoneVisualEffects(
              charge: ChargeEffectState.counterReveal(
                progress: 0.98,
                window: const RangeValues(0.97, 1.0),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(FaceDownCardWidget), findsNothing);
    expect(find.textContaining('×'), findsNothing);
  });
}

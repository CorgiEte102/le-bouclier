import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_core/game_core.dart';
import 'package:le_bouclier_app/animation/animation_profile.dart';
import 'package:le_bouclier_app/screens/animation_lab_screen.dart';
import 'package:le_bouclier_app/widgets/flying_card.dart';

void main() {
  testWidgets('animation lab screen mounts', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));

    await tester.pumpWidget(const MaterialApp(home: AnimationLabScreen()));
    await tester.pump();

    expect(find.text('Animation Lab'), findsOneWidget);
    expect(find.text('Pioche simple'), findsOneWidget);
  });

  testWidgets('heavy impact effects start only above threshold', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));

    Future<void> pumpAttack(int attackValue) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                AttackSequenceFlyingCard(
                  animation: const AlwaysStoppedAnimation(0.95),
                  deckFrom: const Rect.fromLTWH(520, 320, 44, 62),
                  chargesFrom: const Rect.fromLTWH(520, 560, 44, 62),
                  to: const Rect.fromLTWH(780, 360, 44, 62),
                  shieldTo: const Rect.fromLTWH(880, 280, 62, 44),
                  drawnCard: const GameCard(value: 12, suit: Suit.coeur),
                  charges: const [GameCard(value: 7, suit: Suit.pique)],
                  pierced: true,
                  attackValue: attackValue,
                  pvImpactRects: const [Rect.fromLTWH(860, 360, 44, 62)],
                  profile: AnimationProfile.production,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await pumpAttack(14);
    expect(
      find.byKey(const ValueKey('attack-heavy-impact-wave')),
      findsNothing,
    );

    await pumpAttack(15);
    expect(
      find.byKey(const ValueKey('attack-heavy-impact-wave')),
      findsOneWidget,
    );
  });
}

import 'package:game_application/game_application.dart';
import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  group('LocalGameSessionController', () {
    test('starts a local match and exposes human player state', () {
      final controller = LocalGameSessionController();

      controller.startLocalMatch(
        const ['Joueur 1', 'Bot 1', 'Bot 2'],
        humanIndex: 0,
      );

      final state = controller.state;
      expect(state.mode, SessionMode.local);
      expect(state.matchState, isNotNull);
      expect(state.humanUid, 'player_0');
      expect(state.matchState!.players, hasLength(3));
      expect(state.pendingCard, isNull);
      expect(state.setupCard, isNull);
    });

    test('draws and stores a setup card once voting is resolved', () {
      final controller = LocalGameSessionController()
        ..startLocalMatch(const ['Joueur 1', 'Bot 1']);

      controller.resolveVotes(randomFallback: 'player_0');
      controller.drawSetupCard();

      expect(controller.state.matchState?.phase, MatchPhase.setup);
      expect(controller.state.setupCard, isNotNull);
    });
  });
}

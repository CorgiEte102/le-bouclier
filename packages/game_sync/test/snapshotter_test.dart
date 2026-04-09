import 'package:game_core/game_core.dart';
import 'package:game_sync/game_sync.dart';
import 'package:test/test.dart';

void main() {
  test('creates a snapshot from match state', () {
    final engine = RuleEngine(seed: 7);
    final match = engine.createMatch(
      players: const [
        (uid: 'p1', nickname: 'Alice'),
        (uid: 'p2', nickname: 'Bob'),
      ],
      shuffledDeck: buildStandardDeck(),
    );

    final snapshot = const Snapshotter().createSnapshot(
      matchId: 'match-42',
      seq: 12,
      state: match,
      timestamp: DateTime.utc(2026, 1, 1),
    );

    expect(snapshot.matchId, 'match-42');
    expect(snapshot.seq, 12);
    expect(snapshot.matchState.players, hasLength(2));
    expect(snapshot.timestamp, DateTime.utc(2026, 1, 1));
  });
}

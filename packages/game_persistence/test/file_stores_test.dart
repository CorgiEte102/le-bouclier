import 'dart:io';

import 'package:game_core/game_core.dart';
import 'package:game_persistence/game_persistence.dart';
import 'package:game_sync/game_sync.dart';
import 'package:test/test.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('le-bouclier-store-');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('writes and reads snapshots', () async {
    final engine = RuleEngine(seed: 11);
    final match = engine.createMatch(
      players: const [
        (uid: 'p1', nickname: 'Alice'),
        (uid: 'p2', nickname: 'Bob'),
      ],
      shuffledDeck: buildStandardDeck(),
    );
    final snapshot = const Snapshotter().createSnapshot(
      matchId: 'match-1',
      seq: 3,
      state: match,
      timestamp: DateTime.utc(2026, 4, 9),
    );

    final store = FileSnapshotStore(rootDirectory: tempDir);
    await store.writeSnapshot(snapshot);

    final loaded = await store.readLatest('match-1');
    expect(loaded, isNotNull);
    expect(loaded!.seq, 3);
    expect(loaded.matchState.players, hasLength(2));
  });

  test('appends and reads event logs after a sequence', () async {
    final store = FileEventLogStore(rootDirectory: tempDir);
    await store.append(
      LoggedGameEvent(
        matchId: 'match-1',
        seq: 1,
        type: 'match_started',
        payloadJson: '{"phase":"setup"}',
        timestamp: DateTime.utc(2026, 4, 9),
      ),
    );
    await store.append(
      LoggedGameEvent(
        matchId: 'match-1',
        seq: 2,
        type: 'turn_resolved',
        payloadJson: '{"turn":2}',
        timestamp: DateTime.utc(2026, 4, 9, 0, 0, 1),
      ),
    );

    final loaded = await store.readFrom('match-1', afterSeq: 1);
    expect(loaded, hasLength(1));
    expect(loaded.single.seq, 2);
    expect(loaded.single.type, 'turn_resolved');
  });
}

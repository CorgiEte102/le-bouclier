import 'dart:convert';
import 'dart:io';

import 'package:game_models/game_models.dart';
import 'package:game_sync/game_sync.dart';

import 'snapshot_store.dart';

class FileSnapshotStore implements SnapshotStore {
  final Directory rootDirectory;

  const FileSnapshotStore({required this.rootDirectory});

  File _fileFor(String matchId) => File('${rootDirectory.path}\\$matchId.snapshot.json');

  @override
  Future<MatchSnapshot?> readLatest(String matchId) async {
    final file = _fileFor(matchId);
    if (!await file.exists()) return null;
    final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return MatchSnapshot.fromDto(SnapshotDto.fromJson(json));
  }

  @override
  Future<void> writeSnapshot(MatchSnapshot snapshot) async {
    await rootDirectory.create(recursive: true);
    final file = _fileFor(snapshot.matchId);
    await file.writeAsString(
      jsonEncode(snapshot.toDto().toJson()),
      flush: true,
    );
  }
}

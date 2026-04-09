import 'dart:convert';
import 'dart:io';

import 'package:game_sync/game_sync.dart';

import 'event_log_store.dart';

class FileEventLogStore implements EventLogStore {
  final Directory rootDirectory;

  const FileEventLogStore({required this.rootDirectory});

  File _fileFor(String matchId) => File('${rootDirectory.path}\\$matchId.events.jsonl');

  @override
  Future<void> append(LoggedGameEvent event) async {
    await rootDirectory.create(recursive: true);
    final file = _fileFor(event.matchId);
    await file.writeAsString(
      '${jsonEncode(event.toJson())}\n',
      mode: FileMode.append,
      flush: true,
    );
  }

  @override
  Future<List<LoggedGameEvent>> readFrom(
    String matchId, {
    required int afterSeq,
  }) async {
    final file = _fileFor(matchId);
    if (!await file.exists()) return const <LoggedGameEvent>[];

    final lines = await file.readAsLines();
    return lines
        .where((line) => line.trim().isNotEmpty)
        .map((line) => LoggedGameEvent.fromJson(jsonDecode(line) as Map<String, dynamic>))
        .where((event) => event.seq > afterSeq)
        .toList(growable: false);
  }
}

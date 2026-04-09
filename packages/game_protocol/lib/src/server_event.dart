import 'package:json_annotation/json_annotation.dart';

part 'server_event.g.dart';

enum ServerEventKind {
  lobbyCreated,
  playerJoined,
  matchStarted,
  snapshotPushed,
  commandRejected,
  hostMigrationPrepare,
  hostMigrationCommit,
}

@JsonSerializable()
class ServerEvent {
  final ServerEventKind kind;
  final Map<String, dynamic> payload;

  const ServerEvent({
    required this.kind,
    this.payload = const <String, dynamic>{},
  });

  factory ServerEvent.fromJson(Map<String, dynamic> json) =>
      _$ServerEventFromJson(json);

  Map<String, dynamic> toJson() => _$ServerEventToJson(this);
}

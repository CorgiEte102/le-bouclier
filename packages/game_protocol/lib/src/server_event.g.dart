// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ServerEvent _$ServerEventFromJson(Map<String, dynamic> json) => ServerEvent(
  kind: $enumDecode(_$ServerEventKindEnumMap, json['kind']),
  payload:
      json['payload'] as Map<String, dynamic>? ?? const <String, dynamic>{},
);

Map<String, dynamic> _$ServerEventToJson(ServerEvent instance) =>
    <String, dynamic>{
      'kind': _$ServerEventKindEnumMap[instance.kind]!,
      'payload': instance.payload,
    };

const _$ServerEventKindEnumMap = {
  ServerEventKind.lobbyCreated: 'lobbyCreated',
  ServerEventKind.playerJoined: 'playerJoined',
  ServerEventKind.matchStarted: 'matchStarted',
  ServerEventKind.snapshotPushed: 'snapshotPushed',
  ServerEventKind.commandRejected: 'commandRejected',
  ServerEventKind.hostMigrationPrepare: 'hostMigrationPrepare',
  ServerEventKind.hostMigrationCommit: 'hostMigrationCommit',
};

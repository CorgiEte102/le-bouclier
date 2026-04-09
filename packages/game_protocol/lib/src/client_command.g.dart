// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'client_command.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ClientCommand _$ClientCommandFromJson(Map<String, dynamic> json) =>
    ClientCommand(
      kind: $enumDecode(_$ClientCommandKindEnumMap, json['kind']),
      payload:
          json['payload'] as Map<String, dynamic>? ?? const <String, dynamic>{},
    );

Map<String, dynamic> _$ClientCommandToJson(ClientCommand instance) =>
    <String, dynamic>{
      'kind': _$ClientCommandKindEnumMap[instance.kind]!,
      'payload': instance.payload,
    };

const _$ClientCommandKindEnumMap = {
  ClientCommandKind.hello: 'hello',
  ClientCommandKind.createLobby: 'createLobby',
  ClientCommandKind.joinLobby: 'joinLobby',
  ClientCommandKind.startMatch: 'startMatch',
  ClientCommandKind.submitVote: 'submitVote',
  ClientCommandKind.submitAction: 'submitAction',
  ClientCommandKind.requestResync: 'requestResync',
  ClientCommandKind.leaveMatch: 'leaveMatch',
};

import 'package:json_annotation/json_annotation.dart';

part 'client_command.g.dart';

enum ClientCommandKind {
  hello,
  createLobby,
  joinLobby,
  startMatch,
  submitVote,
  submitAction,
  requestResync,
  leaveMatch,
}

@JsonSerializable()
class ClientCommand {
  final ClientCommandKind kind;
  final Map<String, dynamic> payload;

  const ClientCommand({
    required this.kind,
    this.payload = const <String, dynamic>{},
  });

  factory ClientCommand.fromJson(Map<String, dynamic> json) =>
      _$ClientCommandFromJson(json);

  Map<String, dynamic> toJson() => _$ClientCommandToJson(this);

  List<String> validate() {
    final errors = <String>[];
    if (payload.length > 32) {
      errors.add('payload_too_large');
    }
    return errors;
  }
}

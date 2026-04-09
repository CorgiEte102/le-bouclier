import 'package:game_protocol/game_protocol.dart';

abstract interface class MatchTransport {
  Stream<ProtocolEnvelope> get messages;

  Future<void> send(ProtocolEnvelope envelope);
  Future<void> close();
}

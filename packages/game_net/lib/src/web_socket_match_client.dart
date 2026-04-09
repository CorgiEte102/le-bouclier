import 'dart:convert';

import 'package:game_protocol/game_protocol.dart';
import 'package:web_socket_channel/io.dart';

import 'match_transport.dart';

class WebSocketMatchClient implements MatchTransport {
  final IOWebSocketChannel _channel;

  WebSocketMatchClient._(this._channel);

  static Future<WebSocketMatchClient> connect(Uri uri) async {
    final channel = IOWebSocketChannel.connect(uri);
    return WebSocketMatchClient._(channel);
  }

  @override
  Stream<ProtocolEnvelope> get messages => _channel.stream
      .map((message) => jsonDecode(message as String) as Map<String, dynamic>)
      .map(ProtocolEnvelope.fromJson);

  @override
  Future<void> send(ProtocolEnvelope envelope) async {
    _channel.sink.add(jsonEncode(envelope.toJson()));
  }

  @override
  Future<void> close() async {
    await _channel.sink.close();
  }
}

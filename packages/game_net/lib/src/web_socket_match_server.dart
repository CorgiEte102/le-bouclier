import 'dart:convert';
import 'dart:io';

import 'package:game_protocol/game_protocol.dart';

class ConnectedMatchPeer {
  final WebSocket socket;

  ConnectedMatchPeer(this.socket);

  Stream<ProtocolEnvelope> get messages => socket
      .map((message) => jsonDecode(message as String) as Map<String, dynamic>)
      .map(ProtocolEnvelope.fromJson);

  Future<void> send(ProtocolEnvelope envelope) {
    socket.add(jsonEncode(envelope.toJson()));
    return Future.value();
  }
}

class WebSocketMatchServer {
  final HttpServer _server;

  WebSocketMatchServer._(this._server);

  static Future<WebSocketMatchServer> bind({
    Object? address,
    required int port,
  }) async {
    final server = await HttpServer.bind(address ?? InternetAddress.anyIPv4, port);
    return WebSocketMatchServer._(server);
  }

  int get port => _server.port;

  Stream<ConnectedMatchPeer> get peers async* {
    await for (final request in _server) {
      final socket = await WebSocketTransformer.upgrade(request);
      yield ConnectedMatchPeer(socket);
    }
  }

  Future<void> close({bool force = false}) => _server.close(force: force);
}

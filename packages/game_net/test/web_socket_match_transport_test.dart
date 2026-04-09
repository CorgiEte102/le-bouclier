import 'package:game_net/game_net.dart';
import 'package:game_protocol/game_protocol.dart';
import 'package:test/test.dart';

void main() {
  test('sends and receives protocol envelopes over websocket', () async {
    final server = await WebSocketMatchServer.bind(port: 0);
    addTearDown(() => server.close(force: true));

    final peerFuture = server.peers.first;
    final client = await WebSocketMatchClient.connect(
      Uri.parse('ws://127.0.0.1:${server.port}'),
    );
    addTearDown(client.close);

    final peer = await peerFuture.timeout(const Duration(seconds: 5));
    const outbound = ProtocolEnvelope(
      matchId: 'match-1',
      senderUid: 'client-1',
      kind: 'hello',
      term: 0,
      seq: 1,
      ack: 0,
    );

    await client.send(outbound);
    final receivedByServer = await peer.messages.first.timeout(
      const Duration(seconds: 5),
    );
    expect(receivedByServer.kind, 'hello');

    const reply = ProtocolEnvelope(
      matchId: 'match-1',
      senderUid: 'server',
      kind: 'snapshot',
      term: 1,
      seq: 2,
      ack: 1,
      payload: {'phase': 'playing'},
    );

    await peer.send(reply);
    final receivedByClient = await client.messages.first.timeout(
      const Duration(seconds: 5),
    );
    expect(receivedByClient.payload['phase'], 'playing');
  });
}

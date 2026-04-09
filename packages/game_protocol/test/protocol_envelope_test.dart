import 'package:game_protocol/game_protocol.dart';
import 'package:test/test.dart';

void main() {
  test('round-trips protocol envelope through json', () {
    const envelope = ProtocolEnvelope(
      matchId: 'match-1',
      senderUid: 'player-1',
      kind: 'snapshot',
      term: 2,
      seq: 10,
      ack: 9,
      payload: {'phase': 'playing'},
    );

    final decoded = ProtocolEnvelope.fromJson(envelope.toJson());

    expect(decoded.matchId, envelope.matchId);
    expect(decoded.senderUid, envelope.senderUid);
    expect(decoded.payload['phase'], 'playing');
    expect(decoded.validate(), isEmpty);
  });

  test('validates malformed envelope fields', () {
    const envelope = ProtocolEnvelope(
      v: 0,
      matchId: '',
      senderUid: '',
      kind: '',
      term: -1,
      seq: -1,
      ack: -1,
    );

    expect(
      envelope.validate(),
      containsAll(<String>[
        'invalid_version',
        'missing_match_id',
        'missing_sender_uid',
        'missing_kind',
        'invalid_term',
        'invalid_seq',
        'invalid_ack',
      ]),
    );
  });
}

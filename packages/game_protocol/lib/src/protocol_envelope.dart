import 'package:json_annotation/json_annotation.dart';

import 'protocol_version.dart';

part 'protocol_envelope.g.dart';

@JsonSerializable()
class ProtocolEnvelope {
  final int v;
  final String matchId;
  final String senderUid;
  final String kind;
  final int term;
  final int seq;
  final int ack;
  final Map<String, dynamic> payload;

  const ProtocolEnvelope({
    this.v = ProtocolVersion.current,
    required this.matchId,
    required this.senderUid,
    required this.kind,
    required this.term,
    required this.seq,
    required this.ack,
    this.payload = const <String, dynamic>{},
  });

  factory ProtocolEnvelope.fromJson(Map<String, dynamic> json) =>
      _$ProtocolEnvelopeFromJson(json);

  Map<String, dynamic> toJson() => _$ProtocolEnvelopeToJson(this);

  List<String> validate() {
    final errors = <String>[];
    if (v <= 0) errors.add('invalid_version');
    if (matchId.isEmpty) errors.add('missing_match_id');
    if (senderUid.isEmpty) errors.add('missing_sender_uid');
    if (kind.isEmpty) errors.add('missing_kind');
    if (term < 0) errors.add('invalid_term');
    if (seq < 0) errors.add('invalid_seq');
    if (ack < 0) errors.add('invalid_ack');
    return errors;
  }
}

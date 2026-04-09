// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'protocol_envelope.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProtocolEnvelope _$ProtocolEnvelopeFromJson(Map<String, dynamic> json) =>
    ProtocolEnvelope(
      v: (json['v'] as num?)?.toInt() ?? ProtocolVersion.current,
      matchId: json['matchId'] as String,
      senderUid: json['senderUid'] as String,
      kind: json['kind'] as String,
      term: (json['term'] as num).toInt(),
      seq: (json['seq'] as num).toInt(),
      ack: (json['ack'] as num).toInt(),
      payload:
          json['payload'] as Map<String, dynamic>? ?? const <String, dynamic>{},
    );

Map<String, dynamic> _$ProtocolEnvelopeToJson(ProtocolEnvelope instance) =>
    <String, dynamic>{
      'v': instance.v,
      'matchId': instance.matchId,
      'senderUid': instance.senderUid,
      'kind': instance.kind,
      'term': instance.term,
      'seq': instance.seq,
      'ack': instance.ack,
      'payload': instance.payload,
    };

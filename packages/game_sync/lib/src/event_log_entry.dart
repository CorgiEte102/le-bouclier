class LoggedGameEvent {
  final String matchId;
  final int seq;
  final String type;
  final String payloadJson;
  final DateTime timestamp;

  const LoggedGameEvent({
    required this.matchId,
    required this.seq,
    required this.type,
    required this.payloadJson,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'matchId': matchId,
      'seq': seq,
      'type': type,
      'payloadJson': payloadJson,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory LoggedGameEvent.fromJson(Map<String, dynamic> json) {
    return LoggedGameEvent(
      matchId: json['matchId'] as String,
      seq: json['seq'] as int,
      type: json['type'] as String,
      payloadJson: json['payloadJson'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

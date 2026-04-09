import 'package:json_annotation/json_annotation.dart';

part 'event_dto.g.dart';

@JsonSerializable()
class EventDto {
  final String matchId;
  final int seq;
  final String type;
  final Map<String, dynamic> payload;
  final DateTime timestamp;

  const EventDto({
    required this.matchId,
    required this.seq,
    required this.type,
    required this.payload,
    required this.timestamp,
  });

  factory EventDto.fromJson(Map<String, dynamic> json) =>
      _$EventDtoFromJson(json);

  Map<String, dynamic> toJson() => _$EventDtoToJson(this);
}

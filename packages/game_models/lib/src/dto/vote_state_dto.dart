import 'package:game_core/game_core.dart';
import 'package:json_annotation/json_annotation.dart';

part 'vote_state_dto.g.dart';

@JsonSerializable()
class VoteStateDto {
  final Map<String, String> votes;

  const VoteStateDto({required this.votes});

  factory VoteStateDto.fromJson(Map<String, dynamic> json) =>
      _$VoteStateDtoFromJson(json);

  Map<String, dynamic> toJson() => _$VoteStateDtoToJson(this);

  factory VoteStateDto.fromDomain(VoteState state) {
    return VoteStateDto(votes: state.votes);
  }

  VoteState toDomain() => VoteState(votes: votes);
}

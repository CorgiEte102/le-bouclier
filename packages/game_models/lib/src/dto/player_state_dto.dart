import 'package:game_core/game_core.dart';
import 'package:json_annotation/json_annotation.dart';

import 'game_card_dto.dart';

part 'player_state_dto.g.dart';

@JsonSerializable(explicitToJson: true)
class PlayerStateDto {
  final String uid;
  final String nickname;
  final int seat;
  final List<GameCardDto> pvCards;
  final GameCardDto? shield;
  final List<GameCardDto> charges;
  final int consecutiveAutoPlayTurns;

  const PlayerStateDto({
    required this.uid,
    required this.nickname,
    required this.seat,
    required this.pvCards,
    required this.shield,
    required this.charges,
    required this.consecutiveAutoPlayTurns,
  });

  factory PlayerStateDto.fromJson(Map<String, dynamic> json) =>
      _$PlayerStateDtoFromJson(json);

  Map<String, dynamic> toJson() => _$PlayerStateDtoToJson(this);

  factory PlayerStateDto.fromDomain(PlayerState state) {
    return PlayerStateDto(
      uid: state.uid,
      nickname: state.nickname,
      seat: state.seat,
      pvCards: state.pvCards.map(GameCardDto.fromDomain).toList(growable: false),
      shield: state.shield == null ? null : GameCardDto.fromDomain(state.shield!),
      charges: state.charges.map(GameCardDto.fromDomain).toList(growable: false),
      consecutiveAutoPlayTurns: state.consecutiveAutoPlayTurns,
    );
  }

  PlayerState toDomain() {
    return PlayerState(
      uid: uid,
      nickname: nickname,
      seat: seat,
      pvCards: pvCards.map((card) => card.toDomain()).toList(growable: false),
      shield: shield?.toDomain(),
      charges: charges.map((card) => card.toDomain()).toList(growable: false),
      consecutiveAutoPlayTurns: consecutiveAutoPlayTurns,
    );
  }
}

import 'package:game_core/game_core.dart';
import 'package:json_annotation/json_annotation.dart';

part 'game_action_dto.g.dart';

enum GameActionKindDto { changeShield, attack, charge }

@JsonSerializable()
class GameActionDto {
  final GameActionKindDto kind;
  final String targetUid;
  final int chargesUsed;

  const GameActionDto({
    required this.kind,
    required this.targetUid,
    this.chargesUsed = 0,
  });

  factory GameActionDto.fromJson(Map<String, dynamic> json) =>
      _$GameActionDtoFromJson(json);

  Map<String, dynamic> toJson() => _$GameActionDtoToJson(this);

  factory GameActionDto.fromDomain(GameAction action) {
    return switch (action) {
      ChangeShieldAction(:final targetUid) => GameActionDto(
        kind: GameActionKindDto.changeShield,
        targetUid: targetUid,
      ),
      AttackAction(:final targetUid, :final chargesUsed) => GameActionDto(
        kind: GameActionKindDto.attack,
        targetUid: targetUid,
        chargesUsed: chargesUsed,
      ),
      ChargeAction(:final targetUid) => GameActionDto(
        kind: GameActionKindDto.charge,
        targetUid: targetUid,
      ),
    };
  }

  GameAction toDomain() {
    return switch (kind) {
      GameActionKindDto.changeShield => ChangeShieldAction(targetUid: targetUid),
      GameActionKindDto.attack => AttackAction(
        targetUid: targetUid,
        chargesUsed: chargesUsed,
      ),
      GameActionKindDto.charge => ChargeAction(targetUid: targetUid),
    };
  }
}

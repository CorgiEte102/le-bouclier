import 'package:game_core/game_core.dart';
import 'package:json_annotation/json_annotation.dart';

part 'game_card_dto.g.dart';

@JsonSerializable()
class GameCardDto {
  final int value;
  final String suit;

  const GameCardDto({
    required this.value,
    required this.suit,
  });

  factory GameCardDto.fromJson(Map<String, dynamic> json) =>
      _$GameCardDtoFromJson(json);

  Map<String, dynamic> toJson() => _$GameCardDtoToJson(this);

  factory GameCardDto.fromDomain(GameCard card) {
    return GameCardDto(value: card.value, suit: card.suit.name);
  }

  GameCard toDomain() {
    return GameCard(
      value: value,
      suit: Suit.values.firstWhere((candidate) => candidate.name == suit),
    );
  }
}

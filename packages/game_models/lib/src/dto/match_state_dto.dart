import 'package:game_core/game_core.dart';
import 'package:json_annotation/json_annotation.dart';

import 'game_card_dto.dart';
import 'player_state_dto.dart';
import 'vote_state_dto.dart';

part 'match_state_dto.g.dart';

@JsonSerializable(explicitToJson: true)
class MatchStateDto {
  final String phase;
  final List<PlayerStateDto> players;
  final List<GameCardDto> deck;
  final List<GameCardDto> discardPile;
  final String? activePlayerUid;
  final int turnNumber;
  final VoteStateDto? voteState;
  final List<String> setupCompletedUids;
  final String? winnerUid;

  const MatchStateDto({
    required this.phase,
    required this.players,
    required this.deck,
    required this.discardPile,
    required this.activePlayerUid,
    required this.turnNumber,
    required this.voteState,
    required this.setupCompletedUids,
    required this.winnerUid,
  });

  factory MatchStateDto.fromJson(Map<String, dynamic> json) =>
      _$MatchStateDtoFromJson(json);

  Map<String, dynamic> toJson() => _$MatchStateDtoToJson(this);

  factory MatchStateDto.fromDomain(MatchState state) {
    return MatchStateDto(
      phase: state.phase.name,
      players: state.players
          .map(PlayerStateDto.fromDomain)
          .toList(growable: false),
      deck: state.deck.map(GameCardDto.fromDomain).toList(growable: false),
      discardPile: state.discardPile
          .map(GameCardDto.fromDomain)
          .toList(growable: false),
      activePlayerUid: state.activePlayerUid,
      turnNumber: state.turnNumber,
      voteState: state.voteState == null
          ? null
          : VoteStateDto.fromDomain(state.voteState!),
      setupCompletedUids: state.setupCompletedUids.toList(growable: false),
      winnerUid: state.winnerUid,
    );
  }

  MatchState toDomain() {
    return MatchState(
      phase: MatchPhase.values.firstWhere((candidate) => candidate.name == phase),
      players: players.map((player) => player.toDomain()).toList(growable: false),
      deck: deck.map((card) => card.toDomain()).toList(growable: false),
      discardPile: discardPile
          .map((card) => card.toDomain())
          .toList(growable: false),
      activePlayerUid: activePlayerUid,
      turnNumber: turnNumber,
      voteState: voteState?.toDomain(),
      setupCompletedUids: setupCompletedUids.toSet(),
      winnerUid: winnerUid,
    );
  }
}

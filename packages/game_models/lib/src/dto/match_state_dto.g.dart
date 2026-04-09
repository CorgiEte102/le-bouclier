// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'match_state_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MatchStateDto _$MatchStateDtoFromJson(Map<String, dynamic> json) =>
    MatchStateDto(
      phase: json['phase'] as String,
      players: (json['players'] as List<dynamic>)
          .map((e) => PlayerStateDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      deck: (json['deck'] as List<dynamic>)
          .map((e) => GameCardDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      discardPile: (json['discardPile'] as List<dynamic>)
          .map((e) => GameCardDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      activePlayerUid: json['activePlayerUid'] as String?,
      turnNumber: (json['turnNumber'] as num).toInt(),
      voteState: json['voteState'] == null
          ? null
          : VoteStateDto.fromJson(json['voteState'] as Map<String, dynamic>),
      setupCompletedUids: (json['setupCompletedUids'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      winnerUid: json['winnerUid'] as String?,
    );

Map<String, dynamic> _$MatchStateDtoToJson(MatchStateDto instance) =>
    <String, dynamic>{
      'phase': instance.phase,
      'players': instance.players.map((e) => e.toJson()).toList(),
      'deck': instance.deck.map((e) => e.toJson()).toList(),
      'discardPile': instance.discardPile.map((e) => e.toJson()).toList(),
      'activePlayerUid': instance.activePlayerUid,
      'turnNumber': instance.turnNumber,
      'voteState': instance.voteState?.toJson(),
      'setupCompletedUids': instance.setupCompletedUids,
      'winnerUid': instance.winnerUid,
    };

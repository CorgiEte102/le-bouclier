import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_core/game_core.dart';

final gameProvider = NotifierProvider<GameNotifier, MatchState?>(
  GameNotifier.new,
);

final pendingCardProvider = StateProvider<GameCard?>((ref) => null);
final setupCardProvider = StateProvider<GameCard?>((ref) => null);
final humanUidProvider = StateProvider<String?>((ref) => null);

class GameNotifier extends Notifier<MatchState?> {
  late final RuleEngine _engine;
  late final Random _rng;

  @override
  MatchState? build() => null;

  void startGame(List<String> playerNames, {int humanIndex = 0}) {
    final seed = DateTime.now().millisecondsSinceEpoch;
    _engine = RuleEngine(seed: seed);
    _rng = Random(seed);

    final players = [
      for (int i = 0; i < playerNames.length; i++)
        (uid: 'player_$i', nickname: playerNames[i]),
    ];

    final deck = buildStandardDeck()..shuffle(_rng);
    state = _engine.createMatch(players: players, shuffledDeck: deck);

    ref.read(pendingCardProvider.notifier).state = null;
    ref.read(setupCardProvider.notifier).state = null;
    ref.read(humanUidProvider.notifier).state =
        players[humanIndex.clamp(0, players.length - 1)].uid;
  }

  void registerVote(String voterUid, String targetUid) {
    final current = state;
    if (current == null) return;
    state = _engine.registerVote(current, voterUid, targetUid);
  }

  void resolveVotes({String? randomFallback}) {
    final current = state;
    if (current == null) return;
    state = _engine.resolveVotes(
      current,
      randomFallback: randomFallback ?? _randomUid(excluding: const {}),
    );
    ref.read(setupCardProvider.notifier).state = null;
  }

  void drawSetupCard() {
    final current = state;
    if (current == null || current.phase != MatchPhase.setup) return;
    if (ref.read(setupCardProvider) != null) return;
    if (current.activePlayerUid == null) return;

    final draw = _engine.drawCard(current);
    state = draw.state;
    ref.read(setupCardProvider.notifier).state = draw.card;
  }

  void placeSetupCard(SetupPlacement placement) {
    final current = state;
    final card = ref.read(setupCardProvider);
    if (current == null || card == null) return;
    if (current.phase != MatchPhase.setup || current.activePlayerUid == null) {
      return;
    }

    state = _engine.placeSetupCard(
      state: current,
      playerUid: current.activePlayerUid!,
      drawnCard: card,
      placement: placement,
    );
    ref.read(setupCardProvider.notifier).state = null;
  }

  void beginTurn() {
    final current = state;
    if (current == null) return;

    final draw = _engine.drawCard(current);
    state = draw.state;
    ref.read(pendingCardProvider.notifier).state = draw.card;
  }

  void commitAction(GameAction action) {
    final current = state;
    final card = ref.read(pendingCardProvider);
    if (current == null || card == null) return;
    if (current.phase != MatchPhase.playing) return;

    final error = _engine.validateAction(
      current,
      current.activePlayerUid!,
      action,
    );
    if (error != null) return;

    ref.read(pendingCardProvider.notifier).state = null;
    state = _engine.resolveTurn(
      state: current,
      action: action,
      drawnCard: card,
    );
  }

  void commitBotTurn() {
    final current = state;
    final card = ref.read(pendingCardProvider);
    if (current == null || card == null) return;
    if (current.phase != MatchPhase.playing) return;

    ref.read(pendingCardProvider.notifier).state = null;
    state = _engine.resolveAutoPlay(current, card);
  }

  void resetGame() {
    state = null;
    ref.read(pendingCardProvider.notifier).state = null;
    ref.read(setupCardProvider.notifier).state = null;
    ref.read(humanUidProvider.notifier).state = null;
  }

  String randomVoteTargetFor(String voterUid, {String? preselectedUid}) {
    if (preselectedUid != null && preselectedUid != voterUid) {
      return preselectedUid;
    }
    return _randomUid(excluding: {voterUid});
  }

  SetupPlacement randomSetupPlacementFor(PlayerState player) {
    final options = <SetupPlacement>[
      if (player.shield == null) SetupPlacement.shield,
      if (player.pvCards.length < 3) SetupPlacement.pv,
    ];
    return options[_rng.nextInt(options.length)];
  }

  String _randomUid({required Set<String> excluding}) {
    final current = state;
    if (current == null) {
      throw StateError('Aucun etat de partie.');
    }
    final choices = current.players
        .where((player) => !excluding.contains(player.uid))
        .toList();
    return choices[_rng.nextInt(choices.length)].uid;
  }
}

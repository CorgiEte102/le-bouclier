import 'package:game_core/game_core.dart';

import 'game_screen_widgets.dart';

class GameScreenLogic {
  static SetupPlacement nextSetupPlacementFor(PlayerState player) {
    return player.pvCards.length < 3
        ? SetupPlacement.pv
        : SetupPlacement.shield;
  }

  static String botTargetUid(MatchState state, PlayerState bot) {
    final alive = state.alivePlayers;
    if (bot.shieldValue <= 6) return bot.uid;

    final others = alive.where((player) => player.uid != bot.uid).toList();
    if (!bot.hasCharge) {
      others.sort((a, b) => a.totalPv.compareTo(b.totalPv));
      return others.first.uid;
    }

    others.sort((a, b) => b.totalPv.compareTo(a.totalPv));
    return others.first.uid;
  }

  static GameAction buildBotAction(MatchState state, PlayerState bot) {
    final targetUid = botTargetUid(state, bot);
    if (bot.shieldValue <= 6) {
      return ChangeShieldAction(targetUid: targetUid);
    }
    if (!bot.hasCharge) {
      return ChargeAction(targetUid: targetUid);
    }
    return AttackAction(targetUid: targetUid, chargesUsed: bot.charges.length);
  }

  static String buildStatusMessage(MatchState state, GameAction action) {
    final name = state.activePlayer?.nickname ?? '';
    return switch (action) {
      ChangeShieldAction(:final targetUid)
          when targetUid == state.activePlayerUid =>
        '$name change son bouclier',
      ChangeShieldAction(:final targetUid) =>
        '$name change le bouclier de ${state.playerByUid(targetUid)?.nickname ?? ''}',
      ChargeAction(:final targetUid) when targetUid == state.activePlayerUid =>
        '$name se charge',
      ChargeAction(:final targetUid) =>
        '$name charge ${state.playerByUid(targetUid)?.nickname ?? ''}',
      AttackAction(:final targetUid, :final chargesUsed) =>
        '$name attaque ${state.playerByUid(targetUid)?.nickname ?? ''}${chargesUsed > 0 ? ' avec $chargesUsed charge${chargesUsed > 1 ? 's' : ''}' : ''}',
    };
  }

  static GameCard? replacedShieldFor(MatchState state, GameAction action) {
    return switch (action) {
      ChangeShieldAction(:final targetUid) =>
        state.playerByUid(targetUid)?.shield,
      _ => null,
    };
  }

  static List<GameCard> attackChargesFor(MatchState state, GameAction action) {
    return switch (action) {
      AttackAction(:final chargesUsed) =>
        state.activePlayer?.charges.take(chargesUsed).toList() ?? const [],
      _ => const [],
    };
  }

  static String? shieldAnimationTargetUid(GameAction action) {
    return switch (action) {
      ChangeShieldAction(:final targetUid) => targetUid,
      _ => null,
    };
  }

  static String? hiddenChargesUid({
    required MatchState state,
    required GameAction action,
  }) {
    return switch (action) {
      AttackAction(:final chargesUsed) when chargesUsed > 0 =>
        state.activePlayerUid,
      _ => null,
    };
  }

  static String resolveBottomPlayerUid({
    required MatchState state,
    required String? humanUid,
  }) {
    final hasHumanSeat =
        humanUid != null &&
        (state.phase == MatchPhase.setup
            ? state.players.any((player) => player.uid == humanUid)
            : state.alivePlayers.any((player) => player.uid == humanUid));
    return hasHumanSeat ? humanUid : state.activePlayerUid!;
  }

  static GameCard? visiblePendingCard({
    required MatchState state,
    required String bottomPlayerUid,
    required GameCard? pendingCard,
    required bool isAnimating,
  }) {
    final active = state.activePlayer;
    if (active == null || isAnimating) return null;
    if (active.uid != bottomPlayerUid || !active.isBerserk) return null;
    return pendingCard;
  }

  static bool shouldShowPendingFaceUp({
    required MatchState state,
    required String bottomPlayerUid,
  }) {
    final active = state.activePlayer;
    return active != null && active.uid == bottomPlayerUid && active.isBerserk;
  }

  static bool shouldDrawImmediately({
    required MatchState state,
    required String? humanUid,
  }) {
    final active = state.activePlayer;
    if (active == null) return false;
    final isHumanTurn = state.activePlayerUid == humanUid;
    return !isHumanTurn || active.isBerserk;
  }

  static GameAction buildAction({
    required GamePendingAction pending,
    required String targetUid,
    required int chargesUsed,
  }) {
    return switch (pending) {
      GamePendingAction.shield => ChangeShieldAction(targetUid: targetUid),
      GamePendingAction.charge => ChargeAction(targetUid: targetUid),
      GamePendingAction.attack => AttackAction(
        targetUid: targetUid,
        chargesUsed: chargesUsed,
      ),
      GamePendingAction.none => throw StateError('No pending action'),
    };
  }
}

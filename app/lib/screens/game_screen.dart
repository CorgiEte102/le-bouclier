import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_core/game_core.dart';

import '../animation/attack_visual_plan.dart';
import '../animation/card_animator.dart';
import '../animation/player_zone_visual_effects.dart';
import '../animation/scene_anchor_registry.dart';
import '../providers/game_provider.dart';
import '../widgets/setup_table_layout.dart';
import '../widgets/table_layout.dart';
import 'game_over_screen.dart';
import 'game_screen_logic.dart';
import 'game_screen_widgets.dart';

const kStatusMessageDuration = Duration(milliseconds: 2600);

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with TickerProviderStateMixin {
  GamePendingAction _pending = GamePendingAction.none;
  String? _target;
  int _chargesUsed = 0;

  late final CardAnimator _animator;
  final SceneAnchorRegistry _anchors = SceneAnchorRegistry();

  bool _animating = false;
  bool _setupAnimating = false;
  bool _enteredPlayingPhase = false;
  bool _turnStartQueued = false;
  String? _scheduledSetupPlacementUid;
  int _statusToken = 0;

  String? _statusMessage;
  String? _hiddenShieldUid;
  String? _hiddenChargesUid;
  Map<String, PlayerZoneVisualEffects> _playerEffects =
      const <String, PlayerZoneVisualEffects>{};

  @override
  void initState() {
    super.initState();
    _animator = CardAnimator(vsync: this);
  }

  @override
  void dispose() {
    _animator.dispose();
    super.dispose();
  }

  void _driveFlow(MatchState state) {
    switch (state.phase) {
      case MatchPhase.setup:
        _enteredPlayingPhase = false;
        _handleSetupFlow(state);
        break;
      case MatchPhase.playing:
        if (!_enteredPlayingPhase) {
          _enteredPlayingPhase = true;
          _queueNextTurnStart(const Duration(milliseconds: 250));
        }
        break;
      case MatchPhase.voting:
      case MatchPhase.finished:
        break;
    }
  }

  void _handleSetupFlow(MatchState state) {
    final activeUid = state.activePlayerUid;
    if (activeUid == null || _setupAnimating) return;
    _scheduleAutoSetupPlacement(activeUid);
  }

  void _scheduleAutoSetupPlacement(String playerUid) {
    if (_scheduledSetupPlacementUid == playerUid) return;
    _scheduledSetupPlacementUid = playerUid;

    Future.delayed(const Duration(milliseconds: 550), () async {
      try {
        if (!mounted) return;
        final state = ref.read(gameProvider);
        if (state?.phase != MatchPhase.setup ||
            state?.activePlayerUid != playerUid ||
            _setupAnimating) {
          return;
        }

        final player = state!.playerByUid(playerUid);
        if (player == null) return;

        await _performSetupPlacement(
          playerUid: playerUid,
          placement: GameScreenLogic.nextSetupPlacementFor(player),
        );
      } finally {
        _scheduledSetupPlacementUid = null;
      }
    });
  }

  Future<void> _performSetupPlacement({
    required String playerUid,
    required SetupPlacement placement,
  }) async {
    if (_setupAnimating) return;

    final state = ref.read(gameProvider);
    if (state == null ||
        state.phase != MatchPhase.setup ||
        state.activePlayerUid != playerUid) {
      return;
    }

    final player = state.playerByUid(playerUid);
    if (player == null) return;
    if (placement == SetupPlacement.shield && player.shield != null) return;
    if (placement == SetupPlacement.pv && player.pvCards.length >= 3) return;

    final notifier = ref.read(gameProvider.notifier);
    if (ref.read(setupCardProvider) == null) {
      notifier.drawSetupCard();
    }

    final card = ref.read(setupCardProvider);
    if (card == null) return;

    final targetAnchor = placement == SetupPlacement.shield
        ? SceneAnchorId.shield(playerUid)
        : SceneAnchorId.pv(playerUid, player.pvCards.length);

    setState(() => _setupAnimating = true);
    try {
      await _animator.animateSetupPlacement(
        context: context,
        card: card,
        placement: placement,
        anchors: _anchors,
        fromAnchor: const SceneAnchorId.deck(),
        targetAnchor: targetAnchor,
      );
      if (!mounted) return;
      notifier.placeSetupCard(placement);
    } finally {
      if (mounted) {
        setState(() => _setupAnimating = false);
      }
    }
  }

  void _queueNextTurnStart([
    Duration delay = const Duration(milliseconds: 320),
  ]) {
    if (_turnStartQueued) return;
    _turnStartQueued = true;

    Future.delayed(delay, () async {
      _turnStartQueued = false;
      if (!mounted) return;

      final state = ref.read(gameProvider);
      if (state == null || state.phase != MatchPhase.playing) return;
      if (_animating || _setupAnimating) return;
      if (ref.read(pendingCardProvider) != null) return;

      await _startNextTurn();
    });
  }

  Future<void> _startNextTurn() async {
    if (!mounted) return;

    final state = ref.read(gameProvider);
    if (state == null || state.phase != MatchPhase.playing) return;

    final humanUid = ref.read(humanUidProvider);
    final isHumanTurn = state.activePlayerUid == humanUid;

    if (GameScreenLogic.shouldDrawImmediately(
      state: state,
      humanUid: humanUid,
    )) {
      ref.read(gameProvider.notifier).beginTurn();
    }

    setState(() {
      _animating = false;
      _hiddenShieldUid = null;
      _hiddenChargesUid = null;
      _playerEffects = const <String, PlayerZoneVisualEffects>{};
    });

    final updatedState = ref.read(gameProvider);
    if (updatedState == null || updatedState.phase != MatchPhase.playing) {
      return;
    }

    if (!isHumanTurn) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) {
          _playBotTurn();
        }
      });
    }
  }

  Future<void> _playBotTurn() async {
    if (!mounted) return;

    final state = ref.read(gameProvider);
    final card = ref.read(pendingCardProvider);
    if (state == null || card == null) return;

    final active = state.activePlayer;
    if (active == null) return;

    final action = GameScreenLogic.buildBotAction(state, active);
    await _runResolvedAction(
      state: state,
      card: card,
      action: action,
      commit: () => ref.read(gameProvider.notifier).commitBotTurn(),
    );
  }

  Future<void> _confirmAction(MatchState state) async {
    if (_target == null) return;

    var workingState = state;
    var card = ref.read(pendingCardProvider);

    if (card == null) {
      ref.read(gameProvider.notifier).beginTurn();
      workingState = ref.read(gameProvider) ?? state;
      card = ref.read(pendingCardProvider);
    }

    if (card == null) return;

    final action = GameScreenLogic.buildAction(
      pending: _pending,
      targetUid: _target!,
      chargesUsed: _chargesUsed,
    );

    await _runResolvedAction(
      state: workingState,
      card: card,
      action: action,
      commit: () => ref.read(gameProvider.notifier).commitAction(action),
      clearSelectionBeforeAnimation: true,
    );
  }

  Future<void> _runResolvedAction({
    required MatchState state,
    required GameCard card,
    required GameAction action,
    required VoidCallback commit,
    bool clearSelectionBeforeAnimation = false,
  }) async {
    final hiddenChargesUid = GameScreenLogic.hiddenChargesUid(
      state: state,
      action: action,
    );

    setState(() {
      _animating = true;
      _hiddenShieldUid = GameScreenLogic.shieldAnimationTargetUid(action);
      _hiddenChargesUid = hiddenChargesUid;
      _playerEffects = const <String, PlayerZoneVisualEffects>{};
      if (clearSelectionBeforeAnimation) {
        _pending = GamePendingAction.none;
        _target = null;
        _chargesUsed = 0;
      }
    });

    _showStatus(GameScreenLogic.buildStatusMessage(state, action));
    final committedDuringAnimation = await _animateAction(
      action: action,
      card: card,
      state: state,
      commit: commit,
    );

    if (!mounted) return;

    if (!committedDuringAnimation) {
      commit();
    }
    setState(() {
      _animating = false;
      _hiddenShieldUid = null;
      _hiddenChargesUid = null;
      _playerEffects = const <String, PlayerZoneVisualEffects>{};
    });

    _queueNextTurnStart();
  }

  void _showStatus(String message) {
    final token = ++_statusToken;
    setState(() => _statusMessage = message);

    Future.delayed(kStatusMessageDuration, () {
      if (!mounted || _statusToken != token) return;
      setState(() => _statusMessage = null);
    });
  }

  void _onTapPlayer(String uid, String activeUid) {
    if (_pending == GamePendingAction.none) return;
    if (_pending == GamePendingAction.attack && uid == activeUid) return;
    setState(() => _target = uid);
  }

  void _reset() => setState(() {
    _pending = GamePendingAction.none;
    _target = null;
    _chargesUsed = 0;
  });

  PlayerZoneVisualEffects _buildChargeCounterEffects({
    required double progress,
  }) {
    if (progress < _animator.profile.chargeHandoffProgress) {
      return PlayerZoneVisualEffects.none;
    }

    return PlayerZoneVisualEffects(
      charge: ChargeEffectState.counterReveal(
        progress: progress,
        window: _animator.profile.chargeCounterWindow,
      ),
    );
  }

  Future<bool> _animateAction({
    required GameAction action,
    required GameCard card,
    required MatchState state,
    required VoidCallback commit,
  }) async {
    switch (action) {
      case AttackAction(:final targetUid):
        final target = state.playerByUid(targetUid);
        final visualPlan = target == null
            ? null
            : buildAttackVisualPlan(
                state: state,
                action: action,
                drawnCard: card,
              );

        await _animator.animateAttackReveal(
          context: context,
          anchors: _anchors,
          card: card,
          usedCharges: visualPlan?.usedCharges ?? const [],
          deckAnchor: const SceneAnchorId.deck(),
            discardAnchor: const SceneAnchorId.discard(),
            chargesSourceAnchor: state.activePlayerUid != null
              ? SceneAnchorId.chargeLanding(state.activePlayerUid!)
              : null,
            targetAnchor: SceneAnchorId.pending(targetUid),
          shieldTargetAnchor: target == null
              ? null
              : SceneAnchorId.shield(target.uid),
          pvTargetAnchors: target == null
              ? const []
              : _anchors.pvAnchorIdsForSlots(
                  target.uid,
                  visualPlan?.touchedPvSlots ?? const [],
                ),
          pierced: visualPlan?.pierced ?? false,
          attackValue: visualPlan?.attackValue ?? 0,
          replacementPvCards: visualPlan?.replacementPvCards ?? const [],
          onProgress: (progress) {
            if (!mounted || target == null || visualPlan == null) return;
            final effects = buildAttackPlayerZoneEffects(
              plan: visualPlan,
              progress: progress,
              profile: _animator.profile,
            );
            setState(() {
              _playerEffects = effects.isEmpty
                  ? const <String, PlayerZoneVisualEffects>{}
                  : <String, PlayerZoneVisualEffects>{target.uid: effects};
            });
          },
        );
        return false;
      case ChargeAction():
        final targetPlayer = state.playerByUid(action.targetUid);
        final currentCount = targetPlayer?.charges.length ?? 0;
        final finalCount = currentCount + 1;
        var committed = false;
        await _animator.animateDrawToCharge(
          context: context,
          card: card,
          anchors: _anchors,
          fromAnchor: const SceneAnchorId.deck(),
          targetAnchor: SceneAnchorId.chargeLanding(action.targetUid),
          finalChargeCount: finalCount,
          onProgress: (progress) {
            if (!committed &&
                progress >= _animator.profile.chargeHandoffProgress) {
              committed = true;
              commit();
            }
            if (!mounted) return;
            final effect = _buildChargeCounterEffects(progress: progress);
            setState(() {
              _playerEffects = effect.isEmpty
                  ? const <String, PlayerZoneVisualEffects>{}
                  : <String, PlayerZoneVisualEffects>{
                      action.targetUid: effect,
                    };
            });
          },
        );
        return committed;
      case ChangeShieldAction():
        await _animator.animateDrawToShield(
          context: context,
          card: card,
          anchors: _anchors,
          fromAnchor: const SceneAnchorId.deck(),
          targetAnchor: SceneAnchorId.shield(action.targetUid),
          replacedShield: GameScreenLogic.replacedShieldFor(state, action),
        );
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameProvider);
    if (state == null) return const SizedBox.shrink();

    if (state.phase == MatchPhase.finished) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const GameOverScreen()),
        );
      });
      return const SizedBox.shrink();
    }

    if (state.phase == MatchPhase.voting) {
      return const SizedBox.shrink();
    }

    final active = state.activePlayer;
    if (active == null) return const SizedBox.shrink();

    final humanUid = ref.watch(humanUidProvider);
    final pendingCard = ref.watch(pendingCardProvider);
    final isSetup = state.phase == MatchPhase.setup;
    final isHumanTurn = active.uid == humanUid;

    _driveFlow(state);

    final bottomPlayerUid = GameScreenLogic.resolveBottomPlayerUid(
      state: state,
      humanUid: humanUid,
    );

    _anchors.warmSetupPlayers(state.players);
    _anchors.warmPlayingPlayers(state.alivePlayers);

    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      body: SafeArea(
        child: Column(
          children: [
            GameHeader(
              state: state,
              active: active,
              humanUid: humanUid,
              statusMessage: _statusMessage,
            ),
            Expanded(
              child: isSetup
                  ? SetupTableLayout(
                      players: state.players,
                      seatCount: state.players.length,
                      activePlayerUid: active.uid,
                      bottomPlayerUid: bottomPlayerUid,
                      deck: state.deck,
                      anchors: _anchors,
                    )
                  : TableLayout(
                      players: state.alivePlayers,
                      seatCount: state.players.length,
                      activePlayerUid: active.uid,
                      bottomPlayerUid: bottomPlayerUid,
                      deck: state.deck,
                      discardPile: state.discardPile,
                      selectedTargetUid: _target,
                      isSelectingTarget:
                          _pending != GamePendingAction.none && isHumanTurn,
                      canTargetSelf:
                          _pending == GamePendingAction.shield ||
                          _pending == GamePendingAction.charge,
                      onTapPlayer: (uid) =>
                          isHumanTurn ? _onTapPlayer(uid, active.uid) : null,
                      pendingCard: GameScreenLogic.visiblePendingCard(
                        state: state,
                        bottomPlayerUid: bottomPlayerUid,
                        pendingCard: pendingCard,
                        isAnimating: _animating,
                      ),
                      showPendingFaceUp:
                          GameScreenLogic.shouldShowPendingFaceUp(
                            state: state,
                            bottomPlayerUid: bottomPlayerUid,
                          ),
                      anchors: _anchors,
                      playerEffects: _playerEffects,
                      hiddenShieldUid: _hiddenShieldUid,
                      hiddenChargesUid: _hiddenChargesUid,
                    ),
            ),
            if (isHumanTurn && !isSetup)
              GameActionPanel(
                active: active,
                pending: _pending,
                selectedTarget: _target != null
                    ? state.playerByUid(_target!)
                    : null,
                chargesUsed: _chargesUsed,
                actionsEnabled:
                    !_animating && (!active.isBerserk || pendingCard != null),
                onSelectAction: (pending) => setState(() {
                  _pending = pending;
                  _target = null;
                  _chargesUsed = 0;
                }),
                onChargesChanged: (value) =>
                    setState(() => _chargesUsed = value),
                onConfirm: () => _confirmAction(state),
                onCancel: _reset,
              )
            else if (!isSetup)
              BotTurnBanner(playerName: active.nickname),
          ],
        ),
      ),
    );
  }
}

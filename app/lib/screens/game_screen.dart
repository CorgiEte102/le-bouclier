import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_core/game_core.dart';

import '../animation/card_animator.dart';
import '../providers/game_provider.dart';
import '../widgets/card_widget.dart';
import '../widgets/setup_table_layout.dart';
import '../widgets/table_layout.dart';
import 'game_over_screen.dart';

enum _Pending { none, shield, charge, attack }

const kStatusMessageDuration = Duration(milliseconds: 2600);

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with TickerProviderStateMixin {
  _Pending _pending = _Pending.none;
  String? _target;
  int _chargesUsed = 0;

  late final CardAnimator _animator;
  final DamageCalculator _damageCalculator = DamageCalculator();
  bool _animating = false;
  bool _setupAnimating = false;
  bool _enteredPlayingPhase = false;
  bool _turnStartQueued = false;
  String? _scheduledSetupPlacementUid;
  int _statusToken = 0;

  final GlobalKey _deckKey = GlobalKey();
  final Map<String, GlobalKey> _playerZoneKeys = {};
  final Map<String, GlobalKey> _pendingCardSlotKeys = {};
  final Map<String, GlobalKey> _shieldKeys = {};
  final Map<String, GlobalKey> _chargeKeys = {};
  final Map<String, List<GlobalKey>> _setupPvSlotKeys = {};
  final Map<String, List<GlobalKey>> _playingPvSlotKeys = {};

  String? _statusMessage;
  String? _hiddenShieldUid;
  String? _hiddenChargesUid;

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

  GlobalKey _zoneKeyFor(String uid) =>
      _playerZoneKeys.putIfAbsent(uid, GlobalKey.new);

  GlobalKey _slotKeyFor(String uid) =>
      _pendingCardSlotKeys.putIfAbsent(uid, GlobalKey.new);

  GlobalKey _shieldKeyFor(String uid) =>
      _shieldKeys.putIfAbsent(uid, GlobalKey.new);

  GlobalKey _chargeKeyFor(String uid) =>
      _chargeKeys.putIfAbsent(uid, GlobalKey.new);

  GlobalKey _setupPvKeyFor(String uid, int index) {
    final keys = _setupPvSlotKeys.putIfAbsent(
      uid,
      () => List.generate(3, (_) => GlobalKey()),
    );
    return keys[index];
  }

  GlobalKey _playingPvKeyFor(String uid, int index) {
    final keys = _playingPvSlotKeys.putIfAbsent(
      uid,
      () => List.generate(3, (_) => GlobalKey()),
    );
    return keys[index];
  }

  void _driveFlow(MatchState state, String? humanUid) {
    switch (state.phase) {
      case MatchPhase.setup:
        _enteredPlayingPhase = false;
        _handleSetupFlow(state, humanUid);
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

  void _handleSetupFlow(MatchState state, String? humanUid) {
    final activeUid = state.activePlayerUid;
    if (activeUid == null || _setupAnimating) return;

    final activePlayer = state.playerByUid(activeUid);
    if (activePlayer == null) return;

    // PV en premier (3 cartes), bouclier en dernier — tout le monde auto.
    final placement = activePlayer.pvCards.length < 3
        ? SetupPlacement.pv
        : SetupPlacement.shield;

    _scheduleAutoSetupPlacement(activeUid, forcedPlacement: placement);
  }

  void _scheduleAutoSetupPlacement(
    String playerUid, {
    SetupPlacement? forcedPlacement,
  }) {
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
        final placement =
            forcedPlacement ??
            ref.read(gameProvider.notifier).randomSetupPlacementFor(player);

        await _performSetupPlacement(
          playerUid: playerUid,
          placement: placement,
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

    final targetKey = placement == SetupPlacement.shield
        ? _shieldKeyFor(playerUid)
        : _setupPvKeyFor(playerUid, player.pvCards.length);

    setState(() => _setupAnimating = true);
    try {
      await _animator.animateSetupPlacement(
        context: context,
        card: card,
        placement: placement,
        deckKey: _deckKey,
        targetKey: targetKey,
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
    final shouldDrawImmediately = !isHumanTurn || state.activePlayer!.isBerserk;

    if (shouldDrawImmediately) {
      ref.read(gameProvider.notifier).beginTurn();
    }

    setState(() {
      _animating = false;
      _hiddenShieldUid = null;
      _hiddenChargesUid = null;
    });

    final updatedState = ref.read(gameProvider);
    if (updatedState == null || updatedState.phase != MatchPhase.playing) {
      return;
    }

    if (!isHumanTurn) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _playBotTurn();
      });
    }
  }

  Future<void> _playBotTurn() async {
    if (!mounted) return;
    final state = ref.read(gameProvider);
    final card = ref.read(pendingCardProvider);
    if (state == null || card == null) return;

    final activeUid = state.activePlayerUid!;
    final active = state.playerByUid(activeUid)!;
    final action = _buildBotAction(state, active);

    setState(() {
      _animating = true;
      _hiddenShieldUid = _shieldAnimationTargetUid(action);
      _hiddenChargesUid = switch (action) {
        AttackAction(:final chargesUsed) when chargesUsed > 0 => active.uid,
        _ => null,
      };
    });

    _showStatus(_buildStatusMessage(state, action));
    await _animateAction(action: action, card: card, state: state);

    if (!mounted) return;

    ref.read(gameProvider.notifier).commitBotTurn();
    setState(() {
      _animating = false;
      _hiddenShieldUid = null;
      _hiddenChargesUid = null;
    });

    _queueNextTurnStart();
  }

  String _botTargetUid(MatchState state, PlayerState bot) {
    final alive = state.alivePlayers;
    if (bot.shieldValue <= 6) return bot.uid;
    if (!bot.hasCharge) {
      final others = alive.where((player) => player.uid != bot.uid).toList()
        ..sort((a, b) => a.totalPv.compareTo(b.totalPv));
      return others.first.uid;
    }

    final others = alive.where((player) => player.uid != bot.uid).toList()
      ..sort((a, b) => b.totalPv.compareTo(a.totalPv));
    return others.first.uid;
  }

  GameAction _buildBotAction(MatchState state, PlayerState bot) {
    final targetUid = _botTargetUid(state, bot);
    if (bot.shieldValue <= 6) return ChangeShieldAction(targetUid: targetUid);
    if (!bot.hasCharge) return ChargeAction(targetUid: targetUid);
    return AttackAction(targetUid: targetUid, chargesUsed: bot.charges.length);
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

    final action = _buildAction();
    setState(() {
      _animating = true;
      _hiddenShieldUid = _shieldAnimationTargetUid(action);
      _hiddenChargesUid = switch (action) {
        AttackAction(:final chargesUsed) when chargesUsed > 0 =>
          state.activePlayerUid,
        _ => null,
      };
      _pending = _Pending.none;
      _target = null;
      _chargesUsed = 0;
    });

    _showStatus(_buildStatusMessage(workingState, action));
    await _animateAction(action: action, card: card, state: workingState);

    if (!mounted) return;

    ref.read(gameProvider.notifier).commitAction(action);
    setState(() {
      _animating = false;
      _hiddenShieldUid = null;
      _hiddenChargesUid = null;
    });

    _queueNextTurnStart();
  }

  GameAction _buildAction() {
    switch (_pending) {
      case _Pending.shield:
        return ChangeShieldAction(targetUid: _target!);
      case _Pending.charge:
        return ChargeAction(targetUid: _target!);
      case _Pending.attack:
        return AttackAction(targetUid: _target!, chargesUsed: _chargesUsed);
      case _Pending.none:
        throw StateError('No pending action');
    }
  }

  String _buildStatusMessage(MatchState state, GameAction action) {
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

  void _showStatus(String message) {
    final token = ++_statusToken;
    setState(() => _statusMessage = message);

    Future.delayed(kStatusMessageDuration, () {
      if (!mounted || _statusToken != token) return;
      setState(() => _statusMessage = null);
    });
  }

  void _onTapPlayer(String uid, String activeUid) {
    if (_pending == _Pending.none) return;
    if (_pending == _Pending.attack && uid == activeUid) return;
    setState(() => _target = uid);
  }

  void _reset() => setState(() {
    _pending = _Pending.none;
    _target = null;
    _chargesUsed = 0;
  });

  GlobalKey _targetKeyFor(GameAction action) => switch (action) {
    ChangeShieldAction(:final targetUid) => _shieldKeyFor(targetUid),
    ChargeAction(:final targetUid) => _slotKeyFor(targetUid),
    AttackAction(:final targetUid) => _slotKeyFor(targetUid),
  };

  GameCard? _replacedShieldFor(MatchState state, GameAction action) =>
      switch (action) {
        ChangeShieldAction(:final targetUid) =>
          state.playerByUid(targetUid)?.shield,
        _ => null,
      };

  List<GameCard> _attackChargesFor(MatchState state, GameAction action) =>
      switch (action) {
        AttackAction(:final chargesUsed) =>
          state.activePlayer?.charges.take(chargesUsed).toList() ?? const [],
        _ => const [],
      };

  String? _shieldAnimationTargetUid(GameAction action) => switch (action) {
    ChangeShieldAction(:final targetUid) => targetUid,
    _ => null,
  };

  List<GlobalKey> _attackPvKeysFor(PlayerState target) {
    return List.generate(
      target.pvCards.length,
      (index) => _playingPvKeyFor(target.uid, index),
    );
  }

  List<GlobalKey> _shockwaveKeysFor(MatchState state, String attackerUid, String targetUid) {
    return state.alivePlayers
        .where((p) => p.uid != attackerUid && p.uid != targetUid)
        .expand((p) => List.generate(p.pvCards.length, (i) => _playingPvKeyFor(p.uid, i)))
        .toList();
  }

  Future<void> _animateAction({
    required GameAction action,
    required GameCard card,
    required MatchState state,
  }) async {
    final targetKey = _targetKeyFor(action);

    switch (action) {
      case AttackAction(:final targetUid):
        final target = state.playerByUid(targetUid);
        final usedCharges = _attackChargesFor(state, action);
        final attackResult = target == null
            ? null
            : _damageCalculator.calculate(
                drawnCard: card,
                usedCharges: usedCharges,
                target: target,
              );
        final attackVal = attackResult?.attackValue ?? 0;
        await _animator.animateAttackReveal(
          context: context,
          card: card,
          usedCharges: usedCharges,
          deckKey: _deckKey,
          chargesSourceKey: state.activePlayerUid != null
              ? _chargeKeyFor(state.activePlayerUid!)
              : null,
          targetKey: targetKey,
          shieldTargetKey: target == null ? null : _shieldKeyFor(target.uid),
          pvTargetKeys: target == null ? const [] : _attackPvKeysFor(target),
          pierced: attackResult?.pierced ?? false,
          attackValue: attackVal,
          shockwaveTargetKeys: attackVal >= 15 && target != null
              ? _shockwaveKeysFor(state, state.activePlayerUid!, targetUid)
              : const [],
        );
      case ChargeAction():
        await _animator.animateDrawToCharge(
          context: context,
          card: card,
          deckKey: _deckKey,
          targetKey: targetKey,
        );
      case ChangeShieldAction():
        await _animator.animateDrawToShield(
          context: context,
          card: card,
          deckKey: _deckKey,
          targetKey: targetKey,
          replacedShield: _replacedShieldFor(state, action),
        );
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

    _driveFlow(state, humanUid);

    final bottomPlayerUid =
        humanUid != null &&
            (isSetup
                ? state.players.any((player) => player.uid == humanUid)
                : state.alivePlayers.any((player) => player.uid == humanUid))
        ? humanUid
        : active.uid;

    for (final player in state.players) {
      _shieldKeyFor(player.uid);
      for (int i = 0; i < 3; i++) {
        _setupPvKeyFor(player.uid, i);
      }
    }
    for (final player in state.alivePlayers) {
      _zoneKeyFor(player.uid);
      _slotKeyFor(player.uid);
      _shieldKeyFor(player.uid);
      _chargeKeyFor(player.uid);
      for (int i = 0; i < 3; i++) {
        _playingPvKeyFor(player.uid, i);
      }
    }

    final setupShieldKeys = {
      for (final player in state.players) player.uid: _shieldKeyFor(player.uid),
    };
    final setupPvKeys = {
      for (final player in state.players)
        player.uid: List.generate(
          3,
          (index) => _setupPvKeyFor(player.uid, index),
        ),
    };
    final playingPvKeys = {
      for (final player in state.alivePlayers)
        player.uid: List.generate(
          3,
          (index) => _playingPvKeyFor(player.uid, index),
        ),
    };

    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      body: SafeArea(
        child: Column(
          children: [
            _Header(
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
                      deckKey: _deckKey,
                      shieldSlotKeys: setupShieldKeys,
                      pvSlotKeys: setupPvKeys,
                      interactivePlayerUid: null,
                      isAnimating: _setupAnimating,
                      onTapPlacement: null,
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
                          _pending != _Pending.none && isHumanTurn,
                      canTargetSelf:
                          _pending == _Pending.shield ||
                          _pending == _Pending.charge,
                      onTapPlayer: (uid) =>
                          isHumanTurn ? _onTapPlayer(uid, active.uid) : null,
                      pendingCard: _animating
                          ? null
                          : (active.uid == bottomPlayerUid && active.isBerserk
                                ? pendingCard
                                : null),
                      showPendingFaceUp:
                          active.uid == bottomPlayerUid && active.isBerserk,
                      deckKey: _deckKey,
                      playerZoneKeys: _playerZoneKeys,
                      pendingCardSlotKeys: _pendingCardSlotKeys,
                      shieldKeys: _shieldKeys,
                      chargeKeys: _chargeKeys,
                      pvKeys: playingPvKeys,
                      hiddenShieldUid: _hiddenShieldUid,
                      hiddenChargesUid: _hiddenChargesUid,
                    ),
            ),
            if (isHumanTurn && !isSetup)
              _ActionPanel(
                active: active,
                pending: _pending,
                selectedTarget: _target != null
                    ? state.playerByUid(_target!)
                    : null,
                chargesUsed: _chargesUsed,
                actionsEnabled:
                    (!_animating) && (!active.isBerserk || pendingCard != null),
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
              _BotTurnBanner(playerName: active.nickname),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final MatchState state;
  final PlayerState active;
  final String? humanUid;
  final String? statusMessage;

  const _Header({
    required this.state,
    required this.active,
    required this.humanUid,
    required this.statusMessage,
  });

  @override
  Widget build(BuildContext context) {
    final isHumanTurn = active.uid == humanUid;
    late final String centerText;
    late final Color centerColor;

    if (statusMessage != null) {
      centerText = statusMessage!;
      centerColor = const Color(0xFFf4a261);
    } else if (state.phase == MatchPhase.setup) {
      centerText = isHumanTurn
          ? 'Place ta carte initiale'
          : '${active.nickname} place une carte';
      centerColor = isHumanTurn
          ? const Color(0xFF4ade80)
          : const Color(0xFFf4a261);
    } else if (isHumanTurn) {
      centerText = 'A toi de jouer';
      centerColor = const Color(0xFF4ade80);
    } else {
      centerText = '${active.nickname} joue...';
      centerColor = Colors.white54;
    }

    final leftLabel = state.phase == MatchPhase.setup ? null : state.turnNumber;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: const Color(0xFF0d1b2a),
      child: Row(
        children: [
          if (leftLabel == null)
            const Text(
              'Mise en place',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Tour ',
                  style: TextStyle(color: Colors.white38, fontSize: 12),
                ),
                VectorGlyphText(
                  text: '$leftLabel',
                  color: Colors.white38,
                  height: 12,
                ),
              ],
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                centerText,
                key: ValueKey(centerText),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: centerColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.style_outlined, size: 13, color: Colors.white38),
              const SizedBox(width: 4),
              VectorGlyphText(
                text: '${state.deck.length}',
                color: Colors.white38,
                height: 12,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BotTurnBanner extends StatelessWidget {
  final String playerName;

  const _BotTurnBanner({required this.playerName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: const BoxDecoration(
        color: Color(0xFF0d1b2a),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white24,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$playerName reflechit...',
            style: const TextStyle(color: Colors.white38, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ActionPanel extends StatelessWidget {
  final PlayerState active;
  final _Pending pending;
  final PlayerState? selectedTarget;
  final int chargesUsed;
  final bool actionsEnabled;
  final void Function(_Pending) onSelectAction;
  final void Function(int) onChargesChanged;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const _ActionPanel({
    required this.active,
    required this.pending,
    required this.selectedTarget,
    required this.chargesUsed,
    required this.actionsEnabled,
    required this.onSelectAction,
    required this.onChargesChanged,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Color(0xFF0d1b2a),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (!actionsEnabled) {
      return const SizedBox(
        key: ValueKey('waiting'),
        height: 48,
        child: Center(
          child: Text(
            'En attente...',
            style: TextStyle(color: Colors.white38, fontSize: 13),
          ),
        ),
      );
    }

    if (pending == _Pending.none) {
      return Column(
        key: const ValueKey('idle'),
        mainAxisSize: MainAxisSize.min,
        children: [
          if (active.isBerserk)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'BERSERK - carte visible',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFe63946),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          Row(
            children: [
              _button(
                Icons.shield,
                'Bouclier',
                _Pending.shield,
                const Color(0xFF457b9d),
                false,
              ),
              const SizedBox(width: 8),
              _button(
                Icons.bolt,
                'Charge',
                _Pending.charge,
                const Color(0xFFf4a261),
                false,
              ),
              const SizedBox(width: 8),
              _button(
                Icons.flash_on,
                'Attaque',
                _Pending.attack,
                const Color(0xFFe63946),
                false,
              ),
            ],
          ),
        ],
      );
    }

    if (selectedTarget == null) {
      return Column(
        key: ValueKey('selecting_$pending'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _button(
                Icons.shield,
                'Bouclier',
                _Pending.shield,
                const Color(0xFF457b9d),
                pending == _Pending.shield,
              ),
              const SizedBox(width: 8),
              _button(
                Icons.bolt,
                'Charge',
                _Pending.charge,
                const Color(0xFFf4a261),
                pending == _Pending.charge,
              ),
              const SizedBox(width: 8),
              _button(
                Icons.flash_on,
                'Attaque',
                _Pending.attack,
                const Color(0xFFe63946),
                pending == _Pending.attack,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _instruction,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: onCancel,
            child: const Text(
              'Annuler',
              style: TextStyle(color: Colors.white24, fontSize: 12),
            ),
          ),
        ],
      );
    }

    return Column(
      key: ValueKey('confirming_${pending}_${selectedTarget!.uid}'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _actionChip(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.arrow_forward, color: Colors.white38, size: 14),
            ),
            Text(
              selectedTarget!.nickname,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        if (pending == _Pending.attack && active.hasCharge) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Charges ajoutees : ',
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
              _iconButton(
                Icons.remove,
                chargesUsed > 0,
                () => onChargesChanged(chargesUsed - 1),
              ),
              Text(
                ' $chargesUsed/${active.charges.length} ',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
              _iconButton(
                Icons.add,
                chargesUsed < active.charges.length,
                () => onChargesChanged(chargesUsed + 1),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'La carte piochee compte toujours dans l attaque.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: onConfirm,
                style: FilledButton.styleFrom(
                  backgroundColor: _pendingColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  'Confirmer',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: onCancel,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white38,
                side: const BorderSide(color: Colors.white12),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 20,
                ),
              ),
              child: const Text('Annuler'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _pendingColor.withValues(alpha: 0.25),
        border: Border.all(color: _pendingColor),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_pendingIcon, size: 14, color: _pendingColor),
          const SizedBox(width: 6),
          Text(
            _pendingLabel,
            style: TextStyle(
              color: _pendingColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(
    IconData icon,
    String label,
    _Pending value,
    Color color,
    bool isActive,
  ) {
    return Expanded(
      child: FilledButton.icon(
        onPressed: () => onSelectAction(isActive ? _Pending.none : value),
        icon: Icon(icon, size: 14),
        label: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: isActive ? color : color.withValues(alpha: 0.35),
          foregroundColor: const Color(0xFFF8FAFC),
          padding: const EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
  }

  Widget _iconButton(IconData icon, bool enabled, VoidCallback onTap) {
    return IconButton(
      icon: Icon(icon, size: 16),
      onPressed: enabled ? onTap : null,
      color: Colors.white54,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
    );
  }

  String get _instruction => switch (pending) {
    _Pending.shield =>
      'Touche un joueur, ou toi-meme, pour changer son bouclier',
    _Pending.charge => 'Touche un joueur, ou toi-meme, pour poser une charge',
    _Pending.attack =>
      'Touche un adversaire, puis ajoute 0 a n charge(s) si besoin',
    _Pending.none => '',
  };

  Color get _pendingColor => switch (pending) {
    _Pending.shield => const Color(0xFF457b9d),
    _Pending.charge => const Color(0xFFf4a261),
    _Pending.attack => const Color(0xFFe63946),
    _Pending.none => Colors.white24,
  };

  IconData get _pendingIcon => switch (pending) {
    _Pending.shield => Icons.shield,
    _Pending.charge => Icons.bolt,
    _Pending.attack => Icons.flash_on,
    _Pending.none => Icons.help,
  };

  String get _pendingLabel => switch (pending) {
    _Pending.shield => 'Bouclier',
    _Pending.charge => 'Charge',
    _Pending.attack => 'Attaque',
    _Pending.none => '',
  };
}

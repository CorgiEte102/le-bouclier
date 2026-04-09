import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_core/game_core.dart';

import '../animation/animation_lab_models.dart';
import '../animation/animation_profile.dart';
import '../animation/attack_visual_plan.dart';
import '../animation/charge_pile_layout.dart';
import '../animation/player_zone_visual_effects.dart';
import '../animation/scene_anchor_registry.dart';
import '../widgets/flying_card.dart';
import '../widgets/table_layout.dart';

const _animationLabDefine = bool.fromEnvironment('ANIMATION_LAB');

bool get isAnimationLabEnabled => kDebugMode || _animationLabDefine;

class AnimationLabScreen extends StatefulWidget {
  const AnimationLabScreen({super.key});

  @override
  State<AnimationLabScreen> createState() => _AnimationLabScreenState();
}

class _AnimationLabScreenState extends State<AnimationLabScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  final SceneAnchorRegistry _anchors = SceneAnchorRegistry();
  final GlobalKey _boardKey = GlobalKey();

  AnimationScenario _scenario = AnimationScenario.presets.first;
  int _playerCount = 5;
  int _seed = 7;
  int _chargeCount = 1;
  int _attackValue = 16;
  bool _pierced = true;
  bool _loop = false;
  bool _slowMo = false;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addListener(() {
        if (mounted) {
          setState(() {});
        }
      })
      ..addStatusListener((status) {
        if (!_loop || status != AnimationStatus.completed) return;
        _controller
          ..value = 0
          ..forward();
      });

    WidgetsBinding.instance.addPostFrameCallback((_) => _replay());
  }

  @override
  void dispose() {
    timeDilation = 1.0;
    _controller.dispose();
    super.dispose();
  }

  AnimationProfile get _profile => AnimationProfile.production;

  AnimationLabFixture get _fixture => buildAnimationLabFixture(
    scenario: _scenario.kind,
    seed: _seed,
    playerCount: _playerCount,
    chargeCount: _chargeCount,
    attackValue: _attackValue,
    pierced: _pierced,
  );

  bool get _isAttackScenario =>
      _scenario.kind == AnimationScenarioKind.attackBlocked ||
      _scenario.kind == AnimationScenarioKind.attackPierce ||
      _scenario.kind == AnimationScenarioKind.heavyImpact;

  Duration get _baseDuration => switch (_scenario.kind) {
    AnimationScenarioKind.draw => _profile.drawDuration,
    AnimationScenarioKind.charge => _profile.drawDuration,
    AnimationScenarioKind.shieldReplace => _profile.drawDuration,
    _ => _profile.attackDuration,
  };

  Duration get _effectiveDuration {
    final milliseconds = (_baseDuration.inMilliseconds / _speed).round();
    return Duration(milliseconds: milliseconds.clamp(150, 60000));
  }

  Rect? _sceneRect(SceneAnchorId id) {
    return _anchors.rectFor(id, sceneRootContext: _boardKey.currentContext);
  }

  bool get _overlayFinished => _controller.value >= 0.999;

  bool get _showSettledScene {
    if (_scenario.kind == AnimationScenarioKind.charge) {
      return _controller.value >= _profile.chargeHandoffProgress;
    }
    return _overlayFinished;
  }

  AttackVisualPlan? _attackPlanFor(AnimationLabFixture fixture) {
    final action = fixture.action;
    final drawnCard = fixture.drawnCard;
    if (action is! AttackAction || drawnCard == null) return null;
    return buildAttackVisualPlan(
      state: fixture.state,
      action: action,
      drawnCard: drawnCard,
    );
  }

  Map<String, PlayerZoneVisualEffects> _playerEffectsFor(
    AnimationLabFixture fixture,
  ) {
    if (_scenario.kind == AnimationScenarioKind.charge && fixture.targetUid != null) {
      if (_controller.value < _profile.chargeHandoffProgress) {
        return const <String, PlayerZoneVisualEffects>{};
      }

      final effect = PlayerZoneVisualEffects(
        charge: ChargeEffectState.counterReveal(
          progress: _controller.value,
          window: _profile.chargeCounterWindow,
        ),
      );

      return <String, PlayerZoneVisualEffects>{fixture.targetUid!: effect};
    }

    if (!_isAttackScenario || fixture.targetUid == null) {
      return const <String, PlayerZoneVisualEffects>{};
    }

    final plan = _attackPlanFor(fixture);
    if (plan == null) return const <String, PlayerZoneVisualEffects>{};

    final effects = buildAttackPlayerZoneEffects(
      plan: plan,
      progress: _controller.value,
      profile: _profile,
    );
    if (effects.isEmpty) return const <String, PlayerZoneVisualEffects>{};

    return <String, PlayerZoneVisualEffects>{fixture.targetUid!: effects};
  }

  void _syncControllerDuration() {
    _controller.duration = _effectiveDuration;
  }

  void _replay() {
    _syncControllerDuration();
    _controller
      ..stop()
      ..value = 0
      ..forward();
  }

  void _toggleSlowMo(bool enabled) {
    setState(() => _slowMo = enabled);
    timeDilation = enabled ? 4.0 : 1.0;
  }

  void _selectScenario(AnimationScenario scenario) {
    setState(() {
      _scenario = scenario;
      if (scenario.kind == AnimationScenarioKind.attackBlocked) {
        _attackValue = 8;
        _pierced = false;
      } else if (scenario.kind == AnimationScenarioKind.attackPierce) {
        _attackValue = 16;
        _pierced = true;
      } else if (scenario.kind == AnimationScenarioKind.heavyImpact) {
        _attackValue = 19;
        _pierced = true;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _replay());
  }

  Widget _buildOverlay(AnimationLabFixture fixture) {
    if (_overlayFinished) {
      return const SizedBox.shrink();
    }

    final animation = _controller.view;

    switch (_scenario.kind) {
      case AnimationScenarioKind.draw:
        final from = _sceneRect(const SceneAnchorId.deck());
        final to = _sceneRect(SceneAnchorId.pending(fixture.attackerUid));
        if (from == null || to == null) return const SizedBox.shrink();
        return DrawingCard(
          animation: animation,
          from: from,
          to: to,
          profile: _profile,
        );
      case AnimationScenarioKind.charge:
        final from = _sceneRect(const SceneAnchorId.deck());
        final to = _sceneRect(SceneAnchorId.chargeLanding(fixture.targetUid!));
        if (from == null || to == null) return const SizedBox.shrink();
        final finalChargeCount =
            fixture.settledState.playerByUid(fixture.targetUid!)?.charges.length ??
            1;
        final layout = ChargePileLayout.fromLandingRect(
          landingRectInScene: to,
          count: finalChargeCount,
        );
        return ChargeInsertionFlight(
          animation: animation,
          from: from,
          to: layout.rectForNewCardInScene(to),
          finalAngle: layout.newCardPlacement.angle,
          profile: _profile,
        );
      case AnimationScenarioKind.shieldReplace:
        final from = _sceneRect(const SceneAnchorId.deck());
        final to = _sceneRect(SceneAnchorId.shield(fixture.targetUid!));
        if (from == null || to == null || fixture.drawnCard == null) {
          return const SizedBox.shrink();
        }
        return ShieldReplaceFlyingCard(
          animation: animation,
          from: from,
          to: to,
          incomingCard: fixture.drawnCard!,
          outgoingCard: fixture.replacedShield,
          profile: _profile,
        );
      case AnimationScenarioKind.attackBlocked:
      case AnimationScenarioKind.attackPierce:
      case AnimationScenarioKind.heavyImpact:
        final from = _sceneRect(const SceneAnchorId.deck());
        final to = _sceneRect(SceneAnchorId.pending(fixture.targetUid!));
        final chargeFrom =
            _sceneRect(SceneAnchorId.chargeLanding(fixture.attackerUid)) ?? from;
        final shieldTo = _sceneRect(SceneAnchorId.shield(fixture.targetUid!));
        final plan = _attackPlanFor(fixture);

        if (from == null ||
            to == null ||
            chargeFrom == null ||
            shieldTo == null ||
            fixture.drawnCard == null ||
            plan == null) {
          return const SizedBox.shrink();
        }

        final pvRects = [
          for (final anchor in _anchors.pvAnchorIdsForSlots(
            fixture.targetUid!,
            plan.touchedPvSlots,
          ))
            ?_sceneRect(anchor),
        ];

        return AttackSequenceFlyingCard(
          animation: animation,
          deckFrom: from,
          discardFrom: _sceneRect(const SceneAnchorId.discard()),
          chargesFrom: chargeFrom,
          to: to,
          shieldTo: shieldTo,
          drawnCard: fixture.drawnCard!,
          charges: plan.usedCharges,
          pierced: plan.pierced,
          attackValue: plan.attackValue,
          pvImpactRects: pvRects,
          replacementPvCards: plan.replacementPvCards,
          profile: _profile,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final fixture = _fixture;
    final state = _showSettledScene ? fixture.settledState : fixture.state;
    final playerEffects = _playerEffectsFor(fixture);

    _anchors.warmPlayingPlayers(state.alivePlayers);

    return Scaffold(
      backgroundColor: const Color(0xFF101422),
      body: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                key: _boardKey,
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF141629),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white10),
                ),
                child: ExcludeSemantics(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      TableLayout(
                        players: state.alivePlayers,
                        seatCount: state.players.length,
                        activePlayerUid: state.activePlayerUid!,
                        bottomPlayerUid: fixture.bottomPlayerUid,
                        deck: state.deck,
                        discardPile: state.discardPile,
                        selectedTargetUid: fixture.targetUid,
                        isSelectingTarget: false,
                        canTargetSelf: false,
                        onTapPlayer: (_) {},
                        pendingCard: _showSettledScene
                            ? fixture.settledPendingCard
                            : null,
                        showPendingFaceUp: _showSettledScene
                            ? fixture.settledShowPendingFaceUp
                            : fixture.showPendingFaceUp,
                        anchors: _anchors,
                        playerEffects: _showSettledScene
                            ? const <String, PlayerZoneVisualEffects>{}
                            : playerEffects,
                      ),
                      IgnorePointer(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [_buildOverlay(fixture)],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              width: 344,
              margin: const EdgeInsets.fromLTRB(0, 16, 16, 16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white10),
              ),
              child: ListView(
                children: [
                  const Text(
                    'Animation Lab',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _scenario.description,
                    style: const TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<AnimationScenario>(
                    key: ValueKey(_scenario.id),
                    initialValue: _scenario,
                    dropdownColor: const Color(0xFF0f172a),
                    decoration: _inputDecoration('Scenario'),
                    items: AnimationScenario.presets
                        .map(
                          (scenario) => DropdownMenuItem(
                            value: scenario,
                            child: Text(scenario.label),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (scenario) {
                      if (scenario != null) _selectScenario(scenario);
                    },
                  ),
                  const SizedBox(height: 14),
                  _LabeledSlider(
                    label: 'Progress',
                    value: _controller.value,
                    min: 0,
                    max: 1,
                    divisions: 100,
                    valueLabel: _controller.value.toStringAsFixed(2),
                    onChanged: (value) {
                      _controller.value = value;
                    },
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            _syncControllerDuration();
                            _controller.forward();
                          },
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Play'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _controller.stop,
                          icon: const Icon(Icons.pause),
                          label: const Text('Pause'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _replay,
                          icon: const Icon(Icons.replay),
                          label: const Text('Replay'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [0.25, 0.5, 1.0, 2.0]
                        .map((speed) {
                          final active = _speed == speed;
                          return ChoiceChip(
                            label: Text('${speed}x'),
                            selected: active,
                            onSelected: (_) {
                              setState(() => _speed = speed);
                              _syncControllerDuration();
                            },
                          );
                        })
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: _loop,
                    onChanged: (value) => setState(() => _loop = value),
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Loop',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  SwitchListTile(
                    value: _slowMo,
                    onChanged: _toggleSlowMo,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Slow-mo global',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  const Divider(color: Colors.white10, height: 28),
                  _LabeledSlider(
                    label: 'Joueurs',
                    value: _playerCount.toDouble(),
                    min: 3,
                    max: 8,
                    divisions: 5,
                    valueLabel: '$_playerCount',
                    onChanged: (value) {
                      setState(() => _playerCount = value.round());
                    },
                    onChangeEnd: (_) => _replay(),
                  ),
                  _LabeledSlider(
                    label: 'Seed',
                    value: _seed.toDouble(),
                    min: 0,
                    max: 99,
                    divisions: 99,
                    valueLabel: '$_seed',
                    onChanged: (value) {
                      setState(() => _seed = value.round());
                    },
                    onChangeEnd: (_) => _replay(),
                  ),
                  _LabeledSlider(
                    label: 'Charges',
                    value: _chargeCount.toDouble(),
                    min: 0,
                    max: 3,
                    divisions: 3,
                    valueLabel: '$_chargeCount',
                    onChanged: _isAttackScenario
                        ? (value) =>
                              setState(() => _chargeCount = value.round())
                        : null,
                    onChangeEnd: _isAttackScenario ? (_) => _replay() : null,
                  ),
                  _LabeledSlider(
                    label: 'Valeur attaque',
                    value: _attackValue.toDouble(),
                    min: 1,
                    max: 24,
                    divisions: 23,
                    valueLabel: '$_attackValue',
                    onChanged: _isAttackScenario
                        ? (value) =>
                              setState(() => _attackValue = value.round())
                        : null,
                    onChangeEnd: _isAttackScenario ? (_) => _replay() : null,
                  ),
                  SwitchListTile(
                    value: _pierced,
                    onChanged:
                        _isAttackScenario &&
                            _scenario.kind != AnimationScenarioKind.heavyImpact
                        ? (value) {
                            setState(() => _pierced = value);
                            _replay();
                          }
                        : null,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Percante',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16213e),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Preset actif',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _scenario.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Duree ${_effectiveDuration.inMilliseconds} ms',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white54),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.white12),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFf4a261)),
      ),
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String valueLabel;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  const _LabeledSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueLabel,
    this.divisions,
    this.onChanged,
    this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            Text(
              valueLabel,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ],
    );
  }
}

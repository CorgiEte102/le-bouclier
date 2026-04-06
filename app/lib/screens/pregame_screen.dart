import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_core/game_core.dart';

import '../providers/game_provider.dart';
import 'game_screen.dart';

class PregameScreen extends ConsumerStatefulWidget {
  const PregameScreen({super.key});

  @override
  ConsumerState<PregameScreen> createState() => _PregameScreenState();
}

class _PregameScreenState extends ConsumerState<PregameScreen> {
  Timer? _voteTimer;
  String? _voteTurnUid;
  String? _selectedVoteUid;
  int _secondsLeft = 20;
  String? _scheduledBotVoteUid;
  bool _scheduledVoteResolution = false;
  bool _navigatingToGame = false;

  @override
  void dispose() {
    _voteTimer?.cancel();
    super.dispose();
  }

  void _driveFlow(MatchState state, String? humanUid) {
    if (state.phase != MatchPhase.voting) {
      _voteTimer?.cancel();
      _voteTurnUid = null;
      _scheduleGoToGame();
      return;
    }

    final voted = state.voteState?.votes.keys.toSet() ?? <String>{};
    final pendingVoters = state.players
        .where((player) => !voted.contains(player.uid))
        .toList();

    if (pendingVoters.isEmpty) {
      _voteTimer?.cancel();
      _voteTurnUid = null;
      if (_scheduledVoteResolution) return;
      _scheduledVoteResolution = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          final current = ref.read(gameProvider);
          if (current?.phase != MatchPhase.voting) return;
          ref.read(gameProvider.notifier).resolveVotes();
          _scheduledVoteResolution = false;
        });
      });
      return;
    }

    _scheduledVoteResolution = false;
    final currentVoter = pendingVoters.first;

    if (_voteTurnUid != currentVoter.uid) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _beginVoteTurn(currentVoter.uid, currentVoter.uid == humanUid);
      });
      return;
    }

    if (currentVoter.uid != humanUid) {
      _scheduleBotVote(currentVoter.uid);
    }
  }

  void _beginVoteTurn(String voterUid, bool isHuman) {
    _voteTimer?.cancel();
    setState(() {
      _voteTurnUid = voterUid;
      _selectedVoteUid = null;
      _secondsLeft = 20;
    });

    if (!isHuman) return;

    _voteTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _voteTurnUid != voterUid) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        _submitVote(voterUid, isTimeout: true);
        return;
      }
      setState(() => _secondsLeft -= 1);
    });
  }

  void _scheduleBotVote(String voterUid) {
    if (_scheduledBotVoteUid == voterUid) return;
    _scheduledBotVoteUid = voterUid;

    Future.delayed(const Duration(milliseconds: 900), () {
      try {
        if (!mounted) return;
        final state = ref.read(gameProvider);
        if (state?.phase != MatchPhase.voting) return;
        final votes = state?.voteState?.votes ?? const <String, String>{};
        if (votes.containsKey(voterUid)) return;

        final target = ref
            .read(gameProvider.notifier)
            .randomVoteTargetFor(voterUid);
        ref.read(gameProvider.notifier).registerVote(voterUid, target);
      } finally {
        _scheduledBotVoteUid = null;
      }
    });
  }

  void _submitVote(String voterUid, {bool isTimeout = false}) {
    final notifier = ref.read(gameProvider.notifier);
    final target = isTimeout
        ? notifier.randomVoteTargetFor(
            voterUid,
            preselectedUid: _selectedVoteUid,
          )
        : _selectedVoteUid;
    if (target == null) return;

    _voteTimer?.cancel();
    notifier.registerVote(voterUid, target);
  }

  void _scheduleGoToGame() {
    if (_navigatingToGame) return;
    _navigatingToGame = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const GameScreen()));
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameProvider);
    final humanUid = ref.watch(humanUidProvider);
    if (state == null) return const SizedBox.shrink();

    _driveFlow(state, humanUid);

    if (state.phase != MatchPhase.voting) {
      return const SizedBox.shrink();
    }

    return Scaffold(
      backgroundColor: const Color(0xFF141629),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0d1b2a), Color(0xFF141629), Color(0xFF1a1a2e)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _HeroHeader(),
                    const SizedBox(height: 20),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 3,
                            child: _StageCard(
                              child: _VotingPane(
                                state: state,
                                humanUid: humanUid,
                                currentVoterUid: _voteTurnUid,
                                selectedVoteUid: _selectedVoteUid,
                                secondsLeft: _secondsLeft,
                                onSelectVote: (uid) =>
                                    setState(() => _selectedVoteUid = uid),
                                onConfirmVote: _voteTurnUid == null
                                    ? null
                                    : () => _submitVote(_voteTurnUid!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            flex: 2,
                            child: _StageCard(
                              child: _PlayerRail(
                                state: state,
                                currentVoteUid: _voteTurnUid,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: BoxDecoration(
        color: const Color(0xFF111827).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFe63946).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.how_to_vote_outlined,
              color: Color(0xFFf4a261),
              size: 34,
            ),
          ),
          const SizedBox(width: 18),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LE BOUCLIER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.2,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Vote du premier joueur',
                  style: TextStyle(
                    color: Color(0xFFf4a261),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Chaque joueur vote pour quelqu un d autre avant le debut de partie.',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  final Widget child;

  const _StageCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF16213e).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
      ),
      child: child,
    );
  }
}

class _VotingPane extends StatelessWidget {
  final MatchState state;
  final String? humanUid;
  final String? currentVoterUid;
  final String? selectedVoteUid;
  final int secondsLeft;
  final ValueChanged<String> onSelectVote;
  final VoidCallback? onConfirmVote;

  const _VotingPane({
    required this.state,
    required this.humanUid,
    required this.currentVoterUid,
    required this.selectedVoteUid,
    required this.secondsLeft,
    required this.onSelectVote,
    required this.onConfirmVote,
  });

  @override
  Widget build(BuildContext context) {
    final votes = state.voteState?.votes ?? const <String, String>{};
    final pendingVoters = state.players
        .where((player) => !votes.containsKey(player.uid))
        .toList();
    final currentVoter = pendingVoters.isEmpty
        ? null
        : state.playerByUid(currentVoterUid ?? pendingVoters.first.uid);

    if (pendingVoters.isEmpty) {
      return const _LoadingPane(
        title: 'Votes termines',
        subtitle: 'Calcul du premier joueur...',
      );
    }

    final isHumanTurn = currentVoter?.uid == humanUid;
    final options = state.players
        .where((player) => player.uid != currentVoter?.uid)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          currentVoter == null
              ? 'Vote en attente'
              : '${currentVoter.nickname} doit voter',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (isHumanTurn)
          Text(
            '$secondsLeft s restantes pour choisir et valider',
            style: const TextStyle(color: Color(0xFFf4a261), fontSize: 13),
          )
        else
          const Text(
            'Vote automatique du bot en cours...',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final player in options)
              _VoteChoice(
                player: player,
                selected: player.uid == selectedVoteUid,
                enabled: isHumanTurn,
                onTap: () => onSelectVote(player.uid),
              ),
          ],
        ),
        const Spacer(),
        if (isHumanTurn)
          FilledButton(
            onPressed: selectedVoteUid == null ? null : onConfirmVote,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFe63946),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              'VALIDER MON VOTE',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2),
            ),
          ),
      ],
    );
  }
}

class _VoteChoice extends StatelessWidget {
  final PlayerState player;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _VoteChoice({
    required this.player,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 170,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF0f3460)
              : const Color(0xFF111827).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? const Color(0xFFf4a261) : Colors.white12,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              player.nickname,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Seat ${player.seat + 1}',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingPane extends StatelessWidget {
  final String title;
  final String subtitle;

  const _LoadingPane({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(
          strokeWidth: 2.5,
          color: Color(0xFFf4a261),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
      ],
    );
  }
}

class _PlayerRail extends StatelessWidget {
  final MatchState state;
  final String? currentVoteUid;

  const _PlayerRail({required this.state, required this.currentVoteUid});

  @override
  Widget build(BuildContext context) {
    final votes = state.voteState?.votes ?? const <String, String>{};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Joueurs',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: ListView.separated(
            itemCount: state.players.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final player = state.players[index];
              final status = switch (state.phase) {
                MatchPhase.voting when votes.containsKey(player.uid) =>
                  'Vote ok',
                MatchPhase.voting when currentVoteUid == player.uid =>
                  'Doit voter',
                MatchPhase.voting => 'En attente',
                _ => '',
              };

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF111827).withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: currentVoteUid == player.uid
                        ? const Color(0xFFf4a261)
                        : Colors.white10,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0f3460),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${player.seat + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        player.nickname,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      status,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

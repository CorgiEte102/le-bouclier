import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import '../widgets/card_widget.dart';

enum GamePendingAction { none, shield, charge, attack }

class GameHeader extends StatelessWidget {
  final MatchState state;
  final PlayerState active;
  final String? humanUid;
  final String? statusMessage;

  const GameHeader({
    super.key,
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

class BotTurnBanner extends StatelessWidget {
  final String playerName;

  const BotTurnBanner({super.key, required this.playerName});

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

class GameActionPanel extends StatelessWidget {
  final PlayerState active;
  final GamePendingAction pending;
  final PlayerState? selectedTarget;
  final int chargesUsed;
  final bool actionsEnabled;
  final void Function(GamePendingAction) onSelectAction;
  final void Function(int) onChargesChanged;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const GameActionPanel({
    super.key,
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

    if (pending == GamePendingAction.none) {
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
                GamePendingAction.shield,
                const Color(0xFF457b9d),
                false,
              ),
              const SizedBox(width: 8),
              _button(
                Icons.bolt,
                'Charge',
                GamePendingAction.charge,
                const Color(0xFFf4a261),
                false,
              ),
              const SizedBox(width: 8),
              _button(
                Icons.flash_on,
                'Attaque',
                GamePendingAction.attack,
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
                GamePendingAction.shield,
                const Color(0xFF457b9d),
                pending == GamePendingAction.shield,
              ),
              const SizedBox(width: 8),
              _button(
                Icons.bolt,
                'Charge',
                GamePendingAction.charge,
                const Color(0xFFf4a261),
                pending == GamePendingAction.charge,
              ),
              const SizedBox(width: 8),
              _button(
                Icons.flash_on,
                'Attaque',
                GamePendingAction.attack,
                const Color(0xFFe63946),
                pending == GamePendingAction.attack,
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
        if (pending == GamePendingAction.attack && active.hasCharge) ...[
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
    GamePendingAction value,
    Color color,
    bool isActive,
  ) {
    return Expanded(
      child: FilledButton.icon(
        onPressed: () =>
            onSelectAction(isActive ? GamePendingAction.none : value),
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
    GamePendingAction.shield =>
      'Touche un joueur, ou toi-meme, pour changer son bouclier',
    GamePendingAction.charge =>
      'Touche un joueur, ou toi-meme, pour poser une charge',
    GamePendingAction.attack =>
      'Touche un adversaire, puis ajoute 0 a n charge(s) si besoin',
    GamePendingAction.none => '',
  };

  Color get _pendingColor => switch (pending) {
    GamePendingAction.shield => const Color(0xFF457b9d),
    GamePendingAction.charge => const Color(0xFFf4a261),
    GamePendingAction.attack => const Color(0xFFe63946),
    GamePendingAction.none => Colors.white24,
  };

  IconData get _pendingIcon => switch (pending) {
    GamePendingAction.shield => Icons.shield,
    GamePendingAction.charge => Icons.bolt,
    GamePendingAction.attack => Icons.flash_on,
    GamePendingAction.none => Icons.help,
  };

  String get _pendingLabel => switch (pending) {
    GamePendingAction.shield => 'Bouclier',
    GamePendingAction.charge => 'Charge',
    GamePendingAction.attack => 'Attaque',
    GamePendingAction.none => '',
  };
}

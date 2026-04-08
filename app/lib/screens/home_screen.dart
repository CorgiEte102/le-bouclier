import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/game_provider.dart';
import 'animation_lab_screen.dart';
import 'pregame_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _nameCtrl = TextEditingController(text: 'Joueur 1');
  int _playerCount = 4;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _startGame() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final botNames = List.generate(_playerCount - 1, (i) => 'Bot ${i + 1}');
    final allNames = [name, ...botNames];

    ref.read(gameProvider.notifier).startGame(allNames, humanIndex: 0);
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PregameScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'LE BOUCLIER',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Jeu de cartes politique',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
                const SizedBox(height: 52),

                // ── Ton nom ──────────────────────────────────
                const Text(
                  'Ton nom',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Entre ton pseudo',
                    hintStyle: TextStyle(color: Colors.white24),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.white60),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // ── Nombre d'adversaires ─────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Joueurs',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    Text(
                      '$_playerCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: const Color(0xFFe63946),
                    thumbColor: const Color(0xFFe63946),
                    inactiveTrackColor: Colors.white12,
                    overlayColor: const Color(0x22e63946),
                  ),
                  child: Slider(
                    value: _playerCount.toDouble(),
                    min: 2,
                    max: 8,
                    divisions: 6,
                    onChanged: (v) => setState(() => _playerCount = v.round()),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text(
                      '2',
                      style: TextStyle(color: Colors.white24, fontSize: 11),
                    ),
                    Text(
                      '8',
                      style: TextStyle(color: Colors.white24, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 36),

                FilledButton(
                  onPressed: _startGame,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFe63946),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'LANCER LA PARTIE',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                if (isAnimationLabEnabled) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AnimationLabScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.movie_filter_outlined),
                    label: const Text(
                      'OUVRIR LE LAB',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white12),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

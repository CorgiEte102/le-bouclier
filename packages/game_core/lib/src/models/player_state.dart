import 'card.dart';

/// État d'un joueur à un instant T.
/// Immuable — toute modification retourne une nouvelle instance.
class PlayerState {
  final String uid;
  final String nickname;
  final int seat; // position à la table (0-based, sens horaire)

  /// Les cartes représentant les PV (max 3 emplacements).
  /// La somme de leurs valeurs = total PV courant.
  final List<GameCard> pvCards;

  /// La carte posée horizontalement devant les PV.
  /// null = pas de bouclier (ne devrait pas arriver en jeu normal).
  final GameCard? shield;

  /// Charges accumulées sur ce joueur (face cachée en jeu réel).
  /// Ce sont SES charges : il les utilise lors de ses propres attaques.
  final List<GameCard> charges;

  /// Nombre de tours consécutifs joués en mode auto-play.
  final int consecutiveAutoPlayTurns;

  const PlayerState({
    required this.uid,
    required this.nickname,
    required this.seat,
    required this.pvCards,
    required this.shield,
    required this.charges,
    this.consecutiveAutoPlayTurns = 0,
  });

  /// Total des points de vie courants.
  int get totalPv => pvCards.fold(0, (sum, c) => sum + c.value);

  /// Valeur du bouclier courant (0 si aucun bouclier).
  int get shieldValue => shield?.value ?? 0;

  /// Le joueur est-il en mode berserk ?
  bool get isBerserk => totalPv <= 2;

  /// Le joueur est-il éliminé ?
  bool get isEliminated => pvCards.isEmpty || totalPv <= 0;

  /// Le joueur a-t-il au moins une charge ?
  bool get hasCharge => charges.isNotEmpty;

  /// Valeur totale des charges.
  int get totalChargeValue => charges.fold(0, (sum, c) => sum + c.value);

  PlayerState copyWith({
    List<GameCard>? pvCards,
    GameCard? Function()? shield,
    List<GameCard>? charges,
    int? consecutiveAutoPlayTurns,
  }) {
    return PlayerState(
      uid: uid,
      nickname: nickname,
      seat: seat,
      pvCards: pvCards ?? this.pvCards,
      shield: shield != null ? shield() : this.shield,
      charges: charges ?? this.charges,
      consecutiveAutoPlayTurns:
          consecutiveAutoPlayTurns ?? this.consecutiveAutoPlayTurns,
    );
  }

  @override
  String toString() =>
      'PlayerState($nickname, PV=$totalPv, shield=$shieldValue, charges=${charges.length}, berserk=$isBerserk)';
}

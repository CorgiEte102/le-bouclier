/// Moteur de règles pur Dart pour Le Bouclier.
/// Aucune dépendance Flutter. Aucun appel réseau.
/// Seule responsabilité : action → nouvel état (ou erreur métier).
library game_core;

export 'src/models/card.dart';
export 'src/models/player_state.dart';
export 'src/models/match_state.dart';
export 'src/models/game_action.dart';
export 'src/engine/pv_resolver.dart';
export 'src/engine/damage_calculator.dart';
export 'src/engine/turn_resolver.dart';
export 'src/engine/win_condition_checker.dart';
export 'src/engine/rule_engine.dart';
export 'src/engine/auto_play_resolver.dart';

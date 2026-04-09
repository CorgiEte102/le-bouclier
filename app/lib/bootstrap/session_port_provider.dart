import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_application/game_application.dart';

final gameSessionPortProvider = Provider<GameSessionPort>((ref) {
  return LocalGameSessionController();
});

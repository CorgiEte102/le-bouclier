import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_application/game_application.dart';
import 'package:path_provider/path_provider.dart';

class AppGameSessionFactory {
  Future<GameSessionPort> createLocal() async {
    return LocalGameSessionController();
  }

  Future<GameSessionPort> createHost({
    required String nickname,
    required int maxPlayers,
  }) async {
    return HostGameSessionController.create(
      nickname: nickname,
      maxPlayers: maxPlayers,
      storageDirectory: await _storageDirectory(),
    );
  }

  Future<GameSessionPort> createClient({
    required String nickname,
    required String hostAddress,
    required int hostPort,
    required String code,
  }) async {
    return ClientGameSessionController.connect(
      nickname: nickname,
      hostAddress: hostAddress,
      hostPort: hostPort,
      code: code,
      storageDirectory: await _storageDirectory(),
    );
  }

  Future<Directory> _storageDirectory() async {
    final baseDirectory = await getApplicationDocumentsDirectory();
    final storage = Directory(
      '${baseDirectory.path}${Platform.pathSeparator}le_bouclier',
    );
    await storage.create(recursive: true);
    return storage;
  }
}

final gameSessionFactoryProvider = Provider<AppGameSessionFactory>((ref) {
  return AppGameSessionFactory();
});

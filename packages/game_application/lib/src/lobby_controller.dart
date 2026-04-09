class LobbyController {
  LobbyState _state;

  LobbyController({required LobbyState initialState}) : _state = initialState;

  LobbyState get state => _state;

  void addOrUpdatePlayer(LobbyPlayer player) {
    final players = [..._state.players];
    final index = players.indexWhere((candidate) => candidate.uid == player.uid);
    if (index >= 0) {
      players[index] = player;
    } else {
      players.add(player);
    }
    _state = _state.copyWith(players: players);
  }

  void markDisconnected(String uid) {
    _state = _state.copyWith(
      players: _state.players
          .map(
            (player) => player.uid == uid
                ? player.copyWith(isConnected: false)
                : player,
          )
          .toList(growable: false),
    );
  }

  bool containsPlayer(String uid) {
    return _state.players.any((player) => player.uid == uid);
  }
}

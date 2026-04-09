class LobbyPlayer {
  final String uid;
  final String nickname;
  final bool isHost;
  final bool isConnected;

  const LobbyPlayer({
    required this.uid,
    required this.nickname,
    required this.isHost,
    this.isConnected = true,
  });

  LobbyPlayer copyWith({
    String? uid,
    String? nickname,
    bool? isHost,
    bool? isConnected,
  }) {
    return LobbyPlayer(
      uid: uid ?? this.uid,
      nickname: nickname ?? this.nickname,
      isHost: isHost ?? this.isHost,
      isConnected: isConnected ?? this.isConnected,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'uid': uid,
      'nickname': nickname,
      'isHost': isHost,
      'isConnected': isConnected,
    };
  }

  factory LobbyPlayer.fromJson(Map<String, dynamic> json) {
    return LobbyPlayer(
      uid: json['uid'] as String,
      nickname: json['nickname'] as String,
      isHost: json['isHost'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
    );
  }
}

class LobbyState {
  final String matchId;
  final String hostUid;
  final String selfUid;
  final String hostAddress;
  final int hostPort;
  final int maxPlayers;
  final List<LobbyPlayer> players;

  const LobbyState({
    required this.matchId,
    required this.hostUid,
    required this.selfUid,
    required this.hostAddress,
    required this.hostPort,
    required this.maxPlayers,
    required this.players,
  });

  bool get isHost => selfUid == hostUid;
  bool get canStart => isHost && players.isNotEmpty && players.length <= maxPlayers;
  bool get isFull => players.length >= maxPlayers;

  LobbyState copyWith({
    String? matchId,
    String? hostUid,
    String? selfUid,
    String? hostAddress,
    int? hostPort,
    int? maxPlayers,
    List<LobbyPlayer>? players,
  }) {
    return LobbyState(
      matchId: matchId ?? this.matchId,
      hostUid: hostUid ?? this.hostUid,
      selfUid: selfUid ?? this.selfUid,
      hostAddress: hostAddress ?? this.hostAddress,
      hostPort: hostPort ?? this.hostPort,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      players: players ?? this.players,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'matchId': matchId,
      'hostUid': hostUid,
      'selfUid': selfUid,
      'hostAddress': hostAddress,
      'hostPort': hostPort,
      'maxPlayers': maxPlayers,
      'players': players.map((player) => player.toJson()).toList(growable: false),
    };
  }

  factory LobbyState.fromJson(Map<String, dynamic> json) {
    return LobbyState(
      matchId: json['matchId'] as String,
      hostUid: json['hostUid'] as String,
      selfUid: json['selfUid'] as String,
      hostAddress: json['hostAddress'] as String,
      hostPort: json['hostPort'] as int,
      maxPlayers: json['maxPlayers'] as int,
      players: (json['players'] as List<dynamic>)
          .map((player) => LobbyPlayer.fromJson(player as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

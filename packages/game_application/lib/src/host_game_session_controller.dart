import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:game_core/game_core.dart';
import 'package:game_models/game_models.dart';
import 'package:game_net/game_net.dart';
import 'package:game_persistence/game_persistence.dart';
import 'package:game_protocol/game_protocol.dart';
import 'package:game_sync/game_sync.dart';

import 'game_session_controller.dart';
import 'game_session_state.dart';
import 'lobby_controller.dart';
import 'lobby_state.dart';
import 'session_identifiers.dart';
import 'session_mode.dart';

class HostGameSessionController extends BaseGameSessionController {
  final WebSocketMatchServer _server;
  final LocalGameSessionController _local;
  final SnapshotStore _snapshotStore;
  final EventLogStore _eventLogStore;
  final Snapshotter _snapshotter = const Snapshotter();
  final LobbyController _lobbyController;
  final String _hostUid;
  final String _hostAddress;

  final Map<String, ConnectedMatchPeer> _peers = <String, ConnectedMatchPeer>{};
  final Map<String, StreamSubscription<ProtocolEnvelope>> _peerSubscriptions =
      <String, StreamSubscription<ProtocolEnvelope>>{};

  int _seq = 0;
  int _term = 1;
  bool _matchStarted = false;

  HostGameSessionController._({
    required WebSocketMatchServer server,
    required LocalGameSessionController local,
    required SnapshotStore snapshotStore,
    required EventLogStore eventLogStore,
    required LobbyController lobbyController,
    required String hostUid,
    required String hostAddress,
  })  : _server = server,
        _local = local,
        _snapshotStore = snapshotStore,
        _eventLogStore = eventLogStore,
        _lobbyController = lobbyController,
        _hostUid = hostUid,
        _hostAddress = hostAddress {
    emit(
      GameSessionState(
        mode: SessionMode.host,
        matchState: null,
        humanUid: hostUid,
        lobbyState: _lobbyController.state,
        isConnected: true,
        seq: _seq,
        term: _term,
      ),
    );
    unawaited(_listenForPeers());
  }

  static Future<HostGameSessionController> create({
    required String nickname,
    required int maxPlayers,
    required Directory storageDirectory,
  }) async {
    final hostUid = generateUid('host');
    final matchId = generateMatchId();
    final hostAddress = await resolvePreferredHostAddress();
    final server = await WebSocketMatchServer.bind(port: 0);
    final lobbyState = LobbyState(
      matchId: matchId,
      hostUid: hostUid,
      selfUid: hostUid,
      hostAddress: hostAddress,
      hostPort: server.port,
      maxPlayers: maxPlayers,
      players: [
        LobbyPlayer(
          uid: hostUid,
          nickname: nickname,
          isHost: true,
        ),
      ],
    );

    return HostGameSessionController._(
      server: server,
      local: LocalGameSessionController(),
      snapshotStore: FileSnapshotStore(rootDirectory: storageDirectory),
      eventLogStore: FileEventLogStore(rootDirectory: storageDirectory),
      lobbyController: LobbyController(initialState: lobbyState),
      hostUid: hostUid,
      hostAddress: hostAddress,
    );
  }

  @override
  Future<void> startLocalMatch(List<String> playerNames, {int humanIndex = 0}) {
    throw UnsupportedError('Utiliser startMatch depuis le lobby host.');
  }

  @override
  Future<void> startMatch() async {
    if (_matchStarted) return;

    final participants = [
      for (final player in _lobbyController.state.players)
        (uid: player.uid, nickname: player.nickname),
    ];
    final botCount = _lobbyController.state.maxPlayers - participants.length;
    for (int index = 0; index < botCount; index++) {
      participants.add(
        (uid: 'bot_$index', nickname: 'Bot ${index + 1}'),
      );
    }

    _local.startMatchWithPlayers(
      participants,
      humanUid: _hostUid,
      mode: SessionMode.host,
    );
    _matchStarted = true;
    _syncFromLocal();
    await _pushSnapshot(ServerEventKind.matchStarted);
  }

  @override
  Future<void> registerVote(String voterUid, String targetUid) async {
    await _local.registerVote(voterUid, targetUid);
    _syncFromLocal();
    await _appendDomainEvent(
      'submit_vote',
      <String, dynamic>{
        'voterUid': voterUid,
        'targetUid': targetUid,
      },
    );
    await _pushSnapshot(ServerEventKind.snapshotPushed);
  }

  @override
  Future<void> resolveVotes({String? randomFallback}) async {
    await _local.resolveVotes(randomFallback: randomFallback);
    _syncFromLocal();
    await _appendDomainEvent(
      'resolve_votes',
      <String, dynamic>{'randomFallback': randomFallback},
    );
    await _pushSnapshot(ServerEventKind.snapshotPushed);
  }

  @override
  Future<void> drawSetupCard() async {
    await _local.drawSetupCard();
    _syncFromLocal();
  }

  @override
  Future<void> placeSetupCard(SetupPlacement placement) async {
    await _local.placeSetupCard(placement);
    _syncFromLocal();
    await _appendDomainEvent(
      'place_setup_card',
      <String, dynamic>{'placement': placement.name},
    );
    await _pushSnapshot(ServerEventKind.snapshotPushed);
  }

  @override
  Future<void> beginTurn() async {
    await _local.beginTurn();
    _syncFromLocal();
    await _pushSnapshot(ServerEventKind.snapshotPushed);
  }

  @override
  Future<void> commitAction(GameAction action) async {
    await _local.commitAction(action);
    _syncFromLocal();
    await _appendDomainEvent(
      'commit_action',
      <String, dynamic>{
        'action': GameActionDto.fromDomain(action).toJson(),
      },
    );
    await _pushSnapshot(ServerEventKind.snapshotPushed);
  }

  @override
  Future<void> commitBotTurn() async {
    await _local.commitBotTurn();
    _syncFromLocal();
    await _appendDomainEvent('commit_bot_turn', const <String, dynamic>{});
    await _pushSnapshot(ServerEventKind.snapshotPushed);
  }

  @override
  Future<void> resetGame() async {
    for (final subscription in _peerSubscriptions.values) {
      await subscription.cancel();
    }
    _peerSubscriptions.clear();
    _peers.clear();
    await _server.close(force: true);
    await _local.dispose();
    await super.resetGame();
  }

  @override
  Future<void> dispose() async {
    await resetGame();
    await super.dispose();
  }

  @override
  String randomVoteTargetFor(String voterUid, {String? preselectedUid}) {
    return _local.randomVoteTargetFor(
      voterUid,
      preselectedUid: preselectedUid,
    );
  }

  void _syncFromLocal({String? errorMessage}) {
    emit(
      GameSessionState(
        mode: SessionMode.host,
        matchState: _local.state.matchState,
        pendingCard: _local.state.pendingCard,
        setupCard: _local.state.setupCard,
        humanUid: _hostUid,
        lobbyState: _lobbyController.state.copyWith(selfUid: _hostUid),
        isConnected: true,
        errorMessage: errorMessage,
        seq: _seq,
        term: _term,
      ),
    );
  }

  Future<void> _listenForPeers() async {
    await for (final peer in _server.peers) {
      unawaited(_registerPeer(peer));
    }
  }

  Future<void> _registerPeer(ConnectedMatchPeer peer) async {
    String? boundUid;
    late final StreamSubscription<ProtocolEnvelope> subscription;
    subscription = peer.messages.listen(
      (envelope) async {
        final nextUid = await _handleEnvelope(peer, envelope);
        if (nextUid != null && boundUid == null) {
          boundUid = nextUid;
          _peerSubscriptions[nextUid] = subscription;
        }
      },
      onDone: () async {
        final uid = boundUid;
        if (uid == null) return;
        _peerSubscriptions.remove(uid);
        _peers.remove(uid);
        _lobbyController.markDisconnected(uid);
        _syncFromLocal();
        await _broadcastLobby(ServerEventKind.playerJoined);
      },
    );
  }

  Future<String?> _handleEnvelope(
    ConnectedMatchPeer peer,
    ProtocolEnvelope envelope,
  ) async {
    final kind = ClientCommandKind.values.byName(envelope.kind);
    final command = ClientCommand(kind: kind, payload: envelope.payload);
    final errors = command.validate();
    if (errors.isNotEmpty) {
      await _sendRejected(peer, 'commande invalide');
      return null;
    }

    switch (kind) {
      case ClientCommandKind.hello:
      case ClientCommandKind.joinLobby:
        return _handleJoin(peer, envelope);
      case ClientCommandKind.startMatch:
        if (envelope.senderUid != _hostUid) return envelope.senderUid;
        await startMatch();
        return envelope.senderUid;
      case ClientCommandKind.submitVote:
        await _handleRemoteVote(envelope);
        return envelope.senderUid;
      case ClientCommandKind.submitAction:
        await _handleRemoteAction(envelope);
        return envelope.senderUid;
      case ClientCommandKind.requestResync:
        await _sendSnapshotTo(
          envelope.senderUid,
          kind: ServerEventKind.snapshotPushed,
        );
        return envelope.senderUid;
      case ClientCommandKind.createLobby:
      case ClientCommandKind.leaveMatch:
        return envelope.senderUid;
    }
  }

  Future<String> _handleJoin(
    ConnectedMatchPeer peer,
    ProtocolEnvelope envelope,
  ) async {
    final requestedMatchId =
        envelope.payload['matchId'] as String? ?? _lobbyController.state.matchId;
    final nickname = envelope.payload['nickname'] as String? ?? 'Joueur';

    if (requestedMatchId != _lobbyController.state.matchId) {
      await _sendRejected(peer, 'code salon invalide');
      return envelope.senderUid;
    }

    if (!_lobbyController.containsPlayer(envelope.senderUid) &&
        _lobbyController.state.isFull) {
      await _sendRejected(peer, 'salon complet');
      return envelope.senderUid;
    }

    _peers[envelope.senderUid] = peer;
    _lobbyController.addOrUpdatePlayer(
      LobbyPlayer(
        uid: envelope.senderUid,
        nickname: nickname,
        isHost: false,
      ),
    );
    _syncFromLocal();

    await _sendLobbyToPeer(
      envelope.senderUid,
      ServerEventKind.lobbyCreated,
    );
    await _broadcastLobby(ServerEventKind.playerJoined);

    if (_matchStarted) {
      await _sendSnapshotTo(
        envelope.senderUid,
        kind: ServerEventKind.matchStarted,
      );
    }
    return envelope.senderUid;
  }

  Future<void> _handleRemoteVote(ProtocolEnvelope envelope) async {
    final targetUid = envelope.payload['targetUid'] as String?;
    if (targetUid == null) {
      await _sendRejected(_peers[envelope.senderUid], 'cible de vote manquante');
      return;
    }
    await registerVote(envelope.senderUid, targetUid);
  }

  Future<void> _handleRemoteAction(ProtocolEnvelope envelope) async {
    if (_local.state.matchState?.activePlayerUid != envelope.senderUid) {
      await _sendRejected(_peers[envelope.senderUid], 'ce n est pas ton tour');
      return;
    }

    final actionJson = envelope.payload['action'] as Map<String, dynamic>?;
    if (actionJson == null) {
      await _sendRejected(_peers[envelope.senderUid], 'action manquante');
      return;
    }

    if (_local.state.pendingCard == null) {
      await _local.beginTurn();
      _syncFromLocal();
    }

    final action = GameActionDto.fromJson(actionJson).toDomain();
    final validationError = _local.validatePendingAction(action);
    if (validationError != null) {
      await _sendRejected(_peers[envelope.senderUid], validationError);
      return;
    }

    await commitAction(action);
  }

  Future<void> _sendRejected(ConnectedMatchPeer? peer, String message) async {
    if (peer == null) return;
    await peer.send(
      ProtocolEnvelope(
        matchId: _lobbyController.state.matchId,
        senderUid: _hostUid,
        kind: ServerEventKind.commandRejected.name,
        term: _term,
        seq: _seq,
        ack: _seq,
        payload: <String, dynamic>{'message': message},
      ),
    );
  }

  Future<void> _pushSnapshot(ServerEventKind kind) async {
    final matchState = _local.state.matchState;
    if (matchState == null) {
      _syncFromLocal();
      return;
    }

    _seq += 1;
    final snapshot = _snapshotter.createSnapshot(
      matchId: _lobbyController.state.matchId,
      seq: _seq,
      state: matchState,
    );
    await _snapshotStore.writeSnapshot(snapshot);
    await _eventLogStore.append(
      LoggedGameEvent(
        matchId: snapshot.matchId,
        seq: snapshot.seq,
        type: kind.name,
        payloadJson: jsonEncode(snapshot.toDto().toJson()),
        timestamp: snapshot.timestamp,
      ),
    );
    _syncFromLocal();

    for (final uid in _peers.keys) {
      await _sendSnapshotTo(uid, kind: kind);
    }
  }

  Future<void> _sendSnapshotTo(
    String uid, {
    required ServerEventKind kind,
  }) async {
    final peer = _peers[uid];
    final matchState = _local.state.matchState;
    if (peer == null || matchState == null) return;

    final pendingCard = _shouldRevealPendingCardTo(uid)
        ? _local.state.pendingCard
        : null;

    final snapshot = MatchSnapshot(
      matchId: _lobbyController.state.matchId,
      seq: _seq,
      matchState: MatchStateDto.fromDomain(matchState),
      timestamp: DateTime.now().toUtc(),
    );

    await peer.send(
      ProtocolEnvelope(
        matchId: _lobbyController.state.matchId,
        senderUid: _hostUid,
        kind: kind.name,
        term: _term,
        seq: _seq,
        ack: _seq,
        payload: <String, dynamic>{
          'snapshot': snapshot.toDto().toJson(),
          'pendingCard': pendingCard == null
              ? null
              : GameCardDto.fromDomain(pendingCard).toJson(),
        },
      ),
    );
  }

  bool _shouldRevealPendingCardTo(String uid) {
    final matchState = _local.state.matchState;
    final activeUid = matchState?.activePlayerUid;
    if (activeUid == null || activeUid != uid) return false;
    final active = matchState?.playerByUid(uid);
    return active?.isBerserk ?? false;
  }

  Future<void> _broadcastLobby(ServerEventKind kind) async {
    _syncFromLocal();
    for (final uid in _peers.keys) {
      await _sendLobbyToPeer(uid, kind);
    }
  }

  Future<void> _sendLobbyToPeer(String uid, ServerEventKind kind) async {
    final peer = _peers[uid];
    if (peer == null) return;
    await peer.send(
      ProtocolEnvelope(
        matchId: _lobbyController.state.matchId,
        senderUid: _hostUid,
        kind: kind.name,
        term: _term,
        seq: _seq,
        ack: _seq,
        payload: <String, dynamic>{
          'lobby': _lobbyController.state.copyWith(selfUid: uid).toJson(),
        },
      ),
    );
  }

  Future<void> _appendDomainEvent(
    String type,
    Map<String, dynamic> payload,
  ) async {
    await _eventLogStore.append(
      LoggedGameEvent(
        matchId: _lobbyController.state.matchId,
        seq: _seq,
        type: type,
        payloadJson: jsonEncode(payload),
        timestamp: DateTime.now().toUtc(),
      ),
    );
  }
}

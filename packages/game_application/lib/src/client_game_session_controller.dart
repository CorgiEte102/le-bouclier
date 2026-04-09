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
import 'lobby_state.dart';
import 'session_identifiers.dart';
import 'session_mode.dart';

class ClientGameSessionController extends BaseGameSessionController {
  final WebSocketMatchClient _client;
  final SnapshotStore _snapshotStore;
  final EventLogStore _eventLogStore;
  final String _selfUid;
  final String _matchId;

  late final StreamSubscription<ProtocolEnvelope> _messagesSubscription;

  ClientGameSessionController._({
    required WebSocketMatchClient client,
    required SnapshotStore snapshotStore,
    required EventLogStore eventLogStore,
    required String selfUid,
    required String matchId,
  })  : _client = client,
        _snapshotStore = snapshotStore,
        _eventLogStore = eventLogStore,
        _selfUid = selfUid,
        _matchId = matchId;

  static Future<ClientGameSessionController> connect({
    required String nickname,
    required String hostAddress,
    required int hostPort,
    required String code,
    required Directory storageDirectory,
  }) async {
    final selfUid = generateUid('client');
    final client = await WebSocketMatchClient.connect(
      Uri.parse('ws://$hostAddress:$hostPort'),
    );
    final controller = ClientGameSessionController._(
      client: client,
      snapshotStore: FileSnapshotStore(rootDirectory: storageDirectory),
      eventLogStore: FileEventLogStore(rootDirectory: storageDirectory),
      selfUid: selfUid,
      matchId: code,
    );
    await controller._initialize(
      nickname: nickname,
      hostAddress: hostAddress,
      hostPort: hostPort,
    );
    return controller;
  }

  Future<void> _initialize({
    required String nickname,
    required String hostAddress,
    required int hostPort,
  }) async {
    emit(
      GameSessionState(
        mode: SessionMode.client,
        matchState: null,
        humanUid: _selfUid,
        isConnected: true,
      ),
    );

    _messagesSubscription = _client.messages.listen(
      _handleEnvelope,
      onDone: () {
        emit(
          state.copyWith(
            isConnected: false,
            errorMessage: () => 'Connexion au host fermee.',
          ),
        );
      },
    );

    final lastSeq = (await _snapshotStore.readLatest(_matchId))?.seq ?? 0;
    await _client.send(
      ProtocolEnvelope(
        matchId: _matchId,
        senderUid: _selfUid,
        kind: ClientCommandKind.joinLobby.name,
        term: 0,
        seq: 0,
        ack: lastSeq,
        payload: <String, dynamic>{
          'matchId': _matchId,
          'nickname': nickname,
          'lastSeq': lastSeq,
          'hostAddress': hostAddress,
          'hostPort': hostPort,
        },
      ),
    );
  }

  @override
  Future<void> startLocalMatch(List<String> playerNames, {int humanIndex = 0}) {
    throw UnsupportedError('Session client distante.');
  }

  @override
  Future<void> startMatch() async {}

  @override
  Future<void> registerVote(String voterUid, String targetUid) async {
    await _client.send(
      ProtocolEnvelope(
        matchId: _matchId,
        senderUid: _selfUid,
        kind: ClientCommandKind.submitVote.name,
        term: state.term,
        seq: state.seq,
        ack: state.seq,
        payload: <String, dynamic>{'targetUid': targetUid},
      ),
    );
  }

  @override
  Future<void> resolveVotes({String? randomFallback}) async {}

  @override
  Future<void> drawSetupCard() async {}

  @override
  Future<void> placeSetupCard(SetupPlacement placement) async {}

  @override
  Future<void> beginTurn() async {}

  @override
  Future<void> commitAction(GameAction action) async {
    await _client.send(
      ProtocolEnvelope(
        matchId: _matchId,
        senderUid: _selfUid,
        kind: ClientCommandKind.submitAction.name,
        term: state.term,
        seq: state.seq,
        ack: state.seq,
        payload: <String, dynamic>{
          'action': GameActionDto.fromDomain(action).toJson(),
        },
      ),
    );
  }

  @override
  Future<void> commitBotTurn() async {}

  @override
  Future<void> resetGame() async {
    await _client.close();
    await _messagesSubscription.cancel();
    await super.resetGame();
  }

  @override
  Future<void> dispose() async {
    await resetGame();
    await super.dispose();
  }

  @override
  String randomVoteTargetFor(String voterUid, {String? preselectedUid}) {
    final players = state.matchState?.players ?? const <PlayerState>[];
    final candidates = players
        .where((player) => player.uid != voterUid)
        .toList(growable: false);
    return preselectedUid ??
        (candidates.isEmpty ? voterUid : candidates.first.uid);
  }

  Future<void> _handleEnvelope(ProtocolEnvelope envelope) async {
    final kind = ServerEventKind.values.byName(envelope.kind);
    final payload = envelope.payload;
    switch (kind) {
      case ServerEventKind.lobbyCreated:
      case ServerEventKind.playerJoined:
        final lobbyJson = payload['lobby'] as Map<String, dynamic>?;
        if (lobbyJson == null) return;
        emit(
          state.copyWith(
            lobbyState: () => LobbyState.fromJson(lobbyJson),
            humanUid: () => LobbyState.fromJson(lobbyJson).selfUid,
            isConnected: true,
            errorMessage: () => null,
            seq: envelope.seq,
            term: envelope.term,
          ),
        );
        break;
      case ServerEventKind.matchStarted:
      case ServerEventKind.snapshotPushed:
        final snapshotJson = payload['snapshot'] as Map<String, dynamic>?;
        if (snapshotJson == null) return;
        final snapshot = MatchSnapshot.fromDto(SnapshotDto.fromJson(snapshotJson));
        await _snapshotStore.writeSnapshot(snapshot);
        await _eventLogStore.append(
          LoggedGameEvent(
            matchId: snapshot.matchId,
            seq: snapshot.seq,
            type: kind.name,
            payloadJson: jsonEncode(snapshotJson),
            timestamp: snapshot.timestamp,
          ),
        );

        final pendingJson = payload['pendingCard'] as Map<String, dynamic>?;
        emit(
          state.copyWith(
            matchState: () => snapshot.matchState.toDomain(),
            pendingCard: () => pendingJson == null
                ? null
                : GameCardDto.fromJson(pendingJson).toDomain(),
            setupCard: () => null,
            isConnected: true,
            errorMessage: () => null,
            seq: envelope.seq,
            term: envelope.term,
          ),
        );
        break;
      case ServerEventKind.commandRejected:
        emit(
          state.copyWith(
            errorMessage: () => payload['message'] as String? ?? 'Commande rejetee.',
          ),
        );
        break;
      case ServerEventKind.hostMigrationPrepare:
      case ServerEventKind.hostMigrationCommit:
        break;
    }
  }
}

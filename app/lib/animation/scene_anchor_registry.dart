import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

enum SceneAnchorKind {
  deck,
  discard,
  pending,
  shield,
  pv,
  charges,
  chargeLanding,
}

@immutable
class SceneAnchorId {
  final SceneAnchorKind kind;
  final String? playerUid;
  final int? slotIndex;

  const SceneAnchorId._(this.kind, {this.playerUid, this.slotIndex});

  const SceneAnchorId.deck() : this._(SceneAnchorKind.deck);

  const SceneAnchorId.discard() : this._(SceneAnchorKind.discard);

  const SceneAnchorId.pending(String playerUid)
    : this._(SceneAnchorKind.pending, playerUid: playerUid);

  const SceneAnchorId.shield(String playerUid)
    : this._(SceneAnchorKind.shield, playerUid: playerUid);

  const SceneAnchorId.pv(String playerUid, int slotIndex)
    : this._(SceneAnchorKind.pv, playerUid: playerUid, slotIndex: slotIndex);

  const SceneAnchorId.charges(String playerUid)
    : this._(SceneAnchorKind.charges, playerUid: playerUid);

  const SceneAnchorId.chargeLanding(String playerUid)
    : this._(SceneAnchorKind.chargeLanding, playerUid: playerUid);

  @override
  bool operator ==(Object other) {
    return other is SceneAnchorId &&
        other.kind == kind &&
        other.playerUid == playerUid &&
        other.slotIndex == slotIndex;
  }

  @override
  int get hashCode => Object.hash(kind, playerUid, slotIndex);

  @override
  String toString() {
    return switch (kind) {
      SceneAnchorKind.deck => 'deck',
      SceneAnchorKind.discard => 'discard',
      SceneAnchorKind.pending => 'pending:$playerUid',
      SceneAnchorKind.shield => 'shield:$playerUid',
      SceneAnchorKind.pv => 'pv:$playerUid:$slotIndex',
      SceneAnchorKind.charges => 'charges:$playerUid',
      SceneAnchorKind.chargeLanding => 'chargeLanding:$playerUid',
    };
  }
}

@immutable
class PlayerZoneAnchors {
  final GlobalKey? shieldKey;
  final GlobalKey? chargeLandingKey;
  final List<GlobalKey> pvKeys;

  const PlayerZoneAnchors({
    this.shieldKey,
    this.chargeLandingKey,
    this.pvKeys = const <GlobalKey>[],
  });

  static const empty = PlayerZoneAnchors();
}

class SceneAnchorRegistry {
  final GlobalKey _deckKey = GlobalKey(debugLabel: 'anchor:deck');
  final GlobalKey _discardKey = GlobalKey(debugLabel: 'anchor:discard');
  final Map<SceneAnchorId, GlobalKey> _keys = {};

  GlobalKey get deckKey => _deckKey;
  GlobalKey get discardKey => _discardKey;

  GlobalKey keyFor(SceneAnchorId id) {
    return switch (id.kind) {
      SceneAnchorKind.deck => _deckKey,
      SceneAnchorKind.discard => _discardKey,
      _ => _keys.putIfAbsent(id, () => GlobalKey(debugLabel: 'anchor:$id')),
    };
  }

  Rect? rectFor(
    SceneAnchorId id, {
    BuildContext? sceneRootContext,
    RenderBox? sceneRootBox,
  }) {
    final anchorContext = keyFor(id).currentContext;
    if (anchorContext == null) return null;

    final anchorBox = anchorContext.findRenderObject() as RenderBox?;
    if (anchorBox == null || !anchorBox.hasSize) return null;

    final resolvedRootBox =
        sceneRootBox ?? (sceneRootContext?.findRenderObject() as RenderBox?);

    if (resolvedRootBox == null) {
      final offset = anchorBox.localToGlobal(Offset.zero);
      return offset & anchorBox.size;
    }

    final offset = anchorBox.localToGlobal(
      Offset.zero,
      ancestor: resolvedRootBox,
    );
    return offset & anchorBox.size;
  }

  GlobalKey pendingKeyFor(String playerUid) =>
      keyFor(SceneAnchorId.pending(playerUid));

  GlobalKey shieldKeyFor(String playerUid) =>
      keyFor(SceneAnchorId.shield(playerUid));

  GlobalKey chargeKeyFor(String playerUid) =>
      keyFor(SceneAnchorId.charges(playerUid));

  GlobalKey chargeLandingKeyFor(String playerUid) =>
      keyFor(SceneAnchorId.chargeLanding(playerUid));

  GlobalKey pvKeyFor(String playerUid, int slotIndex) =>
      keyFor(SceneAnchorId.pv(playerUid, slotIndex));

  PlayerZoneAnchors playingAnchorsFor(PlayerState player) {
    return PlayerZoneAnchors(
      shieldKey: shieldKeyFor(player.uid),
      chargeLandingKey: chargeLandingKeyFor(player.uid),
      pvKeys: [
        for (int index = 0; index < 3; index++) pvKeyFor(player.uid, index),
      ],
    );
  }

  PlayerZoneAnchors setupAnchorsFor(PlayerState player) {
    return PlayerZoneAnchors(
      shieldKey: shieldKeyFor(player.uid),
      pvKeys: [
        for (int index = 0; index < 3; index++) pvKeyFor(player.uid, index),
      ],
    );
  }

  List<SceneAnchorId> pvAnchorIdsForSlots(
    String playerUid,
    Iterable<int> slotIndexes,
  ) {
    return [
      for (final slotIndex in slotIndexes)
        if (slotIndex >= 0 && slotIndex < 3)
          SceneAnchorId.pv(playerUid, slotIndex),
    ];
  }

  void warmSetupPlayers(List<PlayerState> players) {
    keyFor(const SceneAnchorId.deck());
    for (final player in players) {
      shieldKeyFor(player.uid);
      for (int index = 0; index < 3; index++) {
        pvKeyFor(player.uid, index);
      }
    }
  }

  void warmPlayingPlayers(List<PlayerState> players) {
    keyFor(const SceneAnchorId.deck());
    keyFor(const SceneAnchorId.discard());
    for (final player in players) {
      pendingKeyFor(player.uid);
      shieldKeyFor(player.uid);
      chargeKeyFor(player.uid);
      chargeLandingKeyFor(player.uid);
      for (int index = 0; index < 3; index++) {
        pvKeyFor(player.uid, index);
      }
    }
  }
}

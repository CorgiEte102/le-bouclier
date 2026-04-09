class SyncCursor {
  final int lastAckSeq;
  final int committedSeq;

  const SyncCursor({
    required this.lastAckSeq,
    required this.committedSeq,
  });
}

class HostMigrationState {
  final int term;
  final String hostUid;
  final String? successorUid;

  const HostMigrationState({
    required this.term,
    required this.hostUid,
    this.successorUid,
  });
}

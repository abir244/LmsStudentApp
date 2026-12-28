class OutboxMutation {
  const OutboxMutation({
    required this.mutationId,
    required this.entity,
    required this.action,
    required this.payloadJson,
    required this.createdAt,
    this.entityId,
    this.attempts = 0,
    this.lastError,
  });

  final String mutationId;
  final String entity;
  final String action;
  final String? entityId;
  final String payloadJson;
  final int createdAt;
  final int attempts;
  final String? lastError;

  factory OutboxMutation.fromMap(Map<String, dynamic> map) {
    return OutboxMutation(
      mutationId: map['mutation_id'] as String,
      entity: map['entity'] as String,
      action: map['action'] as String,
      entityId: map['entity_id'] as String?,
      payloadJson: map['payload_json'] as String,
      createdAt: map['created_at'] as int,
      attempts: (map['attempts'] as int?) ?? 0,
      lastError: map['last_error'] as String?,
    );
  }
}

enum SyncPhase { idle, syncing, offline, error }

class SyncState {
  const SyncState({
    this.phase = SyncPhase.idle,
    this.pendingCount = 0,
    this.isOnline = true,
    this.lastSyncedAt,
    this.lastError,
  });

  final SyncPhase phase;
  final int pendingCount;
  final bool isOnline;
  final DateTime? lastSyncedAt;
  final String? lastError;

  SyncState copyWith({
    SyncPhase? phase,
    int? pendingCount,
    bool? isOnline,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return SyncState(
      phase: phase ?? this.phase,
      pendingCount: pendingCount ?? this.pendingCount,
      isOnline: isOnline ?? this.isOnline,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

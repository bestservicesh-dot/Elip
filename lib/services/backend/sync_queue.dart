import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/env.dart';

/// Type d'opération rejouable sur Supabase.
enum SyncKind { upsert, update, delete }

/// Opération en attente d'envoi (file hors connexion).
class SyncOperation {
  SyncOperation({
    required this.id,
    required this.table,
    required this.kind,
    required this.payload,
    this.matchColumn,
    this.matchValue,
    DateTime? createdAt,
    this.attempts = 0,
    this.lastError = '',
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String table;
  final SyncKind kind;
  final Map<String, dynamic> payload;
  final String? matchColumn;
  final dynamic matchValue;
  final DateTime createdAt;
  int attempts;
  String lastError;

  bool get isStale =>
      DateTime.now().difference(createdAt).inDays > 7 || attempts >= 5;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'table': table,
        'kind': kind.name,
        'payload': payload,
        'match_column': matchColumn,
        'match_value': matchValue,
        'created_at': createdAt.toIso8601String(),
        'attempts': attempts,
        'last_error': lastError,
      };

  static SyncOperation fromJson(Map<String, dynamic> j) => SyncOperation(
        id: '${j['id']}',
        table: '${j['table']}',
        kind: SyncKind.values.firstWhere(
          (SyncKind k) => k.name == '${j['kind']}',
          orElse: () => SyncKind.upsert,
        ),
        payload: j['payload'] is Map
            ? Map<String, dynamic>.from(j['payload'] as Map)
            : <String, dynamic>{},
        matchColumn: j['match_column'] == null ? null : '${j['match_column']}',
        matchValue: j['match_value'],
        createdAt: DateTime.tryParse('${j['created_at']}') ?? DateTime.now(),
        attempts: (j['attempts'] as num?)?.toInt() ?? 0,
        lastError: '${j['last_error'] ?? ''}',
      );

  SyncOperation copyWith({int? attempts, String? lastError}) => SyncOperation(
        id: id,
        table: table,
        kind: kind,
        payload: payload,
        matchColumn: matchColumn,
        matchValue: matchValue,
        createdAt: createdAt,
        attempts: attempts ?? this.attempts,
        lastError: lastError ?? this.lastError,
      );

  /// Libellé lisible pour l'écran « Synchronisation ».
  String get description => switch (kind) {
        SyncKind.upsert => 'Envoi $table',
        SyncKind.update => 'Mise à jour $table',
        SyncKind.delete => 'Suppression $table',
      };
}

/// File d'attente persistante des écritures Supabase.
///
/// Chaque écriture effectuée hors ligne est stockée localement puis rejouée
/// (dans l'ordre) dès qu'une connexion est disponible. Les opérations trop
/// anciennes ou ayant échoué 5 fois sont abandonnées pour ne pas bloquer la file.
class SyncQueue {
  SyncQueue();

  static const String storageKey = 'elip_sync_queue_v1';

  final List<SyncOperation> _ops = <SyncOperation>[];
  bool _loaded = false;

  List<SyncOperation> get operations => List<SyncOperation>.unmodifiable(_ops);
  int get length => _ops.length;
  bool get isEmpty => _ops.isEmpty;
  int get pendingCount => _ops.length;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(storageKey);
      _ops
        ..clear()
        ..addAll(_decode(raw));
    } catch (_) {
      _ops.clear();
    }
    _loaded = true;
  }

  static List<SyncOperation> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return <SyncOperation>[];
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> e) =>
              SyncOperation.fromJson(Map<String, dynamic>.from(e)))
          .where((SyncOperation op) => !op.isStale)
          .toList();
    } catch (_) {
      return <SyncOperation>[];
    }
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        storageKey,
        jsonEncode(_ops.map((SyncOperation op) => op.toJson()).toList()),
      );
    } catch (_) {
      // Stockage indisponible : la file reste en mémoire.
    }
  }

  Future<void> add(SyncOperation op) async {
    if (!_loaded) await load();
    _ops.add(op);
    if (_ops.length > Env.maxQueuedOps) {
      _ops.removeRange(0, _ops.length - Env.maxQueuedOps);
    }
    await _persist();
  }

  /// Enregistre directement une écriture (raccourci utilisé par le backend).
  Future<void> enqueue({
    required String table,
    required SyncKind kind,
    required Map<String, dynamic> payload,
    String? matchColumn,
    dynamic matchValue,
  }) async {
    await add(
      SyncOperation(
        id: 'op_${DateTime.now().microsecondsSinceEpoch}_${_ops.length}',
        table: table,
        kind: kind,
        payload: payload,
        matchColumn: matchColumn,
        matchValue: matchValue,
      ),
    );
  }

  Future<void> remove(String id) async {
    _ops.removeWhere((SyncOperation op) => op.id == id);
    await _persist();
  }

  Future<void> markAttempt(SyncOperation op, String error) async {
    final int index = _ops.indexWhere((SyncOperation o) => o.id == op.id);
    if (index == -1) return;
    final SyncOperation current = _ops[index];
    final SyncOperation failed = current.copyWith(
      attempts: current.attempts + 1,
      lastError: error,
    );
    if (failed.isStale) {
      _ops.removeAt(index);
    } else {
      _ops[index] = failed;
    }
    await _persist();
  }

  Future<void> clear() async {
    _ops.clear();
    await _persist();
  }
}

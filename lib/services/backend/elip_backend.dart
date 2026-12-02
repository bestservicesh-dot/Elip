import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env.dart';
import '../../models/app_settings.dart';
import '../../models/company_user.dart';
import '../../models/poster.dart';
import '../../models/proof.dart';
import '../../models/review.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';
import 'remote_mappers.dart';
import 'remote_repository.dart';
import 'remote_snapshot.dart';
import 'sync_queue.dart';

/// Résultat d'une authentification distante.
class BackendAuthResult {
  const BackendAuthResult({
    required this.success,
    this.userId = '',
    this.email = '',
    this.role,
    this.error,
  });

  const BackendAuthResult.failure(String message)
      : success = false,
        userId = '',
        email = '',
        role = null,
        error = message;

  final bool success;
  final String userId;
  final String email;
  final UserRole? role;
  final String? error;
}

/// Passerelle unique entre l'application et le backend Supabase.
///
/// En l'absence de clés (mode démonstration), **toutes** les méthodes sont des
/// no-op silencieux : l'application reste 100 % fonctionnelle hors ligne avec
/// ses données locales. Dès que les clés sont fournies, chaque mutation du
/// provider est répliquée sur Postgres et les médias sur Storage, avec une file
/// de rejeu hors connexion.
class ElipBackend {
  ElipBackend._();

  static final ElipBackend instance = ElipBackend._();

  RemoteRepository? _repo;
  SyncQueue _queue = SyncQueue();
  bool _initialized = false;
  String? _lastError;
  DateTime? _lastSyncAt;

  bool get isRemote => _repo != null;
  BackendMode get mode => isRemote ? BackendMode.supabase : BackendMode.demo;
  String get modeLabel => isRemote ? 'Supabase connecté' : 'Mode démonstration';
  bool get initialized => _initialized;
  String? get lastError => _lastError;
  DateTime? get lastSyncAt => _lastSyncAt;
  int get pendingOps => _queue.pendingCount;
  List<SyncOperation> get pending => _queue.operations;
  SyncQueue get queue => _queue;

  String? get currentUserId => _repo?.currentUserId;

  /// Initialise Supabase si des clés sont présentes. Ne lève jamais d'exception :
  /// en cas d'échec réseau, l'application démarre en mode démonstration.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    if (!Env.hasSupabaseCredentials) return;
    try {
      await Supabase.initialize(
        url: Env.supabaseUrl,
        anonKey: Env.supabaseAnonKey,
        debug: false,
      );
      _repo = RemoteRepository(Supabase.instance.client);
      _queue = SyncQueue();
      await _queue.load();
      await flush();
    } catch (error) {
      _lastError = 'Connexion Supabase impossible : $error';
      _repo = null;
    }
  }

  /// Initialisation utilisée par les tests (injection d'un repository).
  void debugAttach(RemoteRepository? repo, {SyncQueue? queue}) {
    _repo = repo;
    _queue = queue ?? SyncQueue();
    _initialized = true;
  }

  // ---------------------------------------------------------------------------
  // Authentification
  // ---------------------------------------------------------------------------

  Future<BackendAuthResult?> signIn({
    required String identifier,
    required String password,
    required UserRole role,
  }) async {
    final RemoteRepository? repo = _repo;
    if (repo == null) return null;
    try {
      final AuthResponse response =
          await repo.signIn(identifier: identifier, password: password);
      final String? id = response.user?.id;
      if (id == null) {
        return const BackendAuthResult.failure('Identifiants invalides.');
      }
      return BackendAuthResult(
        success: true,
        userId: id,
        email: response.user?.email ?? '',
        role: role,
      );
    } on AuthException catch (e) {
      return BackendAuthResult.failure(e.message);
    } catch (e) {
      return BackendAuthResult.failure('Connexion impossible : $e');
    }
  }

  Future<BackendAuthResult> signUp({
    required String identifier,
    required String password,
    required UserRole role,
    Map<String, dynamic> metadata = const <String, dynamic>{},
  }) async {
    final RemoteRepository? repo = _repo;
    if (repo == null) return const BackendAuthResult(success: false);
    try {
      final AuthResponse response = await repo.signUp(
        identifier: identifier,
        password: password,
        metadata: <String, dynamic>{...metadata, 'role': role.name},
      );
      return BackendAuthResult(
        success: true,
        userId: response.user?.id ?? '',
        email: response.user?.email ?? '',
        role: role,
      );
    } on AuthException catch (e) {
      return BackendAuthResult.failure(e.message);
    } catch (e) {
      return BackendAuthResult.failure('Inscription impossible : $e');
    }
  }

  Future<void> signOut() async {
    await _repo?.signOut();
  }

  Future<void> sendRecoveryEmail(String identifier) async {
    final RemoteRepository? repo = _repo;
    if (repo == null) return;
    try {
      await repo.client.auth.resetPasswordForEmail(
        RemoteRepository.authEmailFor(identifier),
      );
    } catch (_) {
      // Silencieux : le code démo reste affiché côté interface.
    }
  }

  // ---------------------------------------------------------------------------
  // Lecture
  // ---------------------------------------------------------------------------

  Future<RemoteSnapshot?> pull() async {
    final RemoteRepository? repo = _repo;
    if (repo == null) return null;
    try {
      final RemoteSnapshot snapshot = await repo.pull();
      _lastSyncAt = DateTime.now();
      _lastError = null;
      return snapshot;
    } catch (error) {
      _lastError = 'Lecture Supabase impossible : $error';
      return null;
    }
  }

  /// Flux temps réel (Realtime) sur une table ; vide en mode démo.
  Stream<List<Map<String, dynamic>>> watch(String table) {
    return _repo?.watch(table) ?? const Stream<List<Map<String, dynamic>>>.empty();
  }

  // ---------------------------------------------------------------------------
  // Écritures (avec file de rejeu)
  // ---------------------------------------------------------------------------

  Future<void> _write({
    required String table,
    required Map<String, dynamic> payload,
    required Future<void> Function(RemoteRepository repo) run,
    SyncKind kind = SyncKind.upsert,
    String? matchColumn,
    dynamic matchValue,
  }) async {
    final RemoteRepository? repo = _repo;
    if (repo == null) return;
    try {
      await run(repo);
      _lastSyncAt = DateTime.now();
      _lastError = null;
    } catch (error) {
      _lastError = 'Écriture différée ($table) : $error';
      await _queue.enqueue(
        table: table,
        kind: kind,
        payload: payload,
        matchColumn: matchColumn,
        matchValue: matchValue,
      );
    }
  }

  Future<void> pushMember(MemberProfile member) => _write(
        table: 'members',
        payload: {
          'id': member.id,
          'phone': member.phone,
          'balance': member.balance,
        },
        run: (RemoteRepository r) => r.pushMember(member),
      );

  Future<void> pushCompany(CompanyProfile company) => _write(
        table: 'companies',
        payload: {'id': company.id, 'balance': company.balance},
        run: (RemoteRepository r) => r.pushCompany(company),
      );

  Future<void> pushCompanyUser(CompanyUser user) => _write(
        table: 'company_users',
        payload: {'id': user.id, 'company_id': user.companyId},
        run: (RemoteRepository r) => r.pushCompanyUser(user),
      );

  Future<void> pushPoster(Poster poster) => _write(
        table: 'posters',
        payload: {'id': poster.id, 'status': poster.status.name},
        run: (RemoteRepository r) => r.pushPoster(poster),
      );

  Future<void> pushCampaign(Campaign campaign) => _write(
        table: 'campaigns',
        payload: {'id': campaign.id, 'company_id': campaign.companyId},
        run: (RemoteRepository r) => r.pushCampaign(campaign),
      );

  Future<void> pushProof(Proof proof) => _write(
        table: 'proofs',
        payload: {'id': proof.id, 'member_id': proof.memberId},
        run: (RemoteRepository r) => r.pushProof(proof),
      );

  Future<void> pushProofStatus(Proof proof) => _write(
        table: 'proofs',
        kind: SyncKind.update,
        matchColumn: 'id',
        matchValue: proof.id,
        payload: {'id': proof.id, 'status': proof.status.name, 'gain': proof.gain},
        run: (RemoteRepository r) => r.pushProofStatus(proof),
      );

  Future<void> pushWithdrawal(Withdrawal withdrawal) => _write(
        table: 'withdrawals',
        payload: {'id': withdrawal.id, 'member_id': withdrawal.memberId},
        run: (RemoteRepository r) => r.pushWithdrawal(withdrawal),
      );

  Future<void> pushWithdrawalStatus(Withdrawal withdrawal) => _write(
        table: 'withdrawals',
        kind: SyncKind.update,
        matchColumn: 'id',
        matchValue: withdrawal.id,
        payload: {'id': withdrawal.id, 'status': withdrawal.status.name},
        run: (RemoteRepository r) => r.pushWithdrawalStatus(withdrawal),
      );

  Future<void> pushTransaction(WalletTransaction tx) => _write(
        table: 'transactions',
        payload: {'id': tx.id, 'owner': tx.owner, 'amount': tx.amount},
        run: (RemoteRepository r) => r.pushTransaction(tx),
      );

  Future<void> pushSettings(PlatformSettings settings) {
    final Map<String, dynamic> row = RemoteMappers.settingsToMap(settings);
    return _write(
      table: 'platform_settings',
      payload: row,
      run: (RemoteRepository r) => r.upsert('platform_settings', row),
    );
  }

  Future<void> pushReview(Review review) => _write(
        table: 'reviews',
        payload: {'id': review.id, 'target_id': review.targetId},
        run: (RemoteRepository r) => r.pushReview(review),
      );

  // ---------------------------------------------------------------------------
  // Storage
  // ---------------------------------------------------------------------------

  /// Envoie un média sur Supabase Storage et renvoie son URL publique.
  /// En mode démo, renvoie `null` (le fichier local est conservé).
  Future<String?> uploadMedia({
    required String bucket,
    required String path,
    required List<int> bytes,
    String contentType = 'image/jpeg',
  }) async {
    final RemoteRepository? repo = _repo;
    if (repo == null) return null;
    if (bytes.length > Env.maxUploadBytes) {
      _lastError = 'Fichier trop volumineux (max 8 Mo).';
      return null;
    }
    final String? url =
        await repo.upload(bucket: bucket, path: path, bytes: bytes, contentType: contentType);
    if (url == null) _lastError = 'Envoi du média impossible (Storage).';
    return url;
  }

  // ---------------------------------------------------------------------------
  // File de synchronisation
  // ---------------------------------------------------------------------------

  /// Rejoue les écritures en attente. Renvoie le nombre d'opérations réussies.
  Future<int> flush() async {
    final RemoteRepository? repo = _repo;
    if (repo == null) return 0;
    if (!_queue.isLoaded) await _queue.load();
    int done = 0;
    for (final SyncOperation op in List<SyncOperation>.from(_queue.operations)) {
      try {
        switch (op.kind) {
          case SyncKind.upsert:
            await repo.upsert(op.table, op.payload);
            break;
          case SyncKind.update:
            if (op.matchColumn != null) {
              await repo.update(op.table, op.matchColumn!, op.matchValue, op.payload);
            }
            break;
          case SyncKind.delete:
            if (op.matchColumn != null) {
              await repo.delete(op.table, op.matchColumn!, op.matchValue);
            }
            break;
        }
        await _queue.remove(op.id);
        done++;
      } catch (error) {
        await _queue.markAttempt(op, '$error');
      }
    }
    if (done > 0) _lastSyncAt = DateTime.now();
    return done;
  }

  Future<void> clearQueue() => _queue.clear();

  /// Rafraîchit l'initiative Supabase (utile après modification des clés).
  Future<void> reinit() async {
    _initialized = false;
    _repo = null;
    await init();
  }

  /// Libellé compact pour les écrans d'administration.
  String get statusLine {
    if (!isRemote) return 'Mode démonstration — données locales';
    final DateTime? at = _lastSyncAt;
    final String last = at == null
        ? 'jamais'
        : '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    return 'Supabase · ${_queue.pendingCount} en attente · dernière synchro $last';
  }
}

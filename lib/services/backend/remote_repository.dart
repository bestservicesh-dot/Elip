import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/company_user.dart';
import '../../models/poster.dart';
import '../../models/proof.dart';
import '../../models/review.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';
import 'remote_mappers.dart';
import 'remote_snapshot.dart';

/// Accès direct au backend Supabase (Auth, Postgres, Storage, Realtime).
///
/// Aucune donnée n'est mise en cache ici : le repository est volontairement
/// fin, le provider local (`AppDataProvider`) restant la source de vérité de
/// l'interface.
class RemoteRepository {
  RemoteRepository(this._client);

  final SupabaseClient _client;

  SupabaseClient get client => _client;

  String? get currentUserId => _client.auth.currentUser?.id;

  String? get currentUserEmail => _client.auth.currentUser?.email;

  bool get isSignedIn => _client.auth.currentSession != null;

  // ---------------------------------------------------------------------------
  // Authentification
  // ---------------------------------------------------------------------------

  /// Connexion e-mail / mot de passe. L'identifiant téléphone est converti en
  /// e-mail technique `22997123456@elip.bj` (voir [authEmailFor]).
  Future<AuthResponse> signIn({
    required String identifier,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: authEmailFor(identifier),
      password: password,
    );
  }

  Future<AuthResponse> signUp({
    required String identifier,
    required String password,
    Map<String, dynamic> metadata = const <String, dynamic>{},
  }) {
    return _client.auth.signUp(
      email: authEmailFor(identifier),
      password: password,
      data: metadata,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Convertit un téléphone (`+229 97 12 34 56`) en e-mail technique.
  /// Un e-mail explicite est conservé tel quel.
  static String authEmailFor(String identifier) {
    final String value = identifier.trim().toLowerCase();
    if (value.contains('@')) return value;
    final String digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    return '$digits@elip.bj';
  }

  // ---------------------------------------------------------------------------
  // Lectures
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> select(
    String table, {
    Map<String, dynamic>? match,
    String orderBy = 'created_at',
    bool ascending = false,
    int? limit,
  }) async {
    try {
      dynamic query = _client.from(table).select();
      if (match != null) {
        for (final MapEntry<String, dynamic> e in match.entries) {
          query = query.eq(e.key, e.value);
        }
      }
      query = query.order(orderBy, ascending: ascending);
      if (limit != null) query = query.limit(limit);
      final List<dynamic> rows = await query;
      return rows
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> r) => Map<String, dynamic>.from(r))
          .toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  Future<List<Map<String, dynamic>>> _safe(String table, {String? orderBy}) async {
    try {
      dynamic query = _client.from(table).select();
      if (orderBy != null) query = query.order(orderBy, ascending: false);
      final List<dynamic> rows = await query;
      return rows
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> r) => Map<String, dynamic>.from(r))
          .toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  /// Charge l'ensemble des tables métier en parallèle.
  Future<RemoteSnapshot> pull() async {
    final List<dynamic> results = await Future.wait<dynamic>(<Future<dynamic>>[
      _safe('members', orderBy: 'joined_at'),
      _safe('companies', orderBy: 'joined_at'),
      _safe('posters', orderBy: 'start_date'),
      _safe('proofs', orderBy: 'submitted_at'),
      _safe('withdrawals', orderBy: 'requested_at'),
      _safe('transactions', orderBy: 'date'),
      _safe('reviews', orderBy: 'created_at'),
      _safe('campaigns', orderBy: 'start_date'),
      _safe('company_users', orderBy: 'created_at'),
      _safe('platform_settings'),
    ]);

    List<Map<String, dynamic>> rows(int index) =>
        (results[index] as List<Map<String, dynamic>>?) ?? <Map<String, dynamic>>[];

    return RemoteSnapshot(
      members: rows(0).map(RemoteMappers.memberFromMap).toList(),
      companies: rows(1).map(RemoteMappers.companyFromMap).toList(),
      posters: rows(2).map(RemoteMappers.posterFromMap).toList(),
      proofs: rows(3).map(RemoteMappers.proofFromMap).toList(),
      withdrawals: rows(4).map(RemoteMappers.withdrawalFromMap).toList(),
      transactions: rows(5).map(RemoteMappers.transactionFromMap).toList(),
      reviews: rows(6).map(RemoteMappers.reviewFromMap).toList(),
      campaigns: rows(7).map(RemoteMappers.campaignFromMap).toList(),
      companyUsers: rows(8).map(RemoteMappers.companyUserFromMap).toList(),
      settings: rows(9).isEmpty
          ? null
          : RemoteMappers.settingsFromMap(rows(9).first),
      fetchedAt: DateTime.now(),
    );
  }

  /// Écoute les changements d'une table (Realtime) pour rafraîchir l'UI.
  Stream<List<Map<String, dynamic>>> watch(String table) {
    try {
      return _client
          .from(table)
          .stream(primaryKey: <String>['id'])
          .map((List<Map<String, dynamic>> rows) => rows);
    } catch (_) {
      return const Stream<List<Map<String, dynamic>>>.empty();
    }
  }

  // ---------------------------------------------------------------------------
  // Écritures
  // ---------------------------------------------------------------------------

  Future<void> upsert(String table, Map<String, dynamic> row) async {
    await _client.from(table).upsert(row);
  }

  Future<void> update(
    String table,
    String column,
    dynamic value,
    Map<String, dynamic> data,
  ) async {
    await _client.from(table).update(data).eq(column, value);
  }

  Future<void> delete(String table, String column, dynamic value) async {
    await _client.from(table).delete().eq(column, value);
  }

  // ---------------------------------------------------------------------------
  // Storage
  // ---------------------------------------------------------------------------

  /// Envoie un média et renvoie son URL publique.
  /// Renvoie `null` si l'envoi échoue (l'appelant conserve alors le fichier local).
  Future<String?> upload({
    required String bucket,
    required String path,
    required List<int> bytes,
    String contentType = 'image/jpeg',
    bool upsert = true,
  }) async {
    try {
      await _client.storage.from(bucket).uploadBinary(
            path,
            Uint8List.fromList(bytes),
            fileOptions: FileOptions(contentType: contentType, upsert: upsert),
          );
      return _client.storage.from(bucket).getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }

  Future<String?> signedUrl(String bucket, String path, {int seconds = 3600}) async {
    try {
      return await _client.storage.from(bucket).createSignedUrl(path, seconds);
    } catch (_) {
      return null;
    }
  }

  Future<void> removeObject(String bucket, List<String> paths) async {
    try {
      await _client.storage.from(bucket).remove(paths);
    } catch (_) {
      // Ignoré : le fichier peut déjà avoir été supprimé.
    }
  }

  // ---------------------------------------------------------------------------
  // Raccourcis typés (utilisés par le provider)
  // ---------------------------------------------------------------------------

  Future<void> pushProof(Proof p) => upsert('proofs', RemoteMappers.proofToMap(p));

  Future<void> pushProofStatus(Proof p) =>
      update('proofs', 'id', p.id, <String, dynamic>{
        'status': p.status.name,
        'gain': p.gain,
        'note': p.note,
        'views': p.views,
      });

  Future<void> pushWithdrawal(Withdrawal w) =>
      upsert('withdrawals', RemoteMappers.withdrawalToMap(w));

  Future<void> pushWithdrawalStatus(Withdrawal w) =>
      update('withdrawals', 'id', w.id, <String, dynamic>{
        'status': w.status.name,
        'processed_at': w.processedAt?.toIso8601String(),
        'note': w.note,
      });

  Future<void> pushTransaction(WalletTransaction t) =>
      upsert('transactions', RemoteMappers.transactionToMap(t));

  Future<void> pushReview(Review r) => upsert('reviews', RemoteMappers.reviewToMap(r));

  Future<void> pushPoster(Poster p) => upsert('posters', RemoteMappers.posterToMap(p));

  Future<void> pushCampaign(Campaign c) =>
      upsert('campaigns', RemoteMappers.campaignToMap(c));

  Future<void> pushMember(MemberProfile m) =>
      upsert('members', RemoteMappers.memberToMap(m));

  Future<void> pushCompany(CompanyProfile c) =>
      upsert('companies', RemoteMappers.companyToMap(c));

  Future<void> pushCompanyUser(CompanyUser u) =>
      upsert('company_users', RemoteMappers.companyUserToMap(u));
}

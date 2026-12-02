import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../models/app_settings.dart';
import '../models/company_user.dart';
import '../models/invoice.dart';
import '../models/poster.dart';
import '../models/proof.dart';
import '../models/review.dart';
import '../models/user.dart';
import '../models/wallet.dart';
import '../services/backend/elip_backend.dart';
import '../services/backend/remote_snapshot.dart';
import '../services/demo_data.dart';

/// Source de vérité de l'application (mode démo local).
/// Toutes les opérations métier (preuves, gains, retraits, campagnes,
/// validations admin) passent par ce provider et notifient l'interface.
class AppDataProvider extends ChangeNotifier {
  AppDataProvider() {
    final DemoSeed seed = buildDemoSeed();
    settings = seed.settings;
    members = seed.members;
    companies = seed.companies;
    posters = seed.posters;
    proofs = seed.proofs;
    withdrawals = seed.withdrawals;
    transactions = seed.transactions;
    notifications = seed.notifications;
    campaigns = seed.campaigns;
    companyUsers = seed.companyUsers;
    reviews = buildDemoReviews();
    _counter = 1000;
  }

  late PlatformSettings settings;
  late List<MemberProfile> members;
  late List<CompanyProfile> companies;
  late List<Poster> posters;
  late List<Proof> proofs;
  late List<Withdrawal> withdrawals;
  late List<WalletTransaction> transactions;
  late List<AppNotification> notifications;
  late List<Campaign> campaigns;
  late List<Review> reviews;
  late List<CompanyUser> companyUsers;

  int _counter = 1000;
  bool _busy = false;

  UserRole? role;
  MemberProfile? currentMember;
  CompanyProfile? currentCompany;

  /// Utilisateur de l'équipe entreprise actuellement connecté (facturation
  /// multi-utilisateurs : chaque campagne est rattachée à cet utilisateur).
  CompanyUser? currentCompanyUser;

  bool isAdmin = false;

  final Set<String> downloadedPosterIds = <String>{};

  /// Passerelle backend : Supabase si des clés sont fournies, sinon no-op.
  final ElipBackend backend = ElipBackend.instance;

  bool get busy => _busy;

  // ---------------------------------------------------------------------------
  // Backend / synchronisation
  // ---------------------------------------------------------------------------

  bool get isRemoteMode => backend.isRemote;
  String get backendLabel => backend.modeLabel;
  String get syncStatusLine => backend.statusLine;
  int get pendingSyncs => backend.pendingOps;

  /// Charge la base Supabase (si configurée) et fusionne avec les données locales.
  /// Les tables vides côté serveur conservent les données de démonstration.
  Future<void> pullRemoteData() async {
    if (!backend.isRemote) return;
    final RemoteSnapshot? snapshot = await backend.pull();
    if (snapshot == null) return;
    applySnapshot(snapshot);
  }

  void applySnapshot(RemoteSnapshot snapshot) {
    if (snapshot.settings != null) settings = snapshot.settings!;
    if (snapshot.members.isNotEmpty) members = List<MemberProfile>.of(snapshot.members);
    if (snapshot.companies.isNotEmpty) companies = List<CompanyProfile>.of(snapshot.companies);
    if (snapshot.posters.isNotEmpty) posters = List<Poster>.of(snapshot.posters);
    if (snapshot.proofs.isNotEmpty) proofs = List<Proof>.of(snapshot.proofs);
    if (snapshot.withdrawals.isNotEmpty) withdrawals = List<Withdrawal>.of(snapshot.withdrawals);
    if (snapshot.transactions.isNotEmpty) {
      transactions = List<WalletTransaction>.of(snapshot.transactions);
    }
    if (snapshot.reviews.isNotEmpty) reviews = List<Review>.of(snapshot.reviews);
    if (snapshot.campaigns.isNotEmpty) campaigns = List<Campaign>.of(snapshot.campaigns);
    if (snapshot.companyUsers.isNotEmpty) {
      companyUsers = List<CompanyUser>.of(snapshot.companyUsers);
    }
    // Re-rattache la session courante aux nouveaux objets.
    if (currentMember != null) {
      currentMember = _findMemberById(currentMember!.id) ?? currentMember;
    }
    if (currentCompany != null) {
      currentCompany = _findCompanyById(currentCompany!.id) ?? currentCompany;
    }
    notifyListeners();
  }

  MemberProfile? _findMemberById(String id) {
    for (final MemberProfile m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  CompanyProfile? _findCompanyById(String id) {
    for (final CompanyProfile c in companies) {
      if (c.id == id) return c;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Session / authentification
  // ---------------------------------------------------------------------------

  bool get isLoggedIn => role != null;

  static String digitsOf(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

  MemberProfile? _findMember(String phone) {
    final String d = digitsOf(phone);
    for (final MemberProfile m in members) {
      final String dm = digitsOf(m.phone);
      if (dm == d || (d.length >= 8 && dm.endsWith(d.substring(d.length - 8)))) {
        return m;
      }
    }
    return null;
  }

  CompanyProfile? _findCompany(String phoneOrEmail) {
    final String d = digitsOf(phoneOrEmail);
    for (final CompanyProfile c in companies) {
      if (c.email.toLowerCase() == phoneOrEmail.toLowerCase()) return c;
      final String dc = digitsOf(c.phone);
      if (dc.isNotEmpty && d.isNotEmpty && (dc == d || (d.length >= 8 && dc.endsWith(d.substring(d.length - 8))))) {
        return c;
      }
    }
    return null;
  }

  Future<String?> login({
    required String phone,
    required String password,
    required UserRole selectedRole,
  }) async {
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (password.trim().length < 4) {
      _setBusy(false);
      return 'Mot de passe trop court (4 caractères minimum)';
    }
    if (backend.isRemote) {
      final BackendAuthResult? remote = await backend.signIn(
        identifier: phone,
        password: password,
        role: selectedRole,
      );
      if (remote != null && !remote.success) {
        _setBusy(false);
        return remote.error ?? 'Identifiants Supabase invalides.';
      }
      await pullRemoteData();
    }
    switch (selectedRole) {
      case UserRole.member:
        final MemberProfile member = _findMember(phone) ?? members.first;
        if (member.status == MemberStatus.blocked) {
          _setBusy(false);
          return 'Ce compte est bloqué. Contactez le support EliP.';
        }
        currentMember = member;
        currentCompany = null;
        isAdmin = false;
        role = UserRole.member;
        break;
      case UserRole.company:
        final CompanyProfile company = _findCompany(phone) ?? companies.first;
        currentCompany = company;
        currentMember = null;
        currentCompanyUser = _defaultUserFor(company.id);
        isAdmin = false;
        role = UserRole.company;
        break;
      case UserRole.admin:
        currentMember = null;
        currentCompany = null;
        isAdmin = true;
        role = UserRole.admin;
        break;
    }
    _setBusy(false);
    return null;
  }

  Future<void> logout() async {
    await backend.signOut();
    role = null;
    currentMember = null;
    currentCompany = null;
    currentCompanyUser = null;
    isAdmin = false;
    notifyListeners();
  }

  Future<String?> registerMember({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required SupportType support,
    required PaymentNetwork payout,
    String city = 'Cotonou',
    String country = 'Bénin',
    String identityNumber = '',
    String sponsorCode = '',
    String avatarUrl = '',
    String identityUrl = '',
  }) async {
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (_findMember(phone) != null) {
      _setBusy(false);
      return 'Ce numéro est déjà inscrit. Connectez-vous.';
    }
    _counter++;
    final MemberProfile member = MemberProfile(
      id: 'm$_counter',
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      city: city,
      country: country,
      support: support,
      status: MemberStatus.active,
      badge: BadgeTier.nouveau,
      balance: 500,
      identityNumber: identityNumber,
      payoutNetwork: payout,
      payoutAccount: phone,
      avatarUrl: avatarUrl,
      identityUrl: identityUrl,
      referralCode: 'ELIP-${firstName.toUpperCase()}${_counter % 1000}',
      sponsorCode: sponsorCode.isEmpty ? null : sponsorCode,
      joinedAt: DateTime.now(),
      monthEarnings: 500,
    );
    if (backend.isRemote) {
      final BackendAuthResult auth = await backend.signUp(
        identifier: phone,
        password: password,
        role: UserRole.member,
        metadata: <String, dynamic>{
          'first_name': firstName,
          'last_name': lastName,
          'phone': phone,
          'support': support.name,
        },
      );
      if (!auth.success && auth.error != null) {
        _setBusy(false);
        return auth.error;
      }
    }
    members.insert(0, member);
    currentMember = member;
    currentCompany = null;
    role = UserRole.member;
    isAdmin = false;
    _notify(
      title: 'Bienvenue sur EliP 🎉',
      body: 'Votre compte est créé. Un bonus de bienvenue de 500 FCFA a été ajouté à votre portefeuille.',
      kind: NotificationKind.system,
    );
    backend.pushMember(member);
    _log(
      label: 'Bonus de bienvenue',
      amount: 500,
      type: WalletTxType.bonus,
      reference: 'ELiP-WEL-${member.id.toUpperCase()}',
    );
    _setBusy(false);
    return null;
  }

  Future<String?> registerCompany({
    required String name,
    required String rccm,
    required String ifu,
    required String sector,
    required String manager,
    required String phone,
    required String email,
    required String password,
    String logoUrl = '',
  }) async {
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (password.trim().length < 4) {
      _setBusy(false);
      return 'Mot de passe trop court (4 caractères minimum)';
    }
    _counter++;
    final CompanyProfile company = CompanyProfile(
      id: 'c$_counter',
      name: name,
      rccm: rccm,
      ifu: ifu,
      sector: sector,
      manager: manager,
      phone: phone,
      email: email,
      status: CompanyStatus.pending,
      logoUrl: logoUrl,
      logoText: name.trim().isEmpty ? 'EP' : name.trim().substring(0, 2).toUpperCase(),
      joinedAt: DateTime.now(),
    );
    if (backend.isRemote) {
      final BackendAuthResult auth = await backend.signUp(
        identifier: email.isEmpty ? phone : email,
        password: password,
        role: UserRole.company,
        metadata: <String, dynamic>{'company': name, 'manager': manager, 'phone': phone},
      );
      if (!auth.success && auth.error != null) {
        _setBusy(false);
        return auth.error;
      }
    }
    companies.insert(0, company);
    companyUsers.add(
      CompanyUser(
        id: 'u${++_counter}',
        companyId: company.id,
        fullName: manager.isEmpty ? name : manager,
        email: email.isEmpty ? 'contact@${company.id}.elip.bj' : email,
        phone: phone,
        role: CompanyUserRole.owner,
        createdAt: DateTime.now(),
      ),
    );
    backend.pushCompany(company);
    currentCompany = company;
    currentMember = null;
    role = UserRole.company;
    isAdmin = false;
    _notify(
      title: 'Compte entreprise créé',
      body: 'Votre entreprise $name est en attente de validation par l’administrateur EliP.',
      kind: NotificationKind.system,
    );
    _setBusy(false);
    return null;
  }

  // ---------------------------------------------------------------------------
  // Photo de profil
  // ---------------------------------------------------------------------------

  void updateMemberProfile({
    String? firstName,
    String? lastName,
    String? email,
    String? city,
    PaymentNetwork? payout,
    String? payoutAccount,
    bool? notificationsEnabled,
    String? avatarUrl,
  }) {
    final MemberProfile? m = currentMember;
    if (m == null) return;
    if (firstName != null && firstName.isNotEmpty) m.firstName = firstName;
    if (lastName != null && lastName.isNotEmpty) m.lastName = lastName;
    if (email != null) m.email = email;
    if (city != null && city.isNotEmpty) m.city = city;
    if (payout != null) m.payoutNetwork = payout;
    if (payoutAccount != null && payoutAccount.isNotEmpty) m.payoutAccount = payoutAccount;
    if (notificationsEnabled != null) m.notificationsEnabled = notificationsEnabled;
    if (avatarUrl != null && avatarUrl.isNotEmpty) m.avatarUrl = avatarUrl;
    backend.pushMember(m);
    notifyListeners();
  }

  void updateCompanyProfile({
    String? name,
    String? manager,
    String? phone,
    String? email,
    String? sector,
    String? logoUrl,
  }) {
    final CompanyProfile? c = currentCompany;
    if (c == null) return;
    if (name != null && name.isNotEmpty) c.name = name;
    if (manager != null && manager.isNotEmpty) c.manager = manager;
    if (phone != null && phone.isNotEmpty) c.phone = phone;
    if (email != null && email.isNotEmpty) c.email = email;
    if (sector != null && sector.isNotEmpty) c.sector = sector;
    if (logoUrl != null && logoUrl.isNotEmpty) c.logoUrl = logoUrl;
    backend.pushCompany(c);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Affiches
  // ---------------------------------------------------------------------------

  List<Poster> get digitalPosters =>
      posters.where((Poster p) => p.isDigital && p.status == PosterStatus.published).toList();

  List<Poster> get physicalPosters =>
      posters.where((Poster p) => !p.isDigital && p.status == PosterStatus.published).toList();

  List<Poster> get freshPosters => digitalPosters.where((Poster p) => p.isFresh).toList();

  List<Poster> get pendingPosters =>
      posters.where((Poster p) => p.status == PosterStatus.pending).toList();

  List<Poster> get companyPosters {
    final CompanyProfile? c = currentCompany;
    return posters.where((Poster p) => c == null || p.companyId == c.id).toList();
  }

  Poster? posterById(String id) {
    for (final Poster p in posters) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Code filigrane unique injecté dans l'affiche téléchargée (traçabilité).
  String watermarkFor(Poster poster) {
    final String memberId = currentMember?.id.toUpperCase() ?? 'GUEST';
    return 'ELIP-$memberId-${poster.id.toUpperCase()}';
  }

  Future<void> downloadPoster(Poster poster) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    downloadedPosterIds.add(poster.id);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Preuves
  // ---------------------------------------------------------------------------

  List<Proof> get myProofs {
    final MemberProfile? m = currentMember;
    if (m == null) return const <Proof>[];
    final List<Proof> list = proofs.where((Proof p) => p.memberId == m.id).toList();
    list.sort((Proof a, Proof b) => b.submittedAt.compareTo(a.submittedAt));
    return list;
  }

  List<Proof> get pendingProofs =>
      proofs.where((Proof p) => p.status == ProofStatus.pending).toList();

  int proofsTodayForMember(String memberId) {
    final DateTime now = DateTime.now();
    return proofs
        .where((Proof p) =>
            p.memberId == memberId &&
            p.submittedAt.year == now.year &&
            p.submittedAt.month == now.month &&
            p.submittedAt.day == now.day)
        .length;
  }

  /// Créneaux physiques déjà soumis aujourd'hui pour une affiche.
  List<ProofKind> physicalSlotsSubmitted(Poster poster) {
    final MemberProfile? m = currentMember;
    if (m == null) return <ProofKind>[];
    final DateTime now = DateTime.now();
    return proofs
        .where((Proof p) =>
            p.posterId == poster.id &&
            p.memberId == m.id &&
            p.kind.isPhysical &&
            p.submittedAt.year == now.year &&
            p.submittedAt.month == now.month &&
            p.submittedAt.day == now.day)
        .map((Proof p) => p.kind)
        .toList();
  }

  Future<String?> submitDigitalProof({
    required Poster poster,
    required int views,
    required String network,
    required String captureName,
    String captureUrl = '',
    String storagePath = '',
  }) async {
    final MemberProfile? m = currentMember;
    if (m == null) return 'Session expirée, reconnectez-vous.';
    if (m.status != MemberStatus.active) return 'Votre compte doit être validé par l’admin.';
    if (views > settings.maxViewsPerProof) {
      return 'Quota dépassé : ${settings.maxViewsPerProof} vues maximum par preuve.';
    }
    final int today = proofsTodayForMember(m.id);
    if (today >= settings.maxSubmissionsPerDay) {
      return 'Limite de ${settings.maxSubmissionsPerDay} soumissions / jour atteinte.';
    }
    if (settings.antiFraudEnabled) {
      final String hash = '${poster.id}-${views}-${DateTime.now().day}';
      final bool duplicate = proofs.any((Proof p) =>
          p.memberId == m.id && p.posterId == poster.id && p.hash == hash && p.submittedAt.day == DateTime.now().day);
      if (duplicate) return 'Capture déjà soumise aujourd’hui (anti-doublon).';
    }
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final double gain = views * settings.memberRate;
    final Proof proof = Proof(
      id: 'pr${++_counter}',
      posterId: poster.id,
      posterTitle: poster.title,
      memberId: m.id,
      memberName: m.fullName,
      kind: ProofKind.digital,
      submittedAt: DateTime.now(),
      views: views,
      network: network,
      captureName: captureName,
      captureUrl: captureUrl,
      storagePath: storagePath,
      gain: gain,
      hash: '${poster.id}-${views}-${DateTime.now().day}',
    );
    proofs.insert(0, proof);
    backend.pushProof(proof);
    m.pendingProofs += 1;
    _notify(
      title: 'Preuve soumise — ${views} vues',
      body: 'Gain estimé : ${gain.round()} FCFA. Vérification sous 24 h.',
      kind: NotificationKind.proof,
    );
    if (settings.autoValidateProofs) {
      _approveProof(proof, silent: true);
    }
    _setBusy(false);
    return null;
  }

  Future<String?> submitPhysicalProof({
    required Poster poster,
    required ProofKind slot,
    required String captureName,
    required String geoTag,
    String captureUrl = '',
    String storagePath = '',
  }) async {
    final MemberProfile? m = currentMember;
    if (m == null) return 'Session expirée, reconnectez-vous.';
    final List<ProofKind> done = physicalSlotsSubmitted(poster);
    if (done.contains(slot)) return 'Ce créneau est déjà validé aujourd’hui.';
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final Proof proof = Proof(
      id: 'pr${++_counter}',
      posterId: poster.id,
      posterTitle: poster.title,
      memberId: m.id,
      memberName: m.fullName,
      kind: slot,
      submittedAt: DateTime.now(),
      captureName: captureName,
      captureUrl: captureUrl,
      storagePath: storagePath,
      geoTag: geoTag,
      gain: settings.physicalDailyRate,
      hash: '${poster.id}-${slot.name}-${DateTime.now().day}',
    );
    proofs.insert(0, proof);
    backend.pushProof(proof);
    m.pendingProofs += 1;
    _notify(
      title: 'Preuve ${slot.shortLabel} envoyée',
      body: '${settings.physicalDailyRate.round()} FCFA crédités après validation des 3 créneaux du jour.',
      kind: NotificationKind.proof,
    );
    _setBusy(false);
    return null;
  }

  /// Validation d'une preuve par l'admin : crédite le membre, facture l'entreprise.
  void validateProof(String proofId) {
    final Proof? proof = _proofById(proofId);
    if (proof == null || proof.status == ProofStatus.approved) return;
    _approveProof(proof);
    notifyListeners();
  }

  void _approveProof(Proof proof, {bool silent = false}) {
    proof.status = ProofStatus.approved;
    final bool isDigital = proof.kind == ProofKind.digital;
    proof.gain = isDigital ? proof.views * settings.memberRate : settings.physicalDailyRate;

    MemberProfile? member;
    for (final MemberProfile m in members) {
      if (m.id == proof.memberId) member = m;
    }
    if (member != null) {
      member.balance += proof.gain;
      member.monthEarnings += proof.gain;
      member.todayEarnings += proof.gain;
      if (isDigital) member.approvedViews += proof.views;
      if (member.pendingProofs > 0) member.pendingProofs -= 1;
      member.badge = _badgeFor(member);
      _log(
        label: isDigital
            ? 'Preuve numérique validée • ${proof.views} vues'
            : 'Affiche physique — ${proof.kind.shortLabel} validé',
        amount: proof.gain,
        type: WalletTxType.gain,
        reference: 'ELiP-${isDigital ? 'PRF' : 'PHY'}-${proof.id.toUpperCase()}',
        owner: member.id,
      );
      // Parrainage : 5 % des gains du filleul.
      if (member.sponsorCode != null && settings.referralRate > 0) {
        final double bonus = proof.gain * settings.referralRate;
        for (final MemberProfile sponsor in members) {
          if (sponsor.referralCode == member.sponsorCode) {
            sponsor.balance += bonus;
            sponsor.monthEarnings += bonus;
            _log(
              label: 'Bonus parrainage — ${member.fullName}',
              amount: bonus,
              type: WalletTxType.referral,
              reference: 'ELiP-REF-${proof.id.toUpperCase()}',
              owner: sponsor.id,
            );
          }
        }
      }
    }

    // Facturation entreprise + budget de campagne.
    final Poster? poster = posterById(proof.posterId);
    if (poster != null) {
      final double cost = isDigital ? proof.views * settings.companyRate : settings.physicalDailyRate * settings.companyRate;
      poster.spent += cost;
      poster.views += isDigital ? proof.views : 1;
      for (final CompanyProfile c in companies) {
        if (c.id == poster.companyId) {
          c.spent += cost;
          c.totalViews += isDigital ? proof.views : 1;
          if (c.balance >= cost) c.balance -= cost;
        }
      }
      for (final Campaign cp in campaigns) {
        if (cp.posterId == poster.id) {
          cp.spent = poster.spent;
          cp.views = poster.views;
        }
      }
    }

    backend.pushProofStatus(proof);
    if (proof.status == ProofStatus.approved && poster != null) {
      backend.pushPoster(poster);
    }
    if (!silent) {
      _notify(
        title: 'Preuve validée — +${proof.gain.round()} FCFA',
        body: 'Votre preuve « ${proof.posterTitle} » a été validée par EliP.',
        kind: NotificationKind.proof,
      );
    }
  }

  void rejectProof(String proofId, {String note = 'Capture non conforme'}) {
    final Proof? proof = _proofById(proofId);
    if (proof == null) return;
    proof.status = ProofStatus.rejected;
    proof.note = note;
    proof.gain = 0;
    backend.pushProofStatus(proof);
    for (final MemberProfile m in members) {
      if (m.id == proof.memberId && m.pendingProofs > 0) m.pendingProofs -= 1;
    }
    _notify(
      title: 'Preuve rejetée',
      body: 'Motif : $note. Vous pouvez soumettre une nouvelle capture.',
      kind: NotificationKind.proof,
    );
    notifyListeners();
  }

  Proof? _proofById(String id) {
    for (final Proof p in proofs) {
      if (p.id == id) return p;
    }
    return null;
  }

  BadgeTier _badgeFor(MemberProfile m) {
    if (m.approvedViews >= 50000) return BadgeTier.ambassadeur;
    if (m.approvedViews >= 15000) return BadgeTier.vip;
    if (m.approvedViews >= 8000) return BadgeTier.pro;
    if (m.approvedViews >= 1000) return BadgeTier.actif;
    return BadgeTier.nouveau;
  }

  // ---------------------------------------------------------------------------
  // Retraits
  // ---------------------------------------------------------------------------

  double get minWithdrawal => settings.minWithdrawal;
  double get withdrawalFee => settings.withdrawalFee;

  bool get canWithdraw {
    final MemberProfile? m = currentMember;
    if (m == null) return false;
    return m.balance >= settings.minWithdrawal && m.status == MemberStatus.active;
  }

  List<Withdrawal> get myWithdrawals {
    final MemberProfile? m = currentMember;
    if (m == null) return const <Withdrawal>[];
    final List<Withdrawal> list = withdrawals.where((Withdrawal w) => w.memberId == m.id).toList();
    list.sort((Withdrawal a, Withdrawal b) => b.requestedAt.compareTo(a.requestedAt));
    return list;
  }

  List<Withdrawal> get pendingWithdrawals =>
      withdrawals.where((Withdrawal w) => w.status == WithdrawalStatus.pending).toList();

  Future<String?> requestWithdrawal({
    required PaymentNetwork network,
    required String account,
    required double amount,
  }) async {
    final MemberProfile? m = currentMember;
    if (m == null) return 'Session expirée.';
    if (amount < settings.minWithdrawal) {
      return 'Le quota minimal de retrait est de ${settings.minWithdrawal.round()} FCFA.';
    }
    if (amount > m.balance) return 'Montant supérieur à votre solde disponible.';
    if (account.trim().length < 8) return 'Numéro de retrait invalide.';
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    _counter++;
    final Withdrawal w = Withdrawal(
      id: 'w${_counter}',
      memberId: m.id,
      memberName: m.fullName,
      network: network,
      account: account,
      amount: amount,
      fee: settings.withdrawalFee,
      requestedAt: DateTime.now(),
    );
    withdrawals.insert(0, w);
    m.balance -= amount;
    _log(
      label: 'Retrait ${network.label}',
      amount: -amount,
      type: WalletTxType.withdrawal,
      reference: 'ELiP-WDR-${_counter}',
      method: network,
      owner: m.id,
    );
    _notify(
      title: 'Demande de retrait enregistrée',
      body: '${amount.round()} FCFA via ${network.label}. Vous recevrez ${(amount - settings.withdrawalFee).round()} FCFA après validation.',
      kind: NotificationKind.withdrawal,
    );
    backend.pushWithdrawal(w);
    backend.pushMember(m);
    _setBusy(false);
    return null;
  }

  void approveWithdrawal(String id) {
    for (final Withdrawal w in withdrawals) {
      if (w.id == id) {
        w.status = WithdrawalStatus.paid;
        w.processedAt = DateTime.now();
        for (final MemberProfile m in members) {
          if (m.id == w.memberId) {
            m.totalWithdrawn += w.amount - w.fee;
          }
        }
        backend.pushWithdrawalStatus(w);
        _notify(
          title: 'Retrait payé ✅',
          body: '${(w.amount - w.fee).round()} FCFA envoyés sur ${w.network.label} (${w.account}).',
          kind: NotificationKind.withdrawal,
        );
      }
    }
    notifyListeners();
  }

  void rejectWithdrawal(String id, {String note = 'Numéro invalide'}) {
    for (final Withdrawal w in withdrawals) {
      if (w.id == id && w.status == WithdrawalStatus.pending) {
        w.status = WithdrawalStatus.rejected;
        w.processedAt = DateTime.now();
        w.note = note;
        for (final MemberProfile m in members) {
          if (m.id == w.memberId) {
            m.balance += w.amount;
            _log(
              label: 'Retrait rejeté — remboursement',
              amount: w.amount,
              type: WalletTxType.adjustment,
              reference: 'ELiP-ADJ-${w.id.toUpperCase()}',
              owner: m.id,
            );
          }
        }
        backend.pushWithdrawalStatus(w);
        _notify(
          title: 'Retrait rejeté',
          body: 'Motif : $note. Le montant a été recrédité sur votre portefeuille.',
          kind: NotificationKind.withdrawal,
        );
      }
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Entreprise
  // ---------------------------------------------------------------------------

  List<Campaign> get myCampaigns {
    final CompanyProfile? c = currentCompany;
    if (c == null) return const <Campaign>[];
    return campaigns.where((Campaign cp) => cp.companyId == c.id).toList();
  }

  List<WalletTransaction> get companyTransactions {
    final CompanyProfile? c = currentCompany;
    if (c == null) return const <WalletTransaction>[];
    return transactions.where((WalletTransaction t) => t.owner == c.id).toList();
  }

  List<WalletTransaction> get myTransactions {
    final MemberProfile? m = currentMember;
    final String owner = m?.id ?? '';
    final List<WalletTransaction> list =
        transactions.where((WalletTransaction t) => t.owner == owner).toList();
    list.sort((WalletTransaction a, WalletTransaction b) => b.date.compareTo(a.date));
    return list;
  }

  Future<String?> rechargeCompany({required double amount, required PaymentNetwork network}) async {
    final CompanyProfile? c = currentCompany;
    if (c == null) return 'Session expirée.';
    if (amount < settings.minRecharge) {
      return 'Recharge minimale : ${settings.minRecharge.round()} FCFA.';
    }
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    c.balance += amount;
    _counter++;
    _log(
      label: 'Recharge ${network.label}',
      amount: amount,
      type: WalletTxType.recharge,
      reference: 'ELiP-RCH-${_counter}',
      method: network,
      owner: c.id,
    );
    _notify(
      title: 'Recharge confirmée',
      body: '${amount.round()} FCFA ajoutés à votre solde publicitaire.',
      kind: NotificationKind.campaign,
    );
    backend.pushCompany(c);
    backend.pushTransaction(
      WalletTransaction(
        id: 'tx_rch_$_counter',
        label: 'Recharge ${network.label}',
        amount: amount,
        type: WalletTxType.recharge,
        date: DateTime.now(),
        reference: 'ELiP-RCH-$_counter',
        method: network,
        owner: c.id,
      ),
    );
    _setBusy(false);
    return null;
  }

  Future<String?> submitCampaign({
    required String title,
    required String description,
    required double budget,
    required DateTime startDate,
    required DateTime endDate,
    required PosterType type,
    String category = 'Promotion',
    String cta = 'En savoir plus',
    String imageUrl = '',
  }) async {
    final CompanyProfile? c = currentCompany;
    if (c == null) return 'Session expirée.';
    if (budget > c.balance) {
      return 'Budget supérieur à votre solde publicitaire (${c.balance.round()} FCFA). Rechargez votre compte.';
    }
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 850));
    _counter++;
    final Poster poster = Poster(
      id: 'p$_counter',
      title: title,
      description: description,
      advertiser: c.name,
      companyId: c.id,
      type: type,
      startDate: startDate,
      endDate: endDate,
      budget: budget,
      category: category,
      cta: cta,
      gradientIndex: _counter % 6,
      status: PosterStatus.pending,
      imageUrl: imageUrl,
      createdByUserId: currentCompanyUser?.id ?? '',
    );
    posters.insert(0, poster);
    final Campaign campaign = Campaign(
      id: 'cp$_counter',
      companyId: c.id,
      companyName: c.name,
      title: title,
      budget: budget,
      spent: 0,
      views: 0,
      members: 0,
      startDate: startDate,
      endDate: endDate,
      status: CampaignStatus.pending,
      posterId: poster.id,
      gradientIndex: poster.gradientIndex,
      type: type,
      createdByUserId: currentCompanyUser?.id ?? '',
      imageUrl: imageUrl,
    );
    campaigns.insert(0, campaign);
    backend.pushPoster(poster);
    backend.pushCampaign(campaign);
    c.campaignsCount += 1;
    _notify(
      title: 'Affiche soumise à validation',
      body: '« $title » est en cours de vérification par l’équipe EliP (24 h max).',
      kind: NotificationKind.campaign,
    );
    _setBusy(false);
    return null;
  }

  // ---------------------------------------------------------------------------
  // Évaluations (entreprises ↔ membres ↔ campagnes)
  // ---------------------------------------------------------------------------

  List<Review> reviewsFor(String targetId) {
    final List<Review> list = reviews.where((Review r) => r.targetId == targetId).toList();
    list.sort((Review a, Review b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  double averageFor(String targetId) {
    final List<Review> list = reviewsFor(targetId);
    if (list.isEmpty) return 0;
    double total = 0;
    for (final Review r in list) {
      total += r.rating;
    }
    return total / list.length;
  }

  bool hasReviewed(String targetId) {
    final String authorId = isAdmin ? 'admin' : (currentMember?.id ?? currentCompany?.id ?? '');
    return reviews.any((Review r) => r.targetId == targetId && r.authorId == authorId);
  }

  /// Ajoute une évaluation et met à jour la note moyenne du membre concerné.
  String? addReview({
    required String targetId,
    required ReviewTarget target,
    required double rating,
    String comment = '',
  }) {
    if (rating < 1) return 'Sélectionnez au moins une étoile';
    if (hasReviewed(targetId)) return 'Vous avez déjà évalué cet élément';
    final bool fromCompany = currentCompany != null;
    final String authorId = fromCompany ? currentCompany!.id : (currentMember?.id ?? 'admin');
    final String authorName = fromCompany ? currentCompany!.name : (currentMember?.fullName ?? 'EliP');
    _counter++;
    reviews.insert(
      0,
      Review(
        id: 'rv$_counter',
        targetId: targetId,
        target: target,
        authorId: authorId,
        authorName: authorName,
        rating: rating,
        createdAt: DateTime.now(),
        comment: comment.trim(),
        isFromCompany: fromCompany,
      ),
    );
    if (target == ReviewTarget.member) {
      for (final MemberProfile m in members) {
        if (m.id == targetId) m.rating = averageFor(targetId);
      }
    }
    backend.pushReview(reviews.first);
    _notify(
      title: 'Nouvelle évaluation reçue',
      body: '$authorName a noté ${target.label.toLowerCase()} : ${rating.toStringAsFixed(1)}/5.',
      kind: NotificationKind.system,
    );
    notifyListeners();
    return null;
  }

  // ---------------------------------------------------------------------------
  // Équipe entreprise & facturation multi-utilisateurs
  // ---------------------------------------------------------------------------

  CompanyUser? _defaultUserFor(String companyId) {
    for (final CompanyUser u in companyUsers) {
      if (u.companyId == companyId && u.role == CompanyUserRole.owner) return u;
    }
    for (final CompanyUser u in companyUsers) {
      if (u.companyId == companyId && u.active) return u;
    }
    return null;
  }

  List<CompanyUser> usersFor(String companyId) {
    final List<CompanyUser> list =
        companyUsers.where((CompanyUser u) => u.companyId == companyId).toList();
    list.sort((CompanyUser a, CompanyUser b) {
      if (a.role.index != b.role.index) return a.role.index.compareTo(b.role.index);
      return a.fullName.compareTo(b.fullName);
    });
    return list;
  }

  List<CompanyUser> get currentCompanyUsers {
    final CompanyProfile? c = currentCompany;
    if (c == null) return const <CompanyUser>[];
    return usersFor(c.id);
  }

  CompanyUser? companyUserById(String id) {
    for (final CompanyUser u in companyUsers) {
      if (u.id == id) return u;
    }
    return null;
  }

  /// Change l'utilisateur « actif » du compte entreprise (session collaborative).
  void switchCompanyUser(String id) {
    final CompanyUser? u = companyUserById(id);
    if (u == null || !u.active) return;
    currentCompanyUser = u;
    notifyListeners();
  }

  String userNameFor(String userId) {
    if (userId.isEmpty) return 'Administrateur';
    return companyUserById(userId)?.fullName ?? 'Utilisateur supprimé';
  }

  String? addCompanyUser({
    required String fullName,
    required String email,
    String phone = '',
    CompanyUserRole role = CompanyUserRole.communication,
  }) {
    final CompanyProfile? c = currentCompany;
    if (c == null) return 'Session expirée.';
    if (fullName.trim().length < 3) return 'Nom complet invalide.';
    final String mail = email.trim().toLowerCase();
    if (!mail.contains('@') || !mail.contains('.')) return 'Adresse e-mail invalide.';
    if (companyUsers.any(
      (CompanyUser u) => u.companyId == c.id && u.email.toLowerCase() == mail,
    )) {
      return 'Cet e-mail est déjà rattaché à votre entreprise.';
    }
    _counter++;
    final CompanyUser user = CompanyUser(
      id: 'u$_counter',
      companyId: c.id,
      fullName: fullName.trim(),
      email: mail,
      phone: phone.trim(),
      role: role,
      createdAt: DateTime.now(),
    );
    companyUsers.add(user);
    backend.pushCompanyUser(user);
    _notify(
      title: 'Utilisateur ajouté',
      body: '${user.fullName} (${role.label}) peut désormais accéder au compte ${c.name}.',
      kind: NotificationKind.system,
    );
    notifyListeners();
    return null;
  }

  String? updateCompanyUser(
    String id, {
    String? fullName,
    String? email,
    String? phone,
    CompanyUserRole? role,
  }) {
    final CompanyUser? user = companyUserById(id);
    if (user == null) return 'Utilisateur introuvable.';
    if (fullName != null && fullName.trim().length >= 3) user.fullName = fullName.trim();
    if (email != null && email.contains('@')) user.email = email.trim().toLowerCase();
    if (phone != null) user.phone = phone.trim();
    if (role != null) user.role = role;
    backend.pushCompanyUser(user);
    notifyListeners();
    return null;
  }

  /// Active / désactive un collaborateur (les factures passées restent dues).
  String? toggleCompanyUser(String id) {
    final CompanyUser? user = companyUserById(id);
    if (user == null) return 'Utilisateur introuvable.';
    if (user.role == CompanyUserRole.owner && user.active) {
      final int owners = companyUsers
          .where((CompanyUser u) => u.companyId == user.companyId && u.role == CompanyUserRole.owner && u.active)
          .length;
      if (owners <= 1) return 'Au moins un administrateur doit rester actif.';
    }
    user.active = !user.active;
    backend.pushCompanyUser(user);
    notifyListeners();
    return null;
  }

  String? removeCompanyUser(String id) {
    final CompanyUser? user = companyUserById(id);
    if (user == null) return 'Utilisateur introuvable.';
    if (user.role == CompanyUserRole.owner) {
      return 'Un administrateur ne peut pas être supprimé.';
    }
    companyUsers.removeWhere((CompanyUser u) => u.id == id);
    notifyListeners();
    return null;
  }

  // --- Facturation -----------------------------------------------------------

  DateTime get billingPeriodStart {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  DateTime get billingPeriodEnd {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month + 1, 0);
  }

  /// Recharges encaissées sur la période courante (acomptes de facturation).
  double get rechargesForPeriod {
    final CompanyProfile? c = currentCompany;
    if (c == null) return 0;
    final DateTime from = billingPeriodStart;
    final DateTime to = billingPeriodEnd.add(const Duration(days: 1));
    double total = 0;
    for (final WalletTransaction t in companyTransactions) {
      if (t.type != WalletTxType.recharge) continue;
      if (t.date.isBefore(from) || t.date.isAfter(to)) continue;
      total += t.amount;
    }
    return total;
  }

  /// Campagnes d'un utilisateur (ou de toute l'entreprise si [userId] est vide).
  List<Campaign> campaignsForUser(String userId, {String? companyId}) {
    final String cid = companyId ?? currentCompany?.id ?? '';
    return campaigns
        .where((Campaign cp) =>
            cp.companyId == cid && (userId.isEmpty || cp.createdByUserId == userId))
        .toList();
  }

  /// Facture d'un utilisateur (ou consolidée) sur une période.
  CompanyInvoice? buildInvoiceForUser(
    CompanyUser? user, {
    DateTime? start,
    DateTime? end,
    double unitRate = 0,
  }) {
    final CompanyProfile? c = currentCompany;
    if (c == null) return null;
    final DateTime from = start ?? billingPeriodStart;
    final DateTime to = end ?? billingPeriodEnd;
    final List<Campaign> scoped = campaignsForUser(user?.id ?? '', companyId: c.id)
        .where((Campaign cp) =>
            cp.startDate.isBefore(to.add(const Duration(days: 1))) &&
            cp.endDate.isAfter(from.subtract(const Duration(days: 1))))
        .toList();
    final CompanyInvoice invoice = CompanyInvoice.fromCampaigns(
      companyId: c.id,
      companyName: c.name,
      campaigns: scoped,
      unitPrice: unitRate > 0 ? unitRate : settings.companyRate,
      periodStart: from,
      periodEnd: to,
      userId: user?.id ?? '',
      userName: user?.fullName ?? 'Tous les utilisateurs',
      userRole: user?.role.label ?? 'Consolidé',
    );
    if (user == null) {
      final double paid = rechargesForPeriod;
      invoice.paid = paid > invoice.total ? invoice.total : paid;
      invoice.status = invoice.paid <= 0
          ? InvoiceStatus.issued
          : (invoice.paid + 0.5 >= invoice.total
              ? InvoiceStatus.paid
              : InvoiceStatus.partiallyPaid);
    }
    return invoice;
  }

  /// Factures de tous les utilisateurs actifs de l'entreprise.
  List<CompanyInvoice> get companyInvoices {
    final CompanyProfile? c = currentCompany;
    if (c == null) return const <CompanyInvoice>[];
    final List<CompanyInvoice> list = <CompanyInvoice>[];
    for (final CompanyUser u in currentCompanyUsers) {
      final CompanyInvoice? invoice = buildInvoiceForUser(u);
      if (invoice != null && invoice.lines.isNotEmpty) list.add(invoice);
    }
    return list;
  }

  /// Factures de tous les utilisateurs (actifs ou non) sur une période donnée.
  List<CompanyInvoice> invoicesForPeriod({DateTime? start, DateTime? end}) {
    final CompanyProfile? c = currentCompany;
    if (c == null) return const <CompanyInvoice>[];
    final List<CompanyInvoice> list = <CompanyInvoice>[];
    for (final CompanyUser u in currentCompanyUsers) {
      final CompanyInvoice? invoice = buildInvoiceForUser(u, start: start, end: end);
      if (invoice != null && invoice.lines.isNotEmpty) list.add(invoice);
    }
    return list;
  }

  /// Facture consolidée (tous utilisateurs) sur une période donnée.
  CompanyInvoice? consolidatedForPeriod({DateTime? start, DateTime? end}) {
    final CompanyInvoice? invoice = buildInvoiceForUser(null, start: start, end: end);
    if (invoice == null || invoice.lines.isEmpty) return null;
    return invoice;
  }

  CompanyInvoice? get consolidatedInvoice {
    final CompanyInvoice? invoice = buildInvoiceForUser(null);
    if (invoice == null || invoice.lines.isEmpty) return null;
    return invoice;
  }

  /// Total facturé à l'entreprise sur la période courante.
  double get billedThisPeriod =>
      companyInvoices.fold<double>(0, (double sum, CompanyInvoice i) => sum + i.total);

  /// Utilisateurs rattachés à une campagne (facturation par utilisateur).
  CompanyUser? userOfCampaign(Campaign campaign) =>
      companyUserById(campaign.createdByUserId);

  // ---------------------------------------------------------------------------
  // Administration / éditeur
  // ---------------------------------------------------------------------------

  int get totalMembers => members.length;
  int get totalCompanies => companies.length;
  int get totalPosters => posters.length;

  int get totalViewsToday {
    int total = 0;
    final DateTime now = DateTime.now();
    for (final Proof p in proofs) {
      if (p.submittedAt.year == now.year &&
          p.submittedAt.month == now.month &&
          p.submittedAt.day == now.day) {
        total += p.views;
      }
    }
    return total + 45200; // + vues historiques de la plateforme
  }

  int get totalPlatformViews {
    int total = 0;
    for (final CompanyProfile c in companies) {
      total += c.totalViews;
    }
    return total;
  }

  double get totalCompanyRevenue {
    double total = 0;
    for (final CompanyProfile c in companies) {
      total += c.spent;
    }
    return total;
  }

  double get totalCommission => totalCompanyRevenue * settings.commissionRate;

  double get totalToPay {
    double total = 0;
    for (final MemberProfile m in members) {
      total += m.balance;
    }
    return total;
  }

  double get totalPaid {
    double total = 0;
    for (final MemberProfile m in members) {
      total += m.totalWithdrawn;
    }
    return total;
  }

  int get pendingValidationsCount =>
      pendingPosters.length + pendingProofs.length + pendingWithdrawals.length;

  List<MemberProfile> get leaderboard {
    final List<MemberProfile> list = List<MemberProfile>.from(members)
      ..sort((MemberProfile a, MemberProfile b) => b.monthEarnings.compareTo(a.monthEarnings));
    return list.take(10).toList();
  }

  List<MemberProfile> get myReferrals {
    final MemberProfile? m = currentMember;
    if (m == null) return const <MemberProfile>[];
    return members.where((MemberProfile x) => x.sponsorCode == m.referralCode).toList();
  }

  void approvePoster(String id) {
    final Poster? p = posterById(id);
    if (p == null) return;
    p.status = PosterStatus.approved;
    _notify(
      title: 'Affiche validée',
      body: '« ${p.title} » est prête à être publiée.',
      kind: NotificationKind.campaign,
    );
    backend.pushPoster(p);
    notifyListeners();
  }

  void publishPoster(String id) {
    final Poster? p = posterById(id);
    if (p == null) return;
    p.status = PosterStatus.published;
    p.isFresh = true;
    p.startDate = DateTime.now();
    for (final Campaign c in campaigns) {
      if (c.posterId == p.id) c.status = CampaignStatus.active;
    }
    _notify(
      title: 'Nouvelle affiche disponible 🖼️',
      body: '« ${p.title} » vient d’être publiée. Téléchargez-la et gagnez ${settings.memberRate.toStringAsFixed(1)} F / vue.',
      kind: NotificationKind.poster,
    );
    backend.pushPoster(p);
    notifyListeners();
  }

  void refusePoster(String id, {String reason = 'Visuel non conforme à la charte'}) {
    final Poster? p = posterById(id);
    if (p == null) return;
    p.status = PosterStatus.refused;
    p.quotaNote = reason;
    _notify(
      title: 'Affiche refusée',
      body: '« ${p.title} » — motif : $reason',
      kind: NotificationKind.campaign,
    );
    backend.pushPoster(p);
    notifyListeners();
  }

  void validateMember(String id) {
    for (final MemberProfile m in members) {
      if (m.id == id) {
        m.status = MemberStatus.active;
        m.kycStatus = 'Vérifié';
        backend.pushMember(m);
      }
    }
    notifyListeners();
  }

  void toggleBlockMember(String id) {
    for (final MemberProfile m in members) {
      if (m.id == id) {
        m.status = m.status == MemberStatus.blocked ? MemberStatus.active : MemberStatus.blocked;
        backend.pushMember(m);
      }
    }
    notifyListeners();
  }

  void validateCompany(String id) {
    for (final CompanyProfile c in companies) {
      if (c.id == id) {
        c.status = CompanyStatus.active;
        backend.pushCompany(c);
      }
    }
    notifyListeners();
  }

  void toggleSuspendCompany(String id) {
    for (final CompanyProfile c in companies) {
      if (c.id == id) {
        c.status = c.status == CompanyStatus.suspended ? CompanyStatus.active : CompanyStatus.suspended;
        backend.pushCompany(c);
      }
    }
    notifyListeners();
  }

  void saveSettings() {
    backend.pushSettings(settings);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Notifications & journal
  // ---------------------------------------------------------------------------

  int get unreadNotifications => notifications.where((AppNotification n) => !n.read).length;

  void markNotificationsRead() {
    for (final AppNotification n in notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  void _notify({
    required String title,
    required String body,
    NotificationKind kind = NotificationKind.system,
  }) {
    notifications.insert(
      0,
      AppNotification(
        id: 'n${++_counter}',
        title: title,
        body: body,
        date: DateTime.now(),
        kind: kind,
      ),
    );
    notifyListeners();
  }

  void _log({
    required String label,
    required double amount,
    required WalletTxType type,
    String reference = '',
    PaymentNetwork? method,
    String? owner,
  }) {
    transactions.insert(
      0,
      WalletTransaction(
        id: 't${++_counter}',
        label: label,
        amount: amount,
        type: type,
        date: DateTime.now(),
        reference: reference,
        method: method,
        owner: owner ?? currentMember?.id ?? '',
      ),
    );
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  void resetDemoData() {
    final DemoSeed seed = buildDemoSeed();
    settings = seed.settings;
    members = seed.members;
    companies = seed.companies;
    posters = seed.posters;
    proofs = seed.proofs;
    withdrawals = seed.withdrawals;
    transactions = seed.transactions;
    notifications = seed.notifications;
    campaigns = seed.campaigns;
    companyUsers = seed.companyUsers;
    reviews = buildDemoReviews();
    currentMember = role == UserRole.member ? members.first : null;
    currentCompany = role == UserRole.company ? companies.first : null;
    currentCompanyUser =
        role == UserRole.company ? _defaultUserFor(companies.first.id) : null;
    downloadedPosterIds.clear();
    notifyListeners();
  }
}

import '../../models/app_settings.dart';
import '../../models/company_user.dart';
import '../../models/invoice.dart';
import '../../models/poster.dart';
import '../../models/proof.dart';
import '../../models/review.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';

/// Conversion entre les modèles EliP et les lignes Postgres (snake_case).
///
/// Ces fonctions sont pures (aucune dépendance à Supabase) : elles sont donc
/// testables hors ligne et réutilisées par le repository distant comme par la
/// file de synchronisation hors connexion.
class RemoteMappers {
  RemoteMappers._();

  static DateTime _dt(dynamic value, [DateTime? fallback]) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toLocal() ?? fallback ?? DateTime.now();
    }
    return fallback ?? DateTime.now();
  }

  static String? _dtOrNull(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toIso8601String();
    final String s = '$value';
    return s.isEmpty ? null : s;
  }

  static double _d(dynamic value, [double fallback = 0]) =>
      (value is num) ? value.toDouble() : double.tryParse('$value') ?? fallback;

  static int _i(dynamic value, [int fallback = 0]) =>
      (value is num) ? value.toInt() : int.tryParse('$value') ?? fallback;

  static String _s(dynamic value, [String fallback = '']) =>
      value == null ? fallback : '$value';

  static bool _b(dynamic value, [bool fallback = false]) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == 'true' || value == '1';
    return fallback;
  }

  static T _enumByName<T extends Enum>(
    List<T> values,
    dynamic raw,
    T fallback,
  ) {
    final String name = _s(raw);
    for (final T v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }

  static List<String> _strings(dynamic value) {
    if (value is List) return value.map((dynamic e) => '$e').toList();
    if (value is String && value.isNotEmpty) {
      return value
          .replaceAll(RegExp(r'[{}"]'), '')
          .split(',')
          .map((String e) => e.trim())
          .where((String e) => e.isNotEmpty)
          .toList();
    }
    return <String>[];
  }

  // ---------------------------------------------------------------------------
  // Membres
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> memberToMap(MemberProfile m) => <String, dynamic>{
        'id': m.id,
        'first_name': m.firstName,
        'last_name': m.lastName,
        'phone': m.phone,
        'email': m.email,
        'city': m.city,
        'country': m.country,
        'support': m.support.name,
        'status': m.status.name,
        'badge': m.badge.name,
        'balance': m.balance,
        'total_withdrawn': m.totalWithdrawn,
        'month_earnings': m.monthEarnings,
        'today_earnings': m.todayEarnings,
        'active_posters': m.activePosters,
        'pending_proofs': m.pendingProofs,
        'approved_views': m.approvedViews,
        'streak_days': m.streakDays,
        'referrals': m.referrals,
        'rating': m.rating,
        'referral_code': m.referralCode,
        'sponsor_code': m.sponsorCode,
        'payout_network': m.payoutNetwork.name,
        'payout_account': m.payoutAccount,
        'kyc_status': m.kycStatus,
        'identity_number': m.identityNumber,
        'avatar_url': m.avatarUrl,
        'identity_url': m.identityUrl,
        'joined_at': m.joinedAt.toIso8601String(),
        'notifications_enabled': m.notificationsEnabled,
      };

  static MemberProfile memberFromMap(Map<String, dynamic> j) => MemberProfile(
        id: _s(j['id']),
        firstName: _s(j['first_name']),
        lastName: _s(j['last_name']),
        phone: _s(j['phone']),
        email: _s(j['email']),
        city: _s(j['city'], 'Cotonou'),
        country: _s(j['country'], 'Bénin'),
        support: _enumByName(SupportType.values, j['support'], SupportType.moto),
        status: _enumByName(MemberStatus.values, j['status'], MemberStatus.active),
        badge: _enumByName(BadgeTier.values, j['badge'], BadgeTier.actif),
        balance: _d(j['balance']),
        totalWithdrawn: _d(j['total_withdrawn']),
        monthEarnings: _d(j['month_earnings']),
        todayEarnings: _d(j['today_earnings']),
        activePosters: _i(j['active_posters']),
        pendingProofs: _i(j['pending_proofs']),
        approvedViews: _i(j['approved_views']),
        streakDays: _i(j['streak_days']),
        referrals: _i(j['referrals']),
        rating: _d(j['rating'], 5),
        referralCode: _s(j['referral_code']),
        sponsorCode: j['sponsor_code'] == null ? null : _s(j['sponsor_code']),
        payoutNetwork: _enumByName(PaymentNetwork.values, j['payout_network'], PaymentNetwork.mtn),
        payoutAccount: _s(j['payout_account']),
        kycStatus: _s(j['kyc_status'], 'En attente'),
        identityNumber: _s(j['identity_number']),
        avatarUrl: _s(j['avatar_url']),
        identityUrl: _s(j['identity_url']),
        joinedAt: _dt(j['joined_at']),
        notificationsEnabled: _b(j['notifications_enabled'], true),
      );

  // ---------------------------------------------------------------------------
  // Entreprises
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> companyToMap(CompanyProfile c) => <String, dynamic>{
        'id': c.id,
        'name': c.name,
        'rccm': c.rccm,
        'ifu': c.ifu,
        'sector': c.sector,
        'manager': c.manager,
        'phone': c.phone,
        'email': c.email,
        'balance': c.balance,
        'spent': c.spent,
        'total_views': c.totalViews,
        'active_members': c.activeMembers,
        'campaigns_count': c.campaignsCount,
        'status': c.status.name,
        'logo_text': c.logoText,
        'logo_url': c.logoUrl,
        'city': c.city,
        'joined_at': c.joinedAt.toIso8601String(),
      };

  static CompanyProfile companyFromMap(Map<String, dynamic> j) => CompanyProfile(
        id: _s(j['id']),
        name: _s(j['name']),
        rccm: _s(j['rccm']),
        ifu: _s(j['ifu']),
        sector: _s(j['sector']),
        manager: _s(j['manager']),
        phone: _s(j['phone']),
        email: _s(j['email']),
        balance: _d(j['balance']),
        spent: _d(j['spent']),
        totalViews: _i(j['total_views']),
        activeMembers: _i(j['active_members']),
        campaignsCount: _i(j['campaigns_count']),
        status: _enumByName(CompanyStatus.values, j['status'], CompanyStatus.active),
        logoText: _s(j['logo_text']),
        logoUrl: _s(j['logo_url']),
        city: _s(j['city'], 'Cotonou'),
        joinedAt: _dt(j['joined_at']),
      );

  // ---------------------------------------------------------------------------
  // Utilisateurs entreprise (facturation multi-utilisateurs)
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> companyUserToMap(CompanyUser u) => <String, dynamic>{
        'id': u.id,
        'company_id': u.companyId,
        'full_name': u.fullName,
        'email': u.email,
        'phone': u.phone,
        'role': u.role.name,
        'active': u.active,
        'created_at': u.createdAt.toIso8601String(),
      };

  static CompanyUser companyUserFromMap(Map<String, dynamic> j) => CompanyUser(
        id: _s(j['id']),
        companyId: _s(j['company_id']),
        fullName: _s(j['full_name']),
        email: _s(j['email']),
        phone: _s(j['phone']),
        role: _enumByName(CompanyUserRole.values, j['role'], CompanyUserRole.communication),
        active: _b(j['active'], true),
        createdAt: _dt(j['created_at']),
      );

  // ---------------------------------------------------------------------------
  // Affiches
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> posterToMap(Poster p) => <String, dynamic>{
        'id': p.id,
        'title': p.title,
        'description': p.description,
        'advertiser': p.advertiser,
        'type': p.type.name,
        'company_id': p.companyId,
        'status': p.status.name,
        'start_date': p.startDate.toIso8601String(),
        'end_date': p.endDate.toIso8601String(),
        'budget': p.budget,
        'spent': p.spent,
        'views': p.views,
        'members': p.members,
        'estimated_gain': p.estimatedGain,
        'max_views_per_member_per_day': p.maxViewsPerMemberPerDay,
        'max_views_total': p.maxViewsTotal,
        'category': p.category,
        'cta': p.cta,
        'gradient_index': p.gradientIndex,
        'is_fresh': p.isFresh,
        'quota_note': p.quotaNote,
        'image_url': p.imageUrl,
        'created_by_user_id': p.createdByUserId,
      };

  static Poster posterFromMap(Map<String, dynamic> j) => Poster(
        id: _s(j['id']),
        title: _s(j['title']),
        description: _s(j['description']),
        advertiser: _s(j['advertiser']),
        type: _enumByName(PosterType.values, j['type'], PosterType.digital),
        companyId: _s(j['company_id']),
        status: _enumByName(PosterStatus.values, j['status'], PosterStatus.published),
        startDate: _dt(j['start_date']),
        endDate: _dt(j['end_date']),
        budget: _d(j['budget']),
        spent: _d(j['spent']),
        views: _i(j['views']),
        members: _i(j['members']),
        estimatedGain: _d(j['estimated_gain']),
        maxViewsPerMemberPerDay: _i(j['max_views_per_member_per_day'], 500),
        maxViewsTotal: _i(j['max_views_total']),
        category: _s(j['category'], 'Promotion'),
        cta: _s(j['cta'], 'Découvrir'),
        gradientIndex: _i(j['gradient_index']),
        isFresh: _b(j['is_fresh']),
        quotaNote: _s(j['quota_note']),
        imageUrl: _s(j['image_url']),
        createdByUserId: _s(j['created_by_user_id']),
      );

  // ---------------------------------------------------------------------------
  // Campagnes
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> campaignToMap(Campaign c) => <String, dynamic>{
        'id': c.id,
        'company_id': c.companyId,
        'company_name': c.companyName,
        'title': c.title,
        'poster_id': c.posterId,
        'budget': c.budget,
        'spent': c.spent,
        'views': c.views,
        'members': c.members,
        'status': c.status.name,
        'start_date': c.startDate.toIso8601String(),
        'end_date': c.endDate.toIso8601String(),
        'gradient_index': c.gradientIndex,
        'type': c.type.name,
        'created_by_user_id': c.createdByUserId,
        'image_url': c.imageUrl,
        'invoice_id': c.invoiceId,
      };

  static Campaign campaignFromMap(Map<String, dynamic> j) => Campaign(
        id: _s(j['id']),
        companyId: _s(j['company_id']),
        companyName: _s(j['company_name']),
        title: _s(j['title']),
        budget: _d(j['budget']),
        spent: _d(j['spent']),
        views: _i(j['views']),
        members: _i(j['members']),
        startDate: _dt(j['start_date']),
        endDate: _dt(j['end_date']),
        status: _enumByName(CampaignStatus.values, j['status'], CampaignStatus.active),
        posterId: j['poster_id'] == null ? null : _s(j['poster_id']),
        gradientIndex: _i(j['gradient_index']),
        type: _enumByName(PosterType.values, j['type'], PosterType.digital),
        createdByUserId: _s(j['created_by_user_id']),
        imageUrl: _s(j['image_url']),
        invoiceId: _s(j['invoice_id']),
      );

  // ---------------------------------------------------------------------------
  // Preuves
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> proofToMap(Proof p) => <String, dynamic>{
        'id': p.id,
        'poster_id': p.posterId,
        'poster_title': p.posterTitle,
        'member_id': p.memberId,
        'member_name': p.memberName,
        'kind': p.kind.name,
        'submitted_at': p.submittedAt.toIso8601String(),
        'views': p.views,
        'network': p.network,
        'capture_name': p.captureName,
        'capture_url': p.captureUrl,
        'storage_path': p.storagePath,
        'status': p.status.name,
        'gain': p.gain,
        'note': p.note,
        'geo_tag': p.geoTag,
        'hash': p.hash,
      };

  static Proof proofFromMap(Map<String, dynamic> j) => Proof(
        id: _s(j['id']),
        posterId: _s(j['poster_id']),
        posterTitle: _s(j['poster_title']),
        memberId: _s(j['member_id']),
        memberName: _s(j['member_name']),
        kind: _enumByName(ProofKind.values, j['kind'], ProofKind.digital),
        submittedAt: _dt(j['submitted_at']),
        views: _i(j['views']),
        network: _s(j['network'], 'WhatsApp'),
        captureName: _s(j['capture_name']),
        captureUrl: _s(j['capture_url']),
        storagePath: _s(j['storage_path']),
        status: _enumByName(ProofStatus.values, j['status'], ProofStatus.pending),
        gain: _d(j['gain']),
        note: _s(j['note']),
        geoTag: _s(j['geo_tag']),
        hash: _s(j['hash']),
      );

  // ---------------------------------------------------------------------------
  // Retraits / mouvements
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> withdrawalToMap(Withdrawal w) => <String, dynamic>{
        'id': w.id,
        'member_id': w.memberId,
        'member_name': w.memberName,
        'network': w.network.name,
        'account': w.account,
        'amount': w.amount,
        'fee': w.fee,
        'requested_at': w.requestedAt.toIso8601String(),
        'status': w.status.name,
        'processed_at': _dtOrNull(w.processedAt),
        'note': w.note,
      };

  static Withdrawal withdrawalFromMap(Map<String, dynamic> j) => Withdrawal(
        id: _s(j['id']),
        memberId: _s(j['member_id']),
        memberName: _s(j['member_name']),
        network: _enumByName(PaymentNetwork.values, j['network'], PaymentNetwork.mtn),
        account: _s(j['account']),
        amount: _d(j['amount']),
        fee: _d(j['fee']),
        requestedAt: _dt(j['requested_at']),
        status: _enumByName(WithdrawalStatus.values, j['status'], WithdrawalStatus.pending),
        processedAt: j['processed_at'] == null ? null : _dt(j['processed_at']),
        note: _s(j['note']),
      );

  static Map<String, dynamic> transactionToMap(WalletTransaction t) => <String, dynamic>{
        'id': t.id,
        'label': t.label,
        'amount': t.amount,
        'type': t.type.name,
        'date': t.date.toIso8601String(),
        'status': t.status.name,
        'reference': t.reference,
        'method': t.method?.name,
        'owner': t.owner,
      };

  static WalletTransaction transactionFromMap(Map<String, dynamic> j) => WalletTransaction(
        id: _s(j['id']),
        label: _s(j['label']),
        amount: _d(j['amount']),
        type: _enumByName(WalletTxType.values, j['type'], WalletTxType.adjustment),
        date: _dt(j['date']),
        status: _enumByName(TxStatus.values, j['status'], TxStatus.completed),
        reference: _s(j['reference']),
        method: j['method'] == null
            ? null
            : _enumByName(PaymentNetwork.values, j['method'], PaymentNetwork.mtn),
        owner: _s(j['owner']),
      );

  // ---------------------------------------------------------------------------
  // Avis
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> reviewToMap(Review r) => <String, dynamic>{
        'id': r.id,
        'target_id': r.targetId,
        'target': r.target.name,
        'author_id': r.authorId,
        'author_name': r.authorName,
        'rating': r.rating,
        'created_at': r.createdAt.toIso8601String(),
        'comment': r.comment,
        'is_from_company': r.isFromCompany,
      };

  static Review reviewFromMap(Map<String, dynamic> j) => Review(
        id: _s(j['id']),
        targetId: _s(j['target_id']),
        target: _enumByName(ReviewTarget.values, j['target'], ReviewTarget.member),
        authorId: _s(j['author_id']),
        authorName: _s(j['author_name']),
        rating: _d(j['rating'], 5),
        createdAt: _dt(j['created_at']),
        comment: _s(j['comment']),
        isFromCompany: _b(j['is_from_company']),
      );

  // ---------------------------------------------------------------------------
  // Paramètres plateforme (ligne unique id = 1)
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> settingsToMap(PlatformSettings s) => <String, dynamic>{
        'id': 1,
        'company_rate': s.companyRate,
        'member_rate': s.memberRate,
        'referral_rate': s.referralRate,
        'commission_rate': s.commissionRate,
        'min_withdrawal': s.minWithdrawal,
        'withdrawal_fee': s.withdrawalFee,
        'min_recharge': s.minRecharge,
        'physical_daily_rate': s.physicalDailyRate,
        'loyalty_bonus': s.loyaltyBonus,
        'loyalty_days': s.loyaltyDays,
        'max_views_per_proof': s.maxViewsPerProof,
        'max_submissions_per_day': s.maxSubmissionsPerDay,
        'min_views_per_proof': s.minViewsPerProof,
        'announcement': s.announcement,
        'announcement_enabled': s.announcementEnabled,
        'maintenance': s.maintenance,
        'auto_validate_proofs': s.autoValidateProofs,
        'watermark_enabled': s.watermarkEnabled,
        'anti_fraud_enabled': s.antiFraudEnabled,
        'otp_channel': s.otpChannel,
        'support_whatsapp': s.supportWhatsApp,
        'support_email': s.supportEmail,
        'countries': s.countries,
        'active_networks': s.activeNetworks.map((PaymentNetwork n) => n.name).toList(),
      };

  static PlatformSettings settingsFromMap(Map<String, dynamic> j) => PlatformSettings(
        companyRate: _d(j['company_rate'], 3),
        memberRate: _d(j['member_rate'], 1.5),
        referralRate: _d(j['referral_rate'], 0.05),
        commissionRate: _d(j['commission_rate'], 0.5),
        minWithdrawal: _d(j['min_withdrawal'], 5000),
        withdrawalFee: _d(j['withdrawal_fee'], 200),
        minRecharge: _d(j['min_recharge'], 5000),
        physicalDailyRate: _d(j['physical_daily_rate'], 100),
        loyaltyBonus: _d(j['loyalty_bonus'], 500),
        loyaltyDays: _i(j['loyalty_days'], 30),
        maxViewsPerProof: _i(j['max_views_per_proof'], 1000),
        maxSubmissionsPerDay: _i(j['max_submissions_per_day'], 6),
        minViewsPerProof: _i(j['min_views_per_proof'], 10),
        announcement: _s(j['announcement']),
        announcementEnabled: _b(j['announcement_enabled'], true),
        maintenance: _b(j['maintenance']),
        autoValidateProofs: _b(j['auto_validate_proofs']),
        watermarkEnabled: _b(j['watermark_enabled'], true),
        antiFraudEnabled: _b(j['anti_fraud_enabled'], true),
        otpChannel: _s(j['otp_channel'], 'SMS + WhatsApp'),
        supportWhatsApp: _s(j['support_whatsapp'], ''),
        supportEmail: _s(j['support_email'], ''),
        countries: _strings(j['countries']).isEmpty ? null : _strings(j['countries']),
        activeNetworks: _strings(j['active_networks']).isEmpty
            ? null
            : _strings(j['active_networks'])
                .map((String e) => _enumByName(PaymentNetwork.values, e, PaymentNetwork.mtn))
                .toList(),
      );

  // ---------------------------------------------------------------------------
  // Factures
  // ---------------------------------------------------------------------------
  static Map<String, dynamic> invoiceToMap(CompanyInvoice i) => <String, dynamic>{
        'number': i.number,
        'company_id': i.companyId,
        'company_name': i.companyName,
        'user_id': i.userId,
        'user_name': i.userName,
        'user_role': i.userRole,
        'period_start': i.periodStart.toIso8601String(),
        'period_end': i.periodEnd.toIso8601String(),
        'issued_at': i.issuedAt.toIso8601String(),
        'lines': i.lines.map((InvoiceLine l) => l.toJson()).toList(),
        'subtotal': i.subtotal,
        'tax_rate': i.taxRate,
        'total': i.total,
        'paid': i.paid,
        'status': i.status.name,
        'notes': i.notes,
      };

  static CompanyInvoice invoiceFromMap(Map<String, dynamic> j) => CompanyInvoice(
        number: _s(j['number']),
        companyId: _s(j['company_id']),
        companyName: _s(j['company_name']),
        userId: _s(j['user_id']),
        userName: _s(j['user_name'], 'Tous les utilisateurs'),
        userRole: _s(j['user_role']),
        periodStart: _dt(j['period_start']),
        periodEnd: _dt(j['period_end']),
        issuedAt: _dt(j['issued_at']),
        lines: (j['lines'] is List)
            ? (j['lines'] as List)
                .whereType<Map>()
                .map((Map e) => InvoiceLine.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : <InvoiceLine>[],
        paid: _d(j['paid']),
        taxRate: _d(j['tax_rate']),
        status: _enumByName(InvoiceStatus.values, j['status'], InvoiceStatus.issued),
        notes: _s(j['notes']),
      );
}

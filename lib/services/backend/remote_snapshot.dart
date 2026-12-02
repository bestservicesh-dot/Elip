import '../../models/app_settings.dart';
import '../../models/company_user.dart';
import '../../models/poster.dart';
import '../../models/proof.dart';
import '../../models/review.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';

/// Photographie complète de la base Supabase (une requête par table).
///
/// Le provider local applique ce snapshot par-dessus les données de
/// démonstration : toute table vide conserve ses valeurs locales, ce qui permet
/// de démarrer avec une base partiellement remplie.
class RemoteSnapshot {
  RemoteSnapshot({
    this.members = const <MemberProfile>[],
    this.companies = const <CompanyProfile>[],
    this.posters = const <Poster>[],
    this.proofs = const <Proof>[],
    this.withdrawals = const <Withdrawal>[],
    this.transactions = const <WalletTransaction>[],
    this.reviews = const <Review>[],
    this.campaigns = const <Campaign>[],
    this.companyUsers = const <CompanyUser>[],
    this.settings,
    this.fetchedAt,
  });

  final List<MemberProfile> members;
  final List<CompanyProfile> companies;
  final List<Poster> posters;
  final List<Proof> proofs;
  final List<Withdrawal> withdrawals;
  final List<WalletTransaction> transactions;
  final List<Review> reviews;
  final List<Campaign> campaigns;
  final List<CompanyUser> companyUsers;
  final PlatformSettings? settings;
  final DateTime? fetchedAt;

  bool get isEmpty =>
      members.isEmpty &&
      companies.isEmpty &&
      posters.isEmpty &&
      proofs.isEmpty &&
      withdrawals.isEmpty &&
      reviews.isEmpty &&
      campaigns.isEmpty;

  int get totalRows =>
      members.length +
      companies.length +
      posters.length +
      proofs.length +
      withdrawals.length +
      transactions.length +
      reviews.length +
      campaigns.length +
      companyUsers.length;

  String get summary =>
      '${members.length} membres · ${companies.length} entreprises · '
      '${posters.length} affiches · ${proofs.length} preuves · '
      '${withdrawals.length} retraits · ${companyUsers.length} utilisateurs';
}

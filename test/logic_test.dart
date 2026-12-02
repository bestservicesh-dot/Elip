import 'package:elip/core/utils/formatters.dart';
import 'package:elip/core/utils/validators.dart';
import 'package:elip/models/poster.dart';
import 'package:elip/models/proof.dart';
import 'package:elip/models/review.dart';
import 'package:elip/models/user.dart';
import 'package:elip/models/wallet.dart';
import 'package:elip/providers/app_data_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Formatters', () {
    test('formate les montants en FCFA', () {
      expect(Fmt.group(12500), '12 500');
      expect(Fmt.money(12500), '12 500 FCFA');
      expect(Fmt.group(9876543), '9 876 543');
      expect(Fmt.decimal(1.5), '1,5');
      expect(Fmt.decimal(3), '3');
    });

    test('formate les téléphones béninois', () {
      expect(Fmt.phone('+22997123456'), '+229 97 12 34 56');
    });
  });

  group('Validators', () {
    test('valide téléphone et email', () {
      expect(Validators.phone('+229 97 12 34 56'), isNull);
      expect(Validators.phone('123'), isNotNull);
      expect(Validators.email('test@elip.app'), isNull);
      expect(Validators.email('test@'), isNotNull);
    });

    test('valide les montants', () {
      expect(Validators.amount('5000', min: 5000, max: 20000), isNull);
      expect(Validators.amount('4000', min: 5000, max: 20000), isNotNull);
      expect(Validators.amount('25000', min: 5000, max: 20000), isNotNull);
    });
  });

  group('AppDataProvider — parcours métier', () {
    late AppDataProvider data;

    setUp(() => data = AppDataProvider());

    test('connexion membre démo', () async {
      final String? error = await data.login(
        phone: '+229 97 12 34 56',
        password: '123456',
        selectedRole: UserRole.member,
      );
      expect(error, isNull);
      expect(data.role, UserRole.member);
      expect(data.currentMember?.firstName, 'Amadou');
      expect(data.isLoggedIn, isTrue);
    });

    test('refus d’un mot de passe trop court', () async {
      final String? error = await data.login(
        phone: '+229 97 12 34 56',
        password: '12',
        selectedRole: UserRole.member,
      );
      expect(error, isNotNull);
      expect(data.isLoggedIn, isFalse);
    });

    test('soumission + validation d’une preuve crédite le portefeuille', () async {
      await data.login(phone: '+229 97 12 34 56', password: '123456', selectedRole: UserRole.member);
      final double before = data.currentMember!.balance;
      final Poster poster = data.digitalPosters.first;

      final String? error = await data.submitDigitalProof(
        poster: poster,
        views: 200,
        network: 'WhatsApp',
        captureName: 'capture.png',
      );
      expect(error, isNull);

      final Proof proof = data.myProofs.firstWhere((Proof p) => p.posterId == poster.id && p.views == 200);
      expect(proof.status, ProofStatus.pending);
      expect(proof.gain, 300);

      data.validateProof(proof.id);
      expect(data.currentMember!.balance, closeTo(before + 300, 0.01));
      expect(data.myProofs.firstWhere((Proof p) => p.id == proof.id).status, ProofStatus.approved);
    });

    test('quota maximum de vues par preuve', () async {
      await data.login(phone: '+229 97 12 34 56', password: '123456', selectedRole: UserRole.member);
      final String? error = await data.submitDigitalProof(
        poster: data.digitalPosters.first,
        views: data.settings.maxViewsPerProof + 1,
        network: 'WhatsApp',
        captureName: 'capture.png',
      );
      expect(error, isNotNull);
    });

    test('retrait inférieur au quota minimal refusé', () async {
      await data.login(phone: '+229 97 12 34 56', password: '123456', selectedRole: UserRole.member);
      final String? error = await data.requestWithdrawal(
        network: PaymentNetwork.mtn,
        account: '+229 97 12 34 56',
        amount: 1000,
      );
      expect(error, isNotNull);
    });

    test('retrait valide puis paiement admin', () async {
      await data.login(phone: '+229 97 12 34 56', password: '123456', selectedRole: UserRole.member);
      final double before = data.currentMember!.balance;
      final String? error = await data.requestWithdrawal(
        network: PaymentNetwork.mtn,
        account: '+229 97 12 34 56',
        amount: 5000,
      );
      expect(error, isNull);
      expect(data.currentMember!.balance, closeTo(before - 5000, 0.01));
      final Withdrawal w = data.myWithdrawals.first;
      expect(w.status, WithdrawalStatus.pending);
      data.approveWithdrawal(w.id);
      expect(data.myWithdrawals.first.status, WithdrawalStatus.paid);
    });

    test('preuves physiques : 3 créneaux distincts', () async {
      await data.login(phone: '+229 97 12 34 56', password: '123456', selectedRole: UserRole.member);
      final Poster physical = data.physicalPosters.first;
      final List<ProofKind> done = data.physicalSlotsSubmitted(physical);
      final ProofKind slot = ProofKind.values
          .firstWhere((ProofKind k) => k.isPhysical && !done.contains(k), orElse: () => ProofKind.evening);
      final String? first = await data.submitPhysicalProof(
        poster: physical,
        slot: slot,
        captureName: 'photo.jpg',
        geoTag: 'Cotonou',
      );
      expect(first, isNull);
      final String? duplicate = await data.submitPhysicalProof(
        poster: physical,
        slot: slot,
        captureName: 'photo2.jpg',
        geoTag: 'Cotonou',
      );
      expect(duplicate, isNotNull);
      expect(data.physicalSlotsSubmitted(physical).length, done.length + 1);
    });

    test('campagne entreprise : budget contrôlé', () async {
      await data.login(phone: '+229 97 00 11 22', password: '123456', selectedRole: UserRole.company);
      expect(data.currentCompany?.name, 'NatureFit SARL');
      final String? error = await data.submitCampaign(
        title: 'Test campagne',
        description: 'Description de test',
        budget: 100000000,
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 10)),
        type: PosterType.digital,
      );
      expect(error, isNotNull);
    });

    test('admin : publication d’une affiche en attente', () async {
      await data.login(phone: '+229 90 00 00 00', password: '123456', selectedRole: UserRole.admin);
      expect(data.isAdmin, isTrue);
      final int pendingBefore = data.pendingPosters.length;
      expect(pendingBefore, greaterThan(0));
      final Poster poster = data.pendingPosters.first;
      data.approvePoster(poster.id);
      data.publishPoster(poster.id);
      expect(data.posterById(poster.id)?.status, PosterStatus.published);
      expect(data.digitalPosters.any((Poster p) => p.id == poster.id), isTrue);
    });

    test('évaluation d’une campagne : note moyenne et unicité', () async {
      await data.login(phone: '+229 97 12 34 56', password: '123456', selectedRole: UserRole.member);
      final Poster poster = data.digitalPosters.firstWhere((Poster p) => !data.hasReviewed(p.id));
      final int initial = data.reviewsFor(poster.id).length;

      expect(
        data.addReview(targetId: poster.id, target: ReviewTarget.campaign, rating: 4, comment: 'Affiche claire'),
        isNull,
      );
      expect(data.reviewsFor(poster.id).length, initial + 1);
      expect(data.hasReviewed(poster.id), isTrue);
      expect(data.averageFor(poster.id), greaterThan(0));

      // Un membre ne peut évaluer deux fois la même cible
      expect(
        data.addReview(targetId: poster.id, target: ReviewTarget.campaign, rating: 5),
        isNotNull,
      );
      // Une note nulle est refusée
      expect(
        data.addReview(targetId: 'p3', target: ReviewTarget.campaign, rating: 0),
        isNotNull,
      );
    });

    test('une entreprise note un membre et sa note moyenne est mise à jour', () async {
      await data.login(phone: '+229 97 00 11 22', password: '123456', selectedRole: UserRole.company);
      final MemberProfile target = data.members.firstWhere((MemberProfile m) => m.id == 'm7');
      expect(
        data.addReview(targetId: target.id, target: ReviewTarget.member, rating: 3, comment: 'Diffusion correcte'),
        isNull,
      );
      expect(target.rating, closeTo(3, 0.01));
      expect(data.reviewsFor('m7').first.isFromCompany, isTrue);
    });

    test('classement trié par gains du mois', () {
      final List<MemberProfile> board = data.leaderboard;
      expect(board.length, lessThanOrEqualTo(10));
      for (int i = 0; i < board.length - 1; i++) {
        expect(board[i].monthEarnings >= board[i + 1].monthEarnings, isTrue);
      }
    });
  });
}

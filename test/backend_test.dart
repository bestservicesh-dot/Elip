import 'dart:convert';
import 'dart:typed_data';

import 'package:elip/core/config/editor_info.dart';
import 'package:elip/core/config/env.dart';
import 'package:elip/models/company_user.dart';
import 'package:elip/models/invoice.dart';
import 'package:elip/models/poster.dart';
import 'package:elip/models/proof.dart';
import 'package:elip/models/user.dart';
import 'package:elip/models/wallet.dart';
import 'package:elip/providers/app_data_provider.dart';
import 'package:elip/services/backend/remote_mappers.dart';
import 'package:elip/services/backend/remote_repository.dart';
import 'package:elip/services/backend/sync_queue.dart';
import 'package:elip/services/media_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  // ---------------------------------------------------------------------------
  // Éditeur BSH
  // ---------------------------------------------------------------------------
  group('Éditeur BSH', () {
    test('les coordonnées officielles sont celles de BSH', () {
      expect(EditorInfo.editorName, 'BSH');
      expect(EditorInfo.editorLegalName, 'Best Services and House');
      expect(EditorInfo.editorPhone, '+229 01 48 52 45 90');
      expect(EditorInfo.editorEmail, 'contact@bestservicesandhouse.site');
      expect(EditorInfo.editorWebsite, 'www.bestservicesandhouse.site');
      expect(EditorInfo.editorPhoneRaw, '2290148524 590'.replaceAll(' ', ''));
      expect(EditorInfo.pdfFooter.contains('BSH'), isTrue);
    });

    test('les paramètres par défaut utilisent le support BSH', () {
      final AppDataProvider data = AppDataProvider();
      expect(data.settings.supportEmail, EditorInfo.editorEmail);
      expect(data.settings.supportWhatsApp, EditorInfo.editorPhone);
    });
  });

  // ---------------------------------------------------------------------------
  // Configuration backend
  // ---------------------------------------------------------------------------
  group('Configuration backend', () {
    test('sans clés, l’application reste en mode démonstration', () {
      expect(Env.hasSupabaseCredentials, isFalse);
      expect(Env.mode, BackendMode.demo);
      expect(Env.modeLabel, 'Mode démonstration');
      expect(Env.maxUploadBytes, 8 * 1024 * 1024);
    });

    test('un téléphone est converti en e-mail technique Supabase', () {
      expect(RemoteRepository.authEmailFor('+229 97 12 34 56'), '22997123456@elip.bj');
      expect(RemoteRepository.authEmailFor('22990000000'), '22990000000@elip.bj');
      expect(RemoteRepository.authEmailFor('Contact@NatureFit.BJ'), 'contact@naturefit.bj');
    });
  });

  // ---------------------------------------------------------------------------
  // Mappers Supabase
  // ---------------------------------------------------------------------------
  group('Mappers Supabase', () {
    test('aller-retour d’un membre', () {
      final MemberProfile member = MemberProfile(
        id: 'm42',
        firstName: 'Awa',
        lastName: 'Kponou',
        phone: '+229 97 00 00 42',
        support: SupportType.wall,
        badge: BadgeTier.vip,
        balance: 12345.5,
        approvedViews: 9100,
        sponsorCode: 'ELIP-PARRAIN',
        payoutNetwork: PaymentNetwork.wave,
        avatarUrl: 'https://cdn.elip.bj/a.jpg',
        identityUrl: 'https://cdn.elip.bj/kyc.jpg',
        joinedAt: DateTime(2025, 5, 4),
      );
      final MemberProfile back =
          RemoteMappers.memberFromMap(RemoteMappers.memberToMap(member));
      expect(back.id, 'm42');
      expect(back.fullName, 'Awa Kponou');
      expect(back.support, SupportType.wall);
      expect(back.badge, BadgeTier.vip);
      expect(back.balance, 12345.5);
      expect(back.payoutNetwork, PaymentNetwork.wave);
      expect(back.avatarUrl, 'https://cdn.elip.bj/a.jpg');
      expect(back.identityUrl, 'https://cdn.elip.bj/kyc.jpg');
      expect(back.sponsorCode, 'ELIP-PARRAIN');
      expect(back.joinedAt.year, 2025);
    });

    test('aller-retour d’une preuve avec capture Storage', () {
      final Proof proof = Proof(
        id: 'pr9',
        posterId: 'p1',
        posterTitle: 'Promo',
        memberId: 'm1',
        memberName: 'Amadou Djossou',
        kind: ProofKind.evening,
        submittedAt: DateTime(2025, 11, 2, 18, 30),
        views: 420,
        status: ProofStatus.approved,
        gain: 630,
        captureUrl: 'https://cdn.elip.bj/proofs/m1/x.jpg',
        storagePath: 'proofs/m1/x.jpg',
      );
      final Proof back = RemoteMappers.proofFromMap(RemoteMappers.proofToMap(proof));
      expect(back.kind, ProofKind.evening);
      expect(back.status, ProofStatus.approved);
      expect(back.views, 420);
      expect(back.gain, 630);
      expect(back.captureUrl, contains('cdn.elip.bj'));
      expect(back.storagePath, 'proofs/m1/x.jpg');
    });

    test('aller-retour d’une campagne et de son utilisateur', () {
      final Campaign campaign = Campaign(
        id: 'cp9',
        companyId: 'c1',
        companyName: 'NatureFit SARL',
        title: 'Rentrée',
        budget: 40000,
        spent: 16800,
        views: 5600,
        members: 92,
        startDate: DateTime(2025, 10, 1),
        endDate: DateTime(2025, 10, 31),
        createdByUserId: 'u2',
        imageUrl: 'https://cdn.elip.bj/posters/a.png',
      );
      final Campaign back =
          RemoteMappers.campaignFromMap(RemoteMappers.campaignToMap(campaign));
      expect(back.createdByUserId, 'u2');
      expect(back.views, 5600);
      expect(back.imageUrl, contains('posters'));

      final CompanyUser user = CompanyUser(
        id: 'u2',
        companyId: 'c1',
        fullName: 'Blandine Kpogan',
        email: 'blandine@naturefit.bj',
        role: CompanyUserRole.finance,
      );
      final CompanyUser userBack =
          RemoteMappers.companyUserFromMap(RemoteMappers.companyUserToMap(user));
      expect(userBack.role, CompanyUserRole.finance);
      expect(userBack.role.canPay, isTrue);
      expect(userBack.displayInitials, 'BK');
      expect(userBack.invoiceLabel.startsWith('Blandine Kpogan — '), isTrue);
    });

    test('valeurs inconnues tolérées (robustesse Postgres)', () {
      final MemberProfile member = RemoteMappers.memberFromMap(<String, dynamic>{
        'id': 'm99',
        'first_name': 'Test',
        'last_name': 'Inconnu',
        'phone': '+229 90 00 00 99',
        'support': 'valeur_invalide',
        'status': 'inconnu',
      });
      expect(member.support, SupportType.moto);
      expect(member.status, MemberStatus.active);
      expect(member.balance, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // File de synchronisation hors connexion
  // ---------------------------------------------------------------------------
  group('File de synchronisation', () {
    test('les écritures sont mises en file et persistées', () async {
      final SyncQueue queue = SyncQueue();
      await queue.load();
      expect(queue.isEmpty, isTrue);

      await queue.enqueue(
        table: 'proofs',
        kind: SyncKind.upsert,
        payload: <String, dynamic>{'id': 'pr1', 'views': 300},
      );
      await queue.enqueue(
        table: 'withdrawals',
        kind: SyncKind.update,
        matchColumn: 'id',
        matchValue: 'w1',
        payload: <String, dynamic>{'status': 'paid'},
      );

      expect(queue.length, 2);
      expect(queue.operations.first.description, 'Envoi proofs');

      // Rechargement depuis le stockage local
      final SyncQueue reloaded = SyncQueue();
      await reloaded.load();
      expect(reloaded.length, 2);
      expect(reloaded.operations.last.kind, SyncKind.update);
      expect(reloaded.operations.last.matchValue, 'w1');
    });

    test('les opérations trop anciennes sont ignorées au chargement', () async {
      final String raw = jsonEncode(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'old',
          'table': 'proofs',
          'kind': 'upsert',
          'payload': <String, dynamic>{'id': 'x'},
          'created_at': DateTime.now().subtract(const Duration(days: 30)).toIso8601String(),
          'attempts': 0,
        },
        <String, dynamic>{
          'id': 'fresh',
          'table': 'proofs',
          'kind': 'upsert',
          'payload': <String, dynamic>{'id': 'y'},
          'created_at': DateTime.now().toIso8601String(),
          'attempts': 0,
        },
      ]);
      SharedPreferences.setMockInitialValues(<String, Object>{
        SyncQueue.storageKey: raw,
      });
      final SyncQueue queue = SyncQueue();
      await queue.load();
      expect(queue.length, 1);
      expect(queue.operations.first.id, 'fresh');
    });

    test('échec répété : l’opération est abandonnée après 5 tentatives', () async {
      final SyncQueue queue = SyncQueue();
      await queue.load();
      await queue.enqueue(
        table: 'proofs',
        kind: SyncKind.upsert,
        payload: <String, dynamic>{'id': 'z'},
      );
      final SyncOperation op = queue.operations.first;
      for (int i = 0; i < 5; i++) {
        await queue.markAttempt(op, 'timeout');
      }
      expect(queue.isEmpty, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // Médias (caméra / galerie)
  // ---------------------------------------------------------------------------
  group('Médias', () {
    test('chemin Storage normalisé par propriétaire', () {
      final String path = MediaService.storagePath(
        folder: 'proofs',
        fileName: 'Capture WhatsApp (1).PNG',
        ownerId: 'm1',
        at: DateTime(2025, 11, 3, 12),
      );
      expect(path.startsWith('proofs/m1/'), isTrue);
      expect(path.endsWith('-capture_whatsapp__1_.png'), isTrue);
    });

    test('métadonnées d’un média (type, taille, empreinte)', () {
      final PickedMedia pdf = PickedMedia(
        name: 'affiche.pdf',
        bytes: Uint8List.fromList(List<int>.generate(2048, (int i) => i % 256)),
        mimeType: 'application/pdf',
        source: MediaSource.document,
      );
      expect(pdf.isPdf, isTrue);
      expect(pdf.isImage, isFalse);
      expect(pdf.sizeLabel, '2 Ko');
      expect(pdf.extension, 'pdf');
      expect(pdf.fingerprint, contains('2048'));

      final PickedMedia image = PickedMedia(
        name: 'photo.jpg',
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        mimeType: 'image/jpeg',
      );
      expect(image.isImage, isTrue);
      expect(image.imageProvider, isNotNull);
    });
  });

  // ---------------------------------------------------------------------------
  // Facturation multi-utilisateurs
  // ---------------------------------------------------------------------------
  group('Facturation multi-utilisateurs', () {
    test('facture calculée à partir des campagnes d’un utilisateur', () {
      final CompanyInvoice invoice = CompanyInvoice.fromCampaigns(
        companyId: 'c1',
        companyName: 'NatureFit SARL',
        unitPrice: 3,
        periodStart: DateTime(2025, 11),
        periodEnd: DateTime(2025, 11, 30),
        userId: 'u2',
        userName: 'Blandine Kpogan',
        userRole: 'Finance',
        campaigns: <Campaign>[
          Campaign(
            id: 'cp1',
            companyId: 'c1',
            companyName: 'NatureFit SARL',
            title: 'Rentrée',
            budget: 40000,
            spent: 16800,
            views: 5600,
            members: 92,
            startDate: DateTime(2025, 11, 1),
            endDate: DateTime(2025, 11, 30),
            createdByUserId: 'u2',
          ),
          Campaign(
            id: 'cp2',
            companyId: 'c1',
            companyName: 'NatureFit SARL',
            title: 'Sans diffusion',
            budget: 5000,
            spent: 0,
            views: 0,
            members: 0,
            startDate: DateTime(2025, 11, 1),
            endDate: DateTime(2025, 11, 30),
            createdByUserId: 'u2',
          ),
        ],
      );

      expect(invoice.campaignCount, 1, reason: 'les campagnes à 0 vue ne sont pas facturées');
      expect(invoice.viewsTotal, 5600);
      expect(invoice.subtotal, 16800);
      expect(invoice.total, 16800);
      expect(invoice.balanceDue, 16800);
      expect(invoice.number, 'EliP-FAC-2025-11-C1-U2');
      expect(invoice.computedStatus, InvoiceStatus.issued);

      invoice.paid = 16800;
      expect(invoice.computedStatus, InvoiceStatus.paid);
      expect(invoice.balanceDue, 0);
    });

    test('numérotation et statuts de facture', () {
      expect(
        CompanyInvoice.buildNumber(period: DateTime(2026, 1), companyId: 'c9'),
        'EliP-FAC-2026-01-C9',
      );
      expect(InvoiceStatus.partiallyPaid.label, 'Partiellement réglée');
      expect(InvoiceStatus.paid.isSettled, isTrue);
      expect(InvoiceStatus.issued.isSettled, isFalse);
    });

    test('sérialisation JSON d’une facture (table invoices)', () {
      final CompanyInvoice invoice = CompanyInvoice(
        number: 'EliP-FAC-2025-11-C1-U2',
        companyId: 'c1',
        companyName: 'NatureFit SARL',
        periodStart: DateTime(2025, 11),
        periodEnd: DateTime(2025, 11, 30),
        issuedAt: DateTime(2025, 11, 30),
        userId: 'u2',
        userName: 'Blandine Kpogan',
        lines: const <InvoiceLine>[
          InvoiceLine(campaignId: 'cp1', label: 'Rentrée', quantity: 5600, unitPrice: 3),
        ],
      );
      final CompanyInvoice back =
          RemoteMappers.invoiceFromMap(RemoteMappers.invoiceToMap(invoice));
      expect(back.number, invoice.number);
      expect(back.lines.length, 1);
      expect(back.lines.first.quantity, 5600);
      expect(back.total, 16800);
      expect(back.userId, 'u2');
    });

    test('équipe entreprise : rôles, ajout et garde-fou administrateur', () async {
      final AppDataProvider data = AppDataProvider();
      await data.login(
        phone: '+229 97 00 11 22',
        password: '123456',
        selectedRole: UserRole.company,
      );

      expect(data.currentCompanyUsers.length, greaterThanOrEqualTo(4));
      expect(data.currentCompanyUser?.role, CompanyUserRole.owner);

      // Doublon d'e-mail refusé
      expect(
        data.addCompanyUser(fullName: 'Test Doublon', email: 'rachidi@naturefit.bj'),
        isNotNull,
      );
      // E-mail invalide refusé
      expect(data.addCompanyUser(fullName: 'Test Mail', email: 'pas-un-mail'), isNotNull);
      // Ajout valide
      expect(
        data.addCompanyUser(
          fullName: 'Nouveau Collaborateur',
          email: 'nouveau@naturefit.bj',
          role: CompanyUserRole.finance,
        ),
        isNull,
      );
      final CompanyUser created = data.currentCompanyUsers
          .firstWhere((CompanyUser u) => u.email == 'nouveau@naturefit.bj');
      expect(created.role.canPay, isTrue);

      // Le dernier administrateur actif ne peut pas être désactivé
      final CompanyUser owner = data.currentCompanyUsers
          .firstWhere((CompanyUser u) => u.role == CompanyUserRole.owner && u.active);
      expect(data.toggleCompanyUser(owner.id), isNotNull);
      // Un administrateur ne peut pas être supprimé
      expect(data.removeCompanyUser(owner.id), isNotNull);
    });

    test('factures par utilisateur et relevé consolidé', () async {
      final AppDataProvider data = AppDataProvider();
      await data.login(
        phone: '+229 97 00 11 22',
        password: '123456',
        selectedRole: UserRole.company,
      );

      final List<CompanyInvoice> invoices = data.companyInvoices;
      expect(invoices.length, greaterThanOrEqualTo(2));
      for (final CompanyInvoice invoice in invoices) {
        expect(invoice.userId.isNotEmpty, isTrue);
        expect(invoice.lines.isNotEmpty, isTrue);
        expect(invoice.total, invoice.subtotal);
      }

      // La somme des factures utilisateurs = total facturé
      final double sum =
          invoices.fold<double>(0, (double s, CompanyInvoice i) => s + i.total);
      expect(data.billedThisPeriod, closeTo(sum, 0.01));

      // Les campagnes sont bien rattachées à un utilisateur
      final List<Campaign> mine = data.campaignsForUser(invoices.first.userId);
      expect(mine.isNotEmpty, isTrue);
      expect(mine.every((Campaign c) => c.createdByUserId == invoices.first.userId), isTrue);

      final CompanyInvoice? consolidated = data.consolidatedInvoice;
      expect(consolidated, isNotNull);
      expect(consolidated!.isConsolidated, isTrue);
      expect(consolidated.viewsTotal, greaterThan(0));
    });
  });

  // ---------------------------------------------------------------------------
  // Backend désactivé : aucune régression fonctionnelle
  // ---------------------------------------------------------------------------
  group('Mode démonstration', () {
    test('le backend est inactif et les écritures restent locales', () async {
      final AppDataProvider data = AppDataProvider();
      expect(data.isRemoteMode, isFalse);
      expect(data.backendLabel, 'Mode démonstration');
      expect(data.pendingSyncs, 0);

      await data.login(
        phone: '+229 97 12 34 56',
        password: '123456',
        selectedRole: UserRole.member,
      );
      final Poster poster = data.digitalPosters.first;
      final int before = data.myProofs.length;
      final String? error = await data.submitDigitalProof(
        poster: poster,
        views: 120,
        network: 'WhatsApp',
        captureName: 'capture.png',
        captureUrl: 'https://cdn.elip.bj/proofs/m1/capture.png',
      );
      expect(error, isNull);
      expect(data.myProofs.length, before + 1);
      expect(data.myProofs.first.captureUrl, contains('cdn.elip.bj'));
    });
  });
}

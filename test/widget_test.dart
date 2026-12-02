import 'package:elip/app.dart';
import 'package:elip/screens/company/invoices_screen.dart';
import 'package:elip/screens/company/team_screen.dart';
import 'package:flutter/material.dart';
import 'package:elip/providers/app_data_provider.dart';
import 'package:elip/models/user.dart';
import 'package:elip/providers/app_state_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Splash → Connexion → Espace membre (démo)', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'elip_onboarded': true});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppStateProvider>(create: (_) => AppStateProvider()),
          ChangeNotifierProvider<AppDataProvider>(create: (_) => AppDataProvider()),
        ],
        child: const ElipApp(),
      ),
    );

    // Splash screen
    await tester.pump();
    expect(find.text('Gagnez en Publiant'), findsOneWidget);

    // Fin du splash (2,3 s) + restauration des préférences
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Se connecter'), findsOneWidget);

    // Connexion avec le compte de démonstration pré-rempli
    await tester.tap(find.text('Se connecter'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('Bonjour, Amadou'), findsOneWidget);
    expect(find.text('Accueil'), findsWidgets);
  });

  testWidgets('Mode sombre et navigation par onglets', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'elip_onboarded': true});
    final AppDataProvider data = AppDataProvider();
    await tester.runAsync(() async {
      await data.login(phone: '+229 97 12 34 56', password: '123456', selectedRole: UserRole.member);
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppStateProvider>(create: (_) => AppStateProvider()),
          ChangeNotifierProvider<AppDataProvider>.value(value: data),
        ],
        child: const ElipApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('Bonjour, Amadou'), findsOneWidget);

    // Onglet Affiches
    await tester.tap(find.text('Affiches').first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Numériques'), findsOneWidget);

    // Onglet Historique
    await tester.tap(find.text('Historique').first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Gains'), findsOneWidget);

    // Onglet Profil
    await tester.tap(find.text('Profil').first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Mon compte'), findsOneWidget);
  });

  testWidgets('Factures PDF multi-utilisateurs et équipe entreprise', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppDataProvider data = AppDataProvider();
    await tester.runAsync(() async {
      await data.login(
        phone: '+229 97 00 11 22',
        password: '123456',
        selectedRole: UserRole.company,
      );
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<AppDataProvider>.value(
        value: data,
        child: const MaterialApp(home: InvoicesScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Écran factures : période, relevé multi-utilisateurs, factures par utilisateur
    expect(find.text('Facturé sur la période'), findsOneWidget);
    expect(find.text('Factures par utilisateur'), findsOneWidget);
    expect(find.textContaining('Relevé PDF'), findsOneWidget);

    // Écran équipe : collaborateurs et ajout d'utilisateur
    await tester.pumpWidget(
      ChangeNotifierProvider<AppDataProvider>.value(
        value: data,
        child: const MaterialApp(home: TeamScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Facturation multi-utilisateurs'), findsOneWidget);
    expect(find.textContaining('Ajouter un utilisateur'), findsWidgets);
  });
}

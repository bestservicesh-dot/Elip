<div align="center">

<img src="assets/images/logo.png" width="220" alt="EliP"/>

# EliP — Gagnez en Publiant

**Plateforme publicitaire mobile qui rémunère les membres qui diffusent les affiches des entreprises.**

Flutter (Android) · **Backend Supabase réel** · Uploads caméra/galerie natifs · Facturation PDF multi-utilisateurs
Bleu royal + Orange + Blanc · Français / Anglais · Mode clair & sombre · Données de démonstration incluses

**Éditeur : BSH — Best Services and House** · +229 01 48 52 45 90 · contact@bestservicesandhouse.site · www.bestservicesandhouse.site

</div>

---

## 1. Présentation

EliP connecte trois acteurs :

| Acteur | Rôle | Ce qu'il gagne |
|---|---|---|
| **Entreprise** | Publie ses affiches, recharge un budget publicitaire | Visibilité mesurée (3 FCFA / vue validée) |
| **Membre** | Diffuse les affiches sur véhicule, moto, mur, boutique, réseaux sociaux | 1,5 FCFA / vue numérique · 100 FCFA / jour en affichage physique |
| **Admin / Éditeur** | Valide affiches, preuves et retraits, fixe les tarifs | Commission sur chaque vue |

L'application est livrée avec **deux modes automatiques** :

| Mode | Déclenchement | Comportement |
|---|---|---|
| **Démonstration** (par défaut) | aucune clé fournie | 100 % fonctionnelle hors ligne, données locales |
| **Supabase réel** | `--dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=…` | Auth e-mail/mot de passe, Postgres + RLS, Storage, Realtime, file de rejeu hors connexion |

Le schéma SQL complet (tables, RLS, buckets, fonctions métier) est fourni dans
[`supabase/migrations/`](supabase/migrations) et documenté dans
[`supabase/README.md`](supabase/README.md).

---

## 2. Contenu du paquet

```
elip_app/
├── lib/
│   ├── main.dart                  # Point d'entrée (providers + orientation)
│   ├── app.dart                   # MaterialApp, thèmes, langues, RootGate
│   ├── core/
│   │   ├── theme/                 # Couleurs, thème clair/sombre, helper alpha()
│   │   ├── l10n/                  # Internationalisation FR (source) / EN
│   │   └── utils/                 # Fmt (FCFA, dates), Validators, Ui (snack, dialogs)
│   ├── models/                    # Member, Company, Poster, Proof, Wallet, Review, Settings…
│   ├── providers/                 # AppStateProvider (thème/langue) + AppDataProvider (métier)
│   ├── services/
│   │   ├── demo_data.dart         # jeu de données de démonstration
│   │   ├── pdf_service.dart       # reçus + factures + relevés multi-utilisateurs
│   │   ├── media_service.dart     # caméra / galerie / fichier + upload Storage
│   │   └── backend/               # elip_backend, remote_repository, mappers, sync_queue
│   ├── config/ (core/config)      # env.dart (clés Supabase) + editor_info.dart (BSH)
│   ├── widgets/                   # Cartes, boutons, champs, media_picker_field, note ★, graphique
│   └── screens/
│       ├── common/                # Splash, onboarding, notifications, reçus, support, chat, avis, légal
│       ├── auth/                  # Connexion, OTP, inscription membre / entreprise, mot de passe
│       ├── member/                # Accueil, affiches, preuves, portefeuille, retraits, profil…
│       ├── company/               # Dashboard, campagnes, recharge, factures, profil
│       └── admin/                 # Dashboard, validations, membres, entreprises, finances, réglages
├── android/                       # Projet Android complet (Gradle 8.3 / AGP 8.1, SDK 34)
├── supabase/                      # migrations 0001 (schéma+RLS+RPC) et 0002 (seed) + guide
├── test/                          # 38 tests (métier, backend, facturation, interface)
├── docs/
│   ├── DOCUMENTATION.md           # Documentation technique & fonctionnelle
│   ├── GUIDE_UTILISATION.md       # Guide pas à pas par rôle
│   └── screenshots/               # Maquettes de référence (7 visuels)
├── .github/workflows/build-apk.yml # CI : analyse + tests + APK release
├── pubspec.yaml
└── README.md
```

---

## 3. Démarrage rapide

### 3.1 Pré-requis

- **Flutter 3.24+** (Dart 3.5+) — `flutter --version`
- **JDK 17** (obligatoire pour Android Gradle Plugin 8.x)
- **Android SDK** (API 34 + Build-Tools 34)
- Un appareil Android (API 21+) ou un émulateur

### 3.2 Installation

```bash
# 1. Se placer dans le projet
cd elip_app

# 2. Installer les dépendances
flutter pub get

# 3. Lancer l'application (téléphone branché ou émulateur)
flutter run

# 4. Vérifications qualité
flutter analyze          # 0 erreur, 0 warning
flutter test             # 38 tests — tous verts
```

### 3.3 Brancher Supabase (facultatif)

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

1. Exécuter `supabase/migrations/0001_schema.sql` dans le SQL Editor Supabase.
2. (facultatif) Exécuter `0002_seed.sql` pour les données de démonstration.
3. Créer les utilisateurs et les relier aux profils — voir [`supabase/README.md`](supabase/README.md).
4. Sans clé, l'application reste en mode démonstration (aucun crash, aucun réseau).

Le bandeau d'état est visible dans **Admin → Paramètres → Backend & synchronisation**.

### 3.4 Comptes de démonstration

| Rôle | Identifiant | Mot de passe |
|---|---|---|
| Membre | `+229 97 12 34 56` (ou n'importe quel numéro) | `123456` |
| Entreprise | `+229 97 00 11 22` (ou n'importe quel numéro) | `123456` |
| Admin / Éditeur | `+229 90 00 00 00` (ou n'importe quel numéro) | `123456` |
| Code OTP | — | `123456` |

> Sur l'écran de connexion, un bloc « Comptes de démonstration » pré-remplit automatiquement l'identifiant du rôle sélectionné.

---

## 4. Générer l'APK

### 4.1 En local

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk

# Avec le backend Supabase :
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

Options utiles :

```bash
flutter build apk --release --split-per-abi      # APK plus légers (arm64, armv7)
flutter build appbundle --release                # AAB pour le Play Store
```

### 4.2 Automatiquement sur GitHub (Actions)

Le workflow `.github/workflows/build-apk.yml` est prêt :

1. Pousser le projet sur GitHub (`git init`, `git add .`, `git commit -m "EliP v1.0.0"`, `git push`).
2. Ouvrir l'onglet **Actions** du dépôt → workflow **Build EliP APK**.
3. À chaque `push` sur `main`, le workflow exécute `flutter analyze`, `flutter test`, puis `flutter build apk --release`.
4. L'APK est téléchargeable dans **Artifacts → EliP-APK-release**.
5. En poussant un tag `v1.0.0`, l'APK est aussi attaché à une **Release** GitHub.

### 4.3 Signature pour le Play Store

1. Créer un keystore :
   ```bash
   keytool -genkey -v -keystore elip-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias elip
   ```
2. Créer `android/key.properties` (déjà ignoré par `.gitignore`) :
   ```properties
   storePassword=MOT_DE_PASSE
   keyPassword=MOT_DE_PASSE
   keyAlias=elip
   storeFile=../elip-release.jks
   ```
3. Dans `android/app/build.gradle`, remplacer le bloc `signingConfigs` par :
   ```gradle
   def keystoreProperties = new Properties()
   def keystorePropertiesFile = rootProject.file("key.properties")
   if (keystorePropertiesFile.exists()) {
       keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
   }
   signingConfigs {
       release {
           keyAlias = keystoreProperties['keyAlias']
           keyPassword = keystoreProperties['keyPassword']
           storeFile = keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
           storePassword = keystoreProperties['storePassword']
       }
   }
   buildTypes {
       release { signingConfig = signingConfigs.release }
   }
   ```
   > Par défaut, l'APK est signé avec la clé de debug : il s'installe parfaitement pour les tests, mais n'est pas publiable sur le Play Store.

> **Note de build** : la compilation Gradle nécessite au moins ~4 Go de RAM libres (Kotlin + D8/R8 + AOT). Sur une machine à 2 Go ou dans un conteneur très limité, `flutter build apk` peut être tué par le système ; utiliser GitHub Actions (7 Go+) ou une machine de développement classique.

---

## 5. Fonctionnalités livrées

### Membre
- Splash animé, onboarding 3 écrans, inscription en 3 étapes (infos, support + KYC, paiement)
- Connexion mot de passe **ou OTP** (SMS/WhatsApp), mot de passe oublié
- Tableau de bord : solde, gains du jour/mois, total retiré, vues validées, statut, badge
- Fil d'affiches numériques (téléchargement avec **filigrane unique**) et affiches physiques
- Soumission de preuve numérique (**appareil photo natif ou galerie**) + nombre de vues + réseau, avec calcul du gain en direct et envoi de la capture sur Supabase Storage
- **Triple justification physique** : matin / midi / soir, progression 1/3 → 3/3
- Portefeuille, retraits MTN MoMo / Moov / Celtis / Wave / Carte, frais et net affichés, reçu PDF
- Historique (gains / retraits / rejets), notifications, parrainage (5 %), classement Top 10, badges
- **Évaluation des campagnes** (étoiles + commentaire, une note par membre) et **chat support en direct** (assistant contextuel + WhatsApp/FAQ)
- Support & FAQ, signalement, CGU/confidentialité

### Entreprise
- Inscription entreprise (RCCM, IFU, secteur, **logo depuis la caméra/galerie**, responsable) avec création automatique du compte administrateur
- Dashboard : solde publicitaire, budget dépensé, vues, membres actifs, performance par affiche
- Soumission d'affiche (visuel, titre, description, CTA, type, dates, budget) avec estimation de vues
- Recharge obligatoire (minimum 5 000 FCFA) + facture PDF automatique
- **Équipe & utilisateurs** : plusieurs collaborateurs par entreprise (administrateur, finance, communication, lecture seule), ajout/modification/désactivation, session commutable
- **Facturation PDF multi-utilisateurs** : une facture par utilisateur et par période, relevé consolidé multi-pages (page de garde + une page par utilisateur + synthèse), sélection de factures à exporter
- Alerte solde faible, suivi de campagne, historique des factures
- **Notation des membres diffuseurs** et consultation des avis sur chaque campagne

### Admin / Éditeur
- Dashboard : membres, entreprises, affiches, vues du jour, revenus, à payer, payé + graphique 7 jours
- Validations : affiches (valider / refuser / publier), preuves (valider → crédit membre · refuser), retraits (payer / rejeter → recrédit)
- Membres : recherche, filtres, fiche détaillée, KYC, blocage/déblocage, validation
- Entreprises : recherche, fiche, soldes, affiches, suspension
- Finances : tarif entreprise, tarif membre, commission, parrainage, quota minimal de retrait, frais, recharge minimum, tarif physique, bonus fidélité
- Paramètres globaux : bannière d'annonce, anti-fraude (filigrane, doublons), validation automatique, maintenance, moyens de paiement actifs, pays, canal OTP, contacts support, langue & thème
- **Backend & synchronisation** : mode actif, opérations en attente, dernière synchro, bouton « Forcer la synchronisation »

---

## 6. Règles métier par défaut (toutes modifiables par l'admin)

| Paramètre | Valeur | Où le changer |
|---|---|---|
| Tarif entreprise | **3 FCFA / vue** | Admin → Finances |
| Rémunération membre | **1,5 FCFA / vue** | Admin → Finances |
| Commission éditeur | **50 % de la marge** | Admin → Finances |
| Parrainage | **5 %** des gains du filleul | Admin → Finances |
| Affiche physique | **100 FCFA / jour** (3 preuves) | Admin → Finances |
| Bonus fidélité | **+500 FCFA** après 30 jours | Admin → Finances |
| Retrait minimum | **5 000 FCFA** | Admin → Finances |
| Frais de retrait | **200 FCFA** | Admin → Finances |
| Recharge minimum | **5 000 FCFA** | Admin → Finances |
| Quota de vues / preuve | **1 000** | Admin → Paramètres |
| Soumissions / jour | **6** | Admin → Paramètres |

Exemple : 200 vues = 300 FCFA pour le membre, 600 FCFA facturés à l'entreprise.

---

## 7. Backend réel Supabase (intégré)

Le backend n'est plus à brancher : il est **implémenté et livré**.

```
lib/services/backend/
├── elip_backend.dart        # façade unique (no-op en mode démo)
├── remote_repository.dart   # Auth, Postgres, Storage, Realtime
├── remote_mappers.dart      # modèles Dart ⇄ lignes snake_case (testés)
├── remote_snapshot.dart     # chargement complet de la base
└── sync_queue.dart          # file de rejeu hors connexion (persistante)
```

| Fonction | Détail |
|---|---|
| Authentification | `signInWithPassword` Supabase ; téléphone converti en `<chiffres>@elip.bj` |
| Lecture | `pull()` charge 10 tables en parallèle puis fusionne avec la démo |
| Écritures | chaque mutation métier réplique la ligne (preuves, retraits, avis, campagnes, factures…) |
| Hors connexion | écriture mise en file (`shared_preferences`), rejouée au retour réseau (5 tentatives max, 7 jours) |
| Médias | upload `proofs` / `avatars` / `posters` / `kyc` (8 Mo max) → URL publique stockée dans le modèle |
| Temps réel | abonnement Realtime disponible (`notifications`, `proofs`, `withdrawals`) |
| Sécurité | RLS par rôle + bucket `kyc` privé + fonctions `approve_proof`, `reject_proof`, `request_withdrawal` |

Schéma complet : [`supabase/migrations/0001_schema.sql`](supabase/migrations/0001_schema.sql) ·
Seed : [`0002_seed.sql`](supabase/migrations/0002_seed.sql) ·
Guide : [`supabase/README.md`](supabase/README.md).

### Firebase (alternative, non active)

```bash
flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage firebase_messaging
```

`google-services.json` dans `android/app/`, plugin `com.google.gms.google-services`,
puis `await Firebase.initializeApp()`. Les modèles et le provider restent inchangés :
seul `ElipBackend` est à réimplémenter.

---

## 7 bis. Dépendances épinglées (important pour le build Android)

Trois paquets sont **volontairement figés** dans `pubspec.yaml` (deux pour la syntaxe Gradle des
plugins, un pour la version d'`androidx.core` qu'il déclare). Ne les mettez pas à jour
sans migrer le projet vers **Flutter ≥ 3.29** : leurs versions récentes utilisent le
*Flutter Gradle Plugin v2* (`compileSdk = flutter.compileSdkVersion`), qui n'existe pas
dans Flutter 3.24 et fait échouer le build avec :

```
Could not get unknown property 'flutter' for extension 'android' of type LibraryExtension
> compileSdkVersion is not specified. Please add it to build.gradle
```

Second cas, corrigé en 1.1.2 : un paquet peut aussi déclarer une bibliothèque AndroidX trop récente
(`androidx.core 1.15.0` ⇒ compileSdk 35) et faire échouer `:app:checkReleaseAarMetadata` alors que
la configuration Gradle, elle, passe.

| Paquet | Version figée | Raison |
|---|---|---|
| `app_links` | `6.2.0` | dépendance transitive de `supabase_flutter` ; la 6.4.1+ exige le plugin Gradle v2 (compileSdk 34, AGP 8.0.1 : compatible) |
| `file_picker` | `10.1.0` | la 10.2.0+ déclare `androidx.core(-ktx) 1.15.0`, qui exige **compileSdk 35** → `:app:checkReleaseAarMetadata` échoue ; la 10.3+ ajoute en plus le plugin Gradle v2. L'API `FilePicker.platform.pickFiles()` est celle utilisée dans `media_service.dart` |
| `flutter_plugin_android_lifecycle` | `2.0.24` | la 2.0.26+ compile en API 35, hors du champ d'AGP 8.1 |

**Ne supprimez donc pas** ces lignes. Pour utiliser les dernières versions, passez d'abord à
Flutter 3.32+ / AGP 8.7 / Gradle 8.9 / compileSdk 35, puis retirez les épinglages
(`flutter pub upgrade`).

> `pubspec.lock` est livré : il garantit que CI et poste local résolvent exactement
> les mêmes versions.

---

## 8. Qualité & vérifications

| Vérification | Résultat |
|---|---|
| `flutter analyze` | **0 erreur, 0 warning** (lints de style uniquement) |
| `flutter test` | **38 tests verts** (métier + backend + facturation + widgets) |
| Poids du code | ~88 fichiers Dart, ~23 000 lignes |
| Cibles | Android API 21 → 34, écrans de 4" à 7" |

Les tests couvrent : formatage FCFA, validateurs, connexion, refus de mot de passe faible,
calcul et crédit des gains, quotas de vues, retraits (quota, paiement, rejet), triple preuve
physique, contrôle du budget de campagne, publication d'affiche par l'admin, évaluations,
tri du classement, **coordonnées de l'éditeur BSH**, **mappers Supabase (aller-retour)**,
**file de synchronisation hors connexion**, **chemins Storage et métadonnées médias**,
**facturation multi-utilisateurs** (calcul, numérotation, JSON, garde-fous d'équipe),
et le parcours d'interface splash → connexion → navigation par onglets.

---

## 9. Personnalisation rapide

| Élément | Fichier |
|---|---|
| Couleurs de marque | `lib/core/theme/app_colors.dart` |
| Thème clair / sombre | `lib/core/theme/app_theme.dart` |
| Textes & traductions | `lib/core/l10n/app_l10n.dart` |
| Données de démonstration | `lib/services/demo_data.dart` |
| Règles métier par défaut | `lib/models/app_settings.dart` |
| Logo & icône | `assets/images/logo.png` + `android/app/src/main/res/mipmap-*/ic_launcher.png` |
| Identité éditeur (BSH, contact, site) | `lib/core/config/editor_info.dart` |
| Clés / buckets Supabase | `lib/core/config/env.dart` |
| Nom de l'application | `android/app/src/main/AndroidManifest.xml` (`android:label`) |

---

## 10. Support

- Documentation complète : [`docs/DOCUMENTATION.md`](docs/DOCUMENTATION.md)
- Guide utilisateur par rôle : [`docs/GUIDE_UTILISATION.md`](docs/GUIDE_UTILISATION.md)
- **Éditeur : BSH — Best Services and House**
- Téléphone / WhatsApp : **+229 01 48 52 45 90**
- E-mail : **contact@bestservicesandhouse.site**
- Site : **www.bestservicesandhouse.site**

---

<div align="center">

**EliP v1.1.2** — « Gagnez en Publiant »
Édité par **BSH — Best Services and House** — Cotonou, Bénin
© 2026 BSH. Tous droits réservés.

</div>

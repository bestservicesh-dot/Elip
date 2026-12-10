# EliP — Documentation technique & fonctionnelle

Version 1.1.2 · Flutter · Android · 2026
Éditeur : **BSH — Best Services and House** · +229 01 48 52 45 90 ·
contact@bestservicesandhouse.site · www.bestservicesandhouse.site

---

## 1. Vision produit

EliP est une **plateforme publicitaire de terrain**. Une entreprise achète de la visibilité ; des membres
(taximans, motards, commerçants, créateurs de contenu) la diffusent et sont payés à la performance.

Le modèle économique est simple et transparent :

```
Entreprise paie 3 FCFA / vue validée
        ├── 1,5 FCFA reversés au membre diffuseur
        ├── 5 % du gain du membre versés à son parrain (si parrainage)
        └── le reste = commission éditeur EliP
```

Deux canaux de diffusion :

| Canal | Support | Preuve | Rémunération |
|---|---|---|---|
| **Numérique** | WhatsApp Statut, Facebook, Instagram, TikTok, Telegram | 1 capture / jour / affiche avec nombre de vues visible | 1,5 FCFA × vues validées |
| **Physique** | Véhicule, moto, mur, maison, boutique | 3 photos / jour (matin 07h–10h, midi 12h–14h, soir 17h–20h) + date/GPS | 100 FCFA / jour si les 3 preuves sont validées |

---

## 2. Architecture logicielle

```
┌──────────────────────────────────────────────────────────┐
│                        UI (screens/)                     │
│  Splash → Onboarding → Auth → Shell par rôle (BottomNav)  │
│  MemberShell · CompanyShell · AdminShell                  │
└───────────────▲──────────────────────────┬───────────────┘
                │ context.watch            │ context.read
┌───────────────┴──────────────────────────▼───────────────┐
│                  AppDataProvider (ChangeNotifier)         │
│  Session · Affiches · Preuves · Retraits · Campagnes      │
│  Notifications · Paramètres · Statistiques admin          │
└───────────────▲──────────────────────────┬───────────────┘
                │                          │
┌───────────────┴──────────────┐  ┌────────▼───────────────┐
│  demo_data.dart (seed)       │  │  pdf_service.dart      │
│  Jeu de démonstration local  │  │  Reçus / factures PDF  │
└──────────────────────────────┘  └────────────────────────┘
                │
┌───────────────▼──────────────────────────────────────────┐
│  ElipBackend (services/backend) — façade unique           │
│  no-op en mode démo ⇄ Supabase si clés fournies           │
│  RemoteRepository · RemoteMappers · SyncQueue             │
│  MediaService (image_picker / file_picker → Storage)      │
└──────────────────────────────────────────────────────────┘
```

### 2.1 Choix techniques

| Sujet | Choix | Justification |
|---|---|---|
| State management | `provider` + `ChangeNotifier` | Léger, lisible, suffisant pour une app à 3 rôles |
| Navigation | `Navigator` + `MaterialPageRoute` + `RootGate` | Pas de dépendance externe, contrôle total des transitions |
| Persistance locale | `shared_preferences` (thème, langue, onboarding) | Rapide, sans base de données |
| PDF | `pdf` + `path_provider` | Génération de reçus 100 % hors ligne |
| Graphique | `CustomPainter` maison | Aucune dépendance lourde |
| Internationalisation | Dictionnaire FR→EN maison (`AppL10n`) | Le français est la clé : aucune chaîne vide possible |
| Couleurs système | helper `alpha()` basé sur `Color.withAlpha` | Compatible toutes versions de Flutter |
| Backend réel | `supabase_flutter` (auth, PostgREST, Storage, Realtime) | Un seul SDK, RLS native, plan gratuit généreux |
| Médias | `image_picker` (caméra/galerie) + `file_picker` (PDF/MP4) | API officielle, aucune permission intrusive |
| Mode hors connexion | `SyncQueue` persistée (`shared_preferences`) | Les écritures ne sont jamais perdues |

### 2.2 Arborescence détaillée

```
lib/
├── main.dart                     MultiProvider + orientation portrait
├── app.dart                      MaterialApp, thème/langue, RootGate (aiguillage)
├── core/
│   ├── constants/                (réservé aux constantes globales)
│   ├── l10n/app_l10n.dart        Dictionnaire FR (clé) → EN
│   ├── router/                   (réservé : go_router si besoin)
│   ├── theme/
│   │   ├── app_colors.dart       Palette officielle + dégradés d'affiches
│   │   ├── app_theme.dart        ThemeData clair & sombre (Material 3)
│   │   └── ui_helpers.dart       alpha()
│   └── utils/
│       ├── formatters.dart       Fmt.group / money / date / phone / relative
│       ├── validators.dart       Téléphone, email, mot de passe, montants, vues
│       └── ui.dart               showSnack, showConfirmDialog, showTextInputSheet
├── models/
│   ├── user.dart                 UserRole, SupportType, MemberProfile, CompanyProfile, badges
│   ├── poster.dart               Poster, PosterType, PosterStatus, Campaign
│   ├── proof.dart                Proof, ProofKind (digital/matin/midi/soir), ProofStatus
│   ├── wallet.dart               PaymentNetwork, WalletTransaction, Withdrawal
│   ├── app_notification.dart     AppNotification, NotificationKind
│   ├── review.dart               Review, ReviewTarget (campagne / membre / entreprise)
│   └── app_settings.dart         PlatformSettings (tarifs, quotas, options)
├── providers/
│   ├── app_state_provider.dart   Thème, langue, onboarding (persistés)
│   └── app_data_provider.dart    Toute la logique métier + données
├── services/
│   ├── demo_data.dart            Seed complet (11 membres, 6 entreprises, 10 affiches…)
│   └── pdf_service.dart          Reçus A5 (retrait, recharge, facture)
├── widgets/
│   ├── app_card.dart             AppCard, SectionHeader, StatusChip, InfoBanner, EmptyState
│   ├── buttons.dart              PrimaryButton (5 variantes), IconCircleButton
│   ├── inputs.dart               AppTextField, AppDropdown (feuille), NetworkPicker, SearchField
│   ├── tiles.dart                PosterCard, ProofTile, TransactionTile, WithdrawalTile, CampaignTile, MemberTile, CompanyTile
│   ├── rating.dart               RatingStars, RatingInput, ReviewTile
│   ├── poster_visual.dart        Visuel d'affiche généré + filigrane
│   ├── stat_card.dart            StatCard, MiniStat
│   ├── avatars.dart              MemberAvatar, CompanyAvatar
│   ├── app_bottom_nav.dart       Barre de navigation flottante
│   ├── gradient_header.dart      En-tête bleu + HeaderAction
│   └── activity_chart.dart       ActivityChart (7 jours), ProgressRow
└── screens/
    ├── common/    splash, onboarding, notifications, receipt, support, support_chat,
    │              reviews_section (notation ★), legal
    ├── auth/      login, otp, register_member (3 étapes), register_company, forgot_password
    ├── member/    shell, home, posters, poster_detail, submit_proof, physical_proof,
    │              wallet, withdraw, history, profile, edit_profile, referral, leaderboard
    ├── company/   shell, dashboard, campaigns (+détail), create_campaign, recharge,
    │              invoices, profile
    └── admin/     shell, dashboard, validations, members, companies, finance, settings,
                   poster_publish
```

---

## 3. Parcours utilisateurs

### 3.1 Membre

1. **Splash** (2,3 s, logo animé) → **Onboarding** (3 écrans, une seule fois) → **Connexion**.
2. Connexion par mot de passe, OTP (`123456` en démo) ou inscription.
3. **Inscription en 3 étapes** : identité (nom, prénom, téléphone, ville, mot de passe) → support & KYC
   (type de support, numéro de pièce, photo de pièce, selfie) → paiement & conditions (réseau de retrait,
   code de parrainage, CGU). Bonus de bienvenue : 500 FCFA.
4. **Accueil** : solde, gains du jour, gains du mois, total retiré, vues validées, badge, bannière d'annonce,
   affiches à télécharger, affiches physiques, dernières preuves, bannière parrainage.
5. **Affiche numérique** : ouverture → description, période, rémunération, quota, gain estimé, partage →
   `Télécharger` (filigrane `ELIP-<MEMBRE>-<AFFICHE>` appliqué) → `Soumettre une preuve`.
6. **Preuve numérique** : capture d'écran (simulée), nombre de vues, réseau, calcul du gain en direct,
   progression vers le quota → envoi → statut *En vérification* (24 h). L'admin valide → solde crédité.
7. **Affiche physique** : retrait au siège, collage, puis 3 preuves `Matin`, `Midi`, `Soir` (chacune avec
   capture/photo + GPS). 3/3 = 100 FCFA crédités ; une preuve manquante = pas de paiement du jour.
8. **Retrait** : quota minimum 5 000 FCFA, choix du réseau, numéro, montant (raccourcis Min / Moitié / Tout),
   frais 200 FCFA, net affiché → demande créée (statut *En attente*) → reçu PDF.
9. **Historique** : onglets Gains / Retraits / Rejets.
10. **Évaluations** : dans le détail d'une affiche, bloc « Avis & évaluations » (note moyenne, 3 derniers avis)
    et bouton **Noter cette campagne** (étoiles + commentaire, une seule évaluation par membre et par cible).
11. **Support** : **chat en direct** (assistant qui répond aux mots-clés retrait / preuve / affiche physique /
    gains / connexion / parrainage), WhatsApp, signalement, FAQ.
12. **Profil** : édition, portefeuille, parrainage, classement, badges, langue FR/EN, thème sombre,
    notifications, chat support, CGU, réinitialisation démo, déconnexion.

### 3.2 Entreprise

1. Inscription (nom, RCCM, IFU, secteur, responsable, téléphone, email, logo, mot de passe, CGU).
2. **Dashboard** : solde publicitaire (85 000 FCFA en démo), total vues, budget dépensé, membres actifs,
   campagnes actives, performance par affiche + alerte si solde < 1 000 FCFA.
3. **Recharge** : montant libre (minimum 5 000), réseau, récapitulatif, facture PDF automatique.
4. **Soumettre une affiche** : visuel (JPG/PNG/PDF/MP4), titre, description, catégorie, CTA, type
   (numérique/physique), dates, budget → estimation de vues (`budget ÷ 3 FCFA`) → contrôle du solde →
   statut *En attente* jusqu'à validation admin.
5. **Campagnes** : onglets Actives / En attente / Terminées, détail (vues, membres, budget, progression,
   ventilation tarifaire, commission EliP), **avis des membres sur la campagne** et bouton
   **Noter un membre diffuseur** (notation du sérieux et de la qualité de diffusion).
6. **Factures** : total rechargé, historique, reçus PDF ; profil entreprise (informations légales, tarifs).

### 3.3 Admin / Éditeur

1. Connexion rôle *Admin / Éditeur*.
2. **Dashboard** : 4 indicateurs (membres, entreprises, vues du jour, revenus), graphique d'activité 7 jours,
   finances de la plateforme (revenus, commission, à payer, payé), file « À valider » avec actions directes.
3. **Validations** (3 onglets)
   - *Affiches* : Valider → Publier (notifie tous les membres) / Refuser (motif obligatoire).
   - *Preuves* : Valider (crédite le membre, facture l'entreprise, met à jour le budget de campagne) /
     Refuser (motif, notification au membre).
   - *Retraits* : Payer (statut *Payé*, total retiré mis à jour) / Rejeter (remboursement automatique).
4. **Membres** : recherche, filtres (actifs/en attente/bloqués), fiche complète (soldes, KYC, preuves),
   validation, blocage/déblocage.
5. **Entreprises** : recherche, soldes cumulés, fiche (RCCM, IFU, solde, affiches), validation, suspension.
6. **Finances** : tarifs, commission, parrainage, quota de retrait, frais, recharge minimum, tarif physique,
   bonus fidélité + demandes de retrait + historique des paiements.
7. **Paramètres** : publication du jour (quotas par affiche), bannière d'annonce, anti-fraude, validation
   automatique, maintenance, moyens de paiement actifs, pays, canal OTP, contacts support, langue, thème,
   réinitialisation des données démo.

---

## 4. Règles métier implémentées

### 4.1 Gains numériques
```
gain = vues × memberRate                    (défaut 1,5 FCFA)
coût entreprise = vues × companyRate        (défaut 3 FCFA)
bonus parrain = gain × referralRate         (défaut 5 %)
```
Contrôles avant acceptation d'une preuve :
- compte membre **actif**,
- `vues ≤ maxViewsPerProof` (1 000),
- `soumissions du jour < maxSubmissionsPerDay` (6),
- empreinte anti-doublon `posterId-vues-jour` différente des preuves du jour.

### 4.2 Gains physiques
```
gain/jour = physicalDailyRate (100 FCFA) si et seulement si les 3 créneaux sont validés
```
Un créneau déjà soumis le même jour est refusé. Les créneaux sont `morning`, `midday`, `evening`.

### 4.3 Retraits
- montant ≥ `minWithdrawal` (5 000) et ≤ solde,
- numéro de retrait ≥ 8 caractères,
- le montant est **réservé** (débité) à la demande,
- en cas de rejet, le montant est **recrédité** avec un mouvement `adjustment`,
- frais `withdrawalFee` (200) déduits du net versé.

### 4.4 Campagnes
- budget ≤ solde publicitaire de l'entreprise,
- budget ≥ `minRecharge`,
- chaque preuve validée incrémente le budget consommé de l'affiche **et** de la campagne liée,
- alerte sous 1 000 FCFA de budget restant.

### 4.5 Évaluations
- une seule évaluation par auteur et par cible (`hasReviewed`) ;
- note comprise entre 1 et 5 étoiles (0 refusé) ;
- `reviewTarget` = campagne, membre ou entreprise ;
- lorsqu'une entreprise note un membre, `MemberProfile.rating` est recalculé (moyenne de tous ses avis) ;
- chaque nouvelle évaluation génère une notification interne.

### 4.6 Anti-fraude
| Mécanisme | Implémentation |
|---|---|
| Filigrane unique | `watermarkFor(poster)` = `ELIP-<MEMBRE>-<AFFICHE>` affiché sur le visuel téléchargé |
| Doublons | empreinte `hash` sur chaque preuve + comparaison journalière |
| Limite de soumissions | 6 / jour / membre (paramétrable) |
| Quota de vues | 1 000 vues max par preuve (paramétrable) |
| Validation humaine | toutes les preuves passent par l'admin (ou auto-validation optionnelle) |
| Blocage | statut membre `blocked` → connexion et soumissions refusées |
| Traçabilité | chaque mouvement possède une référence `ELiP-XXX-#####` |

---

## 5. Modèle de données (proposé pour Supabase / PostgreSQL)

> Le SQL de référence **réellement livré et exécutable** se trouve dans
> [`supabase/migrations/0001_schema.sql`](../supabase/migrations/0001_schema.sql)
> (tables, enums, index, triggers, RLS, buckets Storage, RPC) et
> [`0002_seed.sql`](../supabase/migrations/0002_seed.sql) (données de démonstration).
> L'extrait ci-dessous reste une vue pédagogique simplifiée.

```sql
-- Utilisateurs
create table members (
  id uuid primary key default gen_random_uuid(),
  auth_id uuid references auth.users(id),
  first_name text not null,
  last_name text not null,
  phone text unique not null,
  email text,
  city text,
  country text default 'Bénin',
  support text check (support in ('vehicle','moto','wall','house','shop','social')),
  status text default 'pending' check (status in ('pending','active','blocked')),
  badge text default 'nouveau',
  balance numeric(12,2) default 0,
  total_withdrawn numeric(12,2) default 0,
  month_earnings numeric(12,2) default 0,
  approved_views int default 0,
  streak_days int default 0,
  referral_code text unique,
  sponsor_code text,
  payout_network text default 'mtn',
  payout_account text,
  kyc_status text default 'pending',
  rating numeric(2,1) default 5.0,
  created_at timestamptz default now()
);

create table companies (
  id uuid primary key default gen_random_uuid(),
  name text not null, rccm text, ifu text, sector text,
  manager text, phone text, email text,
  balance numeric(12,2) default 0,
  spent numeric(12,2) default 0,
  total_views int default 0,
  status text default 'pending',
  created_at timestamptz default now()
);

create table posters (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references companies(id) on delete cascade,
  title text not null, description text,
  advertiser text, type text check (type in ('digital','physical')),
  status text default 'pending' check (status in ('pending','approved','published','refused','expired')),
  image_url text, category text, cta text,
  budget numeric(12,2) default 0, spent numeric(12,2) default 0,
  views int default 0, members int default 0,
  max_views_per_member_per_day int default 500,
  start_date date, end_date date,
  published_at timestamptz, created_at timestamptz default now()
);

create table proofs (
  id uuid primary key default gen_random_uuid(),
  poster_id uuid references posters(id) on delete cascade,
  member_id uuid references members(id) on delete cascade,
  kind text check (kind in ('digital','morning','midday','evening')),
  status text default 'pending' check (status in ('pending','approved','rejected')),
  views int default 0,
  capture_url text, network text,
  geo_tag text, hash text,
  gain numeric(12,2) default 0, note text,
  submitted_at timestamptz default now(),
  reviewed_at timestamptz,
  reviewed_by uuid,
  unique (member_id, poster_id, kind, (submitted_at::date))
);

create table withdrawals (
  id uuid primary key default gen_random_uuid(),
  member_id uuid references members(id) on delete cascade,
  network text, account text,
  amount numeric(12,2) not null,
  fee numeric(12,2) default 200,
  status text default 'pending' check (status in ('pending','paid','rejected')),
  note text,
  requested_at timestamptz default now(),
  processed_at timestamptz,
  processed_by uuid
);

create table transactions (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null,           -- membre ou entreprise
  owner_type text not null,         -- 'member' | 'company'
  type text not null,               -- gain, referral, bonus, withdrawal, recharge, campaign, adjustment
  label text, amount numeric(12,2) not null,
  reference text, method text,
  created_at timestamptz default now()
);

create table campaigns (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references companies(id) on delete cascade,
  poster_id uuid references posters(id),
  title text, budget numeric(12,2), spent numeric(12,2) default 0,
  views int default 0, members int default 0,
  status text default 'pending',
  start_date date, end_date date
);

create table reviews (
  id uuid primary key default gen_random_uuid(),
  target_id uuid not null,              -- affiche, membre ou entreprise
  target text check (target in ('campaign','member','company')),
  author_id uuid not null,
  author_name text,
  is_from_company bool default false,
  rating numeric(2,1) check (rating between 1 and 5),
  comment text,
  created_at timestamptz default now(),
  unique (target_id, author_id)         -- une note par auteur et par cible
);

create table settings (
  id int primary key default 1,
  company_rate numeric(6,2) default 3,
  member_rate numeric(6,2) default 1.5,
  commission_rate numeric(4,2) default 0.5,
  referral_rate numeric(4,2) default 0.05,
  min_withdrawal numeric(12,2) default 5000,
  withdrawal_fee numeric(12,2) default 200,
  min_recharge numeric(12,2) default 5000,
  physical_daily_rate numeric(12,2) default 100,
  loyalty_bonus numeric(12,2) default 500,
  loyalty_days int default 30,
  max_views_per_proof int default 1000,
  max_submissions_per_day int default 6,
  announcement text,
  announcement_enabled bool default true,
  maintenance bool default false,
  watermark_enabled bool default true,
  anti_fraud_enabled bool default true,
  active_networks text[] default '{mtn,moov,celtis,wave,card}',
  countries text[] default '{Bénin,Togo,Côte d''Ivoire,Burkina Faso,Niger,Sénégal}',
  updated_at timestamptz default now()
);
```

### Règles de sécurité Supabase (extrait)

```sql
alter table members enable row level security;

create policy "Membre lit son profil"
  on members for select using (auth_id = auth.uid());

create policy "Membre met à jour son profil"
  on members for update using (auth_id = auth.uid());

create policy "Admin gère tout"
  on members for all using (
    exists (select 1 from admins a where a.user_id = auth.uid())
  );

-- Les gains ne peuvent être modifiés que par une fonction RPC / trigger serveur
create policy "Lecture publique des affiches publiées"
  on posters for select using (status = 'published');
```

> ⚠️ Les soldes et les gains ne doivent **jamais** être calculés côté client en production :
> utiliser une fonction RPC (`approve_proof(proof_id)`) ou un trigger `after update on proofs`
> qui crédite le membre et débite l'entreprise de façon transactionnelle.

### Équivalent Firestore

```
members/{memberId}
companies/{companyId}
posters/{posterId}
proofs/{proofId}
withdrawals/{withdrawalId}
transactions/{txId}
campaigns/{campaignId}
settings/global
notifications/{notificationId}
```

Cloud Functions déclencheuses : `onProofApproved` (crédit + parrainage + facturation),
`onPosterPublished` (FCM à tous les membres actifs), `onWithdrawalRequested` (notification admin).

---

## 6. Sécurité

- **Authentification** : mot de passe (démo) + OTP SMS/WhatsApp en production (`signInWithOtp`).
- **KYC** : pièce d'identité + selfie stockés dans un bucket privé, accès signé uniquement.
- **Filigrane** : chaque affiche téléchargée contient le code du membre (traçabilité des fuites).
- **Anti-doublon** : empreinte de capture + contrainte d'unicité `(member_id, poster_id, kind, date)`.
- **Séparation des portefeuilles** : membre (gains) et entreprise (budget pub) distincts.
- **Traçabilité financière** : chaque mouvement possède une référence unique et un statut.
- **Blocage** : un membre bloqué ne peut plus se connecter ni soumettre de preuve.
- **Bonnes pratiques à ajouter côté serveur** : rate-limiting des soumissions, vérification de la date EXIF,
  contrôle de cohérence du nombre de vues (courbe), vérification du hash d'image (perceptual hash).

---

## 7. Design system

| Élément | Valeur |
|---|---|
| Bleu royal (primaire) | `#1233C4` |
| Bleu profond (dégradé) | `#0A1E7A` |
| Bleu clair | `#3D5CFF` |
| Orange (action) | `#F97316` · foncé `#D95F02` |
| Fond clair | `#F4F6FC` · cartes blanches |
| Fond sombre | `#080D1E` · cartes `#131B35` |
| Succès / Alerte / Danger | `#16A34A` / `#F59E0B` / `#DC2626` |
| Rayon des cartes | 16 – 22 px |
| Typographie | Roboto — titres 800/900, corps 500/600 |
| Navigation | barre flottante arrondie, 4 onglets (membre/entreprise), 5 (admin) |
| Motifs | cartes blanches, ombres douces, dégradés bleus, accents orange |

Points d'attention UX :

- Mobile-first : tout est pensé pour une main, une colonne, aucun tableau horizontal.
- Cibles tactiles ≥ 44 px, textes ≥ 9,5 px pour les libellés secondaires.
- Chaque action asynchrone affiche un état de chargement (`PrimaryButton.loading`).
- Chaque action aboutit à un retour visuel (SnackBar coloré, dialogue, changement de statut).
- Mode sombre complet (aucune couleur codée en dur dans les écrans, hors dégradés de marque).

---

## 8. Tests

```
flutter test
```

| Fichier | Contenu |
|---|---|
| `test/logic_test.dart` | Formatage FCFA/téléphone, validateurs, connexion, refus mot de passe court, soumission + validation de preuve (crédit 300 FCFA), quota de vues, retrait sous le minimum, retrait valide + paiement, triple preuve physique, budget de campagne, publication admin, évaluations (note moyenne, unicité, notation d'un membre), tri du classement |
| `test/backend_test.dart` | Coordonnées éditeur BSH, configuration backend (mode démo), conversion téléphone → e-mail Supabase, mappers aller-retour (membre, preuve, campagne, utilisateur), robustesse des valeurs inconnues, file de synchronisation (persistance, purge des opérations anciennes, abandon après 5 échecs), chemins Storage et métadonnées médias, facturation multi-utilisateurs (calcul, numérotation, JSON, garde-fous d'équipe, consolidé) |
| `test/widget_test.dart` | Splash → Connexion → Accueil membre ; navigation par onglets Affiches / Historique / Profil ; écrans **Factures multi-utilisateurs** et **Équipe** |

Résultat attendu : `+38: All tests passed!`

---

## 9. Roadmap proposée (v1.1 → v2.0)

| Version | Fonctionnalités |
|---|---|
| 1.1 ✅ **livré** | Backend Supabase (auth, Postgres, RLS, Storage, Realtime), uploads caméra/galerie/PDF natifs, facturation PDF multi-utilisateurs, file de rejeu hors connexion |
| 1.2 | Vérification IA des captures (OCR du nombre de vues, hash perceptuel), FCM push, chat support temps réel (Supabase Realtime) |
| 1.3 | OTP réel (SMS/WhatsApp via fournisseur), exports CSV/Excel des factures, signature électronique des relevés |
| 1.4 | Programme ambassadeur, commissions à 2 niveaux, paiements batch Mobile Money |
| 2.0 | Version iOS, web entreprise (dashboard analytics), marketplace d'affiches |

---

## 10. Limites connues

**En mode démonstration (aucune clé Supabase)** — volontaire pour tester 100 % des parcours sans backend :

1. Les données sont **en mémoire** : réinitialisées à la fermeture (bouton « Réinitialiser » dans les profils).
2. L'OTP est **fixe** (`123456`) et l'authentification accepte tout numéro du jeu de démo.
3. Les notifications sont **internes** à l'application (pas de FCM).
4. Les vues sont **déclarées** par le membre puis vérifiées par l'admin (pas de mesure automatique).

**Avec Supabase configuré**, les données, les médias et les sessions sont réels ; restent hors périmètre :

1. **OTP SMS/WhatsApp** : l'authentification est e-mail/mot de passe (le téléphone est converti en e-mail
   technique). L'OTP réel nécessite un fournisseur SMS (Twilio, Vonage…) branché sur Supabase Auth.
2. **Notifications push système** : non incluses (FCM à ajouter, voir roadmap 1.2).
3. **Paiement Mobile Money automatique** : les retraits sont validés par l'admin puis payés manuellement
   (l'API MTN/Moov n'est pas branchée).
4. **PDF** : enregistrés dans le dossier documents de l'appareil (pas de partage cloud automatique).

---

## 10 bis. Compatibilité Android & dépendances épinglées

Flutter 3.24.5 embarque le *Flutter Gradle Plugin v1*. Les plugins dont le `android/build.gradle`
utilise `compileSdk = flutter.compileSdkVersion` (plugin v2, apparu avec Flutter 3.29) ne peuvent pas
être évalués et provoquent l'échec `Could not get unknown property 'flutter' …`.

Versions retenues (et pourquoi) :

| Paquet | Version | Contrainte amont | Choix |
|---|---|---|---|
| `app_links` | 6.2.0 | `supabase_flutter` exige `>=6.2.0 <8.0.0` | dernière version en style Gradle v1 (compileSdk 31, AGP 8.0.1) |
| `file_picker` | 10.1.0 | direct | déclare `androidx.core:core:1.0.2` (résolu 1.13.1, minCompileSdk 34) ; la 10.2.0 déclare 1.15.0 ⇒ compileSdk 35 |
| `flutter_plugin_android_lifecycle` | 2.0.24 | transitive (image_picker) | compileSdk 34 au lieu de 35 |

Deuxième famille d'échec (corrigée en 1.1.2) : la **métadonnée AAR**. Une dépendance peut exiger un
`compileSdk` plus récent que celui du module qui la consomme. `file_picker 10.2.0` déclarait
`androidx.core:core(-ktx):1.15.0` (`minCompileSdk=35`) alors que `:app` compile en 34 avec AGP 8.1.0 :

```
Dependency 'androidx.core:core:1.15.0' requires libraries and applications that
depend on it to compile against version 35 or later of the Android APIs.
:app is currently compiled against android-34.
> Task :app:checkReleaseAarMetadata FAILED
```

Vérifications effectuées sur la chaîne complète (Gradle 8.3 / AGP 8.1.0 / JDK 17 / SDK 34) :

| Étape | Résultat |
|---|---|
| `flutter pub get` | OK |
| `flutter analyze` | 0 erreur |
| `flutter test` | 38/38 |
| `./gradlew help` (configuration de tous les plugins) | BUILD SUCCESSFUL |
| `./gradlew :app:dependencies --configuration releaseRuntimeClasspath` | `androidx.core:core` → **1.13.1**, `core-ktx` → **1.13.1**, `activity` → 1.9.3, `lifecycle` → 2.7.0 (tous `minCompileSdk ≤ 34`) |
| `./gradlew :app:checkReleaseAarMetadata` | **BUILD SUCCESSFUL** (l'étape qui échouait en CI) |

Si le projet migre vers Flutter ≥ 3.29 : retirer les trois épinglages, passer AGP 8.7+,
Gradle 8.9+, compileSdk/targetSdk 35, puis `flutter pub upgrade`.

---

## 11. Backend Supabase réel

### 11.1 Activation

| Élément | Valeur |
|---|---|
| Variables | `SUPABASE_URL`, `SUPABASE_ANON_KEY` (via `--dart-define`) |
| Désactivation forcée | `--dart-define=ELIP_DEMO=true` |
| Détection | `Env.hasSupabaseCredentials` → `BackendMode.supabase` |
| Initialisation | `ElipBackend.instance.init()` dans `main()` (n'échoue jamais : repli en démo) |
| Indicateur | Admin → Paramètres → **Backend & synchronisation** |

Le code n'embarque **aucune clé** : les secrets restent hors du dépôt (`--dart-define`, secrets GitHub Actions).

### 11.2 Composants

| Fichier | Responsabilité |
|---|---|
| `core/config/env.dart` | lecture des `dart-define`, buckets, limites (8 Mo, 200 opérations) |
| `services/backend/elip_backend.dart` | façade unique : auth, pull, push, upload, flush, statut |
| `services/backend/remote_repository.dart` | appels Supabase (REST, Storage, Realtime) + helpers typés (`pushProof`, `pushWithdrawal`…) |
| `services/backend/remote_mappers.dart` | sérialisation modèles ⇄ colonnes `snake_case` (100 % testé) |
| `services/backend/remote_snapshot.dart` | agrégat des 10 tables chargées en parallèle |
| `services/backend/sync_queue.dart` | file persistante des écritures hors connexion |

### 11.3 Cycle de synchronisation

```
Action utilisateur → AppDataProvider (mutation locale immédiate, UI à jour)
                              │
                              ├─► ElipBackend.pushXxx()
                              │        ├─ succès  → Postgres / Storage
                              │        └─ échec   → SyncQueue.enqueue()
                              │
                              └─► prochain login / bouton « Forcer la synchronisation »
                                       └─ flush() : rejoue dans l'ordre, 5 tentatives max, purge > 7 jours
```

À la connexion, `pullRemoteData()` charge la base et **fusionne** :

- tables non vides → elles remplacent les données de démonstration ;
- tables vides → les données de démonstration sont **conservées** (démarrage progressif possible) ;
- `platform_settings` → tarifs et quotas pilotés par la base ;
- la session courante est re-rattachée aux nouveaux objets (par `id`).

### 11.4 Authentification

| Cas | Transformation |
|---|---|
| `+229 97 12 34 56` | `22997123456@elip.bj` |
| `22990000000` | `22990000000@elip.bj` |
| `contact@naturefit.bj` | inchangé |

En cas d'erreur Supabase, le message est remonté tel quel dans l'interface (`AuthException.message`).

### 11.5 Sécurité côté serveur

- **RLS activée sur les 13 tables** : un membre ne lit que ses preuves/retraits, une entreprise que ses
  campagnes/factures, l'admin voit tout (`is_admin()`).
- **Bucket `kyc` privé** (lecture admin uniquement), `proofs`/`avatars`/`posters` publics.
- **Fonctions métier transactionnelles** :
  - `approve_proof(text)` → crédite le membre, applique le parrainage 5 %, facture l'entreprise à 3 F/vue,
    met à jour l'affiche et la campagne ;
  - `reject_proof(text, text)` → rejette et décrémente le compteur de preuves en attente ;
  - `request_withdrawal(network, account, amount)` → contrôle quota + solde, crée retrait + mouvement.
- **Anti-doublon SQL** : index unique `(member_id, poster_id, kind, jour)` sur les preuves numériques.
- **Trigger `handle_new_auth_user`** : crée automatiquement la ligne `app_users` (rôle issu des métadonnées).

### 11.6 Mise en route en 5 étapes

```bash
# 1. Base
#    Supabase Studio → SQL Editor → coller supabase/migrations/0001_schema.sql → Run
# 2. Données de démo (facultatif)
#    idem avec 0002_seed.sql
# 3. Comptes (Authentication → Users) puis liaison des profils (voir supabase/README.md §3)
# 4. Lancement
flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
# 5. Vérification
#    Admin → Paramètres : « Supabase connecté · 0 en attente · dernière synchro hh:mm »
```

---

## 12. Uploads de médias natifs

### 12.1 Chaîne technique

```
MediaPickerField (widget)  ──►  MediaService.pickImage(source: camera|gallery)
        │                              │ ImagePicker().pickImage(maxWidth: 1600, quality: 82)
        │                              ▼
        │                       PickedMedia (bytes, nom, mime, empreinte)
        ├──►  MediaService.upload(bucket, folder, ownerId)
        │            └─► ElipBackend.uploadMedia → Supabase Storage
        │                   └─► URL publique conservée dans remoteUrl
        └──►  Provider (captureUrl / imageUrl / avatarUrl / identityUrl / logoUrl)
```

En mode démonstration, l'envoi est un no-op : le widget affiche le badge **« Local »** et la capture reste
visible en mémoire (`Image.memory`), ce qui permet de tester tout le parcours sans réseau.

### 12.2 Points d'intégration

| Écran | Champ | Bucket | Dossier |
|---|---|---|---|
| Soumettre une preuve numérique | capture d'écran | `proofs` | `proofs` |
| Preuves physiques (matin/midi/soir) | photo terrain | `proofs` | `proofs/physique` |
| Soumettre une affiche (entreprise) | visuel (image, PDF, MP4) | `posters` | `posters` |
| Inscription membre | pièce d'identité + selfie KYC | `kyc` / `avatars` | `kyc`, `avatars` |
| Inscription entreprise | logo | `posters` | `logos` |
| Modifier mon profil | photo de profil | `avatars` | `membres` |

### 12.3 Garde-fous

- Limite **8 Mo** vérifiée avant l'envoi (`Env.maxUploadBytes`), message explicite sinon.
- Compression automatique des images (`maxWidth: 1600`, `quality: 82`) ; selfie d'avatar en 900 px.
- Nom de fichier normalisé : `dossier/proprietaire/<timestamp>-<nom>.jpg` (aucun caractère dangereux).
- `PickedMedia.fingerprint` (taille + 64 premiers octets) : base de l'anti-doublon côté app.
- Échec caméra/galerie (émulateur, permission refusée) → message non bloquant, aucun crash.

---

## 13. Facturation PDF multi-utilisateurs

### 13.1 Principe

Un compte entreprise peut compter **plusieurs utilisateurs** (administrateur, finance, communication,
lecture seule). Chaque campagne est rattachée à l'utilisateur qui l'a créée (`Campaign.createdByUserId`),
et la facturation est établie **par utilisateur**, puis **consolidée** pour l'entreprise.

```
Campagne (u1) ─┐
Campagne (u2) ─┼─► Facture utilisateur u1 ─┐
Campagne (u3) ─┘   Facture utilisateur u2 ─┼─► Relevé consolidé (PDF multi-pages)
                   Facture utilisateur u3 ─┘
```

### 13.2 Règles de calcul

| Élément | Formule |
|---|---|
| Ligne de facture | `vues de la campagne × tarif entreprise` (3 F par défaut) |
| Campagnes exclues | celles à 0 vue (aucune diffusion = rien à facturer) |
| Sous-total | somme des lignes |
| TVA | non applicable en FCFA (`taxRate = 0`), champ prévu si besoin |
| Solde dû | `total − acomptes (recharges de la période)` |
| Statut | Émise → Partiellement réglée → Réglée (ou Annulée) |
| Numéro | `EliP-FAC-<AAAA-MM>-<ENTREPRISE>-<UTILISATEUR>` |
| Échéance | émission + 15 jours |

### 13.3 Documents générés (`pdf_service.dart`)

| Méthode | Sortie |
|---|---|
| `buildInvoicePdf(invoice, company, user)` | facture A4 d'un utilisateur (en-tête BSH, parties, lignes, totaux, conditions de règlement) |
| `buildInvoiceBundlePdf(company, invoices, period, users, consolidated)` | **relevé multi-pages** : page de garde (récapitulatif par utilisateur + totaux), une page par facture, page de synthèse (HT, TVA, acomptes, solde) |
| `buildStatementPdf(...)` | alias sémantique du relevé |
| `buildDocument(...)` | reçu simple A5 (recharges, retraits) |

Tous les documents portent l'identité de l'éditeur **BSH** (téléphone, e-mail, site) et la pagination.

### 13.4 Interface (`screens/company/`)

| Écran | Contenu |
|---|---|
| `invoices_screen.dart` | période (ce mois / mois dernier / tout), carte « facturé sur la période », liste des factures par utilisateur avec case à cocher, export PDF unitaire, export de la sélection, relevé consolidé, historique des recharges |
| `team_screen.dart` | liste des collaborateurs, rôle, campagnes, montant facturé, activation/désactivation, changement de session, ajout/modification (nom, e-mail, téléphone, rôle) |

Garde-fous : un e-mail déjà rattaché est refusé, le **dernier administrateur actif** ne peut être ni
désactivé ni supprimé, et seul un utilisateur actif peut ouvrir une session.

---

## 14. Identité de l'éditeur

Toutes les coordonnées sont centralisées dans `lib/core/config/editor_info.dart` :

| Champ | Valeur |
|---|---|
| Nom | **BSH** |
| Raison sociale | Best Services and House |
| Téléphone / WhatsApp | +229 01 48 52 45 90 |
| E-mail | contact@bestservicesandhouse.site |
| Site | www.bestservicesandhouse.site |
| Siège | Cotonou, Bénin |
| Horaires support | Lundi – Samedi · 8h00 – 20h00 |

Utilisé par : écran **À propos**, CGU/confidentialité, support, chat, paramètres par défaut (WhatsApp/e-mail
de support), en-tête et pied de page des **PDF**, README et présente documentation.

---

© 2026 BSH — Best Services and House. Tous droits réservés.

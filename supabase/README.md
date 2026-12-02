# Backend Supabase — EliP

Éditeur : **BSH — Best Services and House** · +229 01 48 52 45 90 ·
contact@bestservicesandhouse.site · www.bestservicesandhouse.site

Ce dossier contient le schéma **prêt à l'emploi** du backend réel de l'application
EliP : base Postgres, politiques RLS, buckets Storage, temps réel et fonctions
métier (validation de preuve, retraits, parrainage, facturation).

```
supabase/
├── migrations/
│   ├── 0001_schema.sql   → tables, enums, RLS, RPC, storage, realtime
│   └── 0002_seed.sql     → données de démonstration (comptes, affiches, preuves)
└── README.md
```

---

## 1. Créer le projet

1. Créez un projet sur [supabase.com](https://supabase.com) (région la plus proche :
   `eu-west-1` ou `af-south-1`).
2. Récupérez **Project URL** et **anon public key** dans
   *Project Settings → API*.

## 2. Créer la base

**Option A — Studio (le plus simple)**

1. *SQL Editor → New query*, collez le contenu de `migrations/0001_schema.sql`, exécutez.
2. Recommencez avec `migrations/0002_seed.sql` (facultatif).

**Option B — CLI Supabase**

```bash
supabase link --project-ref <votre-ref>
supabase db push
```

## 3. Créer les comptes de démonstration

*Authentication → Users → Add user* (cochez « Auto confirm user ») :

| Rôle | Identifiant de connexion | Mot de passe |
|---|---|---|
| Membre | `22997123456@elip.bj` (téléphone `+229 97 12 34 56`) | `123456` |
| Entreprise | `contact@naturefit.bj` | `123456` |
| Admin | `22990000000@elip.bj` (téléphone `+229 90 00 00 00`) | `123456` |

> L'application convertit automatiquement un numéro de téléphone en e-mail
> technique `<chiffres>@elip.bj` (voir `RemoteRepository.authEmailFor`). Un
> e-mail saisi par l'utilisateur est utilisé tel quel.

Puis reliez les comptes aux profils métier :

```sql
-- Rôle de l'utilisateur (déclencheur handle_new_auth_user pour les nouveaux)
update app_users set role = 'admin' where user_id = (select id from auth.users where email = '22990000000@elip.bj');
update app_users set role = 'member', member_id = 'm1' where user_id = (select id from auth.users where email = '22997123456@elip.bj');
update app_users set role = 'company', company_id = 'c1' where user_id = (select id from auth.users where email = 'contact@naturefit.bj');

update members   set user_id = (select id from auth.users where email = '22997123456@elip.bj') where id = 'm1';
update companies set user_id = (select id from auth.users where email = 'contact@naturefit.bj') where id = 'c1';
```

## 4. Activer le backend dans l'application

Aucune clé n'est stockée dans le code : tout passe par `--dart-define`.

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

Pour l'APK de production :

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

Le workflow GitHub Actions accepte les mêmes valeurs via les *secrets* du dépôt :

| Secret | Valeur |
|---|---|
| `SUPABASE_URL` | `https://<ref>.supabase.co` |
| `SUPABASE_ANON_KEY` | clé anonyme |

Sans clé, l'application reste **100 % fonctionnelle en mode démonstration**
(données locales, aucun appel réseau).

## 5. Ce qui est géré côté serveur

| Élément | Détail |
|---|---|
| **Auth** | e-mail/mot de passe Supabase, session persistée par `supabase_flutter` |
| **RLS** | chaque membre ne voit que ses preuves/retraits ; chaque entreprise ne voit que ses campagnes/factures ; l'admin voit tout |
| **Storage** | `proofs`, `avatars`, `posters` publics — `kyc` privé (admin uniquement), limite 8 Mo |
| **RPC `approve_proof`** | crédite le membre, applique le parrainage 5 %, facture l'entreprise à 3 F/vue, met à jour l'affiche et la campagne |
| **RPC `reject_proof`** | rejette et rembourse le quota de preuves |
| **RPC `request_withdrawal`** | contrôle quota + solde, crée le retrait et le mouvement |
| **Anti-doublon** | index unique `(member_id, poster_id, kind, jour)` sur les preuves numériques |
| **Realtime** | `notifications`, `proofs`, `withdrawals` |
| **Factures** | table `invoices` (une ligne par utilisateur et par période, lignes en JSONB) |

## 6. Vérification rapide

```sql
-- Les politiques sont actives
select tablename, policyname from pg_policies where schemaname = 'public' order by 1;

-- Les buckets existent
select id, public, file_size_limit from storage.buckets;

-- Test de la fonction de validation (en tant qu'admin)
select approve_proof('pr1');
```

## 7. Dépannage

| Symptôme | Cause probable | Solution |
|---|---|---|
| `AuthException: Invalid login credentials` | compte non créé ou e-mail technique incorrect | vérifier `22997123456@elip.bj` |
| listes vides après connexion | seed non exécuté | lancer `0002_seed.sql` (l'app conserve sinon les données de démo) |
| `new row violates row-level security` | `user_id` non relié au profil | exécuter les `update` de la section 3 |
| upload Storage refusé | bucket absent | relancer la section 16 du schéma |
| mode démonstration affiché malgré les clés | `ELIP_DEMO=true` dans les `dart-define` | retirer ce paramètre |

---

© 2026 BSH — Best Services and House. Tous droits réservés.

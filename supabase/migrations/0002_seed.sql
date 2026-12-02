-- =============================================================================
--  EliP — jeu de données de démonstration Supabase
--  Éditeur : BSH — Best Services and House
--
--  Migration 0002 — seed (facultatif, à exécuter après 0001).
--  Ces lignes correspondent aux comptes de démonstration de l'application :
--    membre     +229 97 12 34 56   (mot de passe : 123456)
--    entreprise +229 97 00 11 22   (mot de passe : 123456)
--    admin      +229 90 00 00 00   (mot de passe : 123456)
--
--  Les comptes d'authentification doivent être créés via le Dashboard
--  (Authentication → Users) ou l'API Admin, puis reliés ci-dessous par
--  `members.user_id` / `companies.user_id`.
-- =============================================================================

-- Paramètres plateforme (déjà insérés par 0001, on force les valeurs éditeur)
update platform_settings
   set support_whatsapp = '+229 01 48 52 45 90',
       support_email    = 'contact@bestservicesandhouse.site',
       announcement     = 'Nouvelles affiches disponibles aujourd''hui : diffusez et gagnez plus !'
 where id = 1;

-- Membres
insert into members (
  id, first_name, last_name, phone, email, city, support, status, badge,
  balance, total_withdrawn, month_earnings, today_earnings, active_posters,
  approved_views, streak_days, referrals, rating, referral_code, sponsor_code,
  payout_network, payout_account, kyc_status, identity_number
) values
  ('m1','Amadou','Djossou','+229 97 12 34 56','amadou.djossou@mail.bj','Cotonou','moto','active','actif',
   12500,142000,48500,850,3,18400,7,4,4.9,'ELIP-AMADOU01',null,'mtn','+229 97 12 34 56','Vérifié','CIP-2024-1187'),
  ('m2','Solange','Kougbadi','+229 96 44 21 08','solange.k@mail.bj','Porto-Novo','vehicle','active','pro',
   8600,96000,32800,300,2,12600,5,2,4.7,'ELIP-SOLANGE',null,'moov','+229 96 44 21 08','Vérifié','CIP-2024-2210'),
  ('m3','Ibrahim','Sanni','+229 95 78 30 12','ibrahim.s@mail.bj','Cotonou','shop','active','nouveau',
   5400,22000,9400,150,2,3200,3,0,4.5,'ELIP-IBRAHIM',null,'wave','+229 95 78 30 12','Vérifié','CIP-2024-3391'),
  ('m4','Chantal','Akouavi','+229 94 11 09 73','chantal.a@mail.bj','Abomey-Calavi','wall','pending','nouveau',
   0,0,0,0,0,0,0,0,4.8,'ELIP-CHANTAL',null,'mtn','+229 94 11 09 73','En attente','CIP-2024-4471')
on conflict (id) do nothing;

-- Entreprises
insert into companies (
  id, name, rccm, ifu, sector, manager, phone, email, balance, spent, total_views,
  active_members, campaigns_count, status, logo_text, city
) values
  ('c1','NatureFit SARL','RB/COT/24 B 11021','3202411021874','Agroalimentaire','Rachidi Sossou',
   '+229 97 00 11 22','contact@naturefit.bj',85000,31500,10500,92,4,'active','NA','Cotonou'),
  ('c2','Glow Beauty','RB/COT/24 B 12044','3202412044121','Cosmétique','Murielle Houngbédji',
   '+229 96 71 02 55','contact@glowbeauty.bj',42000,18700,6240,58,2,'active','GB','Cotonou'),
  ('c3','Cotonou Immo','RB/COT/23 B 9087','3202309087712','Immobilier','Nassirath Bello',
   '+229 95 40 26 11','contact@cotonouimmo.bj',15000,8400,2800,31,1,'active','CI','Cotonou')
on conflict (id) do nothing;

-- Utilisateurs des comptes entreprises (facturation multi-utilisateurs)
insert into company_users (id, company_id, full_name, email, phone, role, active) values
  ('u1','c1','Rachidi Sossou','rachidi@naturefit.bj','+229 97 11 22 33','owner',true),
  ('u2','c1','Blandine Kpogan','blandine@naturefit.bj','+229 97 44 55 66','finance',true),
  ('u3','c1','Yves Agbodjan','yves@naturefit.bj','+229 95 12 88 40','communication',true),
  ('u4','c1','Sika Dossou','sika@naturefit.bj','+229 94 20 31 07','viewer',false),
  ('u5','c2','Murielle Houngbédji','murielle@glowbeauty.bj','+229 96 71 02 55','owner',true),
  ('u6','c2','Cédric Ahouandjinou','cedric@glowbeauty.bj','+229 97 63 18 74','communication',true),
  ('u7','c3','Nassirath Bello','nassirath@cotonouimmo.bj','+229 95 40 26 11','owner',true)
on conflict (id) do nothing;

-- Affiches
insert into posters (
  id, title, description, advertiser, type, company_id, status, start_date, end_date,
  budget, spent, views, members, category, cta, gradient_index, is_fresh,
  max_views_per_member_per_day, created_by_user_id
) values
  ('p1','Promo Rentrée — Produits Locaux','Jus naturels et céréales locales à -20 %.','NatureFit SARL',
   'digital','c1','published', now() - interval '10 days', now() + interval '12 days',
   40000,16800,5600,92,'Promotion','En profiter',0,true,500,'u1'),
  ('p2','Lancement Nouveau Service','Livraison à domicile en 45 minutes.','NatureFit SARL',
   'digital','c1','published', now() - interval '6 days', now() + interval '20 days',
   30000,12600,4200,74,'Services','Commander',1,false,500,'u2'),
  ('p3','Offre Week-end -20%','Valable du vendredi au dimanche.','NatureFit SARL',
   'digital','c1','published', now() - interval '2 days', now() + interval '5 days',
   20000,3000,3000,48,'Offre spéciale','Découvrir',2,true,500,'u3'),
  ('p4','Mur NatureFit — Akpakpa','Affiche physique 2 m × 1 m à apposer sur mur.','NatureFit SARL',
   'physical','c1','published', now() - interval '15 days', now() + interval '15 days',
   15000,3000,300,18,'Affichage','Appeler',3,false,1,'u1')
on conflict (id) do nothing;

-- Campagnes (rattachées à un utilisateur pour la facturation)
insert into campaigns (
  id, company_id, company_name, title, poster_id, budget, spent, views, members,
  status, start_date, end_date, gradient_index, type, created_by_user_id
) values
  ('cp1','c1','NatureFit SARL','Promo Rentrée — Produits Locaux','p1',40000,16800,5600,92,'active',
   now() - interval '10 days', now() + interval '12 days',0,'digital','u1'),
  ('cp2','c1','NatureFit SARL','Lancement Nouveau Service','p2',30000,12600,4200,74,'active',
   now() - interval '6 days', now() + interval '20 days',1,'digital','u2'),
  ('cp3','c1','NatureFit SARL','Offre Week-end -20%','p3',20000,3000,3000,48,'active',
   now() - interval '2 days', now() + interval '5 days',2,'digital','u3')
on conflict (id) do nothing;

-- Preuves (toutes rattachées au membre de démonstration m1)
insert into proofs (
  id, poster_id, poster_title, member_id, member_name, kind, submitted_at, views,
  network, capture_name, status, gain, hash
) values
  ('pr1','p1','Promo Rentrée — Produits Locaux','m1','Amadou Djossou','digital',
   now() - interval '1 day', 342,'WhatsApp','capture_whatsapp.png','approved',513,'p1-342-1'),
  ('pr2','p2','Lancement Nouveau Service','m1','Amadou Djossou','digital',
   now() - interval '1 day', 280,'Facebook','capture_facebook.png','approved',420,'p2-280-1'),
  ('pr3','p1','Promo Rentrée — Produits Locaux','m1','Amadou Djossou','morning',
   now() - interval '6 hours', 0,'Photo terrain','photo_matin.jpg','approved',100,'p1-morning-1')
on conflict (id) do nothing;

-- Mouvements
insert into transactions (id, label, amount, type, reference, owner) values
  ('tx1','Preuve numérique validée • 342 vues',513,'gain','ELiP-PRF-PR1','m1'),
  ('tx2','Bonus parrainage — Solange Kougbadi',64.5,'referral','ELiP-REF-PR2','m1'),
  ('tx3','Retrait MTN MoMo',-20000,'withdrawal','ELiP-WDR-W1','m1'),
  ('tx4','Recharge MTN MoMo',50000,'recharge','ELiP-RCH-1001','c1')
on conflict (id) do nothing;

-- Avis
insert into reviews (id, target_id, target, author_id, author_name, rating, comment, is_from_company) values
  ('rv1','p1','campaign','m1','Amadou Djossou',5,'Affiche claire, très bon rendement.','false'),
  ('rv2','m1','member','c1','NatureFit SARL',5,'Diffusion rapide et preuves toujours conformes.','true'),
  ('rv3','c1','company','m2','Solange Kougbadi',4,'Bonne communication, paiement rapide.','false')
on conflict (id) do nothing;

-- =============================================================================
--  Fin du seed — EliP / BSH
-- =============================================================================

-- =============================================================================
--  EliP — Gagnez en Publiant
--  Éditeur : BSH — Best Services and House
--  Contact : +229 01 48 52 45 90 · contact@bestservicesandhouse.site
--  Site    : www.bestservicesandhouse.site
--
--  Migration 0001 — schéma complet (Postgres / Supabase)
--  À exécuter dans Supabase Studio → SQL Editor, ou via `supabase db push`.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 0. Extensions
-- -----------------------------------------------------------------------------
create extension if not exists pgcrypto;
create extension if not exists "uuid-ossp";

-- -----------------------------------------------------------------------------
-- 1. Types énumérés (miroir exact des enums Dart)
-- -----------------------------------------------------------------------------
do $$ begin
  create type member_support as enum ('vehicle', 'moto', 'wall', 'house', 'shop', 'social');
exception when duplicate_object then null; end $$;

do $$ begin
  create type member_status as enum ('pending', 'active', 'blocked');
exception when duplicate_object then null; end $$;

do $$ begin
  create type badge_tier as enum ('nouveau', 'actif', 'pro', 'vip', 'ambassadeur');
exception when duplicate_object then null; end $$;

do $$ begin
  create type payout_network as enum ('mtn', 'moov', 'celtis', 'wave', 'card');
exception when duplicate_object then null; end $$;

do $$ begin
  create type company_status as enum ('pending', 'active', 'suspended');
exception when duplicate_object then null; end $$;

do $$ begin
  create type company_user_role as enum ('owner', 'finance', 'communication', 'viewer');
exception when duplicate_object then null; end $$;

do $$ begin
  create type poster_type as enum ('digital', 'physical');
exception when duplicate_object then null; end $$;

do $$ begin
  create type poster_status as enum ('pending', 'approved', 'published', 'refused', 'expired');
exception when duplicate_object then null; end $$;

do $$ begin
  create type campaign_status as enum ('draft', 'pending', 'active', 'paused', 'completed', 'refused');
exception when duplicate_object then null; end $$;

do $$ begin
  create type proof_kind as enum ('digital', 'morning', 'midday', 'evening');
exception when duplicate_object then null; end $$;

do $$ begin
  create type proof_status as enum ('pending', 'approved', 'rejected');
exception when duplicate_object then null; end $$;

do $$ begin
  create type withdrawal_status as enum ('pending', 'paid', 'rejected');
exception when duplicate_object then null; end $$;

do $$ begin
  create type wallet_tx_type as enum ('gain', 'referral', 'bonus', 'withdrawal', 'recharge', 'campaign', 'adjustment');
exception when duplicate_object then null; end $$;

do $$ begin
  create type tx_status as enum ('pending', 'completed', 'failed');
exception when duplicate_object then null; end $$;

do $$ begin
  create type review_target as enum ('campaign', 'member', 'company');
exception when duplicate_object then null; end $$;

do $$ begin
  create type invoice_status as enum ('draft', 'issued', 'partiallyPaid', 'paid', 'cancelled');
exception when duplicate_object then null; end $$;

-- -----------------------------------------------------------------------------
-- 2. Comptes applicatifs (lien auth.users → rôle métier)
-- -----------------------------------------------------------------------------
create table if not exists app_users (
  user_id     uuid primary key references auth.users (id) on delete cascade,
  role        text not null check (role in ('member', 'company', 'admin')),
  member_id   text,
  company_id  text,
  created_at  timestamptz not null default now()
);

comment on table app_users is 'Table de correspondance auth.users ↔ profil métier EliP.';

-- -----------------------------------------------------------------------------
-- 3. Membres diffuseurs
-- -----------------------------------------------------------------------------
create table if not exists members (
  id                    text primary key,
  user_id               uuid references auth.users (id) on delete set null,
  first_name            text not null,
  last_name             text not null,
  phone                 text not null unique,
  email                 text default '',
  city                  text default 'Cotonou',
  country               text default 'Bénin',
  support               member_support not null default 'moto',
  status                member_status not null default 'pending',
  badge                 badge_tier not null default 'nouveau',
  balance               numeric(12,2) not null default 0,
  total_withdrawn       numeric(12,2) not null default 0,
  month_earnings        numeric(12,2) not null default 0,
  today_earnings        numeric(12,2) not null default 0,
  active_posters        int not null default 0,
  pending_proofs        int not null default 0,
  approved_views        int not null default 0,
  streak_days           int not null default 0,
  referrals             int not null default 0,
  rating                numeric(3,2) not null default 5,
  referral_code         text not null unique,
  sponsor_code          text,
  payout_network        payout_network not null default 'mtn',
  payout_account        text default '',
  kyc_status            text not null default 'En attente',
  identity_number       text default '',
  avatar_url            text default '',
  identity_url          text default '',
  notifications_enabled boolean not null default true,
  joined_at             timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);
create index if not exists members_status_idx on members (status);
create index if not exists members_sponsor_idx on members (sponsor_code);

-- -----------------------------------------------------------------------------
-- 4. Entreprises + utilisateurs (facturation multi-utilisateurs)
-- -----------------------------------------------------------------------------
create table if not exists companies (
  id              text primary key,
  user_id         uuid references auth.users (id) on delete set null,
  name            text not null,
  rccm            text default '',
  ifu             text default '',
  sector          text default '',
  manager         text default '',
  phone           text not null,
  email           text not null unique,
  balance         numeric(12,2) not null default 0,
  spent           numeric(12,2) not null default 0,
  total_views     bigint not null default 0,
  active_members  int not null default 0,
  campaigns_count int not null default 0,
  status          company_status not null default 'pending',
  logo_text       text default '',
  logo_url        text default '',
  city            text default 'Cotonou',
  joined_at       timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create table if not exists company_users (
  id          text primary key,
  company_id  text not null references companies (id) on delete cascade,
  full_name   text not null,
  email       text not null,
  phone       text default '',
  role        company_user_role not null default 'communication',
  active      boolean not null default true,
  created_at  timestamptz not null default now(),
  unique (company_id, email)
);
create index if not exists company_users_company_idx on company_users (company_id);

-- -----------------------------------------------------------------------------
-- 5. Affiches & campagnes
-- -----------------------------------------------------------------------------
create table if not exists posters (
  id                          text primary key,
  title                       text not null,
  description                 text default '',
  advertiser                  text default '',
  type                        poster_type not null default 'digital',
  company_id                  text references companies (id) on delete cascade,
  status                      poster_status not null default 'pending',
  start_date                  timestamptz not null default now(),
  end_date                    timestamptz not null default (now() + interval '30 days'),
  budget                      numeric(12,2) not null default 0,
  spent                       numeric(12,2) not null default 0,
  views                       bigint not null default 0,
  members                     int not null default 0,
  estimated_gain              numeric(12,2) not null default 0,
  max_views_per_member_per_day int not null default 500,
  max_views_total             int not null default 0,
  category                    text default 'Promotion',
  cta                         text default 'Découvrir',
  gradient_index              int not null default 0,
  is_fresh                    boolean not null default false,
  quota_note                  text default '',
  image_url                   text default '',
  created_by_user_id          text references company_users (id) on delete set null,
  created_at                  timestamptz not null default now(),
  updated_at                  timestamptz not null default now()
);
create index if not exists posters_status_idx on posters (status);
create index if not exists posters_company_idx on posters (company_id);

create table if not exists campaigns (
  id                  text primary key,
  company_id          text not null references companies (id) on delete cascade,
  company_name        text default '',
  title               text not null,
  poster_id           text references posters (id) on delete set null,
  budget              numeric(12,2) not null default 0,
  spent               numeric(12,2) not null default 0,
  views               bigint not null default 0,
  members             int not null default 0,
  status              campaign_status not null default 'pending',
  start_date          timestamptz not null default now(),
  end_date            timestamptz not null default (now() + interval '30 days'),
  gradient_index      int not null default 0,
  type                poster_type not null default 'digital',
  created_by_user_id  text references company_users (id) on delete set null,
  image_url           text default '',
  invoice_id          text default '',
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);
create index if not exists campaigns_company_idx on campaigns (company_id);
create index if not exists campaigns_user_idx on campaigns (created_by_user_id);

-- -----------------------------------------------------------------------------
-- 6. Preuves
-- -----------------------------------------------------------------------------
create table if not exists proofs (
  id            text primary key,
  poster_id     text references posters (id) on delete cascade,
  poster_title  text default '',
  member_id     text not null references members (id) on delete cascade,
  member_name   text default '',
  kind          proof_kind not null default 'digital',
  submitted_at  timestamptz not null default now(),
  views         int not null default 0,
  network       text default 'WhatsApp',
  capture_name  text default '',
  capture_url   text default '',
  storage_path  text default '',
  status        proof_status not null default 'pending',
  gain          numeric(12,2) not null default 0,
  note          text default '',
  geo_tag       text default '',
  hash          text default '',
  created_at    timestamptz not null default now()
);
create index if not exists proofs_member_idx on proofs (member_id, submitted_at desc);
create index if not exists proofs_status_idx on proofs (status);
-- Anti-doublon : une seule preuve numérique par membre / affiche / jour.
create unique index if not exists proofs_unique_daily
  on proofs (member_id, poster_id, kind, (timezone('Africa/Porto-Novo', submitted_at)::date))
  where kind = 'digital';

-- -----------------------------------------------------------------------------
-- 7. Portefeuille, retraits, mouvements
-- -----------------------------------------------------------------------------
create table if not exists withdrawals (
  id            text primary key,
  member_id     text not null references members (id) on delete cascade,
  member_name   text default '',
  network       payout_network not null default 'mtn',
  account       text not null,
  amount        numeric(12,2) not null check (amount > 0),
  fee           numeric(12,2) not null default 0,
  requested_at  timestamptz not null default now(),
  status        withdrawal_status not null default 'pending',
  processed_at  timestamptz,
  note          text default ''
);
create index if not exists withdrawals_status_idx on withdrawals (status);

create table if not exists transactions (
  id          text primary key,
  label       text not null,
  amount      numeric(12,2) not null,
  type        wallet_tx_type not null,
  date        timestamptz not null default now(),
  status      tx_status not null default 'completed',
  reference   text default '',
  method      payout_network,
  owner       text not null,
  created_at  timestamptz not null default now()
);
create index if not exists transactions_owner_idx on transactions (owner, date desc);

-- -----------------------------------------------------------------------------
-- 8. Avis
-- -----------------------------------------------------------------------------
create table if not exists reviews (
  id              text primary key,
  target_id       text not null,
  target          review_target not null,
  author_id       text not null,
  author_name     text default '',
  rating          numeric(3,2) not null check (rating >= 1 and rating <= 5),
  created_at      timestamptz not null default now(),
  comment         text default '',
  is_from_company boolean not null default false,
  unique (target_id, author_id)
);
create index if not exists reviews_target_idx on reviews (target_id);

-- -----------------------------------------------------------------------------
-- 9. Factures (multi-utilisateurs)
-- -----------------------------------------------------------------------------
create table if not exists invoices (
  number        text primary key,
  company_id    text not null references companies (id) on delete cascade,
  company_name  text default '',
  user_id       text references company_users (id) on delete set null,
  user_name     text default '',
  user_role     text default '',
  period_start  timestamptz not null,
  period_end    timestamptz not null,
  issued_at     timestamptz not null default now(),
  lines         jsonb not null default '[]'::jsonb,
  subtotal      numeric(12,2) not null default 0,
  tax_rate      numeric(5,4) not null default 0,
  total         numeric(12,2) not null default 0,
  paid          numeric(12,2) not null default 0,
  status        invoice_status not null default 'issued',
  notes         text default ''
);
create index if not exists invoices_company_idx on invoices (company_id, period_start desc);

-- -----------------------------------------------------------------------------
-- 10. Notifications
-- -----------------------------------------------------------------------------
create table if not exists notifications (
  id         text primary key,
  owner      text not null,
  title      text not null,
  body       text default '',
  kind       text default 'system',
  read       boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists notifications_owner_idx on notifications (owner, created_at desc);

-- -----------------------------------------------------------------------------
-- 11. Paramètres plateforme (ligne unique id = 1)
-- -----------------------------------------------------------------------------
create table if not exists platform_settings (
  id                       int primary key default 1 check (id = 1),
  company_rate             numeric(6,2) not null default 3,
  member_rate              numeric(6,2) not null default 1.5,
  referral_rate            numeric(5,4) not null default 0.05,
  commission_rate          numeric(5,4) not null default 0.5,
  min_withdrawal           numeric(12,2) not null default 5000,
  withdrawal_fee           numeric(12,2) not null default 200,
  min_recharge             numeric(12,2) not null default 5000,
  physical_daily_rate      numeric(12,2) not null default 100,
  loyalty_bonus            numeric(12,2) not null default 500,
  loyalty_days             int not null default 30,
  max_views_per_proof      int not null default 1000,
  max_submissions_per_day  int not null default 6,
  min_views_per_proof      int not null default 10,
  announcement             text default '',
  announcement_enabled     boolean not null default true,
  maintenance              boolean not null default false,
  auto_validate_proofs     boolean not null default false,
  watermark_enabled        boolean not null default true,
  anti_fraud_enabled       boolean not null default true,
  otp_channel              text default 'SMS + WhatsApp',
  support_whatsapp         text default '+229 01 48 52 45 90',
  support_email            text default 'contact@bestservicesandhouse.site',
  countries                text[] default array['Bénin','Togo',"Côte d'Ivoire",'Burkina Faso','Niger','Sénégal','Mali','Guinée'],
  active_networks          text[] default array['mtn','moov','celtis','wave','card'],
  updated_at               timestamptz not null default now()
);

insert into platform_settings (id) values (1) on conflict (id) do nothing;

-- -----------------------------------------------------------------------------
-- 12. Triggers utilitaires
-- -----------------------------------------------------------------------------
create or replace function set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

do $$
declare t text;
begin
  foreach t in array array['members','companies','posters','campaigns','platform_settings']
  loop
    execute format('drop trigger if exists %I_updated_at on %I', t, t);
    execute format(
      'create trigger %I_updated_at before update on %I for each row execute function set_updated_at()',
      t, t);
  end loop;
end $$;

-- Création automatique de la correspondance auth.users → app_users
create or replace function handle_new_auth_user() returns trigger
language plpgsql security definer as $$
declare
  v_role text;
begin
  v_role := coalesce(new.raw_user_meta_data ->> 'role', 'member');
  insert into app_users (user_id, role, member_id, company_id)
  values (
    new.id,
    v_role,
    new.raw_user_meta_data ->> 'member_id',
    new.raw_user_meta_data ->> 'company_id'
  )
  on conflict (user_id) do update set role = excluded.role;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_auth_user();

-- -----------------------------------------------------------------------------
-- 13. Helpers RLS
-- -----------------------------------------------------------------------------
create or replace function is_admin() returns boolean
language sql stable security definer as $$
  select exists (
    select 1 from app_users where user_id = auth.uid() and role = 'admin'
  );
$$;

create or replace function current_member_id() returns text
language sql stable security definer as $$
  select m.id from members m where m.user_id = auth.uid() limit 1;
$$;

create or replace function current_company_id() returns text
language sql stable security definer as $$
  select c.id from companies c where c.user_id = auth.uid() limit 1;
$$;

create or replace function is_company_user(p_company_id text) returns boolean
language sql stable security definer as $$
  select exists (
    select 1 from company_users cu
    where cu.company_id = p_company_id
      and lower(cu.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  ) or exists (
    select 1 from companies c where c.id = p_company_id and c.user_id = auth.uid()
  );
$$;

-- -----------------------------------------------------------------------------
-- 14. Règles métier côté serveur : validation d'une preuve
-- -----------------------------------------------------------------------------
create or replace function approve_proof(p_proof_id text) returns jsonb
language plpgsql security definer as $$
declare
  v_proof   proofs;
  v_poster  posters;
  v_member  members;
  v_settings platform_settings;
  v_is_admin boolean := is_admin();
  v_gain    numeric(12,2);
  v_cost    numeric(12,2);
  v_bonus   numeric(12,2);
begin
  if not v_is_admin then
    raise exception 'Action réservée à l''éditeur (admin).';
  end if;

  select * into v_proof from proofs where id = p_proof_id for update;
  if not found then raise exception 'Preuve % introuvable', p_proof_id; end if;
  if v_proof.status = 'approved' then raise exception 'Preuve déjà validée'; end if;

  select * into v_settings from platform_settings where id = 1;

  if v_proof.kind = 'digital' then
    v_gain := v_proof.views * v_settings.member_rate;
  else
    v_gain := v_settings.physical_daily_rate;
  end if;

  update proofs
     set status = 'approved', gain = v_gain
   where id = p_proof_id;

  select * into v_member from members where id = v_proof.member_id for update;
  if found then
    update members
       set balance = balance + v_gain,
           month_earnings = month_earnings + v_gain,
           today_earnings = today_earnings + v_gain,
           approved_views = approved_views + case when v_proof.kind = 'digital' then v_proof.views else 0 end,
           pending_proofs = greatest(pending_proofs - 1, 0)
     where id = v_member.id;

    insert into transactions (id, label, amount, type, reference, owner)
    values (
      'tx_' || replace(gen_random_uuid()::text, '-', ''),
      case when v_proof.kind = 'digital'
           then 'Preuve numérique validée • ' || v_proof.views || ' vues'
           else 'Affiche physique — ' || v_proof.kind || ' validé' end,
      v_gain, 'gain',
      'ELiP-' || upper(p_proof_id), v_member.id
    );

    -- Parrainage : 5 % des gains du filleul
    if v_member.sponsor_code is not null and v_settings.referral_rate > 0 then
      v_bonus := v_gain * v_settings.referral_rate;
      update members
         set balance = balance + v_bonus, month_earnings = month_earnings + v_bonus
       where referral_code = v_member.sponsor_code;
      insert into transactions (id, label, amount, type, reference, owner)
      select 'tx_' || replace(gen_random_uuid()::text, '-', ''),
             'Bonus parrainage — ' || v_member.first_name || ' ' || v_member.last_name,
             v_bonus, 'referral', 'ELiP-REF-' || upper(p_proof_id), m.id
        from members m where m.referral_code = v_member.sponsor_code;
    end if;
  end if;

  -- Facturation entreprise
  select * into v_poster from posters where id = v_proof.poster_id for update;
  if found then
    if v_proof.kind = 'digital' then
      v_cost := v_proof.views * v_settings.company_rate;
    else
      v_cost := v_settings.physical_daily_rate * v_settings.company_rate;
    end if;

    update posters
       set spent = spent + v_cost,
           views = views + case when v_proof.kind = 'digital' then v_proof.views else 1 end
     where id = v_poster.id;

    update companies c
       set spent = c.spent + v_cost,
           total_views = c.total_views + case when v_proof.kind = 'digital' then v_proof.views else 1 end,
           balance = greatest(c.balance - v_cost, 0),
           updated_at = now()
     where c.id = v_poster.company_id;

    update campaigns cp
       set spent = (select spent from posters where id = cp.poster_id),
           views = (select views from posters where id = cp.poster_id)
     where cp.poster_id = v_poster.id;
  end if;

  return jsonb_build_object(
    'proof_id', p_proof_id,
    'gain_member', v_gain,
    'cost_company', coalesce(v_cost, 0),
    'status', 'approved'
  );
end $$;

-- Rejet d'une preuve
create or replace function reject_proof(p_proof_id text, p_note text default 'Capture non conforme')
returns void language plpgsql security definer as $$
begin
  if not is_admin() then raise exception 'Action réservée à l''éditeur (admin).'; end if;
  update proofs set status = 'rejected', gain = 0, note = p_note where id = p_proof_id;
  update members m set pending_proofs = greatest(m.pending_proofs - 1, 0)
    where m.id = (select member_id from proofs where id = p_proof_id);
end $$;

-- Demande de retrait (contrôle du quota et du solde)
create or replace function request_withdrawal(
  p_network payout_network,
  p_account text,
  p_amount numeric
) returns text language plpgsql security definer as $$
declare
  v_member members;
  v_settings platform_settings;
  v_id text := 'w_' || replace(gen_random_uuid()::text, '-', '');
begin
  select * into v_member from members where user_id = auth.uid() for update;
  if not found then raise exception 'Membre introuvable pour cet utilisateur.'; end if;
  select * into v_settings from platform_settings where id = 1;

  if p_amount < v_settings.min_withdrawal then
    raise exception 'Quota minimal de retrait : % FCFA', v_settings.min_withdrawal;
  end if;
  if p_amount > v_member.balance then
    raise exception 'Solde insuffisant.';
  end if;

  insert into withdrawals (id, member_id, member_name, network, account, amount, fee)
  values (v_id, v_member.id, v_member.first_name || ' ' || v_member.last_name,
          p_network, p_account, p_amount, v_settings.withdrawal_fee);

  update members set balance = balance - p_amount where id = v_member.id;

  insert into transactions (id, label, amount, type, reference, method, owner)
  values ('tx_' || replace(gen_random_uuid()::text, '-', ''),
          'Retrait ' || p_network, -p_amount, 'withdrawal', 'ELiP-WDR-' || upper(v_id),
          p_network, v_member.id);

  return v_id;
end $$;

-- -----------------------------------------------------------------------------
-- 15. Row Level Security
-- -----------------------------------------------------------------------------
alter table app_users          enable row level security;
alter table members            enable row level security;
alter table companies          enable row level security;
alter table company_users      enable row level security;
alter table posters            enable row level security;
alter table campaigns          enable row level security;
alter table proofs             enable row level security;
alter table withdrawals        enable row level security;
alter table transactions       enable row level security;
alter table reviews            enable row level security;
alter table invoices           enable row level security;
alter table notifications      enable row level security;
alter table platform_settings  enable row level security;

-- app_users : chacun voit sa ligne, l'admin voit tout
drop policy if exists app_users_self on app_users;
create policy app_users_self on app_users
  for select using (user_id = auth.uid() or is_admin());

-- members
drop policy if exists members_select on members;
create policy members_select on members
  for select using (
    user_id = auth.uid() or is_admin()
    or id in (select member_id from app_users where user_id = auth.uid())
  );
drop policy if exists members_update_self on members;
create policy members_update_self on members
  for update using (user_id = auth.uid() or is_admin());
drop policy if exists members_insert on members;
create policy members_insert on members
  for insert with check (auth.uid() is not null);

-- companies
drop policy if exists companies_select on companies;
create policy companies_select on companies
  for select using (
    user_id = auth.uid() or is_admin()
    or exists (select 1 from company_users cu
               where cu.company_id = companies.id
                 and lower(cu.email) = lower(coalesce(auth.jwt() ->> 'email','')))
  );
drop policy if exists companies_write on companies;
create policy companies_write on companies
  for all using (user_id = auth.uid() or is_admin())
  with check (user_id = auth.uid() or is_admin());

-- company_users
drop policy if exists company_users_policy on company_users;
create policy company_users_policy on company_users
  for all using (is_admin() or is_company_user(company_id))
  with check (is_admin() or is_company_user(company_id));

-- posters : lecture publique des affiches publiées, écriture entreprise/admin
drop policy if exists posters_select on posters;
create policy posters_select on posters
  for select using (
    status in ('published','approved') or is_admin() or is_company_user(company_id)
  );
drop policy if exists posters_write on posters;
create policy posters_write on posters
  for all using (is_admin() or is_company_user(company_id))
  with check (is_admin() or is_company_user(company_id));

-- campaigns
drop policy if exists campaigns_policy on campaigns;
create policy campaigns_policy on campaigns
  for all using (is_admin() or is_company_user(company_id))
  with check (is_admin() or is_company_user(company_id));

-- proofs : le membre voit et crée ses preuves, l'admin gère tout
drop policy if exists proofs_member on proofs;
create policy proofs_member on proofs
  for select using (member_id = current_member_id() or is_admin());
drop policy if exists proofs_insert on proofs;
create policy proofs_insert on proofs
  for insert with check (member_id = current_member_id() or is_admin());
drop policy if exists proofs_admin_update on proofs;
create policy proofs_admin_update on proofs
  for update using (is_admin());

-- withdrawals / transactions / notifications
drop policy if exists withdrawals_policy on withdrawals;
create policy withdrawals_policy on withdrawals
  for all using (member_id = current_member_id() or is_admin())
  with check (member_id = current_member_id() or is_admin());

drop policy if exists transactions_policy on transactions;
create policy transactions_policy on transactions
  for select using (
    owner = current_member_id() or owner = current_company_id() or is_admin()
  );
drop policy if exists transactions_insert on transactions;
create policy transactions_insert on transactions
  for insert with check (auth.uid() is not null);

drop policy if exists notifications_policy on notifications;
create policy notifications_policy on notifications
  for all using (
    owner = current_member_id() or owner = current_company_id()
    or owner = auth.uid()::text or is_admin()
  )
  with check (auth.uid() is not null);

-- reviews : lecture publique, un avis par auteur et par cible
drop policy if exists reviews_select on reviews;
create policy reviews_select on reviews for select using (true);
drop policy if exists reviews_insert on reviews;
create policy reviews_insert on reviews
  for insert with check (auth.uid() is not null);

-- invoices : entreprise concernée + admin
drop policy if exists invoices_policy on invoices;
create policy invoices_policy on invoices
  for all using (is_admin() or is_company_user(company_id))
  with check (is_admin() or is_company_user(company_id));

-- platform_settings : lecture publique, écriture admin
drop policy if exists settings_select on platform_settings;
create policy settings_select on platform_settings for select using (true);
drop policy if exists settings_write on platform_settings;
create policy settings_write on platform_settings
  for update using (is_admin()) with check (is_admin());

-- -----------------------------------------------------------------------------
-- 16. Storage (buckets + politiques)
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('proofs',  'proofs',  true,  8388608, array['image/jpeg','image/png','image/webp']),
  ('avatars', 'avatars', true,  5242880, array['image/jpeg','image/png','image/webp']),
  ('posters', 'posters', true,  8388608, array['image/jpeg','image/png','image/webp','application/pdf','video/mp4']),
  ('kyc',     'kyc',     false, 8388608, array['image/jpeg','image/png','application/pdf'])
on conflict (id) do nothing;

-- Lecture publique des médias publics
drop policy if exists storage_public_read on storage.objects;
create policy storage_public_read on storage.objects
  for select using (bucket_id in ('proofs','avatars','posters'));

-- Envoi authentifié, dossier = identifiant du propriétaire
drop policy if exists storage_authenticated_insert on storage.objects;
create policy storage_authenticated_insert on storage.objects
  for insert with check (
    auth.uid() is not null
    and bucket_id in ('proofs','avatars','posters','kyc')
  );

-- Suppression : propriétaire du dossier ou admin
drop policy if exists storage_owner_delete on storage.objects;
create policy storage_owner_delete on storage.objects
  for delete using (
    is_admin() or owner = auth.uid() or (storage.foldername(name))[2] = auth.uid()::text
  );

-- KYC : lecture réservée à l'admin (bucket privé)
drop policy if exists storage_kyc_read on storage.objects;
create policy storage_kyc_read on storage.objects
  for select using (bucket_id = 'kyc' and is_admin());

-- -----------------------------------------------------------------------------
-- 17. Realtime (notifications, preuves, retraits)
-- -----------------------------------------------------------------------------
do $$ begin
  alter publication supabase_realtime add table notifications;
exception when duplicate_object then null; end $$;

do $$ begin
  alter publication supabase_realtime add table proofs;
exception when duplicate_object then null; end $$;

do $$ begin
  alter publication supabase_realtime add table withdrawals;
exception when duplicate_object then null; end $$;

-- =============================================================================
--  Fin de la migration 0001 — EliP / BSH
-- =============================================================================

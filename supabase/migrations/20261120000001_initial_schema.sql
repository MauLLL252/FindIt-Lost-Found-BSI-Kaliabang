-- FindIt — Lost & Found BSI Kaliabang
-- Initial Schema Migration
-- Source: docs/02_DATABASE_SUPABASE.md

create extension if not exists pgcrypto;

-- Enums
do $$ begin
  create type public.app_role as enum ('user', 'admin');
exception
  when duplicate_object then null;
end $$;

do $$ begin
  create type public.report_type as enum ('lost', 'found');
exception
  when duplicate_object then null;
end $$;

do $$ begin
  create type public.report_status as enum
    ('pending', 'active', 'matched', 'completed', 'rejected', 'closed');
exception
  when duplicate_object then null;
end $$;

do $$ begin
  create type public.claim_status as enum
    ('pending', 'approved', 'rejected', 'completed');
exception
  when duplicate_object then null;
end $$;

do $$ begin
  create type public.redemption_status as enum
    ('pending', 'fulfilled', 'cancelled');
exception
  when duplicate_object then null;
end $$;

-- 1. Profiles Table
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  nim text unique,
  email text,
  avatar_url text,
  role public.app_role not null default 'user',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2. Categories Table
create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  icon_name text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- 3. Reports Table
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  report_code text unique,
  user_id uuid not null references public.profiles(id),
  report_type public.report_type not null,
  item_name text not null,
  category_id uuid references public.categories(id),
  description text not null,
  location text not null,
  incident_at timestamptz not null,
  status public.report_status not null default 'pending',
  admin_note text,
  verified_by uuid references public.profiles(id),
  verified_at timestamptz,
  search_started_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 4. Report Images Table
create table if not exists public.report_images (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id) on delete cascade,
  storage_path text not null,
  is_primary boolean not null default false,
  created_at timestamptz not null default now()
);

-- 5. Report Updates (Timeline History)
create table if not exists public.report_updates (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id) on delete cascade,
  old_status text,
  new_status text not null,
  note text,
  changed_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

-- 6. Claims Table
create table if not exists public.claims (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id),
  claimant_id uuid not null references public.profiles(id),
  proof_description text not null,
  proof_storage_path text,
  status public.claim_status not null default 'pending',
  admin_note text,
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (report_id, claimant_id)
);

-- 7. Handover Records Table
create table if not exists public.handover_records (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id),
  claim_id uuid not null unique references public.claims(id),
  finder_id uuid not null references public.profiles(id),
  owner_id uuid not null references public.profiles(id),
  admin_id uuid not null references public.profiles(id),
  handover_at timestamptz not null default now(),
  confirmation_note text,
  created_at timestamptz not null default now()
);

-- 8. User Points Table
create table if not exists public.user_points (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  balance integer not null default 0 check (balance >= 0),
  lifetime_earned integer not null default 0 check (lifetime_earned >= 0),
  updated_at timestamptz not null default now()
);

-- 9. Rewards Catalog Table
create table if not exists public.rewards (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  image_path text,
  points_cost integer not null check (points_cost > 0),
  stock integer not null default 0 check (stock >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 10. Reward Redemptions Table
create table if not exists public.reward_redemptions (
  id uuid primary key default gen_random_uuid(),
  redemption_code text unique not null,
  user_id uuid not null references public.profiles(id),
  reward_id uuid not null references public.rewards(id),
  points_spent integer not null check (points_spent > 0),
  status public.redemption_status not null default 'pending',
  processed_by uuid references public.profiles(id),
  processed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 11. Point Transactions Table
create table if not exists public.point_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id),
  report_id uuid references public.reports(id),
  redemption_id uuid references public.reward_redemptions(id),
  transaction_type text not null check (transaction_type in
    ('earn_report_verified', 'earn_returned', 'redeem', 'refund')),
  points integer not null check (points <> 0),
  description text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create unique index if not exists one_report_verified_reward
on public.point_transactions(user_id, report_id, transaction_type)
where transaction_type = 'earn_report_verified';

create unique index if not exists one_report_returned_reward
on public.point_transactions(user_id, report_id, transaction_type)
where transaction_type = 'earn_returned';

-- 12. Notifications Table
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  body text not null,
  type text not null,
  related_report_id uuid references public.reports(id),
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

-- Indexes for performance
create index if not exists reports_public_browse_idx
  on public.reports(status, report_type, created_at desc);
create index if not exists reports_user_idx
  on public.reports(user_id, created_at desc);
create index if not exists claims_report_idx
  on public.claims(report_id, status);
create index if not exists notifications_user_idx
  on public.notifications(user_id, created_at desc);
create index if not exists leaderboard_points_idx
  on public.user_points(balance desc);

-- 13. Automatic Profile & Points Creation Trigger
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, email, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', 'Pengguna'),
    new.email,
    'user'
  )
  on conflict (id) do nothing;

  insert into public.user_points (user_id, balance, lifetime_earned)
  values (new.id, 0, 0)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

-- 14. Seed Master Categories
insert into public.categories (name, icon_name) values
('Elektronik', 'devices'),
('Dokumen & Kartu', 'badge'),
('Aksesori', 'watch'),
('Pakaian', 'checkroom'),
('Tas', 'backpack'),
('Alat Tulis', 'edit'),
('Kunci', 'key'),
('Lainnya', 'category')
on conflict (name) do nothing;

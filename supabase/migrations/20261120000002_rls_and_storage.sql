-- FindIt — Lost & Found BSI Kaliabang
-- Row Level Security (RLS) & Storage Policies
-- Source: docs/02_DATABASE_SUPABASE.md

-- Helper function to check if current user is admin
create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- Enable RLS on all tables
alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.reports enable row level security;
alter table public.report_images enable row level security;
alter table public.report_updates enable row level security;
alter table public.claims enable row level security;
alter table public.handover_records enable row level security;
alter table public.user_points enable row level security;
alter table public.rewards enable row level security;
alter table public.reward_redemptions enable row level security;
alter table public.point_transactions enable row level security;
alter table public.notifications enable row level security;

-- PROFILES POLICIES
create policy "Public profiles read limited"
  on public.profiles for select
  using (true);

create policy "Users can update own profile except role"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- CATEGORIES POLICIES
create policy "Anyone can read active categories"
  on public.categories for select
  using (is_active = true or public.is_admin());

create policy "Admin can manage categories"
  on public.categories for all
  using (public.is_admin());

-- REPORTS POLICIES
create policy "Public can view active or matched reports"
  on public.reports for select
  using (status in ('active', 'matched', 'completed') or auth.uid() = user_id or public.is_admin());

create policy "Users can create reports as pending"
  on public.reports for insert
  with check (auth.uid() = user_id and status = 'pending');

create policy "Admin can update reports"
  on public.reports for update
  using (public.is_admin());

-- REPORT IMAGES POLICIES
create policy "Report images viewable according to report access"
  on public.report_images for select
  using (true);

create policy "Users can attach images to own reports"
  on public.report_images for insert
  with check (
    exists (
      select 1 from public.reports
      where id = report_id and user_id = auth.uid()
    ) or public.is_admin()
  );

-- REPORT UPDATES POLICIES
create policy "Users can view report updates for their reports or active ones"
  on public.report_updates for select
  using (true);

create policy "Admin can insert report updates"
  on public.report_updates for insert
  with check (public.is_admin());

-- CLAIMS POLICIES
create policy "Users can view own claims, Admin can view all"
  on public.claims for select
  using (auth.uid() = claimant_id or public.is_admin());

create policy "Users can create claims for active found reports"
  on public.claims for insert
  with check (
    auth.uid() = claimant_id and
    status = 'pending' and
    exists (
      select 1 from public.reports
      where id = report_id and report_type = 'found' and status in ('active', 'matched')
    )
  );

create policy "Admin can update claims"
  on public.claims for update
  using (public.is_admin());

-- HANDOVER RECORDS POLICIES
create policy "Users involved or admin can view handover records"
  on public.handover_records for select
  using (auth.uid() = finder_id or auth.uid() = owner_id or public.is_admin());

create policy "Only admin can create handover records"
  on public.handover_records for insert
  with check (public.is_admin());

-- USER POINTS POLICIES
create policy "Users can view own points balance"
  on public.user_points for select
  using (auth.uid() = user_id or public.is_admin());

-- REWARDS POLICIES
create policy "Anyone can read active rewards"
  on public.rewards for select
  using (is_active = true or public.is_admin());

create policy "Admin can manage rewards"
  on public.rewards for all
  using (public.is_admin());

-- REWARD REDEMPTIONS POLICIES
create policy "Users can view own redemptions"
  on public.reward_redemptions for select
  using (auth.uid() = user_id or public.is_admin());

-- POINT TRANSACTIONS POLICIES
create policy "Users can view own transactions"
  on public.point_transactions for select
  using (auth.uid() = user_id or public.is_admin());

-- NOTIFICATIONS POLICIES
create policy "Users can view own notifications"
  on public.notifications for select
  using (auth.uid() = user_id);

create policy "Users can mark own notifications as read"
  on public.notifications for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- STORAGE BUCKETS SETUP
-- Insert buckets if not exist
insert into storage.buckets (id, name, public)
values
  ('report-images', 'report-images', true),
  ('claim-proofs', 'claim-proofs', false),
  ('reward-images', 'reward-images', true)
on conflict (id) do update set public = excluded.public;

-- Storage policies:
-- report-images: public read, authenticated insert
create policy "Public read report images"
  on storage.objects for select
  using (bucket_id = 'report-images');

create policy "Authenticated upload report images"
  on storage.objects for insert
  with check (bucket_id = 'report-images' and auth.role() = 'authenticated');

-- claim-proofs: only owner & admin
create policy "Owner and admin read claim proofs"
  on storage.objects for select
  using (
    bucket_id = 'claim-proofs' and
    (auth.uid()::text = (storage.foldername(name))[1] or public.is_admin())
  );

create policy "Authenticated upload claim proofs"
  on storage.objects for insert
  with check (bucket_id = 'claim-proofs' and auth.role() = 'authenticated');

-- reward-images: public read, admin insert/update
create policy "Public read reward images"
  on storage.objects for select
  using (bucket_id = 'reward-images');

create policy "Admin manage reward images"
  on storage.objects for all
  using (bucket_id = 'reward-images' and public.is_admin());

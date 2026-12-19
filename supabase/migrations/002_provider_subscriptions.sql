-- PakSoft Educators Web: provider operations, school applications and subscriptions.
-- This migration does NOT create a live owner account or deploy a backend.
-- Provision platform_admins only from a trusted server / SQL operator session.
-- Never expose Supabase service_role credentials in browser code.

alter table public.schools
  add column if not exists contact_email text,
  add column if not exists contact_phone text,
  add column if not exists city text,
  add column if not exists lifetime_free boolean not null default false,
  add column if not exists billing_status text not null default 'pending'
    check (billing_status in ('pending','active','past_due','suspended','cancelled'));

-- Public visitors can request a school setup. This is an application only:
-- it never creates a school admin account or activates a subscription automatically.
create table if not exists public.school_applications (
  id uuid primary key default gen_random_uuid(),
  school_name text not null check (char_length(trim(school_name)) between 2 and 120),
  city text not null check (char_length(trim(city)) between 2 and 100),
  contact_person text not null check (char_length(trim(contact_person)) between 2 and 100),
  contact_email text not null check (char_length(trim(contact_email)) <= 254),
  contact_phone text not null check (char_length(trim(contact_phone)) between 7 and 30),
  requested_slug text check (requested_slug is null or requested_slug ~ '^[a-z0-9][a-z0-9-]{1,62}[a-z0-9]$'),
  notes text check (notes is null or char_length(notes) <= 2000),
  status text not null default 'new' check (status in ('new','contacted','approved','rejected')),
  owner_notes text,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);

alter table public.school_applications enable row level security;
create policy "public can submit school applications"
  on public.school_applications for insert to anon, authenticated
  with check (status = 'new' and owner_notes is null and reviewed_at is null);
create policy "platform owners view applications"
  on public.school_applications for select to authenticated
  using (public.is_platform_admin());
create policy "platform owners update applications"
  on public.school_applications for update to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());
create policy "platform owners delete applications"
  on public.school_applications for delete to authenticated
  using (public.is_platform_admin());

-- One current or historical subscription record per school; only provider owners
-- can read/change billing records. Payment evidence must be reviewed by a human.
create table if not exists public.school_subscriptions (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  plan_code text not null check (plan_code in ('monthly','yearly','custom','lifetime_free')),
  amount_pkr integer not null default 0 check (amount_pkr >= 0),
  starts_at timestamptz,
  ends_at timestamptz,
  status text not null default 'pending' check (status in ('pending','awaiting_payment','active','rejected','expired','cancelled')),
  payment_method text check (payment_method in ('bank_transfer','easypaisa','jazzcash','cash','other')),
  transaction_reference text,
  payment_proof_path text,
  approved_by uuid references auth.users(id) on delete set null,
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  check (ends_at is null or starts_at is null or ends_at > starts_at)
);
create index if not exists school_subscriptions_school_idx
  on public.school_subscriptions(school_id,created_at desc);
alter table public.school_subscriptions enable row level security;
create policy "platform owners manage subscriptions"
  on public.school_subscriptions for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

-- Editable default prices. Owner-only; changing these does not silently alter
-- already-approved historical subscription amounts.
create table if not exists public.platform_settings (
  setting_key text primary key,
  setting_value jsonb not null,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);
alter table public.platform_settings enable row level security;
create policy "platform owners manage settings"
  on public.platform_settings for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

insert into public.platform_settings(setting_key,setting_value)
values
  ('brand', '{"name":"PakSoft Educators Web","provider":"PakSoft"}'::jsonb),
  ('subscription_prices', '{"monthly_pkr":1000,"yearly_pkr":12000}'::jsonb),
  ('aps_oghi_policy', '{"lifetime_free":true,"billing_exempt":true}'::jsonb)
on conflict (setting_key) do nothing;

-- Minimal owner-visible audit trail. Writes should be made by trusted server
-- functions/service-role only; browser clients receive read-only access for owners.
create table if not exists public.platform_audit_log (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  target_type text not null,
  target_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
alter table public.platform_audit_log enable row level security;
create policy "platform owners read audit log"
  on public.platform_audit_log for select to authenticated
  using (public.is_platform_admin());

-- IMPORTANT: APS Oghi is marked lifetime-free only after the owner verifies
-- the existing school record/slug and confirms it is the correct tenant.
-- Do not auto-create a duplicate APS record or overwrite existing school data.

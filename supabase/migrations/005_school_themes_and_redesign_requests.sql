-- PakSoft Educators: school website themes and paid redesign workflow.
-- Theme changes are separate from school academic/business data. Applying a theme
-- updates only school_site_settings.theme_key and never rewrites school records.

create table if not exists public.school_site_settings (
  school_id uuid primary key references public.schools(id) on delete cascade,
  theme_key text not null default 'modern-blue',
  palette jsonb not null default '{"primary":"#1557b0","secondary":"#eaf2ff","background":"#ffffff"}'::jsonb,
  background_style text not null default 'soft-gradient'
    check (background_style in ('solid','soft-gradient','image')),
  background_image_path text,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null,
  constraint school_site_settings_theme_check check (
    theme_key in ('modern-blue','green-education','navy-gold','kids-friendly','classic-professional')
  )
);
alter table public.school_site_settings enable row level security;

create policy "public can read enabled school website theme"
on public.school_site_settings for select to anon, authenticated
using (
  exists (select 1 from public.schools s where s.id = school_id and s.website_enabled)
  or public.has_school_role(school_id,array['school_admin','teacher'])
  or public.is_platform_admin()
);

create policy "school admins update website appearance"
on public.school_site_settings for update to authenticated
using (public.has_school_role(school_id,array['school_admin']) or public.is_platform_admin())
with check (public.has_school_role(school_id,array['school_admin']) or public.is_platform_admin());

create policy "platform owners create website appearance settings"
on public.school_site_settings for insert to authenticated
with check (public.is_platform_admin());

create table if not exists public.school_theme_change_requests (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  requested_by uuid not null references auth.users(id) on delete restrict,
  current_theme_key text not null
    check (current_theme_key in ('modern-blue','green-education','navy-gold','kids-friendly','classic-professional')),
  requested_theme_key text not null
    check (requested_theme_key in ('modern-blue','green-education','navy-gold','kids-friendly','classic-professional')),
  status text not null default 'requested'
    check (status in ('requested','quoted','awaiting_payment','payment_submitted','approved','rejected','completed','cancelled')),
  quoted_amount_pkr integer check (quoted_amount_pkr is null or quoted_amount_pkr >= 0),
  payment_method text check (payment_method in ('bank_transfer','easypaisa','jazzcash','cash','other')),
  transaction_reference text,
  payment_proof_path text,
  owner_note text,
  requested_at timestamptz not null default now(),
  reviewed_at timestamptz,
  completed_at timestamptz,
  check (current_theme_key <> requested_theme_key)
);
create index if not exists school_theme_requests_school_idx
on public.school_theme_change_requests(school_id,requested_at desc);

alter table public.school_theme_change_requests enable row level security;

create policy "school admins submit redesign requests"
on public.school_theme_change_requests for insert to authenticated
with check (
  requested_by = auth.uid()
  and public.has_school_role(school_id,array['school_admin'])
  and status = 'requested'
  and quoted_amount_pkr is null
  and reviewed_at is null
  and completed_at is null
  and owner_note is null
);

create policy "school admins view their redesign requests"
on public.school_theme_change_requests for select to authenticated
using (
  public.has_school_role(school_id,array['school_admin'])
  or public.is_platform_admin()
);

create policy "platform owners manage redesign requests"
on public.school_theme_change_requests for update to authenticated
using (public.is_platform_admin())
with check (public.is_platform_admin());

-- Payment proof is private. Objects must be stored under <school_uuid>/<random-name>.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('school-theme-payment-proofs','school-theme-payment-proofs',false,5242880,
        array['image/jpeg','image/png','image/webp','application/pdf'])
on conflict (id) do nothing;

create policy "school admins upload own theme payment proof"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'school-theme-payment-proofs'
  and public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin'])
);

create policy "school admins and provider owner read theme payment proof"
on storage.objects for select to authenticated
using (
  bucket_id = 'school-theme-payment-proofs'
  and (
    public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin'])
    or public.is_platform_admin()
  )
);

-- IMPORTANT: browser clients cannot approve payments or apply a paid redesign.
-- A trusted server-side function must verify payment, create an audit entry,
-- take/verify a backup, then update only school_site_settings.theme_key.

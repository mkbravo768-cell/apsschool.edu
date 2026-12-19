-- PakSoft School Platform: tenant-isolated school social feed
-- Apply in Supabase SQL editor after enabling Supabase Auth.
-- Never expose the service_role key in browser code.

create extension if not exists pgcrypto;

create table if not exists public.schools (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 2 and 120),
  slug text not null unique check (slug ~ '^[a-z0-9][a-z0-9-]{1,62}[a-z0-9]$'),
  logo_path text,
  website_enabled boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.school_memberships (
  school_id uuid not null references public.schools(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('school_admin','teacher')),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  primary key (school_id,user_id)
);

create table if not exists public.platform_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.school_posts (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  author_id uuid not null references auth.users(id) on delete restrict,
  body text not null check (char_length(trim(body)) between 1 and 5000),
  constraint school_posts_id_school_id_unique unique (id,school_id),
  image_path text,
  status text not null default 'published' check (status in ('draft','published','hidden')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists school_posts_feed_idx
  on public.school_posts(school_id,status,created_at desc);

create table if not exists public.school_post_comments (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  post_id uuid not null,
  author_id uuid not null references auth.users(id) on delete restrict,
  body text not null check (char_length(trim(body)) between 1 and 1000),
  status text not null default 'visible' check (status in ('visible','hidden')),
  created_at timestamptz not null default now(),
  constraint comments_post_school_fk foreign key (post_id,school_id)
    references public.school_posts(id,school_id) on delete cascade
);

create index if not exists school_comments_post_idx
  on public.school_post_comments(post_id,created_at);

create table if not exists public.school_post_likes (
  school_id uuid not null references public.schools(id) on delete cascade,
  post_id uuid not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id,user_id),
  constraint likes_post_school_fk foreign key (post_id,school_id)
    references public.school_posts(id,school_id) on delete cascade
);

create or replace function public.is_school_member(target_school uuid)
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.school_memberships m
    where m.school_id = target_school and m.user_id = auth.uid() and m.active
  );
$$;

create or replace function public.has_school_role(target_school uuid, allowed_roles text[])
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.school_memberships m
    where m.school_id = target_school and m.user_id = auth.uid()
      and m.active and m.role = any(allowed_roles)
  );
$$;

create or replace function public.is_platform_admin()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (select 1 from public.platform_admins a where a.user_id = auth.uid());
$$;

revoke all on function public.is_school_member(uuid) from public;
revoke all on function public.has_school_role(uuid,text[]) from public;
revoke all on function public.is_platform_admin() from public;
grant execute on function public.is_school_member(uuid) to authenticated;
grant execute on function public.has_school_role(uuid,text[]) to authenticated;
grant execute on function public.is_platform_admin() to authenticated;

alter table public.schools enable row level security;
alter table public.school_memberships enable row level security;
alter table public.platform_admins enable row level security;
alter table public.school_posts enable row level security;
alter table public.school_post_comments enable row level security;
alter table public.school_post_likes enable row level security;

-- Public websites can show only enabled schools; private membership rows are never public.
create policy "public can view enabled schools" on public.schools
for select to anon, authenticated using (website_enabled = true or public.is_platform_admin());

create policy "school admins and platform admins update school profile" on public.schools
for update to authenticated
using (public.has_school_role(id,array['school_admin']) or public.is_platform_admin())
with check (public.has_school_role(id,array['school_admin']) or public.is_platform_admin());

create policy "members view own school memberships" on public.school_memberships
for select to authenticated
using (user_id = auth.uid() or public.has_school_role(school_id,array['school_admin']) or public.is_platform_admin());

create policy "platform admins manage memberships" on public.school_memberships
for all to authenticated
using (public.is_platform_admin())
with check (public.is_platform_admin());

-- A school admin may manage teacher memberships only within their own school.
-- School-admin membership creation and role elevation remain server/platform-admin only.
create policy "school admins manage teacher memberships" on public.school_memberships
for all to authenticated
using (
  public.has_school_role(school_id,array['school_admin'])
  and role = 'teacher'
)
with check (
  public.has_school_role(school_id,array['school_admin'])
  and role = 'teacher'
);

create policy "platform admins view themselves" on public.platform_admins
for select to authenticated using (user_id = auth.uid());

create policy "published posts are public" on public.school_posts
for select to anon, authenticated
using (
  status = 'published'
  and exists (select 1 from public.schools s where s.id = school_id and s.website_enabled)
  or public.is_platform_admin()
  or public.is_school_member(school_id)
);

create policy "school staff create posts" on public.school_posts
for insert to authenticated
with check (
  author_id = auth.uid()
  and public.has_school_role(school_id,array['school_admin','teacher'])
);

create policy "authors and school admins update posts" on public.school_posts
for update to authenticated
using (
  (author_id = auth.uid() and public.has_school_role(school_id,array['school_admin','teacher']))
  or public.has_school_role(school_id,array['school_admin'])
  or public.is_platform_admin()
)
with check (
  public.has_school_role(school_id,array['school_admin','teacher'])
  or public.is_platform_admin()
);

create policy "school admins and authors delete posts" on public.school_posts
for delete to authenticated
using (
  (author_id = auth.uid() and public.has_school_role(school_id,array['school_admin','teacher']))
  or public.has_school_role(school_id,array['school_admin'])
  or public.is_platform_admin()
);

create policy "visible comments are public" on public.school_post_comments
for select to anon, authenticated
using (
  status = 'visible'
  and exists (select 1 from public.schools s where s.id = school_id and s.website_enabled)
  or public.is_school_member(school_id)
  or public.is_platform_admin()
);

create policy "members comment on posts" on public.school_post_comments
for insert to authenticated
with check (
  author_id = auth.uid()
  and public.is_school_member(school_id)
  and exists (select 1 from public.school_posts p where p.id = post_id and p.school_id = school_id and p.status = 'published')
);

create policy "comment authors and school admins moderate" on public.school_post_comments
for update to authenticated
using (
  author_id = auth.uid()
  or public.has_school_role(school_id,array['school_admin'])
  or public.is_platform_admin()
)
with check (
  author_id = auth.uid()
  or public.has_school_role(school_id,array['school_admin'])
  or public.is_platform_admin()
);

create policy "comment authors and school admins delete" on public.school_post_comments
for delete to authenticated
using (
  author_id = auth.uid()
  or public.has_school_role(school_id,array['school_admin'])
  or public.is_platform_admin()
);

create policy "likes visible on public posts" on public.school_post_likes
for select to anon, authenticated
using (
  exists (select 1 from public.school_posts p where p.id = post_id and p.school_id = school_id and p.status = 'published')
  or public.is_school_member(school_id)
  or public.is_platform_admin()
);

create policy "members like published posts" on public.school_post_likes
for insert to authenticated
with check (
  user_id = auth.uid()
  and public.is_school_member(school_id)
  and exists (select 1 from public.school_posts p where p.id = post_id and p.school_id = school_id and p.status = 'published')
);

create policy "users remove own likes" on public.school_post_likes
for delete to authenticated using (user_id = auth.uid() or public.is_platform_admin());

-- Private image bucket. Store objects under: <school_uuid>/<random-file-name>.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('school-post-images','school-post-images',false,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

create policy "school members read their own school post images"
on storage.objects for select to authenticated
using (
  bucket_id = 'school-post-images'
  and public.is_school_member(((storage.foldername(name))[1])::uuid)
);

create policy "school staff upload their own school post images"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'school-post-images'
  and public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin','teacher'])
);

create policy "school staff update their own school post images"
on storage.objects for update to authenticated
using (
  bucket_id = 'school-post-images'
  and public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin','teacher'])
)
with check (
  bucket_id = 'school-post-images'
  and public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin','teacher'])
);

create policy "school staff delete their own school post images"
on storage.objects for delete to authenticated
using (
  bucket_id = 'school-post-images'
  and public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin','teacher'])
);

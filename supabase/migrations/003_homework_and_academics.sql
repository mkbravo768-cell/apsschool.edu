-- PakSoft Educators Web: school classes, subjects, teacher assignments and public homework.
-- Apply only after 001_school_social.sql and 002_provider_subscriptions.sql.
-- Public visitors can read published homework without accounts. Only school staff can write.
-- This migration does not create users, school records, or APS Oghi duplicates.

create table if not exists public.school_classes (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 80),
  section text check (section is null or char_length(trim(section)) <= 40),
  sort_order integer not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id, school_id),
  unique (school_id, name, section)
);

create table if not exists public.school_subjects (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 80),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id, school_id),
  unique (school_id, name)
);

create table if not exists public.teacher_assignments (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  teacher_user_id uuid not null references auth.users(id) on delete cascade,
  class_id uuid not null,
  subject_id uuid not null,
  active boolean not null default true,
  assigned_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  foreign key (class_id, school_id) references public.school_classes(id, school_id) on delete cascade,
  foreign key (subject_id, school_id) references public.school_subjects(id, school_id) on delete cascade,
  unique (school_id, teacher_user_id, class_id, subject_id)
);

create table if not exists public.school_homework (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  class_id uuid not null,
  subject_id uuid not null,
  teacher_user_id uuid not null references auth.users(id) on delete restrict,
  title text not null check (char_length(trim(title)) between 2 and 160),
  instructions text not null check (char_length(trim(instructions)) between 1 and 5000),
  due_date date,
  attachment_path text,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (class_id, school_id) references public.school_classes(id, school_id) on delete cascade,
  foreign key (subject_id, school_id) references public.school_subjects(id, school_id) on delete cascade
);

create index if not exists homework_public_feed_idx
  on public.school_homework(school_id, class_id, due_date desc, published_at desc)
  where status = 'published';
create index if not exists teacher_assignments_lookup_idx
  on public.teacher_assignments(school_id, teacher_user_id, class_id, subject_id)
  where active = true;

create or replace function public.can_teach_homework(
  target_school uuid, target_class uuid, target_subject uuid
)
returns boolean
language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.teacher_assignments a
    join public.school_memberships m
      on m.school_id = a.school_id and m.user_id = a.teacher_user_id
    where a.school_id = target_school
      and a.class_id = target_class
      and a.subject_id = target_subject
      and a.teacher_user_id = auth.uid()
      and a.active = true
      and m.active = true
      and m.role = 'teacher'
  );
$$;

revoke all on function public.can_teach_homework(uuid,uuid,uuid) from public;
grant execute on function public.can_teach_homework(uuid,uuid,uuid) to authenticated;

alter table public.school_classes enable row level security;
alter table public.school_subjects enable row level security;
alter table public.teacher_assignments enable row level security;
alter table public.school_homework enable row level security;

-- Public class/subject names support selectors on public school websites.
create policy "public can view active classes"
  on public.school_classes for select to anon, authenticated
  using (
    active = true
    and exists (select 1 from public.schools s where s.id = school_id and s.website_enabled)
    or public.has_school_role(school_id,array['school_admin','teacher'])
    or public.is_platform_admin()
  );

create policy "school admins manage classes"
  on public.school_classes for all to authenticated
  using (public.has_school_role(school_id,array['school_admin']) or public.is_platform_admin())
  with check (public.has_school_role(school_id,array['school_admin']) or public.is_platform_admin());

create policy "public can view active subjects"
  on public.school_subjects for select to anon, authenticated
  using (
    active = true
    and exists (select 1 from public.schools s where s.id = school_id and s.website_enabled)
    or public.has_school_role(school_id,array['school_admin','teacher'])
    or public.is_platform_admin()
  );

create policy "school admins manage subjects"
  on public.school_subjects for all to authenticated
  using (public.has_school_role(school_id,array['school_admin']) or public.is_platform_admin())
  with check (public.has_school_role(school_id,array['school_admin']) or public.is_platform_admin());

-- Teachers see only their own assignments; admins see/manage assignments in their school.
create policy "staff view permitted teacher assignments"
  on public.teacher_assignments for select to authenticated
  using (
    teacher_user_id = auth.uid()
    or public.has_school_role(school_id,array['school_admin'])
    or public.is_platform_admin()
  );

create policy "school admins manage teacher assignments"
  on public.teacher_assignments for all to authenticated
  using (public.has_school_role(school_id,array['school_admin']) or public.is_platform_admin())
  with check (
    (public.has_school_role(school_id,array['school_admin']) or public.is_platform_admin())
    and exists (
      select 1 from public.school_memberships m
      where m.school_id = teacher_assignments.school_id
        and m.user_id = teacher_assignments.teacher_user_id
        and m.role = 'teacher' and m.active = true
    )
  );

-- Public read is strictly limited to published homework at enabled school websites.
-- Authenticated school staff can additionally read their school's drafts.
create policy "public read published homework"
  on public.school_homework for select to anon, authenticated
  using (
    (
      status = 'published'
      and exists (select 1 from public.schools s where s.id = school_id and s.website_enabled)
    )
    or public.has_school_role(school_id,array['school_admin','teacher'])
    or public.is_platform_admin()
  );

create policy "admins and assigned teachers create homework"
  on public.school_homework for insert to authenticated
  with check (
    teacher_user_id = auth.uid()
    and (
      public.has_school_role(school_id,array['school_admin'])
      or public.can_teach_homework(school_id,class_id,subject_id)
    )
  );

create policy "admins and assigned teachers update homework"
  on public.school_homework for update to authenticated
  using (
    public.has_school_role(school_id,array['school_admin'])
    or (
      teacher_user_id = auth.uid()
      and public.can_teach_homework(school_id,class_id,subject_id)
    )
    or public.is_platform_admin()
  )
  with check (
    public.has_school_role(school_id,array['school_admin'])
    or (
      teacher_user_id = auth.uid()
      and public.can_teach_homework(school_id,class_id,subject_id)
    )
    or public.is_platform_admin()
  );

create policy "admins and assigned teachers delete homework"
  on public.school_homework for delete to authenticated
  using (
    public.has_school_role(school_id,array['school_admin'])
    or (
      teacher_user_id = auth.uid()
      and public.can_teach_homework(school_id,class_id,subject_id)
    )
    or public.is_platform_admin()
  );

-- Homework attachments must use a private bucket and short-lived signed URLs.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'school-homework-files',
  'school-homework-files',
  false,
  10485760,
  array[
    'application/pdf',
    'image/jpeg',
    'image/png',
    'image/webp',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
  ]
)
on conflict (id) do nothing;

create policy "school staff read homework attachments"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'school-homework-files'
    and public.is_school_member(((storage.foldername(name))[1])::uuid)
  );

create policy "school staff upload homework attachments"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'school-homework-files'
    and public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin','teacher'])
  );

create policy "school staff update homework attachments"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'school-homework-files'
    and public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin','teacher'])
  )
  with check (
    bucket_id = 'school-homework-files'
    and public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin','teacher'])
  );

create policy "school staff delete homework attachments"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'school-homework-files'
    and public.has_school_role(((storage.foldername(name))[1])::uuid,array['school_admin','teacher'])
  );

-- زیارمل AI — د محصلینو پروفایل + د ورځي کارولو شمېر
-- یو ځل یې په Supabase SQL Editor کي وچلوه (د ai_cache.sql سره یو ځای).

create table if not exists public.ai_students (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null,
  email text,
  faculty text,
  department text,
  created_at timestamptz not null default now()
);

alter table public.ai_students enable row level security;

drop policy if exists "ai_students own row select" on public.ai_students;
create policy "ai_students own row select"
  on public.ai_students for select
  using (auth.uid() = id);

drop policy if exists "ai_students own row insert" on public.ai_students;
create policy "ai_students own row insert"
  on public.ai_students for insert
  with check (auth.uid() = id);

drop policy if exists "ai_students own row update" on public.ai_students;
create policy "ai_students own row update"
  on public.ai_students for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Per-account daily usage (13/day), written only by the Edge Function
-- with the service role. No anon/authenticated access.
create table if not exists public.ai_usage (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  count int not null default 0,
  primary key (user_id, day)
);

alter table public.ai_usage enable row level security;
-- No policies on purpose.

create or replace function public.increment_ai_usage(p_user uuid, p_day date)
returns int
language sql
security definer
set search_path = public
as $$
  insert into public.ai_usage (user_id, day, count)
  values (p_user, p_day, 1)
  on conflict (user_id, day)
  do update set count = public.ai_usage.count + 1
  returning count;
$$;

revoke all on function public.increment_ai_usage(uuid, date) from public, anon, authenticated;

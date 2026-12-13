-- زیارمل AI — د ځوابونو کاش جدول
-- یو ځل یې په Supabase SQL Editor کي وچلوه.
-- تکراري پوښتني له همدې جدول څخه ځوابېږي او د Groq وړیا حد نه خوري.
-- anon لاسرسی نشته؛ یوازي Edge Function (service role) ورته رسېږي.

create table if not exists public.ai_cache (
  question_hash text primary key,
  question text not null,
  answer text not null,
  created_at timestamptz not null default now()
);

alter table public.ai_cache enable row level security;
-- No policies on purpose: anon/authenticated get no access.
-- The service role used inside the Edge Function bypasses RLS.

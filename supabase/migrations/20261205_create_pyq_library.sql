-- JEE Arena PYQ library foundation
-- Apply only after reviewing this migration in the Supabase SQL editor.
-- Paper links are references to the original source; question text is stored only
-- after checking the source's reuse permissions and verifying the extracted content.

create table if not exists public.pyq_papers (
  id uuid primary key default gen_random_uuid(),
  exam_name text not null check (exam_name in ('AIEEE','JEE Main','JEE Advanced')),
  exam_year integer not null check (exam_year between 2002 and 2026),
  session_name text,
  exam_date date,
  shift_name text,
  paper_title text not null,
  source_url text not null,
  source_name text not null default 'Community paper index',
  answer_key_in_source boolean not null default false,
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified','checked','approved','rejected')),
  created_at timestamptz not null default now(),
  unique (exam_name, exam_year, paper_title)
);

create table if not exists public.pyq_questions (
  id uuid primary key default gen_random_uuid(),
  paper_id uuid not null references public.pyq_papers(id) on delete cascade,
  question_number integer not null check (question_number > 0),
  subject text not null check (subject in ('Physics','Chemistry','Mathematics')),
  chapter text,
  question_type text not null default 'single_correct'
    check (question_type in ('single_correct','multiple_correct','numerical','integer','matrix_match','paragraph')),
  question_text text not null,
  options jsonb not null default '[]'::jsonb,
  image_path text,
  marks_positive numeric(4,1),
  marks_negative numeric(4,1) default 0,
  difficulty text check (difficulty in ('Easy','Medium','Hard')),
  explanation text,
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified','checked','approved','rejected')),
  created_at timestamptz not null default now(),
  unique (paper_id, question_number, subject)
);

-- Keep answer keys out of the browser-readable question table.
create table if not exists public.pyq_answer_keys (
  question_id uuid primary key references public.pyq_questions(id) on delete cascade,
  correct_answer jsonb not null,
  verified_by text,
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists pyq_papers_year_idx
  on public.pyq_papers(exam_name, exam_year desc, session_name);
create index if not exists pyq_questions_filter_idx
  on public.pyq_questions(subject, chapter, difficulty);

alter table public.pyq_papers enable row level security;
alter table public.pyq_questions enable row level security;
alter table public.pyq_answer_keys enable row level security;

-- Explicit API privileges: public users can only read approved paper metadata
-- and approved questions. Answer keys stay inaccessible to browser roles.
grant usage on schema public to anon, authenticated;
grant select on public.pyq_papers, public.pyq_questions to anon, authenticated;
revoke all on public.pyq_answer_keys from anon, authenticated, public;

drop policy if exists "Anyone can view approved PYQ papers" on public.pyq_papers;
create policy "Anyone can view approved PYQ papers"
  on public.pyq_papers for select to anon, authenticated
  using (verification_status = 'approved');

drop policy if exists "Anyone can view approved PYQ questions" on public.pyq_questions;
create policy "Anyone can view approved PYQ questions"
  on public.pyq_questions for select to anon, authenticated
  using (
    verification_status = 'approved'
    and exists (
      select 1 from public.pyq_papers p
      where p.id = paper_id and p.verification_status = 'approved'
    )
  );

-- Intentionally no anon/authenticated SELECT policy on pyq_answer_keys.
-- A trusted server/Edge Function must validate answers and reveal solutions
-- only after the appropriate match/practice state.

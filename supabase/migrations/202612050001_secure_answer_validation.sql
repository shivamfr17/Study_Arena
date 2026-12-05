-- Study Arena: secure, free-tier answer validation foundation
-- Additive migration. It does not alter the currently deployed matchmaking flow.
-- Apply only after importing trusted question keys and assigning questions to matches.

create table if not exists public.arena_question_keys (
  question_id text primary key,
  correct_index integer not null check (correct_index >= 0 and correct_index <= 5),
  explanation text,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.arena_match_questions (
  match_id uuid not null references public.matches(id) on delete cascade,
  question_index integer not null check (question_index >= 0),
  question_id text not null references public.arena_question_keys(question_id),
  primary key (match_id, question_index),
  unique (match_id, question_id)
);

alter table public.arena_question_keys enable row level security;
alter table public.arena_match_questions enable row level security;

-- No client role can read answer keys or alter trusted match-question assignments.
revoke all on public.arena_question_keys from anon, authenticated;
revoke all on public.arena_match_questions from anon, authenticated;
grant all on public.arena_question_keys to service_role;
grant all on public.arena_match_questions to service_role;

create or replace function public.submit_arena_answer(
  p_match_id uuid,
  p_question_index integer,
  p_selected_index integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_question_id text;
  v_correct_index integer;
  v_is_correct boolean;
begin
  if v_uid is null then
    raise exception 'Sign in is required';
  end if;
  if p_question_index < 0 or p_selected_index < 0 or p_selected_index > 5 then
    raise exception 'Invalid question or option';
  end if;
  if not exists (
    select 1 from public.matches m
    join public.match_players mp on mp.match_id = m.id
    where m.id = p_match_id
      and m.status = 'live'
      and mp.user_id = v_uid
      and mp.left_at is null
  ) then
    raise exception 'You are not an active player in this match';
  end if;

  select mq.question_id, qk.correct_index
    into v_question_id, v_correct_index
  from public.arena_match_questions mq
  join public.arena_question_keys qk on qk.question_id = mq.question_id
  where mq.match_id = p_match_id
    and mq.question_index = p_question_index
    and qk.active = true;

  if v_question_id is null then
    raise exception 'Question is not assigned to this match';
  end if;

  v_is_correct := (p_selected_index = v_correct_index);

  insert into public.match_answers (
    match_id, user_id, question_index, selected_index, correct, answered_at
  ) values (
    p_match_id, v_uid, p_question_index, p_selected_index, v_is_correct, now()
  )
  on conflict (match_id, user_id, question_index)
  do update set
    selected_index = excluded.selected_index,
    correct = excluded.correct,
    answered_at = now();

  return jsonb_build_object(
    'accepted', true,
    'correct', v_is_correct
  );
end;
$$;

revoke all on function public.submit_arena_answer(uuid, integer, integer) from public, anon;
grant execute on function public.submit_arena_answer(uuid, integer, integer) to authenticated;

-- Important rollout note:
-- Do not remove the legacy match_answers INSERT/UPDATE policies until the
-- frontend has switched to submit_arena_answer and every live match has
-- trusted arena_match_questions assignments.
-- Dynamic practice catalogue: browser users can read question content,
-- but answer keys remain private and are checked only through the RPC.
drop policy if exists "Signed-in users read active arena questions" on public.arena_question_bank;
create policy "Signed-in users read active arena questions"
on public.arena_question_bank
for select
to authenticated
using (active = true);

create or replace function public.check_arena_practice_answer(
  p_question_id text,
  p_selected_index integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_correct integer;
  v_explanation text;
begin
  if v_uid is null then
    raise exception 'Sign in is required';
  end if;
  if p_selected_index < 0 or p_selected_index > 5 then
    raise exception 'Invalid option';
  end if;
  if p_question_id is null or not exists (
    select 1 from public.arena_question_bank
    where question_id = p_question_id and active = true
  ) then
    raise exception 'Practice question not found';
  end if;
  select correct_index, explanation
    into v_correct, v_explanation
  from public.arena_question_keys
  where question_id = p_question_id and active = true;
  if v_correct is null then
    raise exception 'Answer key is not available for this question';
  end if;
  return jsonb_build_object(
    'accepted', true,
    'correct_index', v_correct,
    'correct', p_selected_index = v_correct,
    'explanation', v_explanation
  );
end;
$$;
revoke all on function public.check_arena_practice_answer(text,integer) from public, anon;
grant execute on function public.check_arena_practice_answer(text,integer) to authenticated;

grant select on table public.arena_question_bank to authenticated;
revoke all on table public.arena_question_bank from anon;

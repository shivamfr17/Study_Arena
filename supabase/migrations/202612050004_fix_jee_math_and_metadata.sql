-- Repair LaTeX escaping for the live question bank and expose honest paper metadata.
alter table public.arena_question_bank
  add column if not exists exam_name text not null default 'JEE Main-style practice',
  add column if not exists exam_year text not null default '2026 practice set',
  add column if not exists exam_date text not null default 'Not an official PYQ date',
  add column if not exists session_label text not null default 'Not applicable',
  add column if not exists shift_label text not null default 'Not applicable';

update public.arena_question_bank
set
  math = replace(math, E'\\\\', E'\\'),
  explanation = replace(explanation, E'\\\\', E'\\'),
  options = (
    select coalesce(
      jsonb_agg(to_jsonb(replace(option_text, E'\\\\', E'\\')) order by ord),
      '[]'::jsonb
    )
    from jsonb_array_elements_text(arena_question_bank.options)
      with ordinality as item(option_text, ord)
  ),
  exam_name = 'JEE Main-style practice',
  exam_year = '2026 practice set',
  exam_date = 'Not an official PYQ date',
  session_label = 'Not applicable',
  shift_label = 'Not applicable',
  source_label = 'Curated JEE-style practice · not an official PYQ'
where active = true;

create or replace function public.get_arena_random_match_questions(p_match_id uuid)
returns jsonb language plpgsql security definer set search_path=public as $$
declare
 v_uid uuid:=auth.uid(); v_questions jsonb; v_count integer;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if not exists(
  select 1 from public.matches m
  join public.match_players mp on mp.match_id=m.id
  where m.id=p_match_id and m.status='live'
    and mp.user_id=v_uid and mp.left_at is null
 ) then raise exception 'You are not an active player in this match'; end if;
 v_count:=public.ensure_arena_random_match_questions(p_match_id);
 if v_count <> 6 then raise exception 'Question bank does not contain enough active questions'; end if;
 select jsonb_agg(jsonb_build_object(
  'question_id',b.question_id,'subject',b.subject,'topic',b.topic,'level',b.level,
  'prompt',b.prompt,'math',b.math,'options',b.options,'source_label',b.source_label,
  'exam_name',b.exam_name,'exam_year',b.exam_year,'exam_date',b.exam_date,
  'session',b.session_label,'shift',b.shift_label
 ) order by mq.question_index)
 into v_questions
 from public.arena_random_match_questions mq
 join public.arena_question_bank b on b.question_id=mq.question_id
 where mq.match_id=p_match_id and b.active=true;
 if jsonb_array_length(coalesce(v_questions,'[]'::jsonb)) <> 6 then
  raise exception 'Could not load the complete match question set'; end if;
 return jsonb_build_object('questions',v_questions);
end;
$$;
revoke all on function public.get_arena_random_match_questions(uuid) from public,anon;
grant execute on function public.get_arena_random_match_questions(uuid) to authenticated;

-- Study Arena secure scoring migration (free Supabase + GitHub Pages)
-- Apply this after the base arena schema exists.

create table if not exists public.arena_question_keys (
  question_id text primary key,
  correct_index integer not null check (correct_index between 0 and 5),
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
revoke all on public.arena_question_keys from anon, authenticated;
revoke all on public.arena_match_questions from anon, authenticated;
grant all on public.arena_question_keys to service_role;
grant all on public.arena_match_questions to service_role;

insert into public.arena_question_keys(question_id,correct_index,explanation) values
('starter-math-integration',1,'Use u = cos(x), then integrate 1/(1+u^2) from 0 to 1.'),
('starter-math-limits',1,'Rationalise the numerator; the limit is 1.'),
('starter-math-matrices',1,'Expanding the determinant gives 1.'),
('starter-math-double-integral',0,'The repeated sum x+y suggests the substitution u=x+y.'),
('starter-physics-kinetic-energy',2,'Kinetic energy is one-half times mass times speed squared.'),
('starter-chemistry-equilibrium',1,'Products are in the numerator and reactants are in the denominator.'),
('practice-starter-math-integration',1,'Use u = cos(x), then integrate 1/(1+u^2) from 0 to 1.'),
('practice-starter-math-limits',1,'Rationalise the numerator; the limit is 1.'),
('practice-starter-math-matrices',1,'Expanding the determinant gives 1.'),
('practice-starter-math-double-integral',0,'The repeated sum x+y suggests the substitution u=x+y.'),
('practice-starter-physics-kinetic-energy',2,'Kinetic energy is one-half times mass times speed squared.'),
('practice-starter-chemistry-equilibrium',1,'Products are in the numerator and reactants are in the denominator.')
on conflict(question_id) do update set correct_index=excluded.correct_index,explanation=excluded.explanation,active=true;

create or replace function public.ensure_arena_match_questions(p_match_id uuid)
returns integer language plpgsql security definer set search_path=public as $$
declare v_uid uuid:=auth.uid(); v_count integer;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if not exists(select 1 from public.matches m join public.match_players mp on mp.match_id=m.id where m.id=p_match_id and m.status='live' and mp.user_id=v_uid and mp.left_at is null) then
  raise exception 'You are not an active player in this match';
 end if;
 insert into public.arena_match_questions(match_id,question_index,question_id)
 select p_match_id,x.idx,x.qid from (values
 (0,'starter-math-integration'),(1,'starter-math-limits'),(2,'starter-math-matrices'),
 (3,'starter-math-double-integral'),(4,'starter-physics-kinetic-energy'),(5,'starter-chemistry-equilibrium')
 ) as x(idx,qid) on conflict(match_id,question_index) do nothing;
 select count(*) into v_count from public.arena_match_questions where match_id=p_match_id;
 return v_count;
end; $$;
revoke all on function public.ensure_arena_match_questions(uuid) from public,anon;
grant execute on function public.ensure_arena_match_questions(uuid) to authenticated;

create or replace function public.submit_arena_answer(p_match_id uuid,p_question_index integer,p_selected_index integer)
returns jsonb language plpgsql security definer set search_path=public as $$
declare v_uid uuid:=auth.uid(); v_question_id text; v_correct_index integer; v_is_correct boolean; v_explanation text;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if p_question_index < 0 or p_selected_index < 0 or p_selected_index > 5 then raise exception 'Invalid question or option'; end if;
 if not exists(select 1 from public.matches m join public.match_players mp on mp.match_id=m.id where m.id=p_match_id and m.status='live' and mp.user_id=v_uid and mp.left_at is null) then
  raise exception 'You are not an active player in this match';
 end if;
 if exists(select 1 from public.match_history h where h.match_id=p_match_id and h.user_id=v_uid) then
  raise exception 'You have already submitted this match';
 end if;
 perform public.ensure_arena_match_questions(p_match_id);
 select mq.question_id,qk.correct_index,qk.explanation into v_question_id,v_correct_index,v_explanation
 from public.arena_match_questions mq join public.arena_question_keys qk on qk.question_id=mq.question_id
 where mq.match_id=p_match_id and mq.question_index=p_question_index and qk.active=true;
 if v_question_id is null then raise exception 'Question is not assigned to this match'; end if;
 v_is_correct:=(p_selected_index=v_correct_index);
 insert into public.match_answers(match_id,user_id,question_index,selected_index,correct,answered_at)
 values(p_match_id,v_uid,p_question_index,p_selected_index,v_is_correct,now())
 on conflict(match_id,user_id,question_index) do nothing;
 if not found then raise exception 'You have already answered this question'; end if;
 return jsonb_build_object('accepted',true,'correct',v_is_correct,'correct_index',v_correct_index,'explanation',v_explanation);
end; $$;
revoke all on function public.submit_arena_answer(uuid,integer,integer) from public,anon;
grant execute on function public.submit_arena_answer(uuid,integer,integer) to authenticated;

create or replace function public.check_arena_practice_answer(p_question_id text,p_selected_index integer)
returns jsonb language plpgsql security definer set search_path=public as $$
declare v_uid uuid:=auth.uid(); v_correct integer; v_explanation text;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if p_selected_index < 0 or p_selected_index > 5 then raise exception 'Invalid option'; end if;
 if p_question_id is null or p_question_id not like 'practice-%' then raise exception 'Practice question not found'; end if;
 select correct_index,explanation into v_correct,v_explanation from public.arena_question_keys where question_id=p_question_id and active=true;
 if v_correct is null then raise exception 'Question not found'; end if;
 return jsonb_build_object('accepted',true,'correct_index',v_correct,'correct',p_selected_index=v_correct,'explanation',v_explanation);
end; $$;
revoke all on function public.check_arena_practice_answer(text,integer) from public,anon;
grant execute on function public.check_arena_practice_answer(text,integer) to authenticated;

create or replace function public.finish_arena_match(p_match_id uuid,p_items jsonb)
returns jsonb language plpgsql security definer set search_path=public as $$
declare v_uid uuid:=auth.uid(); v_opponent uuid; v_opponent_name text; v_correct integer; v_answered integer; v_total integer; v_opp_score integer; v_result text; v_items jsonb;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if jsonb_typeof(p_items) <> 'array' then raise exception 'Invalid match review'; end if;
 if not exists(select 1 from public.matches m join public.match_players mp on mp.match_id=m.id where m.id=p_match_id and mp.user_id=v_uid and m.status in ('live','completed')) then
  raise exception 'You are not a participant in this match';
 end if;
 if not exists(select 1 from public.arena_match_questions where match_id=p_match_id) then
  perform public.ensure_arena_match_questions(p_match_id);
 end if;
 select mp.user_id,mp.display_name into v_opponent,v_opponent_name from public.match_players mp where mp.match_id=p_match_id and mp.user_id<>v_uid limit 1;
 select count(*) filter(where a.correct),count(a.question_index) into v_correct,v_answered from public.match_answers a where a.match_id=p_match_id and a.user_id=v_uid;
 select count(*) filter(where a.correct) into v_opp_score from public.match_answers a where a.match_id=p_match_id and a.user_id=v_opponent;
 select count(*) into v_total from public.arena_match_questions where match_id=p_match_id;
 select coalesce(jsonb_agg(jsonb_set(jsonb_set(e.item,'{correctIndex}',to_jsonb(k.correct_index),true),'{selectedIndex}',coalesce(to_jsonb(a.selected_index),'null'::jsonb),true) order by e.ord),'[]'::jsonb)
 into v_items
 from jsonb_array_elements(p_items) with ordinality e(item,ord)
 join public.arena_match_questions mq on mq.match_id=p_match_id and mq.question_index=(e.ord-1)::integer
 join public.arena_question_keys k on k.question_id=mq.question_id
 left join public.match_answers a on a.match_id=p_match_id and a.user_id=v_uid and a.question_index=mq.question_index;
 v_result:=case when coalesce(v_correct,0)>coalesce(v_opp_score,0) then 'win' when coalesce(v_correct,0)<coalesce(v_opp_score,0) then 'loss' else 'draw' end;
 insert into public.match_history(match_id,user_id,opponent_name,opponent_score,correct,answered,total,items,result)
 select p_match_id,v_uid,coalesce(v_opponent_name,'Opponent'),coalesce(v_opp_score,0),coalesce(v_correct,0),coalesce(v_answered,0),coalesce(v_total,0),v_items,v_result
 where not exists(select 1 from public.match_history h where h.match_id=p_match_id and h.user_id=v_uid);
 -- Keep the match live until both players have saved their server-calculated result.
 update public.matches set status='completed' where id=p_match_id
 and (select count(*) from public.match_history h where h.match_id=p_match_id)>=2;
 return jsonb_build_object('saved',true,'correct',coalesce(v_correct,0),'answered',coalesce(v_answered,0),'total',coalesce(v_total,0),'opponent_score',coalesce(v_opp_score,0),'result',v_result,'items',v_items);
end; $$;
revoke all on function public.finish_arena_match(uuid,jsonb) from public,anon;
grant execute on function public.finish_arena_match(uuid,jsonb) to authenticated;

drop policy if exists "Players insert own answers" on public.match_answers;
drop policy if exists "Players update own answers" on public.match_answers;
drop policy if exists "Players read match answers" on public.match_answers;
drop policy if exists "Players read own answers" on public.match_answers;
create policy "Players read own answers" on public.match_answers for select to authenticated using (user_id=auth.uid());
drop policy if exists "Users save own history" on public.match_history;
drop policy if exists "Users update own history result" on public.match_history;

revoke all on function public.find_or_create_match(text,text) from public,anon;
grant execute on function public.find_or_create_match(text,text) to authenticated;
revoke all on function public.cancel_matchmaking() from public,anon;
grant execute on function public.cancel_matchmaking() to authenticated;
revoke all on function public.match_heartbeat(uuid) from public,anon;
grant execute on function public.match_heartbeat(uuid) to authenticated;

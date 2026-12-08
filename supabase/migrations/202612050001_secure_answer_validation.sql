-- Harden Study Arena's existing zero-cost Supabase architecture.
-- The frontend already calls these SECURITY DEFINER RPCs; direct table writes
-- are not granted to browser roles. Keep answer keys and match question sets private.

revoke all on function public.find_or_create_match(text,text) from public, anon;
grant execute on function public.find_or_create_match(text,text) to authenticated;
revoke all on function public.create_private_room(text) from public, anon;
grant execute on function public.create_private_room(text) to authenticated;
revoke all on function public.cancel_matchmaking() from public, anon;
grant execute on function public.cancel_matchmaking() to authenticated;
revoke all on function public.match_heartbeat(uuid) from public, anon;
grant execute on function public.match_heartbeat(uuid) to authenticated;
revoke all on function public.submit_arena_random_answer(uuid,integer,integer) from public, anon;
grant execute on function public.submit_arena_random_answer(uuid,integer,integer) to authenticated;
revoke all on function public.check_arena_practice_answer(text,integer) from public, anon;
grant execute on function public.check_arena_practice_answer(text,integer) to authenticated;
revoke all on function public.finish_arena_random_match(uuid,jsonb) from public, anon;
grant execute on function public.finish_arena_random_match(uuid,jsonb) to authenticated;
revoke all on function public.declare_match_forfeit(uuid) from public, anon;
grant execute on function public.declare_match_forfeit(uuid) to authenticated;

revoke insert, update, delete, truncate, references, trigger
on table public.match_answers, public.match_history
from anon, authenticated;

revoke all on table public.arena_question_keys, public.arena_random_match_questions
from anon, authenticated;
revoke all on table public.arena_match_questions from anon, authenticated;
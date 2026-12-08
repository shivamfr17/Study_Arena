create or replace function public.get_arena_leaderboard(p_limit integer default 50)
returns table(
  player_id uuid,
  player_name text,
  wins bigint,
  battles bigint,
  correct_answers bigint,
  accuracy numeric
)
language sql
stable
security definer
set search_path = public
as $$
  select
    p.id,
    coalesce(nullif(p.username,''), nullif(p.display_name,''), 'Player') as player_name,
    count(h.id) filter (where h.result = 'win') as wins,
    count(h.id) as battles,
    coalesce(sum(h.correct),0)::bigint as correct_answers,
    case when coalesce(sum(h.answered),0)=0 then 0::numeric
      else round(100.0*sum(h.correct)/sum(h.answered),1) end as accuracy
  from public.profiles p
  left join public.match_history h on h.user_id=p.id
  where auth.uid() is not null
  group by p.id,p.username,p.display_name
  order by wins desc, correct_answers desc, battles desc, player_name asc
  limit greatest(1,least(coalesce(p_limit,50),100));
$$;
revoke all on function public.get_arena_leaderboard(integer) from public, anon;
grant execute on function public.get_arena_leaderboard(integer) to authenticated;
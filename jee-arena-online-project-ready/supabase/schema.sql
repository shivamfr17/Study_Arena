
-- JEE Arena multiplayer schema. Run this entire file in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Player' check (char_length(display_name) between 1 and 28),
  rating integer not null default 1200,
  created_at timestamptz not null default now()
);

create table if not exists public.matches (
  id uuid primary key default gen_random_uuid(),
  mode text not null default 'random' check (mode in ('random','private')),
  room_code text,
  status text not null default 'live' check (status in ('live','completed','cancelled')),
  created_at timestamptz not null default now(),
  started_at timestamptz not null default now()
);

create table if not exists public.match_players (
  match_id uuid not null references public.matches(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  display_name text not null,
  rating_at_match integer not null default 1200,
  joined_at timestamptz not null default now(),
  left_at timestamptz,
  primary key(match_id,user_id)
);

create table if not exists public.matchmaking_queue (
  user_id uuid primary key references auth.users(id) on delete cascade,
  mode text not null check (mode in ('random','private')),
  room_code text,
  status text not null default 'waiting' check (status in ('waiting','matched')),
  match_id uuid references public.matches(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.match_answers (
  match_id uuid not null references public.matches(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  question_index integer not null check(question_index between 0 and 100),
  selected_index integer not null check(selected_index between -1 and 3),
  correct boolean not null,
  answered_at timestamptz not null default now(),
  primary key(match_id,user_id,question_index)
);

create table if not exists public.match_messages (
  id uuid primary key default gen_random_uuid(),
  match_id uuid not null references public.matches(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  display_name text not null,
  body text not null check(char_length(body) between 1 and 500),
  created_at timestamptz not null default now()
);

create table if not exists public.match_history (
  id uuid primary key default gen_random_uuid(),
  match_id uuid not null references public.matches(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  opponent_name text not null,
  opponent_score integer not null default 0,
  correct integer not null default 0,
  answered integer not null default 0,
  total integer not null default 0,
  items jsonb not null default '[]'::jsonb,
  result text not null check(result in ('win','loss','draw')),
  created_at timestamptz not null default now(),
  unique(match_id,user_id)
);

create index if not exists queue_waiting_idx on public.matchmaking_queue(mode,room_code,created_at) where status='waiting';
create index if not exists match_messages_match_idx on public.match_messages(match_id,created_at);
create index if not exists match_history_user_idx on public.match_history(user_id,created_at desc);

-- Create a profile automatically whenever an account is registered.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public
as $$
begin
  insert into public.profiles(id,display_name)
  values(new.id,coalesce(nullif(left(new.raw_user_meta_data->>'display_name',28),''),split_part(new.email,'@',1)))
  on conflict(id) do nothing;
  return new;
end; $$;

drop trigger if exists on_auth_user_created_jee_arena on auth.users;
create trigger on_auth_user_created_jee_arena after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_match_member(p_match_id uuid)
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.match_players mp where mp.match_id=p_match_id and mp.user_id=auth.uid()); $$;

-- Atomic matchmaking. The advisory lock prevents two simultaneous requests from taking the same player.
create or replace function public.find_or_create_match(p_mode text default 'random', p_room_code text default null)
returns jsonb language plpgsql security definer set search_path=public
as $$
declare
  v_uid uuid := auth.uid();
  v_me public.profiles%rowtype;
  v_queue public.matchmaking_queue%rowtype;
  v_other public.matchmaking_queue%rowtype;
  v_other_id uuid;
  v_other_name text;
  v_other_rating integer;
  v_other_profile public.profiles%rowtype;
  v_match uuid;
  v_code text := upper(nullif(trim(p_room_code),''));
begin
  if v_uid is null then raise exception 'Sign in is required'; end if;
  if p_mode not in ('random','private') then raise exception 'Invalid matchmaking mode'; end if;
  if p_mode='private' and v_code is null then raise exception 'Room code is required'; end if;
  perform pg_advisory_xact_lock(hashtext('jee_arena_global_queue'));
  insert into public.profiles(id,display_name) values(v_uid,'Player') on conflict(id) do nothing;
  select * into v_me from public.profiles where id=v_uid;
  delete from public.matchmaking_queue where status='waiting' and created_at < now()-interval '10 minutes';

  select * into v_queue from public.matchmaking_queue where user_id=v_uid;
  if found and v_queue.status='matched' and v_queue.match_id is not null then
    select mp.user_id,mp.display_name,mp.rating_at_match into v_other_id,v_other_name,v_other_rating from public.match_players mp
      where mp.match_id=v_queue.match_id and mp.user_id<>v_uid limit 1;
    return jsonb_build_object('status','matched','match_id',v_queue.match_id,'opponent_id',v_other_id,'opponent_name',v_other_name,'opponent_rating',v_other_rating);
  end if;
  if found and v_queue.status='waiting' and (v_queue.mode<>p_mode or coalesce(v_queue.room_code,'')<>coalesce(v_code,'')) then
    delete from public.matchmaking_queue where user_id=v_uid;
  end if;

  select * into v_other from public.matchmaking_queue q
    where q.user_id<>v_uid and q.status='waiting' and q.mode=p_mode
      and (p_mode='random' or q.room_code=v_code)
    order by q.created_at for update skip locked limit 1;

  if not found then
    insert into public.matchmaking_queue(user_id,mode,room_code,status,match_id,created_at)
    values(v_uid,p_mode,v_code,'waiting',null,now())
    on conflict(user_id) do update set mode=excluded.mode,room_code=excluded.room_code,status='waiting',match_id=null,created_at=now();
    return jsonb_build_object('status','waiting');
  end if;

  select * into v_other_profile from public.profiles where id=v_other.user_id;
  insert into public.matches(mode,room_code,status) values(p_mode,v_code,'live') returning id into v_match;
  insert into public.match_players(match_id,user_id,display_name,rating_at_match)
  values(v_match,v_other.user_id,coalesce(v_other_profile.display_name,'Player'),coalesce(v_other_profile.rating,1200)),
        (v_match,v_uid,coalesce(v_me.display_name,'Player'),coalesce(v_me.rating,1200));
  update public.matchmaking_queue set status='matched',match_id=v_match where user_id in (v_uid,v_other.user_id);
  return jsonb_build_object('status','matched','match_id',v_match,'opponent_id',v_other.user_id,
    'opponent_name',coalesce(v_other_profile.display_name,'Player'),'opponent_rating',coalesce(v_other_profile.rating,1200));
end; $$;

create or replace function public.create_private_room(p_room_code text)
returns jsonb language plpgsql security definer set search_path=public
as $$
declare v_uid uuid:=auth.uid(); v_code text:=upper(trim(p_room_code));
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if length(v_code)<4 or length(v_code)>10 then raise exception 'Invalid room code'; end if;
 perform pg_advisory_xact_lock(hashtext('jee_arena_global_queue'));
 delete from public.matchmaking_queue where user_id=v_uid;
 insert into public.matchmaking_queue(user_id,mode,room_code,status) values(v_uid,'private',v_code,'waiting');
 return jsonb_build_object('status','waiting','room_code',v_code);
end; $$;

create or replace function public.cancel_matchmaking()
returns void language sql security definer set search_path=public
as $$ delete from public.matchmaking_queue where user_id=auth.uid() and status='waiting'; $$;

alter table public.profiles enable row level security;
alter table public.matches enable row level security;
alter table public.match_players enable row level security;
alter table public.matchmaking_queue enable row level security;
alter table public.match_answers enable row level security;
alter table public.match_messages enable row level security;
alter table public.match_history enable row level security;

drop policy if exists "Profiles visible to signed-in users" on public.profiles;
create policy "Profiles visible to signed-in users" on public.profiles for select to authenticated using(true);
drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile" on public.profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid());

drop policy if exists "Players can read own matches" on public.matches;
create policy "Players can read own matches" on public.matches for select to authenticated using(public.is_match_member(id));
drop policy if exists "Players can read participants" on public.match_players;
create policy "Players can read participants" on public.match_players for select to authenticated using(public.is_match_member(match_id) or user_id=auth.uid());
drop policy if exists "Players update own participation" on public.match_players;
create policy "Players update own participation" on public.match_players for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());

drop policy if exists "Players read match answers" on public.match_answers;
create policy "Players read match answers" on public.match_answers for select to authenticated using(public.is_match_member(match_id));
drop policy if exists "Players insert own answers" on public.match_answers;
create policy "Players insert own answers" on public.match_answers for insert to authenticated with check(user_id=auth.uid() and public.is_match_member(match_id));
drop policy if exists "Players update own answers" on public.match_answers;
create policy "Players update own answers" on public.match_answers for update to authenticated using(user_id=auth.uid() and public.is_match_member(match_id)) with check(user_id=auth.uid() and public.is_match_member(match_id));

drop policy if exists "Players read match chat" on public.match_messages;
create policy "Players read match chat" on public.match_messages for select to authenticated using(public.is_match_member(match_id));
drop policy if exists "Players send match chat" on public.match_messages;
create policy "Players send match chat" on public.match_messages for insert to authenticated with check(user_id=auth.uid() and public.is_match_member(match_id));

drop policy if exists "Users read own history" on public.match_history;
create policy "Users read own history" on public.match_history for select to authenticated using(user_id=auth.uid());
drop policy if exists "Users save own history" on public.match_history;
create policy "Users save own history" on public.match_history for insert to authenticated with check(user_id=auth.uid() and public.is_match_member(match_id));
drop policy if exists "Users update own history result" on public.match_history;
create policy "Users update own history result" on public.match_history for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());

-- Enable Postgres Changes for chat messages (Realtime broadcast channels are used for game/video events).
do $$ begin
  alter publication supabase_realtime add table public.match_messages;
exception when duplicate_object then null;
when undefined_object then null;
end $$;

grant usage on schema public to authenticated;
grant select,update on public.profiles to authenticated;
grant select on public.matches,public.match_players to authenticated;
grant select,insert,update on public.match_answers to authenticated;
grant select,insert on public.match_messages to authenticated;
grant select,insert,update on public.match_history to authenticated;
grant execute on function public.find_or_create_match(text,text) to authenticated;
grant execute on function public.create_private_room(text) to authenticated;
grant execute on function public.cancel_matchmaking() to authenticated;


-- Private Realtime channel authorization. The topic format is arena-match-<match UUID>.
create or replace function public.can_access_arena_realtime_topic()
returns boolean language plpgsql stable security definer set search_path=public
as $$
declare v_topic text := realtime.topic(); v_match_id uuid;
begin
  if v_topic not like 'arena-match-%' then return false; end if;
  v_match_id := replace(v_topic,'arena-match-','')::uuid;
  return exists(select 1 from public.match_players mp where mp.match_id=v_match_id and mp.user_id=auth.uid());
exception when others then return false;
end; $$;

drop policy if exists "JEE Arena match members can receive realtime" on realtime.messages;
create policy "JEE Arena match members can receive realtime"
on realtime.messages for select to authenticated
using (public.can_access_arena_realtime_topic());

drop policy if exists "JEE Arena match members can send realtime" on realtime.messages;
create policy "JEE Arena match members can send realtime"
on realtime.messages for insert to authenticated
with check (public.can_access_arena_realtime_topic());

grant execute on function public.can_access_arena_realtime_topic() to authenticated;

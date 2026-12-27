-- Phase 1b: Replace anonymous auth with Google + Discord OAuth.
-- 1) Adds auth.users insert trigger to create default public.profiles row.
-- 2) Enforces non-anonymous JWT check (`is_anonymous != true`) in RLS policies
--    and RPCs as defense in depth.
-- Idempotent where reasonable.

-- ---------------------------------------------------------------------------
-- 1. Defense-in-depth helper: authenticated AND non-anonymous JWT
-- ---------------------------------------------------------------------------
create or replace function public.is_authenticated_non_anonymous()
returns boolean
language sql
stable
as $$
  select auth.uid() is not null
     and coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false) = false;
$$;

grant execute on function public.is_authenticated_non_anonymous() to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Trigger on auth.users insert to provision default profile row
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_base text;
  v_candidate text;
begin
  -- Never provision leaderboard profiles for anonymous accounts.
  if coalesce(new.is_anonymous, false) = true then
    return new;
  end if;

  v_base := 'Chai Seller #' || lpad((abs(hashtext(new.id::text)) % 9000 + 1000)::text, 4, '0');
  v_candidate := v_base;

  begin
    insert into public.profiles (user_id, display_name)
    values (new.id, v_candidate)
    on conflict (user_id) do nothing;
  exception
    when unique_violation then
      v_candidate := v_base || '-' || substring(new.id::text, 1, 4);
      insert into public.profiles (user_id, display_name)
      values (new.id, v_candidate)
      on conflict (user_id) do nothing;
  end;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile
  after insert on auth.users
  for each row
  execute function public.handle_new_auth_user();

-- ---------------------------------------------------------------------------
-- 3. Tighten RLS policies to reject anonymous tokens
-- ---------------------------------------------------------------------------
-- game_saves
drop policy if exists "game_saves_select_own" on public.game_saves;
create policy "game_saves_select_own"
  on public.game_saves
  for select
  to authenticated
  using (public.is_authenticated_non_anonymous() and auth.uid() = user_id);

drop policy if exists "game_saves_insert_own" on public.game_saves;
create policy "game_saves_insert_own"
  on public.game_saves
  for insert
  to authenticated
  with check (public.is_authenticated_non_anonymous() and auth.uid() = user_id);

drop policy if exists "game_saves_update_own" on public.game_saves;
create policy "game_saves_update_own"
  on public.game_saves
  for update
  to authenticated
  using (public.is_authenticated_non_anonymous() and auth.uid() = user_id)
  with check (public.is_authenticated_non_anonymous() and auth.uid() = user_id);

-- profiles
drop policy if exists "profiles_select_authenticated" on public.profiles;
create policy "profiles_select_authenticated"
  on public.profiles
  for select
  to authenticated
  using (public.is_authenticated_non_anonymous());

-- seasons
drop policy if exists "seasons_select_authenticated" on public.seasons;
create policy "seasons_select_authenticated"
  on public.seasons
  for select
  to authenticated
  using (public.is_authenticated_non_anonymous());

-- leaderboard_scores
drop policy if exists "leaderboard_scores_select_authenticated" on public.leaderboard_scores;
create policy "leaderboard_scores_select_authenticated"
  on public.leaderboard_scores
  for select
  to authenticated
  using (public.is_authenticated_non_anonymous());

-- ---------------------------------------------------------------------------
-- 4. Tighten RPCs to reject anonymous callers
-- ---------------------------------------------------------------------------
create or replace function public.set_display_name(p_name text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean text;
  v_lower text;
  v_candidate text;
  v_suffix text;
  v_attempt int := 0;
  v_banned text[] := array[
    'fuck', 'shit', 'bitch', 'asshole', 'cunt', 'nigger', 'faggot', 'retard'
  ];
  v_word text;
begin
  if not public.is_authenticated_non_anonymous() then
    raise exception 'Non-anonymous authentication required';
  end if;

  v_clean := trim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
  v_clean := regexp_replace(v_clean, '[^A-Za-z0-9 #_\-]', '', 'g');
  v_clean := trim(v_clean);

  if char_length(v_clean) < 3 or char_length(v_clean) > 24 then
    raise exception 'Display name must be between 3 and 24 characters';
  end if;

  v_lower := lower(v_clean);
  foreach v_word in array v_banned loop
    if position(v_word in v_lower) > 0 then
      raise exception 'Display name contains disallowed language';
    end if;
  end loop;

  v_candidate := v_clean;

  loop
    begin
      insert into public.profiles (user_id, display_name)
      values (v_uid, v_candidate)
      on conflict (user_id) do update
        set display_name = excluded.display_name;
      return v_candidate;
    exception
      when unique_violation then
        v_attempt := v_attempt + 1;
        if v_attempt >= 10 then
          v_suffix := lpad((floor(random() * 9000) + 1000)::int::text, 4, '0');
          v_candidate := 'Chai Seller #' || v_suffix || '-' || substring(v_uid::text, 1, 4);
        else
          v_suffix := lpad((floor(random() * 9000) + 1000)::int::text, 4, '0');
          v_candidate := left(v_clean, 19) || ' #' || v_suffix;
        end if;
    end;
  end loop;
end;
$$;

create or replace function public.get_leaderboard(
  p_season_id text default 'all_time',
  p_limit int default 50,
  p_offset int default 0
)
returns table (
  rank bigint,
  display_name text,
  country text,
  lifetime_score int,
  franchise_count int,
  updated_at timestamptz,
  is_me boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_authenticated_non_anonymous() then
    raise exception 'Non-anonymous authentication required';
  end if;

  return query
  with ranked as (
    select
      rank() over (order by ls.lifetime_score desc, ls.updated_at asc) as rank,
      coalesce(
        p.display_name,
        'Chai Seller #' || lpad((abs(hashtext(ls.user_id::text)) % 9000 + 1000)::text, 4, '0')
      ) as display_name,
      p.country,
      ls.lifetime_score,
      ls.franchise_count,
      ls.updated_at,
      (ls.user_id = auth.uid()) as is_me
    from public.leaderboard_scores ls
    left join public.profiles p on p.user_id = ls.user_id
    where ls.season_id = coalesce(nullif(trim(p_season_id), ''), 'all_time')
  )
  select ranked.rank, ranked.display_name, ranked.country, ranked.lifetime_score, ranked.franchise_count, ranked.updated_at, ranked.is_me
  from ranked
  order by ranked.rank asc, ranked.updated_at asc
  limit least(greatest(coalesce(p_limit, 50), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

create or replace function public.get_my_rank(
  p_season_id text default 'all_time'
)
returns table (
  rank bigint,
  display_name text,
  country text,
  lifetime_score int,
  franchise_count int,
  updated_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_authenticated_non_anonymous() then
    raise exception 'Non-anonymous authentication required';
  end if;

  return query
  with ranked as (
    select
      ls.user_id,
      rank() over (order by ls.lifetime_score desc, ls.updated_at asc) as rank,
      coalesce(
        p.display_name,
        'Chai Seller #' || lpad((abs(hashtext(ls.user_id::text)) % 9000 + 1000)::text, 4, '0')
      ) as display_name,
      p.country,
      ls.lifetime_score,
      ls.franchise_count,
      ls.updated_at
    from public.leaderboard_scores ls
    left join public.profiles p on p.user_id = ls.user_id
    where ls.season_id = coalesce(nullif(trim(p_season_id), ''), 'all_time')
  )
  select ranked.rank, ranked.display_name, ranked.country, ranked.lifetime_score, ranked.franchise_count, ranked.updated_at
  from ranked
  where ranked.user_id = auth.uid();
end;
$$;

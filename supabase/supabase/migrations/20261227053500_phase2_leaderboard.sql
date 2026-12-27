-- Phase 2: Leaderboard, Profiles, Seasons, Anti-cheat Limits & Anomalies
-- Idempotent migration with strict RLS enabled on all tables.

-- ---------------------------------------------------------------------------
-- 1. Profiles (public display name only; no emails or PII)
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 3 and 32),
  country text null check (country is null or char_length(country) = 2),
  created_at timestamptz not null default now()
);

create unique index if not exists idx_profiles_display_name_lower
  on public.profiles (lower(display_name));

alter table public.profiles enable row level security;

drop policy if exists "profiles_select_authenticated" on public.profiles;
create policy "profiles_select_authenticated"
  on public.profiles
  for select
  to authenticated
  using (true);

revoke insert, update, delete on table public.profiles from anon, authenticated;

-- ---------------------------------------------------------------------------
-- 2. Seasons (weekly/monthly rollovers + permanent all_time board)
-- ---------------------------------------------------------------------------
create table if not exists public.seasons (
  id text primary key,
  cadence text not null default 'weekly' check (cadence in ('weekly', 'monthly', 'all_time')),
  starts_at timestamptz not null,
  ends_at timestamptz null,
  is_active bool not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_seasons_active
  on public.seasons (cadence, is_active, starts_at desc);

alter table public.seasons enable row level security;

drop policy if exists "seasons_select_authenticated" on public.seasons;
create policy "seasons_select_authenticated"
  on public.seasons
  for select
  to authenticated
  using (true);

revoke insert, update, delete on table public.seasons from anon, authenticated;

-- Permanent all-time board
insert into public.seasons (id, cadence, starts_at, ends_at, is_active)
values ('all_time', 'all_time', '2026-01-01T00:00:00Z', null, true)
on conflict (id) do nothing;

-- Rollover helper (supports weekly or monthly cadences while keeping history)
create or replace function public.rollover_season(p_cadence text default 'weekly')
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_now timestamptz := now();
  v_start timestamptz;
  v_end timestamptz;
  v_season_id text;
begin
  if p_cadence = 'monthly' then
    v_start := date_trunc('month', v_now);
    v_end := v_start + interval '1 month';
    v_season_id := to_char(v_start, 'YYYY-MM');
  elsif p_cadence = 'weekly' then
    v_start := date_trunc('week', v_now);
    v_end := v_start + interval '1 week';
    v_season_id := to_char(v_start, 'IYYY-"W"IW');
  else
    raise exception 'Unsupported cadence: %', p_cadence;
  end if;

  -- Close expired active seasons of the same cadence while keeping history.
  update public.seasons
     set is_active = false
   where cadence = p_cadence
     and is_active = true
     and id <> v_season_id;

  insert into public.seasons (id, cadence, starts_at, ends_at, is_active)
  values (v_season_id, p_cadence, v_start, v_end, true)
  on conflict (id) do update
    set is_active = true,
        starts_at = excluded.starts_at,
        ends_at = excluded.ends_at;

  return v_season_id;
end;
$$;

revoke execute on function public.rollover_season(text) from anon, authenticated;

-- Seed the current weekly season immediately.
select public.rollover_season('weekly');

-- Schedule weekly rollover via pg_cron if extension is available.
-- To switch to monthly rollover, change cadence to 'monthly' and cron to '0 0 1 * *'.
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.unschedule(jobid)
      from cron.job
     where jobname = 'chai_empire_season_rollover';

    perform cron.schedule(
      'chai_empire_season_rollover',
      '0 0 * * 1',
      $cron$select public.rollover_season('weekly');$cron$
    );
  end if;
exception
  when others then
    raise notice 'pg_cron not available; configure rollover_season schedule manually.';
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Leaderboard Scores (read-only to clients; writes via submit-score only)
-- ---------------------------------------------------------------------------
create table if not exists public.leaderboard_scores (
  season_id text not null references public.seasons(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  lifetime_score int not null check (lifetime_score >= 0 and lifetime_score <= 300000),
  franchise_count int not null default 0 check (franchise_count >= 0),
  updated_at timestamptz not null default now(),
  primary key (season_id, user_id)
);

-- Ranking index matching window function ORDER BY clause.
create index if not exists idx_leaderboard_scores_rank
  on public.leaderboard_scores (season_id, lifetime_score desc, updated_at asc);

create index if not exists idx_leaderboard_scores_user
  on public.leaderboard_scores (user_id);

alter table public.leaderboard_scores enable row level security;

drop policy if exists "leaderboard_scores_select_authenticated" on public.leaderboard_scores;
create policy "leaderboard_scores_select_authenticated"
  on public.leaderboard_scores
  for select
  to authenticated
  using (true);

revoke insert, update, delete on table public.leaderboard_scores from anon, authenticated;

-- ---------------------------------------------------------------------------
-- 4. Anti-cheat Score Limits & Anomalies (service role only)
-- ---------------------------------------------------------------------------
create table if not exists public.score_limits (
  id text primary key,
  max_score int not null default 300000,
  min_submit_interval_seconds int not null default 60,
  max_score_increase_per_hour int not null default 25000,
  initial_score_grace int not null default 12000,
  max_franchise_increase_per_hour int not null default 60,
  updated_at timestamptz not null default now()
);

alter table public.score_limits enable row level security;
revoke all on table public.score_limits from anon, authenticated;

insert into public.score_limits (
  id,
  max_score,
  min_submit_interval_seconds,
  max_score_increase_per_hour,
  initial_score_grace,
  max_franchise_increase_per_hour
)
values ('default', 300000, 60, 25000, 12000, 60)
on conflict (id) do nothing;

create table if not exists public.anomalies (
  id bigserial primary key,
  user_id uuid null references auth.users(id) on delete cascade,
  season_id text null,
  reason text not null,
  submitted_score int null,
  previous_score int null,
  submitted_franchise_count int null,
  elapsed_seconds double precision null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_anomalies_user_created
  on public.anomalies (user_id, created_at desc);

alter table public.anomalies enable row level security;
revoke all on table public.anomalies from anon, authenticated;

-- ---------------------------------------------------------------------------
-- 5. Display Name RPC (length filter, basic profanity filter, uniqueness)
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
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  v_clean := trim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
  -- Strip control characters and disallowed symbols (keep letters, digits, spaces, #_-).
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

revoke execute on function public.set_display_name(text) from anon;
grant execute on function public.set_display_name(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 6. Leaderboard Query RPCs (window rank without leaking other users' UUIDs)
-- ---------------------------------------------------------------------------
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
language sql
stable
security definer
set search_path = public
as $$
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
  select rank, display_name, country, lifetime_score, franchise_count, updated_at, is_me
  from ranked
  order by rank asc, updated_at asc
  limit least(greatest(coalesce(p_limit, 50), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0);
$$;

revoke execute on function public.get_leaderboard(text, int, int) from anon;
grant execute on function public.get_leaderboard(text, int, int) to authenticated;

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
language sql
stable
security definer
set search_path = public
as $$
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
  select rank, display_name, country, lifetime_score, franchise_count, updated_at
  from ranked
  where user_id = auth.uid();
$$;

revoke execute on function public.get_my_rank(text) from anon;
grant execute on function public.get_my_rank(text) to authenticated;

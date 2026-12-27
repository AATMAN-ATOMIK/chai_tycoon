-- Phase 1: Auth & Cloud Save
-- Idempotent migration creating public.game_saves with strict RLS.

create table if not exists public.game_saves (
  user_id uuid primary key references auth.users(id) on delete cascade,
  save jsonb not null,
  schema_version int not null default 2,
  revision bigint not null default 0 check (revision >= 0),
  franchise_count int not null default 0 check (franchise_count >= 0),
  lifetime_score int not null default 0 check (lifetime_score >= 0),
  is_pro_claimed bool not null default false,
  updated_at timestamptz not null default now()
);

-- Keep updated_at maintained by the database clock (never trust device clocks).
create or replace function public.set_game_saves_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_game_saves_updated_at on public.game_saves;
create trigger trg_game_saves_updated_at
  before update on public.game_saves
  for each row
  execute function public.set_game_saves_updated_at();

-- Enable Row Level Security and define explicit per-user policies.
-- No DELETE policy is granted to clients; deletion happens only via
-- the delete-account Edge Function (service role deleting auth.users,
-- which cascades to public.game_saves).
alter table public.game_saves enable row level security;

drop policy if exists "game_saves_select_own" on public.game_saves;
create policy "game_saves_select_own"
  on public.game_saves
  for select
  to authenticated
  using (auth.uid() = user_id);

drop policy if exists "game_saves_insert_own" on public.game_saves;
create policy "game_saves_insert_own"
  on public.game_saves
  for insert
  to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "game_saves_update_own" on public.game_saves;
create policy "game_saves_update_own"
  on public.game_saves
  for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Explicitly revoke DELETE from client roles as defense in depth.
revoke delete on table public.game_saves from anon, authenticated;

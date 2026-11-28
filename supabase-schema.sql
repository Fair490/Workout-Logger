-- =============================================================
--  Workout Log — Supabase database setup
--
--  How to run:
--    Supabase Dashboard → SQL Editor → New query → paste this
--    whole file → Run. It is safe to run more than once.
-- =============================================================

-- -------------------------------------------------------------
-- 1. Table: one row per logged set
--    user_id defaults to auth.uid(), so inserts are always tied
--    to the signed-in user.
-- -------------------------------------------------------------
create table if not exists public.workout_sets (
  id            uuid        primary key default gen_random_uuid(),
  user_id       uuid        not null default auth.uid()
                            references auth.users (id) on delete cascade,
  workout_date  date        not null,
  day_key       text        not null,          -- mon, tue, wed, thu, fri, sat, sun
  exercise_key  text        not null,          -- stable exercise id from the app
  set_number    integer     not null check (set_number > 0),
  weight_kg     numeric(6,2) not null,         -- 0 = bodyweight, negative = assisted
  reps          integer     not null check (reps > 0),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  -- The app upserts on this exact combination, so editing a set
  -- updates the existing row instead of creating a duplicate.
  constraint workout_sets_set_unique
    unique (user_id, workout_date, day_key, exercise_key, set_number)
);

-- -------------------------------------------------------------
-- 2. Indexes used by the progress page and "previous sets" lookup
-- -------------------------------------------------------------
create index if not exists workout_sets_exercise_history_idx
  on public.workout_sets (user_id, exercise_key, workout_date desc, set_number);

create index if not exists workout_sets_date_idx
  on public.workout_sets (user_id, workout_date desc);

-- -------------------------------------------------------------
-- 3. Keep updated_at accurate on every UPDATE
-- -------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists workout_sets_touch_updated_at on public.workout_sets;

create trigger workout_sets_touch_updated_at
  before update on public.workout_sets
  for each row
  execute function public.touch_updated_at();

-- -------------------------------------------------------------
-- 4. Row Level Security: each user sees only their own rows
-- -------------------------------------------------------------
alter table public.workout_sets enable row level security;

drop policy if exists "Users can read their own sets"   on public.workout_sets;
drop policy if exists "Users can insert their own sets" on public.workout_sets;
drop policy if exists "Users can update their own sets" on public.workout_sets;
drop policy if exists "Users can delete their own sets" on public.workout_sets;

create policy "Users can read their own sets"
  on public.workout_sets
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can insert their own sets"
  on public.workout_sets
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update their own sets"
  on public.workout_sets
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users can delete their own sets"
  on public.workout_sets
  for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- -------------------------------------------------------------
-- 5. API permissions
--    The browser only ever uses the anon / publishable key.
--    Signed-in users get access through RLS; anon gets nothing.
-- -------------------------------------------------------------
revoke all on table public.workout_sets from anon;
grant select, insert, update, delete on table public.workout_sets to authenticated;

-- -------------------------------------------------------------
-- 6. Optional sanity check (run separately if you like)
-- -------------------------------------------------------------
-- select workout_date, day_key, exercise_key, set_number, weight_kg, reps
-- from public.workout_sets
-- order by workout_date desc, set_number
-- limit 20;

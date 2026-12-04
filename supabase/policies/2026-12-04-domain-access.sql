-- Reap events dashboard: who can read and write the `events` table.
--   Read:  @reap.hk accounts + the shared Kraken viewer login (kraken@viewer.reap.hk)
--   Write: @reap.hk accounts only
-- Before this, any signed-in account (any email) could read and write everything.
-- Pair with: Authentication → "Allow new users to sign up" OFF, so only accounts the
-- dashboard owner creates exist (nobody can register as someone@reap.hk on their own).
-- Run once in Supabase → SQL Editor. Safe to re-run. Undo: 2026-12-04-domain-access-undo.sql

begin;

alter table public.events enable row level security;

-- 1. Drop the old policies on events ("any signed-in user can read + write")
do $$
declare p record;
begin
  for p in select policyname from pg_policies where schemaname = 'public' and tablename = 'events' loop
    execute format('drop policy %I on public.events', p.policyname);
  end loop;
end $$;

drop function if exists public.current_email_domain();

-- 2. The signed-in user's email (read from auth.users, lower-cased)
create or replace function public.current_user_email()
returns text
language sql stable security definer
set search_path = ''
as $$
  select lower(u.email) from auth.users u where u.id = auth.uid()
$$;
revoke all on function public.current_user_email() from public, anon;
grant execute on function public.current_user_email() to authenticated;

-- 3. New policies
create policy "read: reap.hk + kraken viewer" on public.events
  for select to authenticated
  using (public.current_user_email() like '%@reap.hk'
         or public.current_user_email() = 'kraken@viewer.reap.hk');

create policy "insert: reap.hk only" on public.events
  for insert to authenticated
  with check (public.current_user_email() like '%@reap.hk');

create policy "update: reap.hk only" on public.events
  for update to authenticated
  using (public.current_user_email() like '%@reap.hk')
  with check (public.current_user_email() like '%@reap.hk');

create policy "delete: reap.hk only" on public.events
  for delete to authenticated
  using (public.current_user_email() like '%@reap.hk');

commit;

-- 4. Check: should list exactly the four policies above
select policyname, cmd, roles from pg_policies where schemaname = 'public' and tablename = 'events';

-- Undo 2026-12-04-domain-access.sql: back to "any signed-in account can read + write".
-- (That is the old, open behaviour. Only use it if the new rules lock out people who need access.)

begin;

drop policy if exists "read: reap.hk + kraken viewer" on public.events;
drop policy if exists "insert: reap.hk only" on public.events;
drop policy if exists "update: reap.hk only" on public.events;
drop policy if exists "delete: reap.hk only" on public.events;

create policy "authenticated read" on public.events for select to authenticated using (true);
create policy "authenticated write" on public.events for all to authenticated using (true) with check (true);

drop function if exists public.current_user_email();

commit;

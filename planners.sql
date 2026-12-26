-- Run once on a new Supabase project for Akesis.
begin;
create table public.planners (
 owner uuid primary key references auth.users(id) on delete cascade,
 revision bigint not null check (revision > 0),
 entries jsonb not null check (jsonb_typeof(entries) = 'array')
);
alter table public.planners enable row level security;
revoke all on public.planners from anon, authenticated;
grant select, insert, update on public.planners to authenticated;
create policy own_planner on public.planners for all to authenticated
 using ((select auth.uid()) = owner)
 with check ((select auth.uid()) = owner);
commit;

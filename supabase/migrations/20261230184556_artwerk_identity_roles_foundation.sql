-- Recovered from the exact SQL statement recorded in the hosted Supabase migration ledger.
-- Original migration: 20261230184556 artwerk_identity_roles_foundation
-- Do not edit this historical migration. Add a new migration for future changes.


begin;
create schema if not exists private;
revoke all on schema private from public, anon, authenticated, service_role;
grant usage on schema private to authenticated;

create table public.user_roles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('buyer','artist','admin')),
  created_at timestamptz not null default now(),
  unique (user_id, role)
);
create index user_roles_user_id_idx on public.user_roles(user_id);
alter table public.user_roles enable row level security;
revoke all on public.user_roles from public, anon, authenticated, service_role;
grant select on public.user_roles to authenticated;
grant all on public.user_roles to service_role;

create or replace function private.has_role(p_user_id uuid, p_role text)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.user_roles ur where ur.user_id = p_user_id and ur.role = p_role);
$$;
revoke all on function private.has_role(uuid,text) from public, anon, authenticated, service_role;
grant execute on function private.has_role(uuid,text) to authenticated;
create policy user_roles_select_self_or_admin on public.user_roles for select to authenticated
using (user_id = (select auth.uid()) or (select private.has_role((select auth.uid()), 'admin')));
commit;

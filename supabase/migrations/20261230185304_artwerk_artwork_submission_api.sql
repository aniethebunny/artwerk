-- Recovered from the exact SQL statement recorded in the hosted Supabase migration ledger.
-- Original migration: 20261230185304 artwerk_artwork_submission_api
-- Do not edit this historical migration. Add a new migration for future changes.


create or replace function public.submit_artwork_for_review(p_artwork_id uuid)
returns boolean
language sql
security invoker
set search_path = ''
as $$ select private.submit_artwork_for_review(p_artwork_id); $$;
revoke all on function public.submit_artwork_for_review(uuid) from public, anon, service_role;
grant execute on function public.submit_artwork_for_review(uuid) to authenticated;


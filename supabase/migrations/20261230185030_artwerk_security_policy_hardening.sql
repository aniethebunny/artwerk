-- Recovered from the exact SQL statement recorded in the hosted Supabase migration ledger.
-- Original migration: 20261230185030 artwerk_security_policy_hardening
-- Do not edit this historical migration. Add a new migration for future changes.


begin;

-- Keep privileged implementations in the non-exposed schema.
alter function public.admin_review_artist_application(uuid,text) set schema private;
alter function public.admin_review_artwork(uuid,text) set schema private;

create or replace function public.admin_review_artist_application(p_application_id uuid, p_decision text)
returns jsonb
language sql
security invoker
set search_path = ''
as $$ select private.admin_review_artist_application(p_application_id, p_decision); $$;
revoke all on function public.admin_review_artist_application(uuid,text) from public, anon, service_role;
grant execute on function public.admin_review_artist_application(uuid,text) to authenticated;

create or replace function public.admin_review_artwork(p_artwork_id uuid, p_decision text)
returns boolean
language sql
security invoker
set search_path = ''
as $$ select private.admin_review_artwork(p_artwork_id, p_decision); $$;
revoke all on function public.admin_review_artwork(uuid,text) from public, anon, service_role;
grant execute on function public.admin_review_artwork(uuid,text) to authenticated;

create index if not exists artist_applications_reviewed_by_idx on public.artist_applications(reviewed_by);

-- Applications: combine owner and administrator access per operation.
drop policy if exists applications_admin_all on public.artist_applications;
drop policy if exists applications_insert_owner on public.artist_applications;
drop policy if exists applications_update_pending_owner on public.artist_applications;

create policy applications_insert_owner_or_admin on public.artist_applications for insert to authenticated
with check (
  (user_id = (select auth.uid()) and status = 'pending' and reviewed_by is null and reviewed_at is null)
  or (select private.has_role((select auth.uid()), 'admin'))
);
create policy applications_update_owner_or_admin on public.artist_applications for update to authenticated
using (
  (user_id = (select auth.uid()) and status = 'pending')
  or (select private.has_role((select auth.uid()), 'admin'))
)
with check (
  ((user_id = (select auth.uid()) and status = 'pending' and reviewed_by is null and reviewed_at is null)
  or (select private.has_role((select auth.uid()), 'admin')))
);
create policy applications_delete_admin on public.artist_applications for delete to authenticated
using ((select private.has_role((select auth.uid()), 'admin')));

-- Artists: public and signed-in access are expressed separately to avoid exposing the private helper to anon.
drop policy if exists artists_public_select on public.artists;
drop policy if exists artists_owner_select on public.artists;
drop policy if exists artists_owner_update on public.artists;
drop policy if exists artists_admin_all on public.artists;

create policy artists_public_select on public.artists for select to anon
using (approval_status = 'approved');
create policy artists_authenticated_select on public.artists for select to authenticated
using (
  approval_status = 'approved'
  or user_id = (select auth.uid())
  or (select private.has_role((select auth.uid()), 'admin'))
);
create policy artists_update_owner_or_admin on public.artists for update to authenticated
using (
  (user_id = (select auth.uid()) and approval_status = 'approved')
  or (select private.has_role((select auth.uid()), 'admin'))
)
with check (
  (user_id = (select auth.uid()) and approval_status = 'approved')
  or (select private.has_role((select auth.uid()), 'admin'))
);
create policy artists_insert_admin on public.artists for insert to authenticated
with check ((select private.has_role((select auth.uid()), 'admin')));
create policy artists_delete_admin on public.artists for delete to authenticated
using ((select private.has_role((select auth.uid()), 'admin')));

-- Artwork: artists may only modify drafts; moderation is restricted to administrators.
drop policy if exists artworks_public_select on public.artworks;
drop policy if exists artworks_owner_select on public.artworks;
drop policy if exists artworks_owner_insert_draft on public.artworks;
drop policy if exists artworks_owner_update_draft on public.artworks;
drop policy if exists artworks_admin_all on public.artworks;

create policy artworks_public_select on public.artworks for select to anon
using (approval_status = 'approved' and availability_status = 'available');
create policy artworks_authenticated_select on public.artworks for select to authenticated
using (
  (approval_status = 'approved' and availability_status = 'available')
  or exists (select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid()))
  or (select private.has_role((select auth.uid()), 'admin'))
);
create policy artworks_insert_owner_or_admin on public.artworks for insert to authenticated
with check (
  ((approval_status = 'draft') and exists (
    select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid()) and ar.approval_status = 'approved'
  ))
  or (select private.has_role((select auth.uid()), 'admin'))
);
create policy artworks_update_owner_or_admin on public.artworks for update to authenticated
using (
  (approval_status in ('draft','rejected') and exists (
    select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid())
  ))
  or (select private.has_role((select auth.uid()), 'admin'))
)
with check (
  (approval_status in ('draft','rejected') and exists (
    select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid())
  ))
  or (select private.has_role((select auth.uid()), 'admin'))
);
create policy artworks_delete_admin on public.artworks for delete to authenticated
using ((select private.has_role((select auth.uid()), 'admin')));

create or replace function private.submit_artwork_for_review(p_artwork_id uuid)
returns boolean language plpgsql security definer set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_updated integer;
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  update public.artworks a
     set approval_status = 'pending', updated_at = pg_catalog.now()
   where a.id = p_artwork_id and a.approval_status in ('draft','rejected')
     and exists (
       select 1 from public.artists ar
       where ar.id = a.artist_id and ar.user_id = v_user_id and ar.approval_status = 'approved'
     );
  get diagnostics v_updated = row_count;
  return v_updated = 1;
end;
$$;
revoke all on function private.submit_artwork_for_review(uuid) from public, anon, authenticated, service_role;
grant execute on function private.submit_artwork_for_review(uuid) to authenticated;

-- Curated collections: separate public reads from admin writes.
drop policy if exists curated_sets_public_select on public.curated_sets;
drop policy if exists curated_sets_admin_all on public.curated_sets;
create policy curated_sets_public_select on public.curated_sets for select to anon
using (status = 'published');
create policy curated_sets_authenticated_select on public.curated_sets for select to authenticated
using (status = 'published' or (select private.has_role((select auth.uid()), 'admin')));
create policy curated_sets_admin_insert on public.curated_sets for insert to authenticated
with check ((select private.has_role((select auth.uid()), 'admin')));
create policy curated_sets_admin_update on public.curated_sets for update to authenticated
using ((select private.has_role((select auth.uid()), 'admin')))
with check ((select private.has_role((select auth.uid()), 'admin')));
create policy curated_sets_admin_delete on public.curated_sets for delete to authenticated
using ((select private.has_role((select auth.uid()), 'admin')));

drop policy if exists curated_set_items_public_select on public.curated_set_items;
drop policy if exists curated_set_items_admin_all on public.curated_set_items;
create policy curated_set_items_public_select on public.curated_set_items for select to anon
using (
  exists (select 1 from public.curated_sets cs where cs.id = set_id and cs.status = 'published')
  and exists (select 1 from public.artworks a where a.id = artwork_id and a.approval_status = 'approved' and a.availability_status = 'available')
);
create policy curated_set_items_authenticated_select on public.curated_set_items for select to authenticated
using (
  (exists (select 1 from public.curated_sets cs where cs.id = set_id and cs.status = 'published')
   and exists (select 1 from public.artworks a where a.id = artwork_id and a.approval_status = 'approved' and a.availability_status = 'available'))
  or (select private.has_role((select auth.uid()), 'admin'))
);
create policy curated_set_items_admin_insert on public.curated_set_items for insert to authenticated
with check ((select private.has_role((select auth.uid()), 'admin')));
create policy curated_set_items_admin_update on public.curated_set_items for update to authenticated
using ((select private.has_role((select auth.uid()), 'admin')))
with check ((select private.has_role((select auth.uid()), 'admin')));
create policy curated_set_items_admin_delete on public.curated_set_items for delete to authenticated
using ((select private.has_role((select auth.uid()), 'admin')));

-- Buyers can read their own enquiries; artists can read enquiries addressed to them.
drop policy if exists enquiries_buyer_select on public.enquiries;
drop policy if exists enquiries_artist_select on public.enquiries;
drop policy if exists enquiries_admin_select on public.enquiries;
create policy enquiries_select_buyer_artist_admin on public.enquiries for select to authenticated
using (
  buyer_user_id = (select auth.uid())
  or exists (select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid()))
  or (select private.has_role((select auth.uid()), 'admin'))
);
grant update(status) on public.enquiries to authenticated;
create policy enquiries_update_artist_admin on public.enquiries for update to authenticated
using (
  exists (select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid()))
  or (select private.has_role((select auth.uid()), 'admin'))
)
with check (
  exists (select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid()))
  or (select private.has_role((select auth.uid()), 'admin'))
);

commit;

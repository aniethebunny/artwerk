-- Recovered from the exact SQL statement recorded in the hosted Supabase migration ledger.
-- Original migration: 20261230184656 artwerk_storage_buckets_policies
-- Do not edit this historical migration. Add a new migration for future changes.


begin;
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
 ('artwork-pending','artwork-pending',false,15728640,array['image/jpeg','image/png','image/webp']),
 ('artwork-public','artwork-public',true,15728640,array['image/jpeg','image/png','image/webp']),
 ('artist-assets','artist-assets',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy artwerk_pending_upload_owner on storage.objects
for insert to authenticated
with check (
  bucket_id = 'artwork-pending'
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and exists (select 1 from public.artists ar where ar.user_id = (select auth.uid()) and ar.approval_status = 'approved')
);
create policy artwerk_pending_read_owner_admin on storage.objects
for select to authenticated
using (
  bucket_id = 'artwork-pending'
  and (
    (storage.foldername(name))[1] = (select auth.uid())::text
    or (select private.has_role((select auth.uid()), 'admin'))
  )
);
create policy artwerk_pending_update_owner on storage.objects
for update to authenticated
using (bucket_id = 'artwork-pending' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'artwork-pending' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy artwerk_pending_delete_owner on storage.objects
for delete to authenticated
using (bucket_id = 'artwork-pending' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy artwerk_public_artwork_read on storage.objects
for select to anon, authenticated
using (bucket_id = 'artwork-public');

create policy artwerk_artist_assets_read on storage.objects
for select to anon, authenticated
using (bucket_id = 'artist-assets');
create policy artwerk_artist_assets_insert_owner on storage.objects
for insert to authenticated
with check (bucket_id = 'artist-assets' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy artwerk_artist_assets_update_owner on storage.objects
for update to authenticated
using (bucket_id = 'artist-assets' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'artist-assets' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy artwerk_artist_assets_delete_owner on storage.objects
for delete to authenticated
using (bucket_id = 'artist-assets' and (storage.foldername(name))[1] = (select auth.uid())::text);
commit;


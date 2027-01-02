-- Recovered from the exact SQL statement recorded in the hosted Supabase migration ledger.
-- Original migration: 20261230184728 artwerk_admin_review_workflows
-- Do not edit this historical migration. Add a new migration for future changes.


begin;
create or replace function public.admin_review_artist_application(
  p_application_id uuid,
  p_decision text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := auth.uid();
  v_app public.artist_applications%rowtype;
  v_data jsonb;
  v_artist_id uuid;
begin
  if v_admin is null or not exists (
    select 1 from public.user_roles ur where ur.user_id = v_admin and ur.role = 'admin'
  ) then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  if p_decision not in ('approved','rejected') then
    raise exception 'Decision must be approved or rejected' using errcode = '22023';
  end if;

  select * into v_app
  from public.artist_applications
  where id = p_application_id and status = 'pending'
  for update;

  if not found then
    raise exception 'Pending application not found' using errcode = 'P0002';
  end if;

  v_data := v_app.application_data;

  if p_decision = 'approved' then
    if exists (select 1 from public.artists ar where ar.user_id = v_app.user_id) then
      raise exception 'This user already has an artist profile' using errcode = '23505';
    end if;

    insert into public.artists (
      user_id, application_id, display_name, primary_medium,
      biography, location, website, social_links, approval_status
    ) values (
      v_app.user_id,
      v_app.id,
      coalesce(nullif(pg_catalog.btrim(v_data ->> 'preferred_display_name'), ''), nullif(pg_catalog.btrim(v_data ->> 'full_name'), ''), 'Artist'),
      nullif(pg_catalog.btrim(v_data ->> 'primary_medium'), ''),
      nullif(pg_catalog.btrim(v_data ->> 'biography'), ''),
      nullif(pg_catalog.btrim(v_data ->> 'location'), ''),
      nullif(pg_catalog.btrim(coalesce(v_data ->> 'portfolio_url', v_data ->> 'website')), ''),
      coalesce(v_data -> 'social_links', '{}'::jsonb),
      'approved'
    ) returning id into v_artist_id;

    insert into public.user_roles(user_id, role)
    values (v_app.user_id, 'artist')
    on conflict (user_id, role) do nothing;
  end if;

  update public.artist_applications
  set status = p_decision, reviewed_by = v_admin, reviewed_at = pg_catalog.now()
  where id = v_app.id;

  return jsonb_build_object('application_id', v_app.id, 'status', p_decision, 'artist_id', v_artist_id);
end;
$$;
revoke all on function public.admin_review_artist_application(uuid,text) from public, anon, service_role;
grant execute on function public.admin_review_artist_application(uuid,text) to authenticated;

create or replace function public.admin_review_artwork(
  p_artwork_id uuid,
  p_decision text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := auth.uid();
  v_count integer;
begin
  if v_admin is null or not exists (
    select 1 from public.user_roles ur where ur.user_id = v_admin and ur.role = 'admin'
  ) then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  if p_decision not in ('approved','rejected') then
    raise exception 'Decision must be approved or rejected' using errcode = '22023';
  end if;

  update public.artworks
  set approval_status = p_decision, updated_at = pg_catalog.now()
  where id = p_artwork_id and approval_status = 'pending';
  get diagnostics v_count = row_count;
  return v_count = 1;
end;
$$;
revoke all on function public.admin_review_artwork(uuid,text) from public, anon, service_role;
grant execute on function public.admin_review_artwork(uuid,text) to authenticated;
commit;


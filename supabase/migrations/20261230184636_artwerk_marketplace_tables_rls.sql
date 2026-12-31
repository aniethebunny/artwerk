-- Recovered from the exact SQL statement recorded in the hosted Supabase migration ledger.
-- Original migration: 20261230184636 artwerk_marketplace_tables_rls
-- Do not edit this historical migration. Add a new migration for future changes.


begin;

create or replace function private.set_updated_at()
returns trigger language plpgsql set search_path = ''
as $$ begin new.updated_at = pg_catalog.now(); return new; end; $$;
revoke all on function private.set_updated_at() from public, anon, authenticated, service_role;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text check (full_name is null or char_length(full_name) <= 120),
  avatar_url text check (avatar_url is null or char_length(avatar_url) <= 2048),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.artist_applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  application_data jsonb not null check (jsonb_typeof(application_data) = 'object'),
  status text not null default 'pending' check (status in ('pending','approved','rejected','withdrawn')),
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((status in ('pending','withdrawn') and reviewed_by is null and reviewed_at is null)
      or (status in ('approved','rejected') and reviewed_by is not null and reviewed_at is not null))
);
create index artist_applications_user_id_idx on public.artist_applications(user_id);
create index artist_applications_status_created_idx on public.artist_applications(status, created_at desc);

create table public.artists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete restrict,
  application_id uuid unique references public.artist_applications(id) on delete set null,
  display_name text not null check (char_length(display_name) between 1 and 120),
  primary_medium text check (primary_medium is null or char_length(primary_medium) <= 120),
  biography text check (biography is null or char_length(biography) <= 5000),
  location text check (location is null or char_length(location) <= 160),
  website text check (website is null or char_length(website) <= 2048),
  social_links jsonb not null default '{}'::jsonb check (jsonb_typeof(social_links) = 'object'),
  approval_status text not null default 'pending' check (approval_status in ('pending','approved','rejected','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index artists_user_id_idx on public.artists(user_id);
create index artists_public_idx on public.artists(approval_status, display_name);

create table public.artworks (
  id uuid primary key default gen_random_uuid(),
  artist_id uuid not null references public.artists(id) on delete restrict,
  title text not null check (char_length(title) between 1 and 180),
  description text check (description is null or char_length(description) <= 10000),
  medium text not null check (char_length(medium) between 1 and 120),
  category text check (category is null or char_length(category) <= 120),
  price_myr numeric(10,2) not null check (price_myr > 0),
  image_path text,
  dimensions text check (dimensions is null or char_length(dimensions) <= 120),
  year_created integer check (year_created is null or year_created between 1 and extract(year from now())::integer),
  framing_details text check (framing_details is null or char_length(framing_details) <= 500),
  approval_status text not null default 'draft' check (approval_status in ('draft','pending','approved','rejected')),
  availability_status text not null default 'available' check (availability_status in ('available','reserved','sold','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index artworks_artist_id_idx on public.artworks(artist_id);
create index artworks_public_idx on public.artworks(approval_status, availability_status, created_at desc);
create index artworks_category_medium_idx on public.artworks(category, medium);

create table public.curated_sets (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 180),
  theme text check (theme is null or char_length(theme) <= 160),
  description text check (description is null or char_length(description) <= 5000),
  price_myr numeric(10,2) check (price_myr is null or price_myr > 0),
  image_path text,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index curated_sets_status_idx on public.curated_sets(status, created_at desc);

create table public.curated_set_items (
  id uuid primary key default gen_random_uuid(),
  set_id uuid not null references public.curated_sets(id) on delete cascade,
  artwork_id uuid not null references public.artworks(id) on delete restrict,
  display_order integer not null default 0 check (display_order >= 0),
  created_at timestamptz not null default now(),
  unique (set_id, artwork_id)
);
create index curated_set_items_set_order_idx on public.curated_set_items(set_id, display_order);
create index curated_set_items_artwork_idx on public.curated_set_items(artwork_id);

create table public.enquiries (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid not null references public.artworks(id) on delete restrict,
  artist_id uuid not null references public.artists(id) on delete restrict,
  buyer_user_id uuid references auth.users(id) on delete set null,
  buyer_name text not null check (char_length(buyer_name) between 1 and 120),
  buyer_email text not null check (char_length(buyer_email) between 3 and 320),
  message text not null check (char_length(message) between 10 and 5000),
  status text not null default 'new' check (status in ('new','read','replied','closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index enquiries_buyer_user_id_idx on public.enquiries(buyer_user_id, created_at desc);
create index enquiries_artist_id_idx on public.enquiries(artist_id, created_at desc);
create index enquiries_artwork_id_idx on public.enquiries(artwork_id);

create or replace function private.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, nullif(pg_catalog.btrim(new.raw_user_meta_data ->> 'full_name'), ''))
  on conflict (id) do nothing;
  insert into public.user_roles (user_id, role)
  values (new.id, 'buyer') on conflict (user_id, role) do nothing;
  return new;
end;
$$;
revoke all on function private.handle_new_user() from public, anon, authenticated, service_role;
create trigger on_auth_user_created after insert on auth.users
for each row execute function private.handle_new_user();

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
   where a.id = p_artwork_id and a.approval_status = 'draft'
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

create trigger profiles_set_updated_at before update on public.profiles for each row execute function private.set_updated_at();
create trigger applications_set_updated_at before update on public.artist_applications for each row execute function private.set_updated_at();
create trigger artists_set_updated_at before update on public.artists for each row execute function private.set_updated_at();
create trigger artworks_set_updated_at before update on public.artworks for each row execute function private.set_updated_at();
create trigger curated_sets_set_updated_at before update on public.curated_sets for each row execute function private.set_updated_at();
create trigger enquiries_set_updated_at before update on public.enquiries for each row execute function private.set_updated_at();

alter table public.profiles enable row level security;
alter table public.artist_applications enable row level security;
alter table public.artists enable row level security;
alter table public.artworks enable row level security;
alter table public.curated_sets enable row level security;
alter table public.curated_set_items enable row level security;
alter table public.enquiries enable row level security;

revoke all on public.profiles, public.artist_applications, public.artists, public.artworks, public.curated_sets, public.curated_set_items, public.enquiries from public, anon, authenticated, service_role;
grant select, update on public.profiles to authenticated;
grant select, insert, update on public.artist_applications, public.artists, public.artworks to authenticated;
grant select, insert, update, delete on public.curated_sets, public.curated_set_items to authenticated;
grant select on public.enquiries to authenticated;
grant select on public.artists, public.artworks, public.curated_sets, public.curated_set_items to anon, authenticated;
grant all on public.profiles, public.artist_applications, public.artists, public.artworks, public.curated_sets, public.curated_set_items, public.enquiries to service_role;

create policy profiles_select_self_or_admin on public.profiles for select to authenticated
using (id = (select auth.uid()) or (select private.has_role((select auth.uid()), 'admin')));
create policy profiles_update_self_or_admin on public.profiles for update to authenticated
using (id = (select auth.uid()) or (select private.has_role((select auth.uid()), 'admin')))
with check (id = (select auth.uid()) or (select private.has_role((select auth.uid()), 'admin')));

create policy applications_select_owner_or_admin on public.artist_applications for select to authenticated
using (user_id = (select auth.uid()) or (select private.has_role((select auth.uid()), 'admin')));
create policy applications_insert_owner on public.artist_applications for insert to authenticated
with check (user_id = (select auth.uid()) and status = 'pending' and reviewed_by is null and reviewed_at is null);
create policy applications_update_pending_owner on public.artist_applications for update to authenticated
using (user_id = (select auth.uid()) and status = 'pending')
with check (user_id = (select auth.uid()) and status = 'pending' and reviewed_by is null and reviewed_at is null);
create policy applications_admin_all on public.artist_applications for all to authenticated
using ((select private.has_role((select auth.uid()), 'admin')))
with check ((select private.has_role((select auth.uid()), 'admin')));

create policy artists_public_select on public.artists for select to anon, authenticated
using (approval_status = 'approved');
create policy artists_owner_select on public.artists for select to authenticated
using (user_id = (select auth.uid()));
create policy artists_owner_update on public.artists for update to authenticated
using (user_id = (select auth.uid()) and approval_status = 'approved')
with check (user_id = (select auth.uid()) and approval_status = 'approved');
create policy artists_admin_all on public.artists for all to authenticated
using ((select private.has_role((select auth.uid()), 'admin')))
with check ((select private.has_role((select auth.uid()), 'admin')));

create policy artworks_public_select on public.artworks for select to anon, authenticated
using (approval_status = 'approved' and availability_status = 'available');
create policy artworks_owner_select on public.artworks for select to authenticated
using (exists (select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid())));
create policy artworks_owner_insert_draft on public.artworks for insert to authenticated
with check (approval_status = 'draft' and exists (
  select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid()) and ar.approval_status = 'approved'
));
create policy artworks_owner_update_draft on public.artworks for update to authenticated
using (approval_status = 'draft' and exists (select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid())))
with check (approval_status = 'draft' and exists (select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid())));
create policy artworks_admin_all on public.artworks for all to authenticated
using ((select private.has_role((select auth.uid()), 'admin')))
with check ((select private.has_role((select auth.uid()), 'admin')));

create policy curated_sets_public_select on public.curated_sets for select to anon, authenticated
using (status = 'published');
create policy curated_sets_admin_all on public.curated_sets for all to authenticated
using ((select private.has_role((select auth.uid()), 'admin')))
with check ((select private.has_role((select auth.uid()), 'admin')));

create policy curated_set_items_public_select on public.curated_set_items for select to anon, authenticated
using (
  exists (select 1 from public.curated_sets cs where cs.id = set_id and cs.status = 'published')
  and exists (select 1 from public.artworks a where a.id = artwork_id and a.approval_status = 'approved' and a.availability_status = 'available')
);
create policy curated_set_items_admin_all on public.curated_set_items for all to authenticated
using ((select private.has_role((select auth.uid()), 'admin')))
with check ((select private.has_role((select auth.uid()), 'admin')));

create policy enquiries_buyer_select on public.enquiries for select to authenticated
using (buyer_user_id = (select auth.uid()));
create policy enquiries_artist_select on public.enquiries for select to authenticated
using (exists (select 1 from public.artists ar where ar.id = artist_id and ar.user_id = (select auth.uid())));
create policy enquiries_admin_select on public.enquiries for select to authenticated
using ((select private.has_role((select auth.uid()), 'admin')));

commit;

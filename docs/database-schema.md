# ArtWerk Database Schema

**Status:** Proposed – Pending Review  
**Database:** Supabase PostgreSQL  
**Project:** ArtWerk  
**Currency:** MYR (Malaysian Ringgit)

## 1. Purpose

This document defines the proposed database structure for ArtWerk.

ArtWerk is an online marketplace designed to connect Malaysian artists with buyers. The database will support artist onboarding, artwork listings, artwork moderation, curated collections and buyer enquiries.

The schema is designed to support the existing HTML, Tailwind CSS and vanilla JavaScript frontend without requiring a framework migration.

This document is a design specification. It does not indicate that any database tables or migrations have been executed.

## 2. Database Design Principles

1. Use PostgreSQL UUID primary keys for application records.
2. Reference Supabase Auth users through `auth.users`.
3. Separate user identity from application roles.
4. Enforce ownership through database constraints and Row Level Security.
5. Separate artwork moderation status from artwork availability.
6. Store image paths in PostgreSQL rather than relying on permanent public URLs.
7. Use explicit constraints for financial values and status fields.
8. Preserve records where deletion would compromise transaction or audit history.
9. Keep payment processing and subscription billing outside the initial MVP.
10. Use version-controlled database migrations.

## 3. Identity and Access Management

### 3.1 profiles

Stores additional information associated with an authenticated user.

| Column | Type | Rules |
|---|---|---|
| id | UUID | Primary key, references auth.users(id), cascade on user deletion |
| full_name | TEXT | Nullable |
| avatar_url | TEXT | Nullable |
| created_at | TIMESTAMPTZ | NOT NULL, default now() |
| updated_at | TIMESTAMPTZ | NOT NULL, default now() |

A profile must correspond to an existing Supabase Auth user.

Email addresses should be obtained from Supabase Auth rather than duplicated unnecessarily in this table.

### 3.2 user_roles

Stores application-level roles.

| Column | Type | Rules |
|---|---|---|
| id | UUID | Primary key, default gen_random_uuid() |
| user_id | UUID | NOT NULL, references auth.users(id) |
| role | TEXT | NOT NULL, restricted to buyer, artist or admin |
| created_at | TIMESTAMPTZ | NOT NULL, default now() |

Constraints:

- Unique combination of user_id and role.
- A user cannot assign themselves an admin role.
- Role assignment must be performed through a trusted administrative process.
- Users must not be allowed to modify their own role records.

A user may have more than one role if the application requirements permit it.

## 4. Artist Management

### 4.1 artist_applications

Stores applications submitted by individuals who want to become participating artists.

| Column | Type | Rules |
|---|---|---|
| id | UUID | Primary key, default gen_random_uuid() |
| user_id | UUID | NOT NULL, references auth.users(id) |
| application_data | JSONB | NOT NULL |
| status | TEXT | NOT NULL, default pending |
| reviewed_by | UUID | Nullable, references auth.users(id) |
| reviewed_at | TIMESTAMPTZ | Nullable |
| created_at | TIMESTAMPTZ | NOT NULL, default now() |
| updated_at | TIMESTAMPTZ | NOT NULL, default now() |

Allowed application statuses:

- pending
- approved
- rejected
- withdrawn

The application_data object may contain:

- Full name
- Preferred display name
- Primary artistic medium
- Biography
- Location
- Portfolio URL
- Social media links
- Additional application information

The application form must validate required fields before submission.

Only authorised administrators may approve or reject applications.

### 4.2 artists

Stores approved artist profiles.

| Column | Type | Rules |
|---|---|---|
| id | UUID | Primary key, default gen_random_uuid() |
| user_id | UUID | NOT NULL, references auth.users(id) |
| application_id | UUID | Nullable, references artist_applications(id) |
| display_name | TEXT | NOT NULL |
| primary_medium | TEXT | Nullable |
| biography | TEXT | Nullable |
| location | TEXT | Nullable |
| website | TEXT | Nullable |
| social_links | JSONB | Nullable |
| approval_status | TEXT | NOT NULL, default pending |
| created_at | TIMESTAMPTZ | NOT NULL, default now() |
| updated_at | TIMESTAMPTZ | NOT NULL, default now() |

Allowed approval statuses:

- pending
- approved
- rejected
- suspended

Constraints:

- Each user may have only one artist profile.
- An application may be associated with only one artist profile.
- Artist ownership must be verified using the authenticated user's ID.
- Artists cannot approve or suspend their own profiles.

Only approved artist profiles should appear in the public artist directory.

## 5. Artwork Management

### 5.1 artworks

Stores artwork listings submitted by participating artists.

| Column | Type | Rules |
|---|---|---|
| id | UUID | Primary key, default gen_random_uuid() |
| artist_id | UUID | NOT NULL, references artists(id) |
| title | TEXT | NOT NULL |
| description | TEXT | Nullable |
| medium | TEXT | NOT NULL |
| category | TEXT | Nullable |
| price_myr | NUMERIC(10,2) | NOT NULL, greater than zero |
| image_path | TEXT | Nullable during draft creation |
| dimensions | TEXT | Nullable |
| year_created | INTEGER | Nullable |
| framing_details | TEXT | Nullable |
| approval_status | TEXT | NOT NULL, default draft |
| availability_status | TEXT | NOT NULL, default available |
| created_at | TIMESTAMPTZ | NOT NULL, default now() |
| updated_at | TIMESTAMPTZ | NOT NULL, default now() |

Allowed approval statuses:

- draft
- pending
- approved
- rejected

Allowed availability statuses:

- available
- reserved
- sold
- archived

### Artwork Rules

Approval status and availability status must remain separate.

For example:

- A draft artwork is not publicly visible.
- A pending artwork is awaiting administrative review.
- An approved artwork may be publicly displayed.
- A sold artwork must not be presented as available.
- An archived artwork must not appear in active listings.

Additional constraints:

- Price must be greater than zero.
- Year created must be within a reasonable historical range and not exceed the current year.
- Only the owning artist may create and update their artwork records.
- Artists cannot directly change approval_status.
- Only authorised administrative operations may approve or reject artwork.
- Public visitors may only retrieve approved and available artwork.

## 6. Curated Collections

### 6.1 curated_sets

Stores collections assembled by ArtWerk administrators.

| Column | Type | Rules |
|---|---|---|
| id | UUID | Primary key, default gen_random_uuid() |
| title | TEXT | NOT NULL |
| theme | TEXT | Nullable |
| description | TEXT | Nullable |
| price_myr | NUMERIC(10,2) | Nullable, greater than zero when provided |
| image_path | TEXT | Nullable |
| status | TEXT | NOT NULL, default draft |
| created_at | TIMESTAMPTZ | NOT NULL, default now() |
| updated_at | TIMESTAMPTZ | NOT NULL, default now() |

Allowed statuses:

- draft
- published
- archived

### 6.2 curated_set_items

Connects artworks to curated collections.

| Column | Type | Rules |
|---|---|---|
| id | UUID | Primary key, default gen_random_uuid() |
| set_id | UUID | NOT NULL, references curated_sets(id) |
| artwork_id | UUID | NOT NULL, references artworks(id) |
| display_order | INTEGER | NOT NULL, default 0 |
| created_at | TIMESTAMPTZ | NOT NULL, default now() |

Constraints:

- Unique combination of set_id and artwork_id.
- display_order must be zero or greater.
- Only authorised administrators may manage collection membership.
- Public collections must not expose unapproved artwork.

The relationship between curated_sets and artworks is many-to-many.

## 7. Buyer Interaction

### 7.1 enquiries

Stores enquiries submitted by buyers regarding artwork.

| Column | Type | Rules |
|---|---|---|
| id | UUID | Primary key, default gen_random_uuid() |
| artwork_id | UUID | NOT NULL, references artworks(id) |
| artist_id | UUID | NOT NULL, references artists(id) |
| buyer_user_id | UUID | Nullable, references auth.users(id) |
| buyer_name | TEXT | NOT NULL |
| buyer_email | TEXT | NOT NULL |
| message | TEXT | NOT NULL |
| status | TEXT | NOT NULL, default new |
| created_at | TIMESTAMPTZ | NOT NULL, default now() |
| updated_at | TIMESTAMPTZ | NOT NULL, default now() |

Allowed enquiry statuses:

- new
- read
- replied
- closed

Rules:

- Anonymous visitors may submit enquiries through a controlled public submission mechanism.
- Authenticated buyers may submit enquiries linked to their account.
- Buyers may only access their own enquiries.
- Artists may access enquiries addressed to them.
- Artists cannot access enquiries belonging to other artists.
- Administrative access must be restricted to authorised administrators.
- Input validation and abuse protection must be implemented.

The artist_id must correspond to the artist who owns the referenced artwork. This relationship must be validated by the database or trusted server-side operation, not trusted from an unverified browser request.

## 8. Future Commercial Infrastructure

The following tables are intentionally deferred from the initial MVP.

They should only be implemented after ArtWerk has approved its commercial model.

### 8.1 plans

Proposed purpose: Define artist subscription plans.

Potential fields:

- code: TEXT, primary key
- name: TEXT, not null
- description: TEXT
- price_myr: NUMERIC(10,2)
- billing_interval: TEXT
- listing_limit: INTEGER
- is_active: BOOLEAN
- created_at: TIMESTAMPTZ
- updated_at: TIMESTAMPTZ

### 8.2 artist_subscriptions

Proposed purpose: Record artist subscription history.

Potential fields:

- id: UUID, primary key
- artist_id: UUID, references artists(id)
- plan_code: TEXT, references plans(code)
- status: TEXT
- starts_at: TIMESTAMPTZ
- ends_at: TIMESTAMPTZ
- provider: TEXT
- provider_subscription_id: TEXT
- created_at: TIMESTAMPTZ
- updated_at: TIMESTAMPTZ

### 8.3 payment_events

Proposed purpose: Maintain payment provider event records.

Potential fields:

- id: UUID, primary key
- provider: TEXT
- provider_event_id: TEXT
- event_type: TEXT
- processing_status: TEXT
- received_at: TIMESTAMPTZ
- processed_at: TIMESTAMPTZ

Provider event identifiers must be unique to prevent duplicate event processing.

Payment verification must happen server-side.

### Commercial Model Review

Before implementing subscriptions or payment functionality, ArtWerk must finalise:

- The three-month free period.
- Artist listing fees.
- Whether listing limits apply.
- Whether fees are monthly or annual.
- How payment failures affect listings.
- Whether existing listings remain active after subscription expiry.
- How direct artist payments are handled.
- The relationship between subscriptions and ArtWerk's 0% sales commission proposition.

No subscription billing or payment processing is included in the initial database implementation.

## 9. Storage Structure

Supabase Storage will hold artwork and artist images.

Proposed buckets:

### artwork-pending

Purpose:
- Temporary storage for artwork awaiting approval.
- Private access.
- Uploads restricted to authenticated artists.

### artwork-public

Purpose:
- Public display of approved artwork.
- Public read access.
- Upload and deletion restricted to authorised operations.

### artist-assets

Purpose:
- Artist profile images and related assets.
- Upload restricted to the owning artist.
- Public visibility only where the associated asset is intended for public display.

Database records should store the storage object path.

Access to private objects must be controlled through Storage policies and appropriately scoped signed URLs.

## 10. Database Constraints and Indexes

The implementation should include:

### Primary and Foreign Keys

Every application table must have a primary key.

Relationships must use foreign keys with explicitly selected deletion behaviour.

Use cascading deletion only when it is appropriate for dependent records. Preserve records such as enquiries and administrative history when deletion would compromise accountability.

### Unique Constraints

At minimum:

- profiles.id
- user_roles(user_id, role)
- artists.user_id
- artists.application_id, where not null
- curated_set_items(set_id, artwork_id)
- payment_events(provider, provider_event_id), when implemented

### Recommended Indexes

Create indexes for frequently queried fields:

- user_roles.user_id
- artist_applications.user_id
- artist_applications.status
- artists.user_id
- artists.approval_status
- artworks.artist_id
- artworks.approval_status
- artworks.availability_status
- artworks.created_at
- curated_set_items.set_id
- curated_set_items.artwork_id
- enquiries.artwork_id
- enquiries.artist_id
- enquiries.buyer_user_id
- enquiries.status

Index choices should be validated against actual query patterns.

## 11. Row Level Security Requirements

RLS must be enabled on every application table exposed through Supabase APIs.

Expected access principles:

- Anonymous visitors can read approved public artwork and artist profiles.
- Authenticated users can read and update their own permitted profile fields.
- Artists can manage only their own permitted artist and artwork records.
- Artists cannot change administrative approval fields.
- Buyers can access only their own enquiries.
- Artists can access enquiries addressed to them.
- Only authorised administrators can review applications and moderate artwork.
- Users cannot grant themselves administrative privileges.

Storage policies must enforce equivalent ownership and access restrictions.

The complete policy design is maintained separately in:

`docs/rls-policy-design.md`

## 12. Database Functions and Triggers

Potential database functions and triggers include:

- Automatically create a profile after successful user registration.
- Maintain updated_at timestamps.
- Validate artwork ownership.
- Validate the relationship between enquiries and artwork owners.
- Support controlled administrative operations.

Any function using SECURITY DEFINER must be reviewed carefully.

Requirements:

1. Set a safe search_path.
2. Restrict EXECUTE permissions.
3. Verify authorization using trusted identity information.
4. Never trust a caller-supplied administrator UUID.
5. Avoid exposing privileged operations to anon or authenticated users without proper authorization.

## 13. Migration Strategy

All schema changes must be maintained as version-controlled SQL migrations.

Proposed repository structure:

```text
supabase/
└── migrations/
    ├── 202701010001_identity_tables.sql
    ├── 202701010002_artist_tables.sql
    ├── 202701010003_artwork_tables.sql
    ├── 202701010004_collections_tables.sql
    ├── 202701010005_enquiries_table.sql
    └── 202701010006_rls_policies.sql
```

These filenames are examples. Actual migration timestamps must be generated when migrations are prepared.

Each migration must:

- Be reviewed before execution.
- Be tested in a safe environment.
- Avoid unnecessary destructive operations.
- Include appropriate constraints and indexes.
- Be documented.
- Be executed in a controlled order.

## 14. Implementation Status

| Component | Status |
|---|---|
| Identity schema | Proposed |
| Artist schema | Proposed |
| Artwork schema | Proposed |
| Curated collections | Proposed |
| Buyer enquiries | Proposed |
| Subscription infrastructure | Deferred |
| Payment infrastructure | Deferred |
| Storage buckets | Proposed |
| RLS policies | Specified separately |
| SQL migrations | Not yet implemented |

## 15. Change Control

This document does not authorise changes to the hosted Supabase database.

Explicit approval is required before:

- Creating or modifying hosted tables.
- Executing SQL migrations.
- Changing database permissions.
- Enabling or modifying production RLS policies.
- Creating or modifying Storage buckets.
- Deploying database functions.
- Deleting or modifying production data.

All database implementation must follow the project's security and approval requirements in `AGENT.md`.

---

**Project:** ArtWerk  
**Repository:** https://github.com/aniethebunny/artwerk  
**Database:** Supabase PostgreSQL  
**Document:** Database Schema  
**Status:** Proposed – Pending Review

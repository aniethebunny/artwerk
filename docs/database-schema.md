
# ArtWerk Database Schema

## 1. Identity

### profiles
- id: UUID, primary key, references auth.users.id
- full_name: text
- avatar_url: text
- created_at: timestamptz
- updated_at: timestamptz

### user_roles
- id: UUID, primary key
- user_id: UUID, references auth.users.id
- role: text
- created_at: timestamptz

Unique constraint: user_id + role.

## 2. Artist Management

### artist_applications
- id: UUID, primary key
- user_id: UUID, references auth.users.id
- application_data: JSONB
- status: text
- reviewed_by: UUID
- reviewed_at: timestamptz
- created_at: timestamptz

### artists
- id: UUID, primary key
- user_id: UUID, references auth.users.id
- application_id: UUID
- display_name: text
- primary_medium: text
- biography: text
- location: text
- social_links: JSONB
- approval_status: text
- created_at: timestamptz
- updated_at: timestamptz

## 3. Artwork Management

### artworks
- id: UUID, primary key
- artist_id: UUID, references artists.id
- title: text
- description: text
- medium: text
- category: text
- price_myr: numeric
- image_path: text
- dimensions: text
- year_created: integer
- framing_details: text
- approval_status: text
- availability_status: text
- created_at: timestamptz
- updated_at: timestamptz

## 4. Curated Collections

### curated_sets
- id: UUID, primary key
- title: text
- theme: text
- description: text
- price_myr: numeric
- image_path: text
- status: text
- created_at: timestamptz

### curated_set_items
- id: UUID, primary key
- set_id: UUID, references curated_sets.id
- artwork_id: UUID, references artworks.id
- display_order: integer

Unique constraint: set_id + artwork_id.

## 5. Buyer Interaction

### enquiries
- id: UUID, primary key
- artwork_id: UUID, references artworks.id
- artist_id: UUID, references artists.id
- buyer_user_id: UUID, references auth.users.id, nullable
- buyer_name: text
- buyer_email: text
- message: text
- status: text
- created_at: timestamptz

## 6. Future Commercial Tables

### plans
- code: text, primary key
- name: text
- price_myr: numeric
- annual_price_myr: numeric
- listing_limit: integer
- is_active: boolean

### artist_subscriptions
- id: UUID, primary key
- artist_id: UUID, references artists.id
- plan_code: text, references plans.code
- amount_myr: numeric
- payment_reference: text
- starts_on: date
- ends_on: date
- created_at: timestamptz

These commercial tables are preliminary and require further review.

## 7. Database Rules

- Use UUID primary keys.
- Use foreign keys for relationships.
- Use appropriate CHECK constraints.
- Add indexes for frequently queried columns.
- Add updated_at triggers where needed.
- Define deletion and retention policies.
- Enable RLS on exposed application tables.

IMPORTANT:
This is a proposed schema, not an executed migration.

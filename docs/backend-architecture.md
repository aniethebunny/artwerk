
# ArtWerk Backend Architecture

## 1. Project Overview

ArtWerk is a digital marketplace connecting Malaysian artists with buyers.

The backend will support:
- Artwork discovery and browsing.
- Artist registration and profiles.
- Artwork uploads and moderation.
- Curated artwork collections.
- Buyer enquiries.
- Artist subscriptions and listing limits (future phase).

## 2. Technology Stack

| Layer | Technology |
|---|---|
| Frontend | HTML5, Tailwind CSS, Vanilla JavaScript |
| Frontend hosting | Vercel |
| Backend platform | Supabase |
| Database | PostgreSQL |
| Authentication | Supabase Auth |
| File storage | Supabase Storage |
| Server-side operations | Supabase Edge Functions |
| Database security | PostgreSQL Row Level Security |

## 3. Architecture Principles

1. Preserve the existing frontend.
2. Use Supabase as the primary backend.
3. Keep database access separate from UI rendering.
4. Enforce permissions at database level.
5. Use server-side functions for privileged operations.
6. Never expose service-role or secret keys in frontend code.
7. Build incrementally and avoid unnecessary infrastructure.

## 4. Functional Domains

### Identity and Access
- profiles
- user_roles

### Artist Management
- artist_applications
- artists

### Artwork Management
- artworks

### Curated Collections
- curated_sets
- curated_set_items

### Buyer Interaction
- enquiries

### Commercial Management (Future)
- plans
- artist_subscriptions
- payment_events
- admin_audit_logs

## 5. User Roles

- buyer
- artist
- admin

Users cannot assign themselves administrative permissions.

## 6. Artwork Lifecycle

Draft → Pending Review → Approved → Available

Rejected artwork must remain unavailable publicly.

Availability:
- available
- reserved
- sold
- archived

Approval status and availability status must be separate fields.

## 7. Storage Strategy

- artwork-pending: private artwork uploads awaiting approval.
- artwork-public: approved artwork images.
- artist-assets: artist profile images and related assets.

Store storage paths in PostgreSQL, not permanent hardcoded URLs.

## 8. Security

All exposed application tables must have Row Level Security enabled.

Core rules:
- Artists manage only their own profiles and artworks.
- Artists cannot approve their own artwork.
- Buyers cannot read other buyers' enquiries.
- Anonymous visitors can read approved public content only.
- Admin privileges must be verified through trusted authorization.
- Sensitive operations must execute server-side.

## 9. Frontend Integration

Use separate JavaScript service modules:

- auth.service.js
- artwork.service.js
- artist.service.js
- collection.service.js
- enquiry.service.js
- storage.service.js

UI rendering functions must not contain duplicated database access logic.

## 10. Implementation Roadmap

Phase 1: Database foundation.

Phase 2: Authentication and artist onboarding.

Phase 3: Artwork management and moderation.

Phase 4: Buyer enquiries and curated collections.

Phase 5: Subscription and payment features.

Phase 6: Security testing and production readiness.

## 11. Deferred Features

The following are outside the initial MVP:
- Payment checkout.
- Recurring billing.
- AI recommendation engine.
- Microservices.
- Redis infrastructure.
- Frontend framework migration.

## 12. Change Control

Database migrations, RLS changes, Storage configuration, Edge Function deployments and production configuration changes require explicit approval before execution.

This document describes the proposed architecture. It does not imply that the backend has been implemented.

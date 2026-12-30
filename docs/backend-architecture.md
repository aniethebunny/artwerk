# ArtWerk Backend Architecture

**Status:** Proposed – Pending Review  
**Project:** ArtWerk  
**Frontend:** HTML, Tailwind CSS, Vanilla JavaScript  
**Backend Platform:** Supabase  
**Database:** Supabase PostgreSQL  
**Authentication:** Supabase Auth  
**File Storage:** Supabase Storage  
**Server-side Operations:** Supabase Edge Functions  
**Frontend Hosting:** Vercel

---

## 1. Purpose

This document defines the backend architecture for ArtWerk.

ArtWerk is an online art marketplace designed to connect Malaysian artists with buyers. The backend must support artist onboarding, artwork listings, artwork moderation, curated collections and buyer enquiries.

The architecture must:

1. Preserve the existing frontend and user experience.
2. Provide a structured backend using Supabase.
3. Separate frontend presentation from business logic.
4. Enforce access control at database and storage levels.
5. Support public content retrieval and authenticated user operations.
6. Protect administrative operations through trusted server-side execution.
7. Allow future expansion without introducing unnecessary infrastructure.

This document describes the intended architecture. It does not indicate that backend services have been implemented or deployed.

## 2. Architecture Overview

ArtWerk uses a Supabase-backed modular monolith.

The frontend is hosted on Vercel. Supabase provides authentication, PostgreSQL, Row Level Security, Storage and Edge Functions.

The frontend communicates with Supabase through dedicated JavaScript service modules.

```text
                         USERS
                           |
                           v
                  ARTWERK FRONTEND
                       Vercel
                           |
                 HTML / Tailwind / JS
                           |
                           v
                  JAVASCRIPT APP
                           |
                           v
                    SERVICE LAYER
                           |
             +-------------+-------------+
             |             |             |
             v             v             v
         Auth Service  Data Services  Storage Service
             |             |             |
             |             v             |
             |       SUPABASE CLIENT     |
             |             |             |
             +-------------+-------------+
                           |
                           v
                     SUPABASE
                           |
          +----------------+----------------+
          |                |                |
          v                v                v
      AUTH SERVICE      POSTGRESQL       STORAGE
          |                |                |
          |                v                |
          |               RLS               |
          |                |                |
          +----------------+----------------+
                           |
                           v
                    EDGE FUNCTIONS
                           |
                 Trusted Operations
                           |
             +-------------+-------------+
             |             |             |
             v             v             v
         Enquiries     Moderation    Administration
```

The diagram represents logical responsibilities. Edge Functions are invoked for operations requiring trusted server-side processing, not necessarily for every database request.

## 3. Technology Stack

| Layer | Technology | Responsibility |
|---|---|---|
| Frontend | HTML | Page structure |
| Styling | Tailwind CSS CDN | Interface styling |
| Frontend logic | Vanilla JavaScript | Interaction and rendering |
| Hosting | Vercel | Public website hosting |
| Backend platform | Supabase | Backend services |
| Authentication | Supabase Auth | User identity and sessions |
| Database | PostgreSQL | Application data |
| Authorization | PostgreSQL RLS | Record-level access control |
| File storage | Supabase Storage | Artwork and artist images |
| Server-side logic | Supabase Edge Functions | Privileged and controlled operations |
| Version control | GitHub | Source code and documentation |

### 3.1 Why this architecture

A modular monolith is sufficient for the initial ArtWerk platform.

It provides:

- One primary backend platform.
- Centralized data management.
- Clear separation of responsibilities.
- Database-level security.
- Reduced infrastructure complexity.
- A straightforward path for future development.

A separate backend server, microservices architecture, Redis infrastructure or additional orchestration layer is not required for the initial implementation.

## 4. Frontend Architecture

### 4.1 Existing frontend

The current ArtWerk frontend remains the presentation layer.

It uses:

- `index.html`
- Tailwind CSS CDN
- Vanilla JavaScript
- Existing artwork gallery and artist directory interfaces
- Existing search, filtering and artwork detail interactions
- Existing artist application interface

The frontend must not be rebuilt solely to introduce Supabase.

### 4.2 Proposed JavaScript structure

```text
artwerk/
├── index.html
├── AGENT.md
├── README.md
├── design.md
├── docs/
│   ├── api-contracts.md
│   ├── backend-architecture.md
│   ├── database-schema.md
│   └── rls-policy-design.md
│
├── js/
│   ├── config.js
│   ├── supabase-client.js
│   ├── app.js
│   │
│   ├── services/
│   │   ├── auth.service.js
│   │   ├── artwork.service.js
│   │   ├── artist.service.js
│   │   ├── collection.service.js
│   │   ├── enquiry.service.js
│   │   └── storage.service.js
│   │
│   ├── components/
│   │   ├── artwork-card.js
│   │   ├── artist-card.js
│   │   ├── collection-card.js
│   │   └── notifications.js
│   │
│   └── utils/
│       ├── validation.js
│       ├── formatting.js
│       └── error-handler.js
│
└── supabase/
    ├── migrations/
    ├── functions/
    └── tests/
```

This is the proposed structure. Existing frontend code should be migrated into it incrementally, without unnecessarily changing working UI components.

### 4.3 Configuration

`config.js` contains non-secret frontend configuration.

Example:

```javascript
export const SUPABASE_URL =
    "https://YOUR_PROJECT_REF.supabase.co";

export const SUPABASE_PUBLISHABLE_KEY =
    "YOUR_SUPABASE_PUBLISHABLE_KEY";
```

The publishable key is intended for browser use. It is not an administrative credential.

The following must never be included in frontend files:

- Supabase service-role keys.
- Supabase secret keys.
- Database passwords.
- Payment provider secret keys.
- Private signing credentials.

Server-side secrets must be stored in the Supabase Edge Function environment.

### 4.4 Supabase client

`supabase-client.js` initializes a single Supabase client.

Example:

```javascript
import { createClient } from
    "https://esm.sh/@supabase/supabase-js";

import {
    SUPABASE_URL,
    SUPABASE_PUBLISHABLE_KEY
} from "./config.js";

export const supabase = createClient(
    SUPABASE_URL,
    SUPABASE_PUBLISHABLE_KEY
);
```

The actual dependency version and loading method must be selected and tested during implementation.

All service modules should reuse this client rather than creating separate clients throughout the application.

## 5. Service Layer

The service layer separates backend communication from interface rendering.

Each service is responsible for a specific application domain.

### 5.1 Authentication service

File:

`js/services/auth.service.js`

Responsibilities:

- Register users.
- Authenticate users.
- Sign out users.
- Retrieve the active session.
- Request password resets.
- Retrieve the user's application roles.

Supabase Auth manages identity and authentication sessions.

The application role is stored separately in `user_roles`.

### 5.2 Artwork service

File:

`js/services/artwork.service.js`

Responsibilities:

- Retrieve public artworks.
- Retrieve featured artworks.
- Search and filter artwork.
- Retrieve individual artwork details.
- Retrieve an artist's own listings.
- Create artwork records.
- Update permitted artwork fields.
- Submit artwork for moderation.

The service uses PostgreSQL queries through the Supabase client.

RLS enforces record ownership and public visibility.

### 5.3 Artist service

File:

`js/services/artist.service.js`

Responsibilities:

- Retrieve public artist profiles.
- Retrieve individual artist information.
- Submit artist applications.
- Retrieve the authenticated user's application.
- Retrieve the authenticated artist profile.
- Update permitted artist profile fields.

Artist application approval is not performed through an unrestricted browser update.

### 5.4 Collection service

File:

`js/services/collection.service.js`

Responsibilities:

- Retrieve published curated collections.
- Retrieve collection details.
- Retrieve associated artwork records.

Only published collections and eligible public artworks may be exposed to public visitors.

### 5.5 Enquiry service

File:

`js/services/enquiry.service.js`

Responsibilities:

- Submit buyer enquiries.
- Retrieve a buyer's own enquiries.
- Retrieve enquiries addressed to an authenticated artist.
- Update permitted enquiry status fields.

Public enquiry submission uses a controlled Edge Function to validate the artwork, derive its artist ownership and apply abuse protection.

### 5.6 Storage service

File:

`js/services/storage.service.js`

Responsibilities:

- Upload artwork images.
- Upload artist profile images.
- Retrieve public artwork image URLs.
- Retrieve authorized private artwork images through signed URLs.

Storage policies enforce file access independently of frontend logic.

## 6. Supabase Auth

Supabase Auth provides the identity layer.

### 6.1 Registration

When a user registers:

1. The frontend calls Supabase Auth.
2. Supabase creates the authentication account.
3. Email verification is handled according to the configured authentication settings.
4. A corresponding profile record is created through a trusted database workflow.
5. The user can authenticate after satisfying the configured verification requirements.

The application must not allow a user to select an administrator role during registration.

### 6.2 User identity

The authenticated user's UUID is obtained from the Supabase session.

Database ownership checks use:

```sql
auth.uid()
```

The backend must not trust a user ID supplied in a browser request as proof of identity.

### 6.3 Application roles

Application roles are stored in:

`public.user_roles`

Supported roles:

- `buyer`
- `artist`
- `admin`

A user may have more than one role where the application requires it.

The role assignment process must be controlled by trusted administrative operations.

### 6.4 Session management

The frontend must:

- Detect an active session.
- Handle expired sessions.
- Handle sign-out.
- Restore the appropriate interface after authentication.
- Avoid exposing private data when no valid session exists.

Authentication does not automatically grant permission to access every database record.

RLS remains responsible for database authorization.

## 7. PostgreSQL Database

Supabase PostgreSQL is the primary application database.

### 7.1 Initial database domains

The initial database design includes:

| Domain | Table | Purpose |
|---|---|---|
| Identity | `profiles` | User profile information |
| Identity | `user_roles` | Application role assignments |
| Artist | `artist_applications` | Artist onboarding applications |
| Artist | `artists` | Artist profiles |
| Artwork | `artworks` | Artwork listings |
| Collections | `curated_sets` | Curated collections |
| Collections | `curated_set_items` | Collection-to-artwork relationships |
| Buyer interaction | `enquiries` | Buyer enquiries |

The detailed fields, constraints and relationships are defined in `docs/database-schema.md`.

### 7.2 Data ownership

Every record must have a clearly defined ownership model.

Examples:

- A profile belongs to one authenticated user.
- An artist profile belongs to one authenticated user.
- An artwork belongs to one artist.
- An artist application belongs to one applicant.
- An enquiry references an artwork and its associated artist.

Ownership must be validated by database constraints, trusted server-side operations and RLS.

### 7.3 Database migrations

All schema changes must be maintained as version-controlled SQL migrations.

Proposed structure:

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

These filenames are examples, not existing migrations.

Each migration must be reviewed and tested before execution.

The repository migration history must remain consistent with the actual Supabase database state.

## 8. Row Level Security

RLS is the primary database-level authorization mechanism.

It determines which records an authenticated or anonymous user can access.

### 8.1 RLS responsibilities

RLS must enforce:

- Public visibility of approved artwork.
- Public visibility of approved artist profiles.
- Ownership of artist records.
- Ownership of buyer enquiries.
- Restricted access to artist applications.
- Restricted access to administrative records.
- Protection against unauthorized role changes.

### 8.2 Public content

Anonymous visitors may retrieve:

- Approved and available artworks.
- Approved artist profiles.
- Published curated collections.
- Eligible artwork records included in public collections.

Unapproved, rejected, suspended or private records must not be exposed through public queries.

### 8.3 Authenticated users

Authenticated users may access their own permitted records.

For example:

- Buyers can retrieve their own enquiries.
- Artists can retrieve their own artwork listings.
- Artists can update permitted fields in their own profiles.

RLS must prevent access to records belonging to other users.

### 8.4 Administrative access

Administrative operations require trusted authorization.

An administrator's permissions must be derived from the trusted `user_roles` records.

Administrative functions must not accept caller-supplied administrator IDs as proof of authorization.

Any `SECURITY DEFINER` function must undergo independent security review, including its owner, `search_path`, execution privileges and authorization checks.

The complete access-control specification is maintained in:

`docs/rls-policy-design.md`

## 9. Supabase Storage

Supabase Storage holds artwork and artist images.

The initial architecture uses three proposed buckets.

### 9.1 artwork-pending

Purpose:

- Store artwork images awaiting review.
- Keep unapproved images private.
- Restrict access to the owning artist and authorized administrators.

Public access must remain disabled.

### 9.2 artwork-public

Purpose:

- Store approved artwork images.
- Provide public image delivery for approved listings.

Public read access is permitted.

Upload, replacement and deletion operations remain restricted.

A public bucket does not grant permission to upload files.

### 9.3 artist-assets

Purpose:

- Store artist profile images and permitted artist assets.

Artist ownership must be verified before upload, replacement or deletion.

Private application documents must not be placed in publicly accessible paths.

### 9.4 Image lifecycle

The intended artwork image lifecycle is:

```text
Artist uploads image
        |
        v
Private pending storage
        |
        v
Artwork submitted for review
        |
        v
Administrator reviews artwork
        |
        +------ Rejected
        |          |
        |          v
        |     Remains private
        |
        +------ Approved
                   |
                   v
          Controlled publication
                   |
                   v
          Public artwork storage
                   |
                   v
          Public gallery display
```

The publication workflow must ensure that only approved assets become publicly accessible.

The system must also handle failed uploads, rejected submissions and replacement of artwork images.

Storage object paths should be recorded in PostgreSQL. The database should not rely on permanent public URLs as its primary image reference.

## 10. Supabase Edge Functions

Edge Functions provide trusted server-side execution for operations that require additional authorization, validation or controlled access to privileged resources.

They are not intended to replace normal RLS-protected database queries.

### 10.1 Proposed functions

| Function | Responsibility |
|---|---|
| `submit-enquiry` | Validate and create buyer enquiries |
| `approve-application` | Approve or reject artist applications |
| `moderate-artwork` | Approve or reject artwork submissions |
| `publish-artwork` | Handle controlled artwork publication |
| `manage-collection` | Perform authorized collection management |

These are proposed function names, not deployed functions.

### 10.2 Function authentication

Each function must define its authentication requirements.

For authenticated administrative operations:

1. Receive the authenticated user's request.
2. Validate the access token.
3. Resolve the caller's identity from the verified authentication context.
4. Verify the caller's administrator role using trusted data.
5. Validate the requested operation.
6. Perform the authorized operation.
7. Return a controlled response.

A request must not be authorized solely because it contains an administrator ID or an `admin: true` field.

### 10.3 Service-role credentials

If a function needs a service-role or secret credential to perform an operation, that credential must:

- Be stored in the server-side function environment.
- Never be returned to the browser.
- Never be committed to GitHub.
- Never be placed in frontend configuration.
- Be used only after authorization has been verified.

The use of a service-role credential bypasses normal RLS enforcement. Therefore, privileged operations must explicitly enforce the intended ownership and authorization rules.

Where possible, use an authenticated database operation under RLS rather than a service-role operation.

### 10.4 CORS

Functions called from the Vercel frontend must handle CORS correctly.

CORS configuration should permit the approved ArtWerk website origins.

CORS is a browser access mechanism, not an authorization control. Authentication and permission checks must still happen on the server.

### 10.5 Input validation

Edge Functions must validate all incoming requests.

Validation should include:

- Required fields.
- Valid UUIDs.
- Expected data types.
- Allowed status values.
- Record ownership.
- Application workflow.
- Artwork approval and availability.
- File and storage ownership where relevant.

Invalid requests must be rejected before privileged database operations are performed.

## 11. End-to-End Data Flows

### 11.1 Public artwork browsing

```text
Visitor opens ArtWerk
        |
        v
Frontend loads
        |
        v
artwork.service.js
        |
        v
Supabase client
        |
        v
PostgreSQL query
        |
        v
RLS checks public access
        |
        v
Approved and available artworks
        |
        v
Frontend renders gallery
```

No authenticated session is required.

### 11.2 Artist registration and application

```text
User creates account
        |
        v
Supabase Auth
        |
        v
User identity established
        |
        v
Profile created
        |
        v
Artist submits application
        |
        v
artist.service.js
        |
        v
PostgreSQL
        |
        v
Application stored as pending
        |
        v
Administrator reviews application
        |
        v
approve-application Edge Function
        |
        v
Trusted authorization check
        |
        v
Application approved or rejected
```

The artist cannot approve their own application.

### 11.3 Artwork submission

```text
Authenticated artist
        |
        v
Creates artwork record
        |
        v
Uploads artwork image
        |
        v
Private pending storage
        |
        v
Submits artwork for review
        |
        v
Artwork status: pending
        |
        v
Administrator reviews submission
        |
        v
moderate-artwork Edge Function
        |
        +------ Rejected
        |          |
        |          v
        |      Remains private
        |
        +------ Approved
                   |
                   v
          Controlled publication
                   |
                   v
          Public artwork listing
```

Database and Storage permissions must be enforced throughout this process.

### 11.4 Buyer enquiry

```text
Buyer views artwork
        |
        v
Submits enquiry
        |
        v
enquiry.service.js
        |
        v
submit-enquiry Edge Function
        |
        v
Validates request
        |
        v
Checks artwork availability
        |
        v
Derives artist ownership
        |
        v
Creates enquiry
        |
        v
Artist retrieves own enquiries
```

The browser must not determine the authoritative artist ID.

### 11.5 Artist profile image upload

```text
Artist selects image
        |
        v
storage.service.js
        |
        v
Supabase Storage
        |
        v
Storage ownership policy
        |
        v
Upload permitted or rejected
        |
        v
Storage path returned
        |
        v
Artist profile updated
```

The database stores the object path rather than depending on a hardcoded image URL.

## 12. API and Service Integration

The frontend service modules must follow the contracts in:

`docs/api-contracts.md`

The service layer must provide a consistent interface to the UI.

Example public artwork retrieval:

```javascript
async function getFeaturedArtworks() {
    const { data, error } = await supabase
        .from("artworks")
        .select(`
            id,
            title,
            description,
            price_myr,
            medium,
            image_path,
            artists (
                display_name,
                location
            )
        `)
        .eq("approval_status", "approved")
        .eq("availability_status", "available")
        .order("created_at", { ascending: false })
        .limit(3);

    if (error) {
        throw error;
    }

    return data;
}
```

The query provides the requested public content. RLS must independently enforce the database access rules.

The frontend must not assume that a client-side filter is sufficient to protect private records.

## 13. Security Architecture

Security must be applied across every layer.

### 13.1 Frontend

- Use only the Supabase publishable key.
- Never store privileged credentials in browser code.
- Validate user input for usability.
- Handle authentication sessions correctly.
- Do not expose private records through page state or browser storage.
- Avoid logging personal or sensitive information.

### 13.2 Authentication

- Use Supabase Auth for user identity.
- Require authentication for protected operations.
- Verify sessions for server-side requests.
- Keep application roles separate from user-editable profile fields.

### 13.3 Database

- Enable RLS on exposed application tables.
- Apply least-privilege access.
- Enforce ownership.
- Protect moderation and role fields.
- Use database constraints to maintain data integrity.
- Review all privileged functions.

### 13.4 Storage

- Enforce ownership through Storage policies.
- Keep pending artwork private.
- Restrict upload and deletion.
- Expose only intended public assets.
- Use signed URLs for authorized private file access.

### 13.5 Edge Functions

- Validate authentication.
- Verify administrator authorization.
- Validate request payloads.
- Restrict privileged database operations.
- Keep server-side credentials private.
- Apply rate limiting to public-facing operations where appropriate.
- Return controlled error messages.

### 13.6 Security review

Before implementation is considered ready for production, review:

- Supabase security warnings.
- RLS coverage.
- Storage policies.
- Edge Function authentication.
- Function execution permissions.
- CORS configuration.
- Secret management.
- Database constraints.
- Unauthorized access test results.

## 14. Environment and Deployment

### 14.1 Development

Development should be performed locally with:

- GitHub source control.
- Existing frontend files.
- Supabase project configuration.
- Version-controlled SQL migrations.
- Separate development test accounts where possible.

### 14.2 Vercel

Vercel hosts the public frontend.

Deployment should include:

- Existing HTML files.
- JavaScript modules.
- CSS and static assets.
- Public Supabase configuration.

Vercel must not receive Supabase service-role or secret credentials as browser-accessible environment variables.

### 14.3 Supabase

Supabase hosts:

- Authentication configuration.
- PostgreSQL schema.
- RLS policies.
- Storage buckets and policies.
- Edge Functions.

Database migrations and function deployments must be controlled separately from frontend deployment.

### 14.4 Change management

A frontend deployment must not automatically authorize a production database migration.

Database and function changes require separate review and approval.

## 15. Development Roadmap

### Phase 1 – Backend foundation

- Confirm database schema.
- Review role model.
- Prepare migration files.
- Establish Supabase client configuration.
- Implement authentication.
- Enable and test initial RLS policies.

### Phase 2 – Public marketplace data

- Implement public artwork retrieval.
- Implement public artist retrieval.
- Implement curated collection retrieval.
- Connect existing gallery and directory interfaces to Supabase.

### Phase 3 – Artist onboarding

- Implement artist application submission.
- Implement application retrieval.
- Implement artist profile management.
- Build trusted application review operations.

### Phase 4 – Artwork management

- Implement artwork creation and editing.
- Implement image uploads.
- Implement artwork submission.
- Implement moderation.
- Implement controlled publication.

### Phase 5 – Buyer interaction

- Implement enquiry submission.
- Implement buyer enquiry retrieval.
- Implement artist enquiry retrieval.
- Apply abuse protection.

### Phase 6 – Security and production readiness

- Complete RLS tests.
- Complete Storage tests.
- Review Edge Function permissions.
- Test role-based access.
- Review error handling.
- Verify production configuration.

### Phase 7 – Future expansion

Potential future features:

- Artist subscriptions.
- Payment processing.
- Order management.
- Artist payout workflows.
- Additional marketplace administration.

These features require separate product and commercial specifications before implementation.

## 16. Deferred Infrastructure

The following are intentionally excluded from the initial backend architecture:

- Separate Node.js backend server.
- Microservices.
- Redis.
- Kubernetes.
- Dedicated message broker.
- Payment gateway integration.
- Subscription billing.
- Order management.
- Automated artist payouts.
- AI recommendation engine.

Additional infrastructure should only be introduced when a defined product or operational requirement justifies it.

## 17. Documentation Dependencies

The backend architecture must remain aligned with the following repository documents:

| Document | Responsibility |
|---|---|
| `AGENT.md` | Project-wide development rules and implementation boundaries |
| `docs/database-schema.md` | Database tables, fields and relationships |
| `docs/rls-policy-design.md` | Database and Storage access control |
| `docs/api-contracts.md` | Service operations and request/response contracts |
| `docs/backend-architecture.md` | Overall backend architecture |

If an architectural change affects database fields, permissions or service operations, all relevant documents must be updated.

## 18. Implementation Status

| Component | Status |
|---|---|
| Existing frontend | Implemented |
| Vercel hosting | Implemented |
| Supabase project | Created |
| Supabase client integration | Not implemented |
| Authentication integration | Not implemented |
| Database schema | Proposed |
| Database migrations | Not implemented |
| RLS policies | Specified, not implemented |
| Storage buckets | Proposed, not created |
| Storage policies | Specified, not implemented |
| JavaScript service modules | Proposed |
| Edge Functions | Proposed, not deployed |
| Backend integration tests | Not implemented |

## 19. Change Control and Approval

This document does not authorize changes to the hosted Supabase project.

Explicit approval is required before:

- Creating or modifying database tables.
- Executing SQL migrations.
- Enabling or modifying hosted RLS policies.
- Creating or modifying Storage buckets.
- Deploying Edge Functions.
- Changing production permissions.
- Modifying or deleting production data.
- Changing production environment configuration.

All implementation must be reviewed against the project's security requirements.

No production database changes or deployments should occur without explicit approval.

---

**Project:** ArtWerk  
**Repository:** https://github.com/aniethebunny/artwerk  
**Frontend:** Vercel  
**Backend:** Supabase  
**Architecture:** Supabase-backed modular monolith  
**Status:** Proposed – Pending Review

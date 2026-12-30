# ArtWerk - AI Development Instructions

## 1. Project Overview

ArtWerk is an online art marketplace connecting Malaysian artists with buyers.

The platform allows users to:

- Discover and browse artwork.
- Search and filter artwork.
- Explore artist profiles.
- View artwork details.
- Apply to become an artist.
- Contact artists about their artwork.

The long-term objective is to develop a functional marketplace with user authentication, artist management, artwork listings, buyer enquiries and marketplace administration.

**Repository:** https://github.com/aniethebunny/artwerk  
**Live website:** https://art-werk.vercel.app/index.html  
**Default branch:** `main`

---

## 2. Technology Stack

Always follow the actual implementation in the repository. Do not assume technologies or dependencies that are not present.

### Frontend

- HTML5
- Tailwind CSS via CDN
- Vanilla JavaScript
- CSS
- No React
- No Next.js
- No TypeScript framework currently configured
- No package manager currently configured

### Backend

The selected backend platform is Supabase.

Planned backend services:

- Supabase Authentication
- PostgreSQL database
- Row Level Security (RLS)
- Supabase Storage
- Supabase Edge Functions

### Development and Hosting

- GitHub for source control
- Vercel for frontend hosting
- VS Code for development

Do not introduce a new framework, build system, package manager or infrastructure service without a clear technical justification and approval.

---

## 3. Existing Frontend Architecture

ArtWerk currently uses a standalone HTML and JavaScript frontend.

The existing application includes:

- Public artwork gallery
- Artwork search and filtering
- Artwork detail modal
- Curated collections
- Artist directory
- Artist application modal
- Theme switching

Artwork, artist and collection data currently rely on hardcoded JavaScript data.

Some interactions are simulated and are not connected to a production backend.

### Frontend Development Rules

1. Preserve the existing interface and visual identity.
2. Do not rebuild the application unnecessarily.
3. Do not migrate to React or Next.js without approval.
4. Do not remove existing functionality without a clear reason.
5. Connect existing frontend components to backend services incrementally.
6. Keep JavaScript readable and maintainable.
7. Avoid unnecessary dependencies.
8. Maintain responsive layouts.
9. Test existing interactions after making changes.

The objective is to evolve the existing application into a functional marketplace, not replace it with an unrelated implementation.

---

## 4. Supabase Project and Implementation Status

Supabase is the selected backend platform.

The Supabase project has already been created.

**Project reference:**

`rxwpxlcfmkciobirbuec`

**Project URL:**

`https://rxwpxlcfmkciobirbuec.supabase.co`

The project uses PostgreSQL.

### Current implementation status

The existence of the Supabase project does not mean the backend has been implemented.

At the latest inspection:

- Supabase project exists.
- PostgreSQL is available.
- Application database tables have not been implemented.
- Database migrations have not been implemented.
- Application RLS policies have not been implemented.
- Supabase Storage buckets have not been created.
- Edge Functions have not been deployed.
- Frontend authentication has not been integrated.
- Frontend data services have not been integrated.

Treat the backend architecture documents as the proposed implementation specification, not proof of deployed functionality.

Never report a planned feature as implemented unless its implementation has been verified.

---

## 5. Database Architecture

The authoritative database specification is:

`docs/database-schema.md`

The initial database is organized into the following domains.

### 5.1 Identity

#### profiles

Stores application-level user profile information.

Expected fields:

- `id`
- `full_name`
- `avatar_url`
- `created_at`
- `updated_at`

The profile ID references the corresponding Supabase Auth user.

Authentication credentials and email identity belong to Supabase Auth. Do not duplicate authentication responsibilities in the profiles table unnecessarily.

#### user_roles

Stores user authorization roles.

Expected fields:

- `user_id`
- `role`
- `created_at`

Supported roles:

- `buyer`
- `artist`
- `admin`

A user may have more than one role where the schema permits it.

**Important:** Roles are stored in `user_roles`, not `profiles.role`.

Never allow ordinary users to grant themselves the `admin` role or modify protected role assignments.

### 5.2 Artist Management

#### artist_applications

Stores applications submitted by prospective artists.

Application data is stored in `application_data` as JSONB.

The application payload must follow the API contract and include the agreed application fields, such as:

- Full name
- Preferred display name
- Primary medium
- Biography
- Location
- Portfolio URL
- Social links

Application status and administrative review information must be controlled by trusted backend operations.

#### artists

Stores approved or otherwise registered artist profiles.

Expected fields include:

- `id`
- `user_id`
- `application_id`
- `display_name`
- `primary_medium`
- `biography`
- `location`
- `social_links`
- `approval_status`
- `created_at`
- `updated_at`

Artist ownership is linked to the corresponding user account.

Artwork records must reference the artist record, not assume that the artist ID is the same as the authentication user ID.

### 5.3 Artwork Management

#### artworks

Stores artwork listings.

Expected fields include:

- `id`
- `artist_id`
- `title`
- `description`
- `medium`
- `category`
- `price_myr`
- `image_path`
- `dimensions`
- `year_created`
- `framing_details`
- `approval_status`
- `availability_status`
- `created_at`
- `updated_at`

Approval statuses:

- `draft`
- `pending`
- `approved`
- `rejected`

Availability statuses:

- `available`
- `reserved`
- `sold`
- `archived`

Artists must not be able to approve their own artwork or modify protected moderation fields.

### 5.4 Curated Collections

#### curated_sets

Stores curated artwork collections.

#### curated_set_items

Connects curated collections to individual artwork records.

The relationship supports multiple artworks in a collection and allows an artwork to appear in different collections where permitted.

Only published collections and eligible artwork should be visible publicly.

### 5.5 Buyer Enquiries

#### enquiries

Stores buyer enquiries about artwork.

Expected fields include:

- `id`
- `artwork_id`
- `artist_id`
- `buyer_user_id`
- `buyer_name`
- `buyer_email`
- `message`
- `status`
- `created_at`

The buyer account reference may be nullable to support permitted guest enquiries.

Enquiry statuses:

- `new`
- `read`
- `replied`
- `closed`

Buyers may access their own enquiries. Artists may access enquiries addressed to them.

### 5.6 Deferred Commercial Features

Subscriptions, payment processing, orders and related commercial functionality are not part of the initial backend implementation.

Do not create or assume the existence of:

- `orders`
- `shop_subscriptions`
- `artist_subscriptions`
- Payment processing tables
- Payment gateway integrations

These features require a separate approved commercial and technical specification.

Do not implement subscription billing until the business model and requirements have been approved.

---

## 6. User Roles and Authorization

The authoritative authorization specification is:

`docs/rls-policy-design.md`

ArtWerk uses three application roles:

| Role | Responsibility |
|---|---|
| `buyer` | Browse artwork and manage personal enquiries |
| `artist` | Manage own artist profile and artwork |
| `admin` | Review applications and moderate marketplace content |

### Authorization Principles

1. Use `auth.uid()` to identify the authenticated user.
2. Resolve roles from the trusted `user_roles` table.
3. Enforce ownership checks in PostgreSQL RLS policies.
4. Do not trust role values supplied by frontend requests.
5. Do not trust caller-supplied administrator IDs.
6. Do not allow users to modify their own protected role assignments.
7. Enforce authorization in the backend, not merely in the user interface.

### Public Access

Anonymous visitors may access eligible public content, including:

- Approved artist profiles.
- Approved and available artwork.
- Published curated collections.

Private application data, user information and enquiries must not be publicly accessible.

### Artist Access

Artists may manage their own permitted records.

Artists must not:

- Modify another artist's records.
- Approve their own artwork.
- Change their own approval status.
- Assign themselves administrator privileges.
- Access private enquiries belonging to unrelated artists.

### Administrator Access

Administrative actions must be authorized through a trusted backend process.

Never implement administrative authorization using a user ID supplied by the frontend.

---

## 7. Backend Architecture and API Contracts

The authoritative backend architecture is:

`docs/backend-architecture.md`

The authoritative service and API specification is:

`docs/api-contracts.md`

ArtWerk follows a Supabase-backed modular monolith architecture.

The existing frontend communicates with Supabase through dedicated JavaScript service modules.

### Proposed Frontend Service Structure

```text
js/
├── config.js
├── supabase-client.js
├── app.js
│
├── services/
│   ├── auth.service.js
│   ├── artwork.service.js
│   ├── artist.service.js
│   ├── collection.service.js
│   ├── enquiry.service.js
│   └── storage.service.js
│
└── components/
    ├── artwork.js
    ├── artist.js
    └── collection.js
```

This is a proposed structure. Inspect the repository before creating or moving files.

### Service Responsibilities

- `auth.service.js`: Authentication and current-user information.
- `artwork.service.js`: Public artwork queries and artist-owned listing operations.
- `artist.service.js`: Artist profiles and applications.
- `collection.service.js`: Published curated collections.
- `enquiry.service.js`: Buyer enquiry operations.
- `storage.service.js`: Artwork and artist asset uploads and retrieval.

Keep database access separate from UI rendering where practical.

### Edge Functions

Privileged operations should use trusted Supabase Edge Functions where required.

Proposed functions include:

- `submit-enquiry`
- `approve-application`
- `moderate-artwork`
- `publish-artwork`
- `manage-collection`

Every function must:

1. Validate its request.
2. Verify the caller's authentication where required.
3. Verify authorization using trusted role information.
4. Enforce ownership and business rules.
5. Return structured responses.
6. Avoid exposing privileged credentials.

The Supabase service-role key must only be used in secure server-side execution environments when genuinely necessary.

Do not expose it in browser code.

---

## 8. Supabase Storage

The proposed Storage design is documented in:

`docs/backend-architecture.md`

Proposed buckets:

| Bucket | Purpose | Access |
|---|---|---|
| `artwork-pending` | Artwork awaiting moderation | Private |
| `artwork-public` | Approved public artwork images | Public read, controlled write |
| `artist-assets` | Artist-related uploaded assets | Controlled access |

Storage policies must enforce the same ownership and authorization principles as database policies.

Do not assume that hiding an image URL makes a private file secure.

Private assets must use appropriate access policies and signed URLs where necessary.

---

## 9. Database and API Security

Security is mandatory.

### Row Level Security

Enable and test RLS on every application table exposed through Supabase APIs.

For UPDATE policies, evaluate both `USING` and `WITH CHECK` conditions.

Remember:

- RLS controls which rows a user can access.
- RLS does not automatically protect individual columns.
- Protected fields may require column privileges, triggers or trusted server-side operations.
- Security-definer functions require careful review.

### API Key Security

Never expose:

- Supabase secret keys.
- Service-role keys.
- Database passwords.
- Private API credentials.

The browser may use the Supabase publishable key.

Never request or print secrets in chat.

### SECURITY DEFINER Functions

Any `SECURITY DEFINER` function must be reviewed for:

- Trusted authorization.
- Safe `search_path`.
- Restricted execution privileges.
- Protection against caller-supplied identities.
- Appropriate access to protected tables.

Revoke unnecessary execution privileges from `PUBLIC`, `anon` and `authenticated` where appropriate.

Do not assume that a function is secure merely because it is called by an Edge Function.

---

## 10. Existing Supabase Security Finding

A previous Supabase inspection identified a security warning involving:

`public.rls_auto_enable()`

The function uses `SECURITY DEFINER` and was reported as executable by `anon` and `authenticated`.

Before production implementation:

1. Inspect the actual function definition.
2. Understand its purpose.
3. Review its execution permissions.
4. Determine whether public or authenticated execution is necessary.
5. Identify potential security implications.
6. Prepare a proposed correction.
7. Test the resulting behavior.

Do not modify the function or its permissions in the hosted Supabase project without explicit approval.

---

## 11. Development Roadmap

Implement the backend incrementally.

### Phase 1: Documentation and Database Foundation

- Reconcile the architecture documents.
- Finalize the database schema.
- Define relationships and constraints.
- Define indexes.
- Review database security.
- Finalize RLS policies.
- Prepare migration files.
- Prepare database tests.

### Phase 2: Authentication

- Integrate Supabase Auth.
- Implement registration and login.
- Establish buyer, artist and admin roles.
- Connect authenticated users to profiles.
- Test authorization boundaries.

### Phase 3: Artist Management

- Implement artist applications.
- Implement artist profile creation.
- Implement application review.
- Implement artist profile updates.

### Phase 4: Artwork Management

- Implement artwork listing creation.
- Integrate Supabase Storage.
- Implement artwork image uploads.
- Implement artwork moderation.
- Display approved artwork in the public gallery.

### Phase 5: Buyer Interaction

- Implement buyer enquiries.
- Connect enquiries to artwork and artists.
- Implement enquiry management.
- Test buyer and artist access restrictions.

### Phase 6: Marketplace Expansion

- Evaluate order management.
- Evaluate payment gateway integration.
- Define commercial requirements.
- Improve marketplace administration.

Do not implement every phase at once.

Prioritize a secure and functional marketplace foundation.

---

## 12. Coding Standards

All code should follow these principles:

- Keep code simple and readable.
- Use descriptive variable and function names.
- Avoid unnecessary duplication.
- Separate application logic where practical.
- Handle errors explicitly.
- Validate user input.
- Avoid hardcoded production credentials.
- Avoid unnecessary dependencies.
- Document important architectural decisions.

When modifying existing files:

1. Inspect the current implementation.
2. Understand existing functionality.
3. Make the smallest appropriate change.
4. Test affected functionality.
5. Review the final changes.
6. Explain what changed.

Do not silently replace working code with a new implementation.

---

## 13. GitHub Workflow

Use the following workflow:

1. Inspect the current branch and repository state.
2. Read relevant project documentation.
3. Review affected files before editing.
4. Make focused changes.
5. Test locally.
6. Review the final changes.
7. Commit with a descriptive message.
8. Update relevant GitHub issues when appropriate.

Do not claim that a commit, push, deployment or issue update succeeded unless confirmed.

Never commit:

- `.env` files.
- Private credentials.
- Database passwords.
- Supabase secret keys.
- Service-role keys.
- Unnecessary temporary files.
- Unnecessary build artifacts.

Maintain `.gitignore` where required.

---

## 14. Approval and Deployment Requirements

The developer is learning through practical implementation. Explain significant technical decisions clearly and identify risks before making changes.

The following actions require explicit approval before execution:

### Hosted Supabase Changes

- Creating or modifying hosted database tables.
- Running hosted database migrations.
- Running destructive SQL.
- Changing hosted database permissions.
- Creating or modifying hosted RLS policies.
- Creating or modifying Storage buckets and policies.
- Deploying or modifying Edge Functions.
- Modifying Supabase project configuration.
- Changing production environment variables.
- Deleting production data.
- Making irreversible infrastructure changes.

### Application Deployment

- Deploying application changes to Vercel.
- Changing production Vercel configuration.
- Changing production environment variables.
- Changing the production domain or deployment settings.

### Actions Permitted Without Deployment Approval

You may:

- Inspect repository files.
- Review code and documentation.
- Draft SQL migration files.
- Prepare Edge Function source code.
- Design database schemas.
- Draft RLS policies.
- Write local application code.
- Run local tests.
- Prepare deployment instructions.
- Explain implementation plans.
- Review proposed changes.

Preparing a migration, writing code or creating a deployment plan does not authorize applying it to hosted infrastructure.

**Always present the proposed changes and wait for explicit approval before performing any restricted action.**

Do not interpret general requests to continue development as approval to deploy or modify production infrastructure.

---

## 15. AI Agent Operating Principles

When working on ArtWerk:

1. Read this file before making changes.
2. Read relevant backend documentation before implementing backend features.
3. Inspect the actual repository rather than assuming its architecture.
4. Preserve existing working functionality.
5. Do not invent files, dependencies or infrastructure.
6. Do not migrate frameworks without approval.
7. Prefer incremental implementation.
8. Prioritize security and data integrity.
9. Explain technical decisions clearly.
10. Identify risks before significant changes.
11. Distinguish proposed, locally implemented and deployed functionality.
12. Report completed work accurately.

If project requirements conflict with this document or the backend specifications, identify the conflict before proceeding.

---

## 16. Current Development Priority

**Current milestone: Supabase frontend integration and release validation**

The hosted Supabase project has already been provisioned with the identity, artist, artwork, curated collection and enquiry tables, RLS policies, Storage buckets and Edge Functions. Verify the live project before assuming any detail; do not recreate existing infrastructure.

The active frontend implementation branch is:

`work/supabase-marketplace-integration`

The branch contains:
- Supabase Auth integration.
- Live public catalogue, artist directory and curated collection queries.
- Artist application submission and application status display.
- Artist artwork upload to private Storage and submission for moderation.
- Buyer enquiries through the deployed `submit-enquiry` Edge Function.
- An administrator review queue.
- Source code for an updated `admin-review` Edge Function that promotes approved images to the public Storage bucket.
- Supabase project/function configuration and updated project documentation.

### Remaining release gates

1. Review and explicitly approve deployment of the updated `admin-review` Edge Function.
2. Bootstrap the first administrator through a trusted process after the owner creates an Auth account.
3. Verify Supabase Auth email confirmation and password reset settings.
4. Complete end-to-end tests for registration, sign-in, applications, artwork uploads, moderation, public image retrieval and buyer enquiries.
5. Enforce the under-RM300 artwork price rule at the database level, not only in frontend validation.
6. Review and merge the development branch.
7. Deploy the reviewed frontend through Vercel after explicit approval.

The live Vercel site remains unchanged until the branch is merged and deployed.

### Approval requirements

The following still require explicit approval before execution:
- Hosted Supabase schema, permission, RLS, Storage and Edge Function changes.
- Production Auth configuration changes.
- Vercel deployment and production environment changes.
- Destructive operations or production data changes.

Local code, documentation, tests and proposed deployment files may be prepared without deployment approval.

Do not interpret a general request to continue development as approval to deploy or modify hosted infrastructure.

---

**Project:** ArtWerk  
**Repository:** aniethebunny/artwerk  
**Frontend:** HTML, Tailwind CSS CDN and Vanilla JavaScript  
**Backend:** Supabase  
**Database:** PostgreSQL  
**Hosting:** Vercel  
**Architecture:** Supabase-backed modular monolith  
**Development approach:** Incremental, security-first implementation

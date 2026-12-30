
# AGENT.md

# ArtWerk - AI Development Instructions

## 1. Project Overview

ArtWerk is an online art marketplace connecting artists with buyers.

The platform allows users to:
- Discover and browse artwork.
- Search and filter artwork.
- Explore artist profiles.
- View artwork details.
- Apply to become an artist.
- Contact artists about their artwork.

The long-term goal is to develop a functional marketplace with user authentication, artwork management, artist applications, and buyer enquiries.

**Primary repository:** https://github.com/aniethebunny/artwerk

**Live website:** https://art-werk.vercel.app/index.html

**Default branch:** `main`

---

## 2. Current Technology Stack

Always follow the actual repository implementation.

### Frontend
- HTML5
- Tailwind CSS via CDN
- Vanilla JavaScript
- CSS
- No React
- No Next.js
- No TypeScript framework currently configured.

### Backend
- Supabase
- PostgreSQL
- Supabase Authentication
- Supabase Storage (planned)
- Supabase Row Level Security (RLS)

### Development Environment
- GitHub
- Vercel
- VS Code
- No package manager currently configured.
- No `package.json` currently exists.

Do not introduce a new framework or build system without explicit justification and approval.

---

## 3. Existing Frontend Architecture

The current application is a standalone frontend prototype.

Existing functionality includes:
- Artwork gallery
- Artwork search and filtering
- Artist directory
- Artwork detail modal
- Curated collections
- Artist application modal
- Theme switching

Artwork and artist information currently use hardcoded JavaScript data.

Some interactions are simulated and are not connected to a real backend.

### Frontend Development Rules

1. Preserve the existing UI and visual identity.
2. Do not rebuild the frontend unnecessarily.
3. Do not remove existing functionality without a clear reason.
4. Connect existing components to real backend data incrementally.
5. Keep JavaScript readable and maintainable.
6. Avoid unnecessary dependencies.
7. Maintain responsive layouts for desktop and mobile.
8. Test existing interactions after making changes.

The objective is to evolve the existing prototype into a functional marketplace, not replace it with a different application.

---

## 4. Supabase Backend Architecture

Supabase is the selected backend platform.

The current Supabase project has been created and connected.

Project reference:

`rxwpxlcfmkciobirbuec`

The project uses PostgreSQL.

### Planned Database Tables

#### profiles
Stores user profile information.

Expected fields:
- id
- full_name
- email
- role
- avatar_url
- created_at
- updated_at

#### artists
Stores artist-specific information.

Expected fields:
- id
- user_id
- display_name
- biography
- location
- website
- social_links
- approval_status
- created_at
- updated_at

#### artworks
Stores artwork listings.

Expected fields:
- id
- artist_id
- title
- description
- category
- price
- currency
- image_url
- availability_status
- approval_status
- created_at
- updated_at

#### artist_applications
Stores applications from prospective artists.

Expected fields:
- id
- user_id
- application_data
- status
- reviewed_by
- reviewed_at
- created_at

#### enquiries
Stores buyer enquiries about artwork.

Expected fields:
- id
- artwork_id
- buyer_id
- artist_id
- message
- status
- created_at

#### orders
Stores purchase records.

Expected fields:
- id
- buyer_id
- artwork_id
- artist_id
- amount
- currency
- payment_status
- order_status
- created_at
- updated_at

These are proposed structures, not an instruction to create tables automatically.

Review relationships, constraints, data types, indexes and access policies before implementation.

Do not assume a payment gateway has been integrated.

---

## 5. Database Security

Security is mandatory.

### Row Level Security (RLS)

Enable RLS on every application table exposed through Supabase APIs.

Define policies according to user roles and ownership.

Expected roles:
- buyer
- artist
- admin

Access principles:

- Public visitors may browse approved public artwork.
- Buyers may manage their own profiles and enquiries.
- Artists may manage their own artist profiles and artwork.
- Artists must not modify another artist's records.
- Admins may review applications and moderate listings.
- Private user information must not be publicly accessible.

For UPDATE policies, consider both USING and WITH CHECK conditions.

Never assume that hiding a frontend element provides database security.

All authorization must be enforced on the backend.

### API Key Security

Never expose:
- Supabase secret keys
- Service-role keys
- Database passwords
- Private API credentials

Frontend code may use the Supabase publishable key.

Sensitive credentials must remain in appropriate environment variables or secure server-side configuration.

Never request or print secrets in chat.

---

## 6. Security Finding to Review

The existing Supabase inspection identified a security warning involving:

`public.rls_auto_enable()`

The function uses SECURITY DEFINER and is executable by `anon` and `authenticated`.

Before production:

1. Inspect the function definition.
2. Understand its purpose.
3. Review its execution permissions.
4. Determine whether PUBLIC, anon and authenticated access is necessary.
5. Restrict permissions where appropriate.
6. Test the resulting behavior.

Do not modify this function or its permissions without explicit approval.

---

## 7. Development Roadmap

Implement the backend incrementally.

### Phase 1: Database Foundation
- Design database schema.
- Define table relationships.
- Establish primary and foreign keys.
- Define constraints and indexes.
- Design RLS policies.
- Review existing security findings.

### Phase 2: Authentication
- Implement Supabase Auth.
- Support user registration and login.
- Establish buyer, artist and admin roles.
- Connect user accounts to profiles.

### Phase 3: Artist Management
- Implement artist applications.
- Allow artists to create profiles.
- Implement admin application review.
- Support artist profile updates.

### Phase 4: Artwork Management
- Implement artwork uploads.
- Integrate Supabase Storage.
- Allow artists to manage their listings.
- Implement artwork approval.
- Display approved artwork in the public gallery.

### Phase 5: Buyer Interaction
- Implement buyer enquiries.
- Connect enquiries to the relevant artist.
- Establish enquiry management.
- Prepare the data model for future orders.

### Phase 6: Marketplace Expansion
- Implement order management.
- Evaluate payment gateway integration.
- Improve marketplace administration.
- Add further features based on actual user requirements.

Do not implement every phase at once.

Prioritize a working, secure marketplace foundation.

---

## 8. Coding Standards

All code should follow these principles:

- Keep code simple and readable.
- Use descriptive variable and function names.
- Avoid unnecessary duplication.
- Separate application logic where practical.
- Handle errors explicitly.
- Validate user input.
- Avoid hardcoded production credentials.
- Do not introduce unnecessary dependencies.
- Document important architectural decisions.

When modifying existing files:

1. Inspect the current implementation.
2. Understand the existing functionality.
3. Make the smallest appropriate change.
4. Test the affected functionality.
5. Explain what changed.

Do not silently replace working code with a new implementation.

---

## 9. GitHub Workflow

Use the following workflow:

1. Inspect the current branch and repository state.
2. Review relevant files before editing.
3. Make focused changes.
4. Test locally.
5. Review the final changes.
6. Commit changes with descriptive messages.
7. Update relevant GitHub issues.

Do not claim that a commit, push or issue update succeeded unless the operation is confirmed.

Avoid committing:
- `.env` files
- Private credentials
- Database passwords
- Secret keys
- Temporary files
- Build artifacts that do not belong in the repository

Create and maintain `.gitignore` when required.

---

## 10. Approval Requirements

The developer is still learning by doing. Explain significant technical decisions clearly.

The following actions require explicit approval before execution:

- Creating or modifying hosted Supabase tables.
- Running destructive SQL queries.
- Changing database permissions.
- Changing RLS policies on the hosted database.
- Modifying Supabase project configuration.
- Deploying application changes.
- Changing production environment variables.
- Deleting production data.
- Making irreversible infrastructure changes.

You may:
- Inspect the repository.
- Review code.
- Prepare SQL scripts.
- Design database schemas.
- Draft RLS policies.
- Write local code.
- Run local tests.
- Explain implementation plans.

However, preparing a change does not authorize applying it to hosted infrastructure.

Always present the proposed changes and wait for explicit approval before performing restricted actions.

---

## 11. AI Agent Operating Principles

When working on ArtWerk:

1. Read this file before making changes.
2. Inspect the existing repository instead of assuming its architecture.
3. Preserve existing working functionality.
4. Do not invent files, dependencies or infrastructure.
5. Do not migrate frameworks without approval.
6. Prefer incremental implementation.
7. Prioritize security and data integrity.
8. Explain technical decisions in beginner-friendly language.
9. Identify risks before making significant changes.
10. Report completed work accurately.

If project requirements conflict with this document, identify the conflict before proceeding.

---

## 12. Current Development Priority

**Current milestone: Supabase Backend Foundation**

The immediate objective is to prepare:

1. Database schema.
2. Table relationships.
3. Access control design.
4. RLS policies.
5. Security review.

The next implementation milestone is a secure connection between the existing ArtWerk frontend and Supabase.

Do not rebuild the frontend.

Do not modify the hosted database or deploy changes without explicit approval.

---

**Project:** ArtWerk  
**Repository:** aniethebunny/artwerk  
**Backend:** Supabase  
**Frontend:** HTML, Tailwind CSS CDN and Vanilla JavaScript  
**Development approach:** Incremental, security-first implementation

## Backend Architecture Documentation

The proposed backend architecture is documented in:

- `docs/backend-architecture.md`
- `docs/database-schema.md`
- `docs/rls-policy-design.md`
- `docs/api-contracts.md`

AI agents and contributors must read these documents before implementing backend features.

### Implementation Rules

- Preserve the existing standalone HTML and vanilla JavaScript frontend.
- Use Supabase for backend infrastructure.
- Do not introduce Next.js or React unless explicitly approved.
- Do not execute hosted database migrations without explicit approval.
- Do not modify production RLS policies without explicit approval.
- Do not deploy Edge Functions without explicit approval.
- Never expose service-role or secret keys in frontend code.
- Do not implement subscription billing until the commercial model is approved.
- Test database permissions before connecting production user workflows.

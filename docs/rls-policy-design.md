# ArtWerk Row-Level Security (RLS) Policy Design

## 1. Purpose

This document defines the Row-Level Security (RLS) strategy for ArtWerk's Supabase PostgreSQL database.

RLS controls which records users can read, create, update, and delete. It provides database-level access enforcement so that permissions do not depend solely on frontend visibility or JavaScript checks.

This is a security specification. It does not mean that the policies have already been implemented or deployed.

## 2. Security Principles

ArtWerk must follow these principles:

1. Enable RLS on every table exposed through the Supabase Data API.
2. Apply least-privilege access.
3. Use `auth.uid()` to identify the authenticated user.
4. Never trust user IDs, role names, or admin flags supplied by the client.
5. Separate public content from private account and application data.
6. Prevent artists from approving their own applications or artworks.
7. Prevent users from changing their own roles or administrative permissions.
8. Keep privileged database operations restricted to trusted server-side execution.
9. Apply equivalent access controls to Supabase Storage.
10. Test policies using anonymous, buyer, artist, and administrator accounts.

Frontend restrictions are not security controls. The database must enforce the actual permissions.

## 3. User Roles

ArtWerk uses the `user_roles` table to assign application roles.

The proposed roles are:

| Role | Description |
|---|---|
| `buyer` | A registered user who browses and enquires about artworks. |
| `artist` | An approved participating artist who manages their own profile and artworks. |
| `admin` | An authorized administrator who reviews applications and moderates platform content. |

A user's identity comes from `auth.uid()`. Their application role is stored separately in `user_roles`.

The `profiles` table must not be treated as the source of administrative authorization.

Users must not be able to insert, update, or delete their own role assignments.

Role assignment and removal must happen through a trusted administrative process.

## 4. Access Control Matrix

### 4.1 Identity tables

| Table | Anonymous | Buyer | Artist | Admin |
|---|---|---|---|---|
| `profiles` | No access | Read/update own profile | Read/update own profile | Administrative access |
| `user_roles` | No access | Read own role | Read own role | Manage roles through trusted process |

Users may update permitted profile fields such as their name and avatar.

Users must not be able to change protected fields, including:

- User ID
- Role assignments
- Administrative permissions
- Account approval status

Role management must not be exposed as a normal client-side table update.

### 4.2 Artist applications

| Operation | Anonymous | Buyer | Artist | Admin |
|---|---|---|---|---|
| Read applications | No | Own application only | Own application only | All |
| Create application | No | Own application | Own application | Yes |
| Update application | No | Own pending application, subject to workflow | Own pending application, subject to workflow | Yes |
| Approve/reject | No | No | No | Yes |

Application records must remain private.

An applicant must not be able to change their own application status to `approved` or `rejected`.

Administrative review fields, including `reviewed_by` and `reviewed_at`, must only be changed through the authorized review process.

### 4.3 Artists

| Operation | Anonymous | Buyer | Artist | Admin |
|---|---|---|---|---|
| Read approved artist profiles | Yes | Yes | Yes | Yes |
| Read unapproved profiles | No | No | Own profile only | Yes |
| Create profile | No | No | Through approval workflow | Yes |
| Update profile | No | No | Own permitted fields | Yes |
| Delete profile | No | No | No | Yes, subject to data-retention rules |

Artist ownership must be linked to the authenticated user.

An artist must not be able to create or modify a profile belonging to another user.

Public queries must only expose approved artist profiles and fields intended for public display.

### 4.4 Artworks

| Operation | Anonymous | Buyer | Artist | Admin |
|---|---|---|---|---|
| Read approved and available artworks | Yes | Yes | Yes | Yes |
| Read own pending/rejected artworks | No | No | Yes | Yes |
| Create artwork | No | No | Own artist account | Yes |
| Update own artwork | No | No | Yes, subject to workflow | Yes |
| Delete artwork | No | No | Subject to workflow | Yes |
| Approve/reject artwork | No | No | No | Yes |

Public users may only see artworks that satisfy both conditions:

- `approval_status = 'approved'`
- `availability_status = 'available'`

Artists may manage their own artwork records but must not be able to modify moderation fields.

Protected fields include:

- `approval_status`
- `availability_status`, where a change is restricted by the business workflow
- Moderation timestamps
- Moderation administrator references

An artist must not be able to approve their own artwork.

### 4.5 Curated sets

| Operation | Anonymous | Buyer | Artist | Admin |
|---|---|---|---|---|
| Read published sets | Yes | Yes | Yes | Yes |
| Read unpublished sets | No | No | No | Yes |
| Create/update sets | No | No | No | Yes |
| Manage set items | No | No | No | Yes |

Only published curated sets should be publicly visible.

The artworks included in a published set must also satisfy the platform's public artwork visibility rules.

### 4.6 Enquiries

| Operation | Anonymous | Buyer | Artist | Admin |
|---|---|---|---|---|
| Create enquiry | Yes | Yes | Yes | Yes |
| Read enquiry | No | Own enquiries | Enquiries addressed to own artist account | Yes |
| Update enquiry | No | Limited own enquiry fields | Limited response/status fields | Yes |
| Delete enquiry | No | No | No | Subject to retention rules |

An enquiry may be submitted by an anonymous visitor or an authenticated user.

For anonymous enquiries, the buyer's name and email must be stored as submitted contact details.

Authenticated buyers must only be able to read their own enquiries.

Artists must only be able to read enquiries addressed to their own artist account.

Artists must not be able to access enquiries belonging to other artists.

Administrative access must be restricted to authorized administrators.

## 5. RLS Implementation Requirements

### 5.1 Enable RLS

RLS must be enabled on every exposed application table.

The following tables are included in the initial security scope:

- `profiles`
- `user_roles`
- `artist_applications`
- `artists`
- `artworks`
- `curated_sets`
- `curated_set_items`
- `enquiries`

Future commercial tables must receive their own RLS policies before being exposed through the Data API.

Enabling RLS without creating the required policies will deny normal access. Policies must therefore be tested before frontend integration.

### 5.2 Identity checks

Authenticated user ownership checks should use:

```sql
auth.uid()
```

For example, a profile ownership policy should compare the profile's `id` with the authenticated user's ID.

Do not accept a user ID supplied by the frontend as proof of ownership.

### 5.3 Role checks

Administrative permissions must be derived from a trusted role assignment.

The application must not authorize an administrator based on:

- A frontend variable
- A request-body parameter
- A user-editable profile field
- A caller-supplied administrator UUID
- A role value stored in browser local storage

If a database helper function is required to check administrator membership, it must:

1. Obtain the user identity from `auth.uid()`.
2. Read the trusted `user_roles` records.
3. Use a fixed and safe `search_path`.
4. Avoid accepting a caller-supplied user ID.
5. Have a clearly defined owner and execution privileges.
6. Be inaccessible to unauthorized database roles.
7. Avoid recursive RLS evaluation.

Any `SECURITY DEFINER` function must be reviewed independently before deployment.

### 5.4 Protected fields

RLS controls which rows a user can access. It does not, by itself, guarantee that an authorized user can only change particular columns.

Sensitive field changes must be controlled using suitable database privileges, column-level permissions, triggers, or trusted server-side operations.

This applies especially to:

- Role assignments
- Application approval status
- Artwork moderation status
- Administrative review fields
- Payment and subscription status
- Audit records

Do not rely on hiding form fields in the frontend.

## 6. Supabase Storage Security

ArtWerk uses three proposed storage buckets.

### 6.1 `artwork-pending`

Purpose: Store artwork images submitted for review.

Access requirements:

- Artists may upload to their own authorized storage path.
- Artists may read their own pending images.
- Other artists must not access these files.
- Anonymous users must not access pending images.
- Administrators may access files for moderation.
- Public access must remain disabled.

### 6.2 `artwork-public`

Purpose: Store approved artwork images displayed in the public gallery.

Access requirements:

- Public read access is permitted for approved artwork assets.
- Uploads must be restricted to authorized artists or trusted server-side processes.
- Artists must not overwrite another artist's files.
- File ownership and artwork approval must be verified before publication.
- Deletion must be restricted to authorized operations.

A public bucket does not mean public upload access.

### 6.3 `artist-assets`

Purpose: Store artist profile images and other permitted artist assets.

Access requirements:

- Artists may manage their own assets.
- Public access should be limited to assets intended for public display.
- Private documents and application materials must not be stored in publicly readable paths.
- Administrators may access assets when required for platform administration.

### 6.4 Storage ownership

Storage policies must validate both the authenticated user and the permitted storage path.

Do not rely solely on a filename convention.

Storage policies must also prevent users from overwriting or deleting files belonging to other users.

## 7. Administrative Operations

Administrative operations include:

- Reviewing artist applications.
- Approving or rejecting artist profiles.
- Approving or rejecting artworks.
- Managing curated sets.
- Managing user roles.
- Handling moderation and platform administration.

These operations must be protected by trusted authorization.

A database function must never accept a parameter such as `p_admin` as proof that the caller is an administrator.

If a privileged function uses `SECURITY DEFINER`, it must independently verify the authenticated caller's authorization or be callable only through a trusted server-side process with appropriately restricted execution privileges.

Never expose a Supabase service-role or secret key in frontend JavaScript.

## 8. Future Commercial Tables

The following tables are deferred from the initial implementation:

- `plans`
- `artist_subscriptions`
- `payment_events`

They must not be treated as active platform functionality until the commercial model is finalized.

Before implementation, define:

- Who can create and modify subscription records.
- How subscription status is verified.
- How payment events are authenticated.
- Whether artists can view payment history.
- Which fields are private.
- How subscription expiry affects artwork uploads.
- How administrators resolve billing disputes.

Payment status must only be updated by a trusted payment-processing workflow, not by the artist's browser.

## 9. Testing Requirements

RLS policies must be tested with separate identities and roles.

Minimum test cases:

### Anonymous visitor

- Can read approved, available artworks.
- Cannot read pending or rejected artworks.
- Can read approved artist profiles.
- Cannot read artist applications.
- Cannot read private enquiries.
- Cannot upload files into restricted storage.

### Buyer

- Can read public artworks and artist profiles.
- Can submit enquiries.
- Can read only their own enquiries.
- Cannot access artist applications or private artist records.
- Cannot modify roles or moderation fields.

### Artist

- Can read public content.
- Can read and manage their own permitted artist records.
- Can read their own pending artwork records.
- Cannot modify another artist's records.
- Cannot approve their own artwork.
- Cannot access another artist's enquiries.
- Cannot assign themselves an administrator role.

### Administrator

- Can perform authorized moderation operations.
- Can review artist applications.
- Can manage artwork approval.
- Can manage curated sets.
- Can perform authorized role-management operations.

### Storage

- Unauthorized users cannot read private files.
- Artists cannot overwrite another artist's files.
- Public users can only access assets intended for public display.
- Upload and deletion permissions follow the relevant ownership and moderation rules.

Tests must verify both allowed and denied operations.

## 10. Implementation Sequence

RLS should be implemented in this order:

1. Confirm the final database schema.
2. Confirm the role-assignment model.
3. Define trusted administrator authorization.
4. Enable RLS on all initial application tables.
5. Implement identity and role policies.
6. Implement artist application and artist profile policies.
7. Implement artwork policies.
8. Implement curated set policies.
9. Implement enquiry policies.
10. Implement Storage policies.
11. Test access using separate user identities.
12. Review Supabase security warnings.
13. Document the results before frontend integration.

No table, policy, function, or storage bucket should be deployed without reviewing its permissions.

## 11. Change Control

Any change to access control must be reflected in:

- `docs/database-schema.md`
- `docs/rls-policy-design.md`
- `docs/api-contracts.md`
- Relevant migration files
- Relevant security tests

Changes affecting administrator access, user roles, private information, or public file access require additional security review.

## 12. Current Implementation Status

This document describes the intended security model.

The RLS policies, helper functions, Storage policies, and security tests are specifications only until they are implemented and verified in the ArtWerk Supabase project.

No production database changes are authorized by this document.

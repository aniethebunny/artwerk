# ArtWerk API Contracts

**Status:** Proposed – Pending Review  
**Frontend:** HTML, Tailwind CSS and Vanilla JavaScript  
**Backend:** Supabase  
**Database:** Supabase PostgreSQL  
**Architecture:** Modular service layer

## 1. Purpose

This document defines the intended interface between the ArtWerk frontend and its Supabase backend.

It specifies:

- Available service modules.
- Service operations.
- Expected request payloads.
- Expected response structures.
- Authentication requirements.
- Authorization boundaries.
- Error-handling conventions.
- Operations requiring trusted server-side execution.

These contracts are implementation specifications. They do not indicate that the services, database tables, Edge Functions, or API endpoints have already been created.

## 2. Architecture

The frontend must communicate with Supabase through dedicated service modules.

```text
ArtWerk Frontend
       |
       v
JavaScript Application
       |
       v
Service Modules
       |
       +----------------------+
       |                      |
       v                      v
Supabase Client         Supabase Edge Functions
       |                      |
       v                      v
PostgreSQL + RLS        Trusted Server Operations
       |
       v
Supabase Storage
```

### 2.1 Frontend responsibilities

The frontend is responsible for:

- Collecting user input.
- Performing basic input validation.
- Calling the appropriate service.
- Displaying returned data.
- Handling loading, success, and error states.
- Rendering content based on the user's permitted access.

The frontend must not be treated as the security boundary.

### 2.2 Backend responsibilities

Supabase is responsible for:

- Authentication.
- Database operations.
- Row-Level Security.
- Storage access control.
- Data integrity.
- Trusted administrative operations.

### 2.3 Proposed service structure

```text
js/
├── config.js
├── supabase-client.js
├── app.js
└── services/
    ├── auth.service.js
    ├── artwork.service.js
    ├── artist.service.js
    ├── collection.service.js
    ├── enquiry.service.js
    └── storage.service.js
```

Administrative operations should be implemented through dedicated Edge Functions rather than privileged frontend database operations.

## 3. Common Contract Conventions

### 3.1 Identifiers

Database records use UUID identifiers.

Service methods that retrieve or update records must receive the relevant UUID.

### 3.2 Currency

All artwork prices use Malaysian Ringgit (MYR).

The database field is:

`price_myr`

Prices must be returned as numeric values and formatted for display in the frontend.

### 3.3 Timestamps

Database timestamps use PostgreSQL `TIMESTAMPTZ`.

The frontend should handle timestamps as ISO 8601-compatible date values.

### 3.4 Response conventions

Service methods should return predictable results.

Successful operation:

```javascript
{
    data: {},
    error: null
}
```

Failed operation:

```javascript
{
    data: null,
    error: {
        code: "ERROR_CODE",
        message: "A readable error message"
    }
}
```

For list operations, `data` should be an array.

For single-record operations, `data` should be an object or `null` when no record is found.

Services must not expose raw database errors, internal stack traces, or sensitive server information to public users.

## 4. Authentication Service

**Module:** `auth.service.js`

The authentication service manages Supabase Auth sessions.

### 4.1 signUp()

Creates a new user account.

**Input:**

```javascript
{
    email: "buyer@example.com",
    password: "secure-password",
    fullName: "Example User"
}
```

**Expected result:**

- Supabase Auth user information.
- Session information when immediately available.
- Confirmation status when email verification is required.

**Access:** Public registration.

The service must not allow the client to select an administrative role during registration.

### 4.2 signIn()

Authenticates an existing user.

**Input:**

```javascript
{
    email: "buyer@example.com",
    password: "secure-password"
}
```

**Expected result:**

- Authenticated user.
- Active session.

### 4.3 signOut()

Ends the current authenticated session.

**Input:** None.

**Expected result:**

```javascript
{
    data: true,
    error: null
}
```

### 4.4 getCurrentUser()

Retrieves the currently authenticated user.

**Input:** None.

**Expected result:**

- User ID.
- Email.
- Available authentication metadata.

Returns `null` when no user is authenticated.

### 4.5 resetPassword()

Requests a password-reset email.

**Input:**

```javascript
{
    email: "buyer@example.com"
}
```

**Expected result:** Confirmation that the reset request was accepted.

The response should not reveal whether an email address is registered.

### 4.6 getMyRoles()

Retrieves the authenticated user's permitted application roles.

**Input:** None.

**Expected result:**

```javascript
[
    "buyer"
]
```

The result must come from the trusted `user_roles` records.

The frontend may use roles to control navigation and presentation, but database authorization must remain enforced through RLS.

## 5. Artwork Service

**Module:** `artwork.service.js`

The artwork service manages public artwork retrieval and artist-owned artwork records.

### 5.1 getPublicArtworks(filters)

Retrieves publicly visible artworks.

**Input:**

```javascript
{
    search: "abstract painting",
    medium: "Acrylic",
    category: "Painting",
    minPrice: 100,
    maxPrice: 5000,
    limit: 20,
    offset: 0
}
```

All filters are optional.

**Expected result:**

```javascript
[
    {
        id: "UUID",
        title: "Artwork Title",
        description: "Artwork description",
        medium: "Acrylic",
        category: "Painting",
        price_myr: 1200,
        image_path: "artist-id/artwork-id/image.jpg",
        dimensions: "60 x 80 cm",
        year_created: 2026,
        framing_details: "Framed",
        artist: {
            id: "UUID",
            display_name: "Artist Name",
            location: "Selangor"
        }
    }
]
```

**Access:** Anonymous and authenticated users.

Only artworks with both conditions must be returned:

- `approval_status = 'approved'`
- `availability_status = 'available'`

### 5.2 getFeaturedArtworks()

Retrieves a limited number of publicly visible artworks for featured sections.

**Input:** None.

**Expected result:** An array of public artwork records.

**Access:** Anonymous and authenticated users.

### 5.3 getArtworkById(id)

Retrieves a publicly visible artwork by UUID.

**Input:**

```javascript
{
    id: "ARTWORK_UUID"
}
```

**Expected result:** One public artwork record, including permitted artist information.

**Access:** Anonymous and authenticated users.

Private or unapproved artwork must not be exposed through this public operation.

### 5.4 getMyArtworks()

Retrieves artwork records belonging to the authenticated artist.

**Input:** None.

**Expected result:** An array containing the artist's permitted artwork records, including draft, pending, approved, rejected, and availability information where accessible.

**Access:** Authenticated artist.

Ownership must be determined from the authenticated user's artist profile, not from an arbitrary artist ID supplied by the browser.

### 5.5 createArtwork(payload)

Creates an artwork record for the authenticated artist.

**Input:**

```javascript
{
    title: "Artwork Title",
    description: "Artwork description",
    medium: "Acrylic",
    category: "Painting",
    price_myr: 1200,
    image_path: "artist-id/artwork-id/image.jpg",
    dimensions: "60 x 80 cm",
    year_created: 2026,
    framing_details: "Framed"
}
```

**Expected result:** The newly created artwork record.

**Access:** Authenticated artist.

The service must not accept client-controlled values for:

- `artist_id`
- `approval_status`
- Administrative moderation fields

The backend must establish ownership from the authenticated user's approved artist profile.

New artwork must enter the permitted initial workflow state. The client cannot create an already approved listing.

### 5.6 updateArtwork(id, payload)

Updates an artwork belonging to the authenticated artist.

**Input:**

```javascript
{
    id: "ARTWORK_UUID",
    payload: {
        title: "Updated Artwork Title",
        description: "Updated description",
        price_myr: 1500,
        dimensions: "60 x 80 cm"
    }
}
```

**Expected result:** Updated artwork record.

**Access:** Authenticated artist who owns the artwork.

Only permitted artwork fields may be updated.

The service must reject attempts to change ownership or administrative moderation fields.

### 5.7 submitArtworkForReview(id)

Submits an eligible draft artwork for administrative review.

**Input:**

```javascript
{
    id: "ARTWORK_UUID"
}
```

**Expected result:** Updated artwork record with the permitted pending status.

**Access:** Authenticated artist who owns the artwork.

The backend must verify that required artwork information and image submission requirements have been satisfied.

Artists must not be able to approve their own artwork.

## 6. Artist Service

**Module:** `artist.service.js`

The artist service manages public artist information and artist onboarding.

### 6.1 getPublicArtists()

Retrieves approved artist profiles.

**Input:** None.

**Expected result:**

```javascript
[
    {
        id: "ARTIST_UUID",
        display_name: "Artist Name",
        primary_medium: "Oil Painting",
        biography: "Artist biography",
        location: "Kuala Lumpur",
        website: "https://example.com",
        social_links: {},
        approval_status: "approved"
    }
]
```

**Access:** Anonymous and authenticated users.

Only approved profiles may be returned.

### 6.2 getArtistById(id)

Retrieves an approved public artist profile.

**Input:**

```javascript
{
    id: "ARTIST_UUID"
}
```

**Expected result:** One approved artist profile.

**Access:** Anonymous and authenticated users.

Unapproved, rejected, or suspended profiles must not be exposed through this public operation.

### 6.3 submitArtistApplication(payload)

Submits an artist application.

**Input:**

```javascript
{
    full_name: "Artist Full Name",
    preferred_display_name: "Artist Name",
    primary_medium: "Oil Painting",
    biography: "Artist biography",
    location: "Selangor",
    portfolio_url: "https://example.com/portfolio",
    social_links: {
        instagram: "https://instagram.com/example"
    }
}
```

**Expected result:** Newly created application record.

**Access:** Authenticated user.

The authenticated user ID must be obtained from the active Supabase session.

The service must not accept a client-supplied `user_id`, `reviewed_by`, or administrative approval status.

Application information must be stored in the `application_data` JSONB field according to the database schema.

### 6.4 getMyArtistApplication()

Retrieves the authenticated user's application.

**Input:** None.

**Expected result:** The user's application record, including its current status.

**Access:** Authenticated applicant.

The user must not be able to retrieve another applicant's private information.

### 6.5 getMyArtistProfile()

Retrieves the artist profile associated with the authenticated user.

**Input:** None.

**Expected result:** The artist's own profile record.

**Access:** Authenticated artist.

### 6.6 updateMyArtistProfile(payload)

Updates permitted fields in the authenticated artist's profile.

**Input:**

```javascript
{
    display_name: "Updated Artist Name",
    primary_medium: "Acrylic",
    biography: "Updated biography",
    location: "Selangor",
    website: "https://example.com",
    social_links: {
        instagram: "https://instagram.com/example"
    }
}
```

**Expected result:** Updated artist profile.

**Access:** Authenticated artist who owns the profile.

The service must not permit changes to:

- `user_id`
- `application_id`
- `approval_status`
- Administrative moderation information

## 7. Collection Service

**Module:** `collection.service.js`

The collection service retrieves curated collections published by ArtWerk administrators.

### 7.1 getPublishedCollections()

Retrieves published curated collections.

**Input:** None.

**Expected result:**

```javascript
[
    {
        id: "COLLECTION_UUID",
        title: "Collection Title",
        theme: "Contemporary Malaysian Art",
        description: "Collection description",
        price_myr: 2500,
        image_path: "collections/collection-image.jpg",
        status: "published",
        items: [
            {
                artwork_id: "ARTWORK_UUID",
                display_order: 1
            }
        ]
    }
]
```

**Access:** Anonymous and authenticated users.

Only published collections may be returned.

### 7.2 getCollectionById(id)

Retrieves one published collection.

**Input:**

```javascript
{
    id: "COLLECTION_UUID"
}
```

**Expected result:** Published collection with its permitted artwork records.

Unpublished collections must not be accessible through the public service.

Artwork records included in the response must comply with the public artwork visibility rules.

## 8. Enquiry Service

**Module:** `enquiry.service.js`

The enquiry service handles buyer enquiries about artwork.

### 8.1 submitEnquiry(payload)

Submits an enquiry concerning an artwork.

**Input:**

```javascript
{
    artwork_id: "ARTWORK_UUID",
    buyer_name: "Buyer Name",
    buyer_email: "buyer@example.com",
    message: "I would like to know more about this artwork."
}
```

**Expected result:**

```javascript
{
    id: "ENQUIRY_UUID",
    artwork_id: "ARTWORK_UUID",
    artist_id: "ARTIST_UUID",
    buyer_name: "Buyer Name",
    buyer_email: "buyer@example.com",
    status: "new",
    created_at: "2027-01-01T10:00:00Z"
}
```

**Access:** Anonymous and authenticated users.

This operation should use a controlled server-side submission endpoint, such as an Edge Function named `submit-enquiry`.

The server must:

1. Validate the submitted fields.
2. Verify that the referenced artwork exists and is publicly available.
3. Derive the correct artist ID from the artwork record.
4. Associate `buyer_user_id` with the authenticated user when a valid session exists.
5. Apply abuse protection and rate limiting.
6. Insert the enquiry using a trusted server-side process.
7. Return only the permitted enquiry response fields.

The browser must not be trusted to supply the correct `artist_id`.

### 8.2 getMyEnquiries()

Retrieves enquiries belonging to the authenticated buyer.

**Input:** None.

**Expected result:** An array of enquiry records belonging to the current user.

**Access:** Authenticated buyer.

Anonymous enquiries are not associated with an authenticated account and must not become readable through this operation.

### 8.3 getArtistEnquiries()

Retrieves enquiries addressed to the authenticated artist.

**Input:** None.

**Expected result:** An array of enquiries associated with the artist's own artist profile.

**Access:** Authenticated artist.

The service must not accept an arbitrary artist ID as proof of ownership.

### 8.4 updateEnquiryStatus(id, status)

Updates the status of an enquiry where the user's role and ownership permit the operation.

**Input:**

```javascript
{
    id: "ENQUIRY_UUID",
    status: "read"
}
```

Permitted statuses:

- `new`
- `read`
- `replied`
- `closed`

**Access:** Authorized artist or administrator, subject to the RLS and business workflow.

An artist may only update enquiries addressed to their own artist account.

A buyer must not be able to change the enquiry's administrative or response status.

The service must not permit changes to:

- `buyer_user_id`
- `artwork_id`
- `artist_id`
- Buyer contact details
- Original enquiry message

## 9. Storage Service

**Module:** `storage.service.js`

The storage service manages image uploads and retrieval.

### 9.1 uploadArtworkImage(file)

Uploads an artwork image to the appropriate storage location.

**Input:**

```javascript
{
    file: File,
    artworkId: "ARTWORK_UUID"
}
```

**Expected result:**

```javascript
{
    path: "artist-id/artwork-id/image.jpg"
}
```

**Access:** Authenticated artist.

Requirements:

- Validate file type.
- Validate file size.
- Use a unique object path.
- Verify artist ownership.
- Prevent overwriting another artist's files.
- Apply the appropriate pending or public storage workflow.

An uploaded image must not become publicly accessible merely because the upload succeeded.

### 9.2 uploadArtistImage(file)

Uploads an artist profile image.

**Input:**

```javascript
{
    file: File
}
```

**Expected result:** Storage object path.

**Access:** Authenticated artist.

The artist may only manage their own permitted assets.

### 9.3 getPublicArtworkUrl(path)

Returns a public URL for an approved public artwork asset.

**Input:**

```javascript
{
    path: "artist-id/artwork-id/image.jpg"
}
```

**Expected result:** Public image URL.

**Access:** Anonymous and authenticated users.

Only assets stored in the public artwork bucket should be handled through this operation.

### 9.4 getPrivateArtworkUrl(path)

Generates or retrieves a time-limited signed URL for an authorized private artwork asset.

**Input:**

```javascript
{
    path: "artist-id/artwork-id/image.jpg"
}
```

**Expected result:** Temporary signed URL.

**Access:** Authenticated owner or authorized administrator.

Storage policies must enforce ownership and access. A signed URL must not be treated as a replacement for authorization.

## 10. Administrative Operations

Administrative operations must be implemented through trusted server-side functions.

They must not be exposed as unrestricted client-side database updates.

### 10.1 approve-application

Approves or rejects an artist application.

**Input:**

```javascript
{
    application_id: "APPLICATION_UUID",
    decision: "approved"
}
```

Permitted decisions:

- `approved`
- `rejected`

**Expected result:**

- Updated application status.
- Review timestamp.
- Authorized administrator reference.
- Artist profile creation or update according to the approved workflow.

The function must verify the authenticated administrator's role using trusted authorization.

It must not accept a caller-supplied administrator UUID as proof of authorization.

### 10.2 moderate-artwork

Approves or rejects an artwork listing.

**Input:**

```javascript
{
    artwork_id: "ARTWORK_UUID",
    decision: "approved",
    reason: "Meets listing requirements."
}
```

Permitted decisions:

- `approved`
- `rejected`

**Expected result:** Updated artwork moderation state.

Only an authorized administrator may perform this operation.

### 10.3 publish-artwork

Handles the controlled publication of an approved artwork and its image.

**Input:**

```javascript
{
    artwork_id: "ARTWORK_UUID"
}
```

**Expected result:** Confirmation that the approved artwork is available through the intended public content workflow.

The operation must verify approval status and the relevant image ownership before publication.

### 10.4 manage-curated-collections

Administrative operations for curated collections include:

- Create collection.
- Update collection.
- Publish collection.
- Archive collection.
- Add artwork to collection.
- Remove artwork from collection.
- Reorder collection items.

These operations must require administrator authorization.

## 11. Authentication and Authorization Rules

All services must follow the access rules in `docs/rls-policy-design.md`.

| Operation | Access |
|---|---|
| Public artwork retrieval | Anonymous and authenticated |
| Public artist retrieval | Anonymous and authenticated |
| Public collection retrieval | Anonymous and authenticated |
| User registration | Public |
| User login | Public |
| Artist application | Authenticated user |
| Own artist profile | Authenticated artist |
| Own artwork management | Authenticated artist |
| Buyer enquiry submission | Anonymous and authenticated |
| Buyer enquiry retrieval | Authenticated buyer |
| Artist enquiry retrieval | Authenticated artist |
| Application approval | Authorized administrator |
| Artwork moderation | Authorized administrator |
| Collection management | Authorized administrator |

The service layer must not bypass RLS for convenience.

Administrative functions must verify authorization independently.

The Supabase service-role or secret key must never be included in frontend JavaScript, HTML, or publicly accessible repository files.

## 12. Error Handling

Every service operation must handle errors consistently.

### 12.1 Expected error categories

| Error code | Meaning |
|---|---|
| `AUTH_REQUIRED` | Authentication is required. |
| `AUTH_INVALID` | Authentication failed or session is invalid. |
| `PERMISSION_DENIED` | User does not have permission. |
| `NOT_FOUND` | Requested record does not exist or is not accessible. |
| `VALIDATION_ERROR` | Input validation failed. |
| `DUPLICATE_RECORD` | Conflicting record already exists. |
| `UPLOAD_FAILED` | Storage upload failed. |
| `RATE_LIMITED` | Too many requests. |
| `SERVER_ERROR` | Unexpected server-side failure. |

The service layer may map Supabase and Edge Function errors into these application-level categories.

### 12.2 Error-handling requirements

Services must:

- Check errors returned by Supabase.
- Handle expired or missing sessions.
- Handle denied RLS operations.
- Avoid exposing internal database details.
- Avoid exposing private user information.
- Return predictable response structures.
- Log technical details only through appropriate secure logging mechanisms.

The frontend must display clear messages without exposing stack traces, SQL errors, or secrets.

## 13. Input Validation

Input validation must occur at more than one layer.

### Frontend validation

The frontend should validate:

- Required fields.
- Email format.
- Price values.
- Text length.
- Image file type.
- Image file size.
- Missing identifiers.

### Backend validation

The backend must independently validate:

- Record ownership.
- User authentication.
- Role authorization.
- Artwork availability.
- Artist approval status.
- Application status transitions.
- Enquiry-to-artwork ownership relationships.
- Storage access.
- Administrative operations.

Frontend validation improves usability. Backend validation enforces security and data integrity.

## 14. Pagination and Filtering

Public listing services should support pagination to avoid loading the entire database.

Where applicable, use:

```javascript
{
    limit: 20,
    offset: 0
}
```

Filtering should be performed through Supabase queries rather than downloading all records and filtering them in the browser.

The frontend should use a consistent loading and pagination approach for artwork and artist listings.

## 15. Deferred Functionality

The following operations are not part of the initial API implementation:

- Subscription creation and management.
- Payment processing.
- Payment provider webhooks.
- Order creation and management.
- Checkout.
- Refund processing.
- Automated artist payouts.

These features require a separately approved commercial model and security design.

No `orders` table or order API is assumed by this contract.

## 16. Implementation Requirements

Implementation should follow this sequence:

1. Establish the Supabase client configuration.
2. Implement authentication services.
3. Implement public artwork retrieval.
4. Implement public artist retrieval.
5. Implement public collection retrieval.
6. Implement artist application submission and retrieval.
7. Implement artist profile operations.
8. Implement artist artwork management.
9. Implement Storage operations.
10. Implement enquiry submission and retrieval.
11. Implement trusted administrative Edge Functions.
12. Test every service against the RLS access model.
13. Integrate services into the existing frontend.

UI rendering functions must consume service results rather than contain repeated direct Supabase queries.

## 17. Related Documentation

This document must remain aligned with:

- `docs/database-schema.md`
- `docs/rls-policy-design.md`
- `docs/backend-architecture.md`
- `AGENT.md`

Changes to database fields, roles, permissions, or workflows must be reflected in the relevant API contracts.

## 18. Current Implementation Status

| Component | Status |
|---|---|
| Supabase client integration | Not implemented |
| Authentication service | Proposed |
| Artwork service | Proposed |
| Artist service | Proposed |
| Collection service | Proposed |
| Enquiry service | Proposed |
| Storage service | Proposed |
| Administrative Edge Functions | Proposed |
| RLS integration tests | Not implemented |
| Frontend integration | Not implemented |

---

**Project:** ArtWerk  
**Repository:** https://github.com/aniethebunny/artwerk  
**Document:** API Contracts  
**Status:** Proposed – Pending Review

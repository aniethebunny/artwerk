# ArtWerk API Contracts

## 1. Overview

The frontend communicates with Supabase using the Supabase JavaScript client.

Database operations must be organised into service modules.

## 2. Authentication

Module: auth.service.js

Operations:
- signUp()
- signIn()
- signOut()
- getCurrentUser()
- resetPassword()

## 3. Artwork

Module: artwork.service.js

Operations:
- getPublicArtworks(filters)
- getFeaturedArtworks()
- getArtworkById(id)
- createArtwork(payload)
- updateArtwork(id, payload)
- submitArtworkForReview(id)

## 4. Artists

Module: artist.service.js

Operations:
- getPublicArtists()
- getArtistById(id)
- submitArtistApplication(payload)
- getMyArtistProfile()
- updateMyArtistProfile(payload)

## 5. Collections

Module: collection.service.js

Operations:
- getPublishedCollections()
- getCollectionById(id)

## 6. Enquiries

Module: enquiry.service.js

Operations:
- submitEnquiry(payload)
- getMyEnquiries()
- updateEnquiryStatus(id, status)

## 7. Storage

Module: storage.service.js

Operations:
- uploadArtworkImage(file)
- uploadArtistImage(file)
- getPublicArtworkUrl(path)
- getPrivateArtworkUrl(path)

## 8. Server-side Operations

Administrative operations must use authenticated Edge Functions.

Examples:
- approve-application
- moderate-artwork
- publish-artwork

Payment verification, if introduced, must be handled server-side.

## 9. Error Handling

Every service operation must:
- Check Supabase errors.
- Return predictable data.
- Avoid exposing sensitive information.
- Handle expired sessions.
- Handle permission failures.

## 10. Integration Rule

Rendering components must consume service results.

Do not put repeated Supabase queries directly inside UI rendering functions.

These contracts describe intended functionality. They are not implemented endpoints.

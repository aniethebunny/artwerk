# ArtWerk RLS Policy Design

## 1. Objective

Protect user data, artist information, artwork listings and buyer enquiries using PostgreSQL Row Level Security.

## 2. Access Roles

- anon
- authenticated
- admin (application role)

Admin authorization must be verified through trusted database permissions.

## 3. Access Matrix

| Resource | Anonymous | Buyer | Artist | Admin |
|---|---|---|---|---|
| Approved artworks | Read | Read | Read | Full |
| Approved artists | Read | Read | Read | Full |
| Own profile | None | Read/Update | Read/Update | Full |
| Artist applications | Submit | Own | Own | Review |
| Own artworks | None | None | Manage | Full |
| Published collections | Read | Read | Read | Manage |
| Buyer enquiries | Submit | Own | Received | Manage |
| Subscriptions | None | None | Own permitted fields | Manage |

## 4. Security Requirements

1. Enable RLS on every exposed application table.
2. Restrict SELECT, INSERT, UPDATE and DELETE independently.
3. Verify ownership using auth.uid().
4. Prevent users from modifying their own roles.
5. Prevent artists from modifying moderation fields.
6. Prevent buyers from reading other buyers' enquiries.
7. Keep pending artwork private.
8. Keep pending applications private.
9. Restrict administrative operations to trusted server-side execution.
10. Never expose service-role or secret keys in browser JavaScript.

## 5. Storage Policies

### artwork-pending
- Authenticated artists may upload to their own folder.
- Artists may read their own pending images.
- Admins may review pending images.
- Public access is prohibited.

### artwork-public
- Public read access.
- Upload and deletion restricted to authorised operations.

### artist-assets
- Artists may manage their own profile assets.
- Public read access only for approved public profile images.

## 6. Privileged Functions

Administrative functions must:
- Verify the authenticated caller.
- Verify admin authorization.
- Reject unauthorised requests.
- Use restricted EXECUTE permissions.
- Record sensitive actions in audit logs.

## 7. Testing Requirements

Test:
- Anonymous access.
- Buyer access.
- Artist ownership boundaries.
- Admin permissions.
- Storage upload restrictions.
- Artwork approval restrictions.
- Enquiry privacy.
- Subscription data privacy.

No policy should be considered complete until tested against multiple user roles.

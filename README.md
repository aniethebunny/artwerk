# ArtWerk

## An Artwork for Every Space

**Live site:** https://art-werk.vercel.app  
**Repository:** https://github.com/aniethebunny/artwerk

ArtWerk is an online gallery concept intended to connect Malaysian artists with people looking for original, accessible artwork. The existing interface uses HTML, Tailwind CSS and vanilla JavaScript. The backend uses Supabase.

## Current implementation status

The backend hardening work is maintained on `fix/backend-hardening-and-migrations` for review. The branch restores all nine migrations recorded in the hosted migration ledger and adds a tenth migration for default-privilege hardening. The historical migration files were reconstructed from the recorded SQL statements; they have not been reapplied to production.

The Supabase integration is being developed on the `work/supabase-marketplace-integration` branch. The live Vercel site is not updated until this branch is reviewed, merged and deployed.

The branch currently includes:

- Supabase Auth sign-up, sign-in and sign-out.
- Live public catalogue queries for approved, available artworks priced below RM300.
- Live approved artist directory and published curated collections.
- Authenticated artist applications stored in PostgreSQL.
- Artist application status display.
- Artist artwork submission with private Storage upload and moderation submission.
- Buyer enquiry form connected to the `submit-enquiry` Edge Function.
- Administrator review queue for artist applications and artwork.
- Administrator approval source that copies approved artwork images from the private bucket to the public bucket.
- Removal of the unused hardcoded demo catalogue data from the active page.

## Architecture

- **Frontend:** HTML, Tailwind CSS CDN, vanilla JavaScript.
- **Supabase client:** `@supabase/supabase-js` browser CDN.
- **Authentication:** Supabase Auth.
- **Database:** PostgreSQL with Row Level Security.
- **Storage:** `artwork-pending`, `artwork-public`, and `artist-assets`.
- **Edge Functions:** `submit-enquiry` and `admin-review`.
- **Hosting:** Vercel.

The browser uses the Supabase publishable key. Never place a Supabase secret key, service-role key, database password or other privileged credential in frontend files.

## Marketplace workflow

### Buyers

1. Browse approved and available artwork.
2. Open an artwork detail view.
3. Send an enquiry to ArtWerk.
4. Arrange payment and delivery directly with the artist outside the website.

ArtWerk does not currently process payments, orders, refunds or shipping.

There is no Next.js or React application or frontend build step. The `package.json` only provides a convenience script for serving the static page with Python; it does not add JavaScript dependencies.
### Artists

1. Create an account and sign in.
2. Submit an artist application.
3. Wait for administrator review.
4. After approval, use the artist dashboard to submit artwork.
5. Artwork images are uploaded to the private `artwork-pending` bucket.
6. Artwork records are submitted for moderation.
7. Approved listings are intended to appear in the public catalogue.

### Administrators

Administrators can review pending artist applications and artwork through the review queue. Approval authorization is enforced by Supabase, not by frontend visibility.

The first administrator account must be provisioned through a trusted administrative process. Users cannot grant themselves the administrator role.

## Supabase configuration

The project configuration is in `supabase/config.toml`.

The deployed Edge Function settings are:

| Function | JWT verification |
| --- | --- |
| `admin-review` | Enabled |
| `submit-enquiry` | Disabled at gateway; optional bearer tokens are validated inside the function |

The Edge Function source is maintained under `supabase/functions/`.

The `admin-review` source in this branch includes the private-to-public artwork image promotion step. It is source code only until separately reviewed and deployed to the hosted Supabase project.

## Run locally

From the repository root:

```bash
python -m http.server 3000
```

Open http://localhost:3000.

The browser integration uses the configured Supabase project URL and publishable key in `js/app.js`. Do not replace the publishable key with a secret or service-role key.

## Automated checks

GitHub Actions validates the frontend JavaScript syntax, migration file naming and ordering, and TypeScript types for both Edge Functions. These checks do not replace a clean local Supabase database replay or end-to-end tests with real user roles.

## Current limitations and release gates

- The database currently has no real artist, artwork or curated collection records. Empty catalogue states are expected until real records are approved and published.
- Email confirmation and password reset settings must be checked in the Supabase Auth configuration before public launch.
- The first administrator must be assigned a trusted admin role before moderation can be used.
- The updated `admin-review` Edge Function source must be reviewed and deployed before artwork image publication can be considered complete.
- End-to-end tests must be completed for sign-up, sign-in, artist applications, image uploads, moderation, public image access and buyer enquiries.
- No payment gateway, checkout, order management or shipping integration is implemented.
- The branch must be reviewed and merged, then deployed through Vercel before the live website uses these changes.

## Development principles

- Preserve the existing vanilla JavaScript frontend.
- Keep privileged credentials server-side.
- Enforce access through database RLS and trusted Edge Functions.
- Do not fabricate artists, artworks, sales, users or impact statistics.
- Do not describe an operation as complete until it has been tested.

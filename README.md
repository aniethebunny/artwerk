# ArtWerk

ArtWerk is a concept gallery for discovering original Malaysian art and studio studies priced under RM300. The prototype includes artwork browsing and filtering, curated sets, artist profiles, an artist application form, and light/dark themes.

**Live site:** https://art-werk.vercel.app

## Run locally

Requirements: Node.js and pnpm.

```bash
pnpm install
pnpm dev
```

Open [http://localhost:3000](http://localhost:3000).

## Project details

- Next.js 16 with the App Router
- React 19 and Tailwind CSS 4
- Main gallery experience: `public/index.html`
- The root route serves the gallery from `public/index.html`

## Prototype limitations

Artwork and artist listings are sample data embedded in the page. The purchase button and artist application form show demo feedback only; there is no payment processing, application submission backend, or persistent marketplace database yet. Replace sample listings and placeholder images with verified artist content before treating the site as a live marketplace.

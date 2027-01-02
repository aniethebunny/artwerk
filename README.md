# 🎨 ArtWerk

## An Artwork for Every Space — Original Malaysian Art Under RM300

**Live prototype:** [art-werk.vercel.app](https://art-werk.vercel.app)

**Seni asli untuk setiap ruang** — original art for every space.

## About

ArtWerk is a concept online gallery connecting everyday decorators with emerging Malaysian painters. Instead of mass-produced prints, the prototype showcases sample hand-painted studio works in oil, acrylic, and watercolour, with individual artwork prices under RM300.

- **Original-work concept:** Focused on paintings and watercolor studies rather than mass-produced prints.
- **Artist-first concept:** The proposed model charges 0% sales commission.
- **Made for different spaces:** Browse artwork for living rooms, home offices, cafés, and gifts.

> This is a front-end prototype. Artist, artwork, price, and availability details are sample content, not verified live listings.

## Features

- **Live search:** Search sample works by title, artist, or medium.
- **Artwork filters:** Filter by medium, suggested room, and maximum price; sort by newest or price.
- **Curated sets:** Explore pre-paired collections:
  - The Earth & Coast Pop Collection — 2 pieces, RM530
  - George Town Splash Trio — 3 pieces, RM610
- **Artist profiles:** View sample profiles representing Selangor, Penang, and Kuala Lumpur.
- **Artwork details:** See sample artwork descriptions, dimensions, framing status, and price.
- **Artist application form:** Open a demo application modal.
- **Light and dark themes:** Theme preference is saved in browser `localStorage`.

## How It Works

The site presents a concept model for connecting artists and buyers directly. The commission and fee terms below are proposed product details and are not implemented or verified as a live service.

| Topic | Traditional gallery (concept comparison) | ArtWerk proposal |
| --- | --- | --- |
| Sales commission | Often described as a 40–50% cut | 0% commission |
| Artist fee | Exhibition-related costs may apply | About RM15/month after a 3-month free period |
| Artwork prices | Varies | Individual sample works are under RM300 |
| Payment | Depends on the gallery | Direct transfer or QR payment to the artist |
| Sold artworks | Depends on the gallery | Mark as “Adopted” |

## Source and Tech

The prototype is a standalone HTML page in [`index.html`](./index.html), with styling and interactions implemented using:

- HTML, Tailwind CSS via CDN, and vanilla JavaScript
- Google Fonts: Bungee, Playfair Display, and Inter
- Font Awesome icons
- Browser `localStorage` for the theme preference

There is no Next.js or React application or frontend build step. The `package.json` only provides a convenience script for serving the static page with Python; it does not add JavaScript dependencies.

## Run Locally

You can serve the page with Python:

```bash
python3 -m http.server 3000
```

Open [http://localhost:3000](http://localhost:3000) in your browser.

## Prototype Limitations

- Artwork and artist information is sample data embedded in `index.html`; images are placeholders.
- Purchase buttons display demo feedback only. They do not process payments or open real artist payment links.
- The artist application form displays a confirmation message but does not send or store applications.
- There is no backend, database, authentication, payment integration, or live inventory.

## Roadmap

- [x] Interactive gallery prototype with search, filters, and price slider
- [x] Curated sets, artist directory, and artwork detail modal
- [x] Light/dark theme toggle and artist application modal
- [ ] Replace placeholder images with verified studio photography
- [ ] Connect artist applications and listings to a backend database
- [ ] Add live DuitNow QR or direct-payment integration

Follow [@purposiveartwork](https://www.instagram.com/purposiveartwork/) on Instagram.

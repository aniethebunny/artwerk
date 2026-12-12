# ArtWerk Design Guide

## Product and tone

ArtWerk is a concept gallery for original Malaysian artwork and studio studies. The experience should feel welcoming and expressive rather than exclusive: bold pop-art energy paired with the warmth of a small artist-run gallery. Keep the language direct, optimistic, and clear about what is—and is not—available to buy.

## Visual direction

The current interface combines earthy gallery neutrals with vivid pop-art accents. Thick dark outlines, offset shadows, and rounded panels give the page a tactile, poster-like feel. Use those treatments on key artwork cards, badges, and calls to action; keep supporting copy and navigation calmer so the art remains the focus.

### Core palette

| Role | Color |
| --- | --- |
| Light canvas | `#FCFBFA` |
| Warm surface | `#F5F2EE` |
| Ink / outlines | `#2C2520` |
| Dark canvas | `#0A0908` |
| Pop pink | `#FF007F` |
| Pop yellow | `#FFE600` |
| Pop cyan | `#00E5FF` |

Additional earth tones and pop-art accents are defined in the Tailwind configuration embedded in `public/index.html`. Preserve contrast when using them, especially for text on saturated backgrounds.

## Typography

The current page uses three typefaces:

- **Inter** for body copy, controls, and utility text.
- **Playfair Display** for artwork names and editorial headings.
- **Bungee** for short brand moments, section labels, and pop-art display text.

Use Bungee sparingly. Keep paragraphs easy to scan and avoid using display faces for long copy.

## Layout and responsive behavior

- Use a centered content width with generous side gutters on larger screens.
- The header stays visible while scrolling; desktop navigation collapses to a menu button on smaller screens.
- Artwork, curated-set, and artist listings use responsive grids that reduce to a single column on narrow screens.
- Artwork details and artist application are presented in overlays; keep their close controls visible and ensure the content can scroll on short screens.
- Keep purchase and artist actions visually distinct, but do not imply a real transaction or submission until those flows are connected to working services.

## Interface patterns

- **Artwork cards:** image-led cards with artist, title, price, and a clear details affordance.
- **Filters:** search, price range, room, medium, sort, and reset controls grouped near the catalog.
- **Curated sets:** paired or grouped works presented with an explicit bundle total.
- **Artist directory:** compact profile cards with location and available-work context.
- **Feedback:** toast messages for local interactions; reserve success language for operations that have actually completed.
- **Theme control:** a light/dark toggle; preserve legibility and visible focus in both themes.

## Imagery and content

The current listings are sample content and use `placehold.co` images. Replace them with approved, accurately captioned artwork photography before presenting the catalog as real inventory. Confirm artist names, descriptions, prices, availability, and bundle totals before publishing content as factual.

## Accessibility and interaction guidance

Prefer semantic buttons and links for interactive elements, with keyboard-accessible focus states. Associate every form label with its input, give icon-only controls accessible names, and provide useful alternative text for artwork images. Maintain readable contrast, support reduced motion where practical, and make modal focus and dismissal behavior clear.

## Implementation notes

The gallery is currently served from `public/index.html` through the Next.js root route. Catalog data and interactions are client-side prototype code; purchases and artist applications are not backed by payment processing or a submission service. Keep the visual direction consistent while replacing prototype flows with real, clearly communicated experiences.

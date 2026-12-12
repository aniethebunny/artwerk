# Agent Instructions

## Project overview

- This is ArtWerk, a concept gallery for original Malaysian artwork and studio studies.
- Read `readme.md` for setup and prototype limitations; use `design.md` as the visual reference.
- The project uses Next.js 16 App Router, React 19, Tailwind CSS 4, and pnpm.

## Architecture

- `public/index.html` contains the main gallery UI, sample data, and client-side interactions.
- `app/page.tsx` redirects `/` to `/index.html`; preserve this routing behavior unless the user asks to change it.
- `app/layout.tsx` owns document metadata and the global shell. Keep metadata accurate when changing the product name, purpose, or public experience.
- The gallery is currently a client-side prototype. Do not introduce a new framework or rewrite the static gallery as React without a clear requirement.

## Product truth and content

- Artwork and artist records are sample content; current images use placeholders.
- Purchases and artist applications are demo-only. Do not describe them as completed transactions or received applications. If these flows are changed, either keep their demo status explicit or implement the required backend/service before showing success.
- Verify artist names, descriptions, prices, availability, and imagery before presenting them as real inventory. Individual artwork pricing and curated bundle pricing are distinct; make that distinction clear in copy.

## Security and data handling

- Never commit secrets, API keys, tokens, or credentials. Use the project’s supported environment-variable and integration workflows.
- Treat all user-submitted or externally sourced values as untrusted. Do not interpolate them into `innerHTML`, inline event-handler strings, or executable code. Prefer safe DOM APIs or React text rendering; validate on the server before any persistent or privileged operation.
- The current project has no API routes, server actions, authentication, database, or payment processing. If adding any, establish the appropriate integration and server-side authorization/validation before relying on it; fail closed for protected operations.
- Keep third-party scripts and dependencies to a minimum. Consider supply-chain and response-header implications when changing external assets or adding executable scripts.

## UI and accessibility

- Follow `design.md`: earthy gallery neutrals, vivid pop-art accents, tactile outlines and shadows, and restrained display typography. Do not add new font families or visual systems without a reason.
- Work mobile-first and check narrow layouts as well as desktop. Keep artwork and copy readable in both light and dark themes.
- Use semantic buttons and links for actions, keyboard-accessible focus states, associated form labels, accessible names for icon-only controls, and meaningful alt text for non-decorative images.
- Ensure overlays can be dismissed and scrolled on short screens; manage focus and keyboard interaction when changing modal behavior.
- Use success messages only after the corresponding operation actually succeeds.

## Development and verification

- Use pnpm. Install dependencies with `pnpm install`; start the development server with `pnpm dev`.
- There is no dedicated test script in `package.json`. For TypeScript changes, run `pnpm exec tsc --noEmit`; run `pnpm build` when a production build check is relevant. Note that the current Next.js config sets `typescript.ignoreBuildErrors: true`, so the build alone does not verify TypeScript correctness.
- For UI changes, inspect the affected flows in a browser at mobile and desktop sizes. Do not claim a flow works unless it was actually verified.
- Preserve unrelated work and keep dependency changes in `package.json` and the pnpm lockfile.

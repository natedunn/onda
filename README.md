# onda∿

Lists of the movies, shows, books, albums and games you love. A from-scratch
rewrite of RAD (superrad.app).

**Stack:** `pnpm` + Turborepo monorepo · TanStack Start (Cloudflare Workers) ·
SwiftUI iOS (`ConvexMobile` + XcodeGen) · Convex · Convex Auth v2 ·
TanStack Query · Tailwind CSS v4.

## Develop

```sh
pnpm dev            # local Convex backend + web at https://onda.localhost:1355
pnpm apple          # generate & open apps/apple/Onda.xcodeproj against pnpm dev
pnpm apple:phone    # deploy branch preview backend & install Onda (dev) on iPhone
pnpm typecheck      # typecheck @onda/backend and @onda/web
pnpm build          # build @onda/web
```

Works the same in any git worktree, each with its own URL and data; see
`docs/local-dev.md`. Deploys: `docs/deploy.md`. Staging, releases & TestFlight:
`docs/release.md` and `apps/apple/README.md`. Sign-in setup:
`docs/auth-environments.md`. Release calendar: `docs/release-calendar.md`.
Web + iOS roadmap: `docs/ios-roadmap.md`.

## Layout

```
apps/
  web/                @onda/web — TanStack Start app on Cloudflare Workers
    src/routes/       /, /sign-in, /@{username}, /settings, /@{username}/l/{slug},
                      /@{username}/l/{slug}/settings, /{kind}/{sourceId},
                      /releases, /releases/{kind}?month=2026-12, /admin,
                      /privacy, /terms, /og/l/{slug}.png, /auth/*
    src/lib/convex-auth-start/  stopgap TanStack Start adapter for Convex Auth
  apple/              SwiftUI iOS app (XcodeGen project.yml, Config/, Onda/)
packages/
  backend/            @onda/backend — shared Convex backend
    convex/
      schema.ts       users, lists, items, records, releases, ogImages
      auth.ts         Convex Auth v2 setup
      app.ts          iOS minimum build gate + developer flag
      users.ts lists.ts items.ts
      providers.ts    TMDB, Open Library, MusicBrainz/Cover Art Archive, IGDB
      media.ts        search + record cache upserts
      records.ts      public item pages; details refreshed every 30 days
      releases.ts     release calendar: daily sync per kind (crons.ts)
      releaseArt.ts   copies album covers to R2
      jobs.ts admin.ts  scheduled job logs + /admin data
      og.ts ogRender.ts OG images (satori + resvg in Node action)
      shared/         shared with @onda/web (themes, gradient, limits, images)
workers/
  gateway/            OAuth callback routing Worker (dev + prod)
  images/             R2 image proxy Worker
  music/              MusicBrainz D1 search mirror Worker
```

## Notes

- Media records are only ever written from server-side API fetches; clients
  add items by record id.
- Item order uses fractional positions; `items.move` renumbers when gaps run out.
- A list's gradient is `meshGradient(theme, seed)`: plain CSS radial gradients,
  so the browser and the OG renderer draw the same thing.

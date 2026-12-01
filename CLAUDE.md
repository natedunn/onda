# onda

Rewrite of RAD (superrad.app) — see [README.md](README.md). Monorepo managed with `pnpm` + Turborepo.

- **Layout:** `apps/web` (`@onda/web`, TanStack Start on Cloudflare Workers), `apps/apple` (SwiftUI iOS app via XcodeGen + `ConvexMobile`), `packages/backend` (`@onda/backend`, Convex + `shared/`), and `workers/` (`gateway`, `images`, `music`, deployed independently).
- **Formatting:** `pnpm`. Tabs, double quotes, semicolons.
- **Branches & releases:** Feature branches start from `staging` and PR into `staging` (never `main`), adding one file to `changes/` (see `changes/README.md`) or labeling `skip-changelog`. `main` only receives releases (`pnpm release <semver>`) and hotfixes (`docs/release.md`).
- **Installed iOS builds:** Production serves older TestFlight/App Store builds alongside web, so public Convex functions that `apps/apple` calls are expand-only: no renames, removals, or new required args until no installed build uses the old shape (`docs/release.md`).
- **Convex backend:** Plain `query`/`mutation`/`action` with `v` validators in `packages/backend/convex/`; no convex-helpers, no kitcn.
- **Auth:** `@convex-dev/auth` v2. Get the user with `getAuthUserId` / `requireUserId` (`packages/backend/convex/users.ts`).
- `apps/web/src/lib/convex-auth-start/` is a temporary adapter — keep everything adapter-specific inside it (plus `apps/web/src/routes/auth/*`, the tsconfig path, and the vite alias) so it can be deleted when Convex ships official TanStack Start support.
- **Web data:** Route `loader` + `ensureQueryData(convexQuery(...))`, components read with `useSuspenseQuery`. Writes: `useMutation` from `convex/react`. Import backend code via `@onda/backend/api`, `@onda/backend/dataModel`, `@onda/backend/shared/*`.
- **Web design:** Left-aligned single column, paper/ink palette, Instrument Serif display, Verdana UI, underlined links, `.btn` with offset shadow, `fieldset.box` forms. Keep it minimal.
- Page content fills the layout column (`__root.tsx` sets the width). Don't add `max-w-*` to a page or copy one from a neighboring page; existing narrow caps are leftovers, not the pattern.

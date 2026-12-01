# Onda Web + iOS Roadmap (Ready for Rama Tasks & Docs)

Structured task breakdown to sync into **Rama Tasks** and **Rama Docs** once the
Rama MCP connection is configured.

## 0. One-Time Infrastructure & Accounts (Manual Setup)

- [ ] **Create `nate-dunn:onda:staging` Convex deployment** (`--type prod`), set
      its env vars (`SITE_URL=https://staging.onda.club`), and add its
      `*.convex.site` origin to `workers/gateway` prod `ALLOWED_TARGETS`.
- [ ] **Wire Cloudflare Workers Builds** for `onda` (`main`) and `onda-staging`
      (`staging`) using the monorepo commands in `docs/deploy.md` and
      `docs/release.md`.
- [ ] **Set `ONDA_STAGING_URL`** in `apps/apple/Config/Shared.xcconfig` and save
      the Convex preview deploy key to `~/.config/onda/convex-preview-deploy-key`
      (mode `600`).
- [ ] **Create Google iOS OAuth client** ("Onda iOS", bundle ID `club.onda` /
      `club.onda.dev`) in the `Onda` Google Auth Platform project; add Client ID
      and reversed URL scheme to `apps/apple/Config/Shared.xcconfig`.
- [ ] **Create Sign in with Apple credentials** (Services ID for web, App IDs
      `club.onda` & `club.onda.dev` for iOS, `.p8` key under Team `58S75P48NT`).
- [ ] **Create App Store Connect app** for bundle ID `club.onda` (for
      TestFlight uploads via `pnpm apple:testflight`).
- [ ] **Connect Rama MCP** so agents can track tasks in Rama Tasks and maintain
      project documentation in Rama Docs.

## 1. Native Auth & Account Parity (Web + iOS)

- [ ] Upgrade `@convex-dev/auth` to `2.1.x` (preserving the gateway
      `CALLBACK_URL` patch) and enable Sign in with Apple on web + backend.
- [ ] Add `packages/backend/convex/nativeSignIn.ts` (`signInWithIdToken` +
      `connectWithIdToken` using `jose`, `idTokenTickets` table, nonce replay
      protection, `AUTH_APPLE_APP_IDS`, `AUTH_GOOGLE_IOS_CLIENT_IDS`) matching
      Rama's pattern.
- [ ] Add account connection / disconnection & account deletion (with Apple
      token revocation) for App Store Review compliance (Guideline 5.1.1(v)).
- [ ] Verify end-to-end Apple & Google native sign-in on physical iPhone via
      `pnpm apple:phone`.

## 2. Core List Making & Editing (iOS)

- [ ] **My Lists screen:** Full list cards (mesh gradient / cover previews,
      visibility badge, item count, ranked indicator), create list, delete list.
- [ ] **List Detail screen:** Support Onda's layouts (`minimal`, `list`,
      `list-lg`, `grid-sm`, `grid`, `grid-lg`), ranked badges, mesh gradient
      header, share sheet (`https://onda.club/@username/l/slug`).
- [ ] **Add Item flow:** Native media search across Movies, Shows, Books,
      Albums, Games (`media:searchLocal` + `media:search`), add to list
      (`items:add`), optional language selector.
- [ ] **Item editing & reordering:** Drag-to-reorder (`items:move` fractional
      positions), edit/add notes (`items:setNote`), remove item (`items:remove`),
      item detail sheet (`records:page` + `records:ensureDetails`).
- [ ] **List settings sheet:** Edit name, emoji, description, visibility,
      layout, ranked toggle, theme picker + mesh seed refresh (`lists:update`).

## 3. Profile & Settings (iOS)

- [ ] **Public & Own Profile view:** Stats breakdown by kind, avatar, bio,
      public/private badge, list grid/rows (`users:profile`).
- [ ] **Profile editing out of the box:** Edit username, display name, bio,
      privacy toggle (`users:updateProfile`) with live validation.
- [ ] **Settings screen:** Appearance (System / Light / Dark), sign-in methods,
      language selector experimental toggle, sign out, delete account, Debug.

## 4. Explore & Release Calendar (Web + iOS Simultaneously)

- [ ] **Backend Explore queries:** Add public search for lists and profiles
      (respecting `visibility === "public"` and `!owner.isPrivate`), plus
      paginated/filtered recent public lists.
- [ ] **Web Explore view:** Recent public lists, list search, and profile search
      (consistent with Onda's minimal single-column paper/ink design).
- [ ] **iOS Explore tab:** Recent public lists with cover art previews, live
      search for public lists & profiles, tap through to profiles and lists.
- [ ] **iOS Release Calendar tab:** Wire `releases:overview` and
      `releases:month` with kind filter, month navigation, indie toggle, and
      "Add to list" directly from any upcoming release.

## 5. TestFlight Polish & Launch Prep

- [ ] Design & bundle Onda App Icon (`AppIcon.appiconset`) and Instrument Serif
      font in `apps/apple`.
- [ ] Set up Universal Links (`apple-app-site-association` on `onda.club`) so
      shared list/profile/item links open directly in the iOS app.
- [ ] Verify App Store Connect privacy labels match `PrivacyInfo.xcprivacy`.
- [ ] First production release (`pnpm release`) + internal TestFlight upload
      (`pnpm apple:testflight`).

# Onda for iOS

Native SwiftUI app for iPhone and iPad talking to the same Convex backend as
`apps/web` through [ConvexMobile](https://github.com/get-convex/convex-swift).

The Xcode project is generated from [project.yml](project.yml) by
[XcodeGen](https://github.com/yonaskolb/XcodeGen) and is not committed: edit
`project.yml`, never `Onda.xcodeproj`.

## Setup (once)

1. Xcode installed and opened once (`sudo xcode-select -s /Applications/Xcode.app`
   and `sudo xcodebuild -license accept`).
2. `brew install xcodegen`.
3. Xcode → Settings → Accounts: signed into team `58S75P48NT`
   (`Config/Shared.xcconfig`). Automatic signing registers the App IDs and Sign
   in with Apple capability.

## Run locally (Simulator)

```sh
pnpm dev     # in another terminal: this checkout's local Convex backend
pnpm apple   # writes Config/Local.xcconfig, generates and opens Onda.xcodeproj
```

`pnpm apple` points Debug builds at the local Convex URL written to
`apps/web/.env.local`. Pass a URL (`pnpm apple https://...convex.cloud`) to
target another backend.

In Debug builds, you can sign in as a dev guest (`AUTH_DEV_GUEST=true`) right
away, or switch between **This worktree** and **Staging** once `ONDA_STAGING_URL`
is set in `Config/Shared.xcconfig`.

## Install on your iPhone (`pnpm apple:phone`)

```sh
pnpm apple:phone
```

1. Deploys this worktree's `packages/backend` to a Convex preview named after
   the branch.
2. Builds `Onda (dev)` (`club.onda.dev`) pointing at that preview backend.
3. Installs and launches it on your paired iPhone over Wi-Fi.

Because Debug uses `club.onda.dev` and Release uses `club.onda`, `Onda (dev)`
sits side-by-side with the TestFlight app on your phone.

Needs once:
- iPhone paired in Xcode → Devices, Developer Mode on, same Wi-Fi and unlocked.
  Set `PHONE=<udid>` if multiple iPhones are paired.
- Convex preview deploy key saved at `~/.config/onda/convex-preview-deploy-key`
  (mode `600`, from Convex → project `onda` → Settings → Preview deploy keys).

## TestFlight (`pnpm apple:testflight`)

```sh
pnpm apple:testflight               # archive and upload to App Store Connect
NO_UPLOAD=1 pnpm apple:testflight   # archive and export only
```

- Release builds (`club.onda`) **always** talk to production
  (`laudable-gecko-621.convex.cloud`), regardless of `Config/Local.xcconfig`.
- Marketing version comes from root `package.json`; build number is UTC
  `YYMMDD.HHMM` so every upload is strictly higher than the last.
- Always ship the matching backend/web release to `main` first
  (`docs/release.md`), then run `pnpm apple:testflight` from `main`.
- Set `ASC_KEY_PATH`, `ASC_KEY_ID`, and `ASC_ISSUER_ID` if uploading without an
  Xcode account signed in.

## Bundle IDs & Native Sign-In

| Configuration | Bundle ID | App Name | Backend |
|---|---|---|---|
| Debug | `club.onda.dev` | `Onda (dev)` | Local (`pnpm dev`), branch preview (`pnpm apple:phone`), or Staging |
| Release | `club.onda` | `Onda` | Production (`laudable-gecko-621.convex.cloud`) |

See [../../docs/auth-environments.md](../../docs/auth-environments.md) for the
Sign in with Apple and Google iOS OAuth client setup steps.

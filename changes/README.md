# Unreleased changes

Each pull request into `staging` adds one file here, named after its branch
(`changes/explore-public-lists.md`), written for people using Onda:

```md
### New

- **Web, iOS:** Explore recent public lists and search profiles.

### Fixes

- **iOS:** Reordering items no longer jumps back after saving.
```

- Sections: `### New`, `### Improvements`, `### Fixes` (only the ones you need).
- Each line starts with where the change shows: `**Web:**`, `**iOS:**`, or
  `**Web, iOS:**`.
- Changes nobody using Onda would notice (docs, tests, tooling) need no file:
  label the pull request `skip-changelog`.

CI checks the file. `pnpm release` folds every file here into `CHANGELOG.md`
under the new version and deletes them; `node scripts/changes.mjs` previews
the result. See `docs/release.md`.

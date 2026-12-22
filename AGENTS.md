# AGENTS.md — Sellswords

A player addon for WoW Forever (client 1.60.1, `## Interface: 16001`): where to hire bots on a ForeverCore realm.
World map pins for the hire brokers and a waypoint to the nearest one. The cross-tree agreements in
`~/Developer/github.com/blairham/AGENTS.md` apply; this file adds what is specific to this repo.

## Quick reference

| Target | Does |
|---|---|
| `make test` / `make check` | headless tests: `lua tests/run.lua .` |
| `make package` | `dist/Sellswords-<version>.zip` |
| `make install WOW_ADDONS=...` | symlink this checkout into the game's AddOns folder |
| `make data` | regenerate `Data.lua` (`tools/gendata.py`: `tools/brokers.tsv` + the client's UiMap DB2 files) |

## Layout

- `Data.lua`: **generated**, never edited by hand. Every broker: entry, name, title, town, zone, side (A/H/N),
  grade (0 Sellsword, 1 Veteran, 2 Black Market, from the entry block), `home` (its zone's uiMapID) and `pins`
  (uiMapID -> x, y in 0..1 for its zone, a capital's outer zone, and the continent).
- `tools/gendata.py`: `TOWNS` names each broker's town, faction and zone maps; it refuses a zone whose map box does
  not hold the spawn, and a broker missing from either side. `tools/brokers.tsv` is the world-database export.
- `Core.lua`: faction filter, nearest broker (continent-map distance), waypoints (TomTom, then the game's
  `C_Map.SetUserWaypoint`, then chat), `/sellswords`. `Map.lua`: pins on `WorldMapFrame.ScrollContainer.Child`,
  refreshed by a 0.2 s poll while the map is open (no Blizzard methods hooked).

## Conventions

- Lua 5.1 only (the client's). The tests run on any Lua 5.1+; CI runs 5.1.
- The server side is ForeverCore's `src/modules/PlayerbotV2/Hire/` (`HirePolicy.h`: entries 6110000-6110299 in
  blocks of 100) and `sql/custom/world/*hire_broker*` / `*westfall_sellsword*`.
- When a test is added for a fix, break the fix and watch the test fail before trusting it.
- Releasing is release-please's; see **Release** below. The launcher lists this repo through the website's
  `sources.json`.

## Release

- **Releasing is release-please's.** Every push to `main` updates one standing pull request, `chore(main): release
  X.Y.Z`, with the bump and the CHANGELOG.md section worked out from the Conventional Commit subjects since the last
  release. **Merging it is the release, and only the maintainer merges it**: release-please tags `vX.Y.Z`, creates the
  GitHub release, and calls `release.yml`, which stamps the version into the TOC, runs `make test` and `make package`
  and attaches `Sellswords-<version>.zip` and a `release.json` marking it as the WoW Forever (interface 16001) build.
  The launcher's Addons tab finds it because the website lists `ForeverCoreProject/Sellswords` in its `sources.json`
  and reads the latest release. A hand-pushed tag releases nothing.
- **PR titles are Conventional Commits** (`pr-title.yml` checks them): `feat(scope): …` is a minor bump while below
  1.0, `fix: …` a patch, `feat!: …` breaking; `docs`/`ci`/`build`/`refactor`/`test`/`chore`/`style` are left out of the
  changelog. The squash commit takes the PR title. A commit that reached `main` with another subject can be named for
  release-please by a `BEGIN_COMMIT_OVERRIDE` … `END_COMMIT_OVERRIDE` block in its merged PR's body (messages
  separated by a blank line; never write the opening marker anywhere else in a body).
- Release-please runs as the organization's release GitHub App: `RELEASE_APP_CLIENT_ID` (variable) and
  `RELEASE_APP_PRIVATE_KEY` (secret), both organization-wide, so its pull request triggers the checks.

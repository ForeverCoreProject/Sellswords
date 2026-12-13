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
- Releasing is a `vX.Y.Z` tag (first `v0.0.0`); the launcher lists this repo through the website's `sources.json`.

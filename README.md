# Sellswords

A WoW Forever addon (client 1.60.1, interface 16001) that shows where to hire bots on a ForeverCore realm.

ForeverCore's hired bots (`Playerbot.Hire.*`) come from brokers who stand beside the innkeepers: **Sellsword
Captains** in 31 towns (any level), **Veteran Recruiters** in the six capitals (raid-geared Veterans at the level
cap), and **Black Market Brokers** in Gadgetzan, Booty Bay and Ratchet (best-in-slot Legends at the level cap).
Talk to one, pick a role and a class, pay, and the bot joins your group.

- **World map pins** for every broker your faction can hire from (plus the goblins), on zone, capital and continent
  maps. Hover for who they are and what they sell; click for a waypoint.
- **`/sellswords`** (or `/brokers`): the nearest broker on your continent, with a waypoint (TomTom's arrow when it is
  installed, otherwise the game's own waypoint where the client has one, otherwise the coordinates in chat).
- `/sellswords list`, `/sellswords <town>`, `/sellswords all` (every faction), `/sellswords pins` (on/off), `/sellswords help`.

Free bots (`.bot add <class> <role>`) and the ForeverBots addon still work on realms that don't require hiring.

## Developing

| Target | Does |
|---|---|
| `make test` | headless tests (`lua tests/run.lua .`, Lua 5.1+ with a stubbed client) |
| `make package` | `dist/Sellswords-<version>.zip` |
| `make install WOW_ADDONS=...` | link this checkout into the game's AddOns folder |
| `make data` | regenerate `Data.lua` from `tools/brokers.tsv` and the client's UiMap DB2 files |

`tools/brokers.tsv` is the brokers' spawns from the world database (the query is in `tools/gendata.py`); refresh it
when the server moves or adds a broker, then `make data`. A `vX.Y.Z` tag publishes a release the launcher installs.

MIT licensed. `tools/db2.py` is from [TrinityForeverCore/addon-overseer](https://github.com/TrinityForeverCore/addon-overseer) (MIT).

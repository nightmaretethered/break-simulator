# Break Simulator

A multiplayer destruction sandbox on Roblox. Players vote on a map, then smash it apart with weapons and abilities to earn cash, which they spend on better weapons, abilities and trails.

▶ **Play it:** [roblox.com/games/87459760065898](https://www.roblox.com/games/87459760065898)

I designed and built the whole game solo, from scratch. In December 2026 I audited it and fixed its bugs with the help of AI tools. This repo keeps **both versions**, so you can see what changed:

| Folder | What it is |
|---|---|
| [`original/`](original) | My original hand-written scripts, before the audit |
| [`src/`](src) | The current live code, after the fixes |

## Game systems
- **Round loop** (`ServerScriptService/RoundScript`): lobby → map voting on 3 pads → 10 s map load → 120 s round → cleanup, with shared replicated values for the timer
- **6 weapons** (`ServerScriptService/Weapons` + `ReplicatedStorage/Tools`): bat and crucible (melee), RPG (projectile with blast radius), time bomb (fused explosive), Thor hammer (thrown) and minigun (hitscan). They unanchor and knock parts apart with impulse and spin, and pay cash per part broken.
- **3 abilities** (`ReplicatedStorage/Abilities`): speed coil, jump coil and meteor shower
- **Economy**: weapon, ability and trail shops (`Workspace/*Shop`, `ShopData`), plus cash and extra-time pickups dropped by `ItemSpawner`
- **Saving**: cash and purchases saved with DataStores

## What the audit fixed

| Problem in `original/` | Fix in `src/` |
|---|---|
| **Client-trust exploit.** Weapon remotes took `force` and `cashvalue` from the client (`OnServerEvent(player, force, cashvalue)`), so an exploiter could give themselves any amount of cash. | All force, cash and cooldown values live on the server. The player must be holding the tool, equipped and enabled, and each weapon has a server-side cooldown. |
| **Lag.** The Thor hammer looped through `Workspace:GetDescendants()` on every hit. | Spatial queries (`GetPartBoundsInRadius`, Spherecast) only check parts near the impact. Broken parts are removed after 20 s, and break sounds are capped at 3 per hit. |
| **Conflicting saves.** Three DataStores (`CashStore`, `PlayerCashStoreV2`, `ToolStore`) in three scripts all wrote cash and tools. | One module, `ShopData`, owns purchases. `CashScript` retries with exponential backoff, autosaves, saves on shutdown, and **never saves after a failed load**, so a DataStore outage can't wipe a player's cash. |
| **Server writing to each player's GUI.** | The round state is published once through replicated values, and each client draws its own timer. |

## Tech
Luau · Roblox Studio · RemoteEvents (server-authoritative) · DataStoreService · spatial queries · physics impulses

*The `Rain` weather module the game uses is a community module, so it's left out of this repo.*

— Shreansh Jain ([GitHub](https://github.com/nightmaretethered) · [LinkedIn](https://www.linkedin.com/in/shreansh-jain-2a3726325))

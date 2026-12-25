# Flip a Pancake 🥞

Roblox simulator: flip pancakes on a timing bar → earn critters → critters stack on your tower and generate Syrup (including offline) → buy pans / batter → rebirth at 25,000 Syrup → new zones: Breakfast → Brunch → Dessert Bar.

Two-person, part-time, async team:
- **Felix** — systems / server, weekdays
- **Leo (Leonardo)** — art / UI / thumbnail, nights a little + weekends more

Map and district layout: `docs/MAP_SPEC.md`. Full design: `docs/GAME_CONTEXT.md`. Agent contract: `AGENTS.md`. How we operate: `docs/OPERATING_MODEL.md`. Leo start here: `docs/LEO_ONBOARDING.md`.

## Revisión del prototipo en esta rama

[Guía para revisar el juego desde GitHub](docs/REVIEW.md) · [Video de escritorio](refs/SkyShowcase.mp4) · [Video de móvil simulado](refs/SkyShowcase-mobile.mp4)

Cuatro vuelos controlados en Roblox Studio, desde Plaza hasta Starlight. Las especies se fijaron para comparar las animaciones. Los videos se incluyen sin audio.

![ButterBlob, BerryBear, BaconDragon y GoldenSyrupTitan en el cielo compartido](refs/SkyShowcase.jpg)

## Setup (first time, ~15 min)

1. Clone the repo (private):
   ```bash
   git clone https://github.com/Felglitch739/flip-a-pancake.git
   cd flip-a-pancake
   ```
2. Install [Rojo 7.8.1](https://github.com/rojo-rbx/rojo/releases/tag/v7.8.1) and run `rojo plugin install` to install the matching Studio plugin.
3. For a fresh local place, run this from the repo root:
   ```powershell
   New-Item -ItemType Directory -Path build -Force | Out-Null
   rojo build --output "build/Flip a Pancake.rbxlx"
   ```
   Then start Rojo:
   ```bash
   rojo serve
   ```
4. Open `build/Flip a Pancake.rbxlx` in Roblox Studio, connect the Rojo plugin to localhost:34872, and sync. The generated build directory is local and Git-ignored.
   `default.project.json` maps:
   - `src/server` → ServerScriptService.Server
   - `src/client` → StarterPlayer.StarterPlayerScripts.Client
   - `src/shared` → ReplicatedStorage.Shared
5. MCP test (2 minutes, do it once per agent — Codex and Antigravity):
   Studio → Assistant → … → Manage MCP Servers → Enable Studio as MCP server → Quick connect.
   Then ask the agent, without editing anything: list the MCP-connected Studio instances, the open place name, and the top-level services. If it answers with the real place name, it is really connected. If it only reads files, it is file-only — that still works with Rojo, but it is not live Studio access.
6. One writer agent at a time. The other plans / reviews. See `docs/OPERATING_MODEL.md`.

## GitHub + Rojo workflow (2 people, async)

- `main` is always playable. Never push broken code to `main`.
- One branch per module: `m01-dataservice`, `m02-flip-service`, `m09-butter-critter`, etc. See `docs/MODULES.md` for the branch name.
- Before starting work: `git pull` on `main`, then create / switch to your module branch.
- Small commits, one module per commit when possible. Message: `M02 FlipService: server validates timing`.
- Never edit in Studio what lives in files. If a script lives in `src/`, edit the file and let Rojo sync it. Editing the same script by hand in Studio will be overwritten — and lost.
- Merge to `main` at the weekend integration, after a 20-minute playtest together.
- If you both touched the same file, that is a sign the module was split badly — stop and re-split it in `docs/MODULES.md` before merging.
- Update `docs/MODULES.md` status and `docs/DECISIONS.md` (if a decision was made) before closing a session. No status update = the other person starts blind.

## Module order

M01 DataService → M02 FlipService → M03 Tower + Syrup → M04 Shop → M05 Rebirth → M06 Zones → M07 Leaderboard + HUD → M08 Juice → M09 Critter models → M10 VFX/SFX → M11 Monetization → M12 Onboarding.

Felix owns systems modules (M01–M03, M05, M11); Leo owns art/UI modules (M04 UI, M07 UI, M09, M10); M06, M08, M12 are shared. Full list: `docs/MODULES.md`.

## What is NOT in the MVP

Trading, PvP, additional minigames beyond the Mini Obby, second currency. Companion pets and flour bags are in the MVP. See `docs/GAME_CONTEXT.md`.

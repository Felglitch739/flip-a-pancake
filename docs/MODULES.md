# Modules — one per session, in order
Status: TODO | DOING | DONE (date) | BLOCKED (why)

Setup (2026-12-23): VERIFIED. Private GitHub main initialized and synchronized; Rojo 7.8.1 CLI and plugin installed; project builds; server responds at localhost:34872; Studio MCP sees the real local place; file-to-Studio live sync verified by creating and deleting a temporary empty folder. Every game module remains TODO. Use GAME_CONTEXT.md for the current slot, rarity, and pity requirements.

## M01 DataService (server)
Status: TODO
ProfileStore wrapper. Load/save Syrup, critters, upgrades, rebirth,
lastSeen. Contract: GetProfile(player) -> profile | nil.
NOT: no game logic, no UI. Test: join/leave/rejoin keeps data;
kill server mid-save, data survives.

## M02 FlipService (server) + timing bar (client)
Status: TODO
Client sends FlipIntent with timing value; server validates cooldown
+ zone, rolls Perfect/Good/Burnt + critter, returns result event.
NOT: no currency math beyond granting, no VFX yet (M08).
Test: spam clicks / fake Perfect from client -> server rejects.

## M03 Tower + Syrup/sec (server) / tower render (client)
Status: TODO
Critters stack as layers; income ticks server-side; offline calc
from lastSeen, capped 8h. Test: leave 10 min (mock clock), return,
correct Syrup. Tower looks right with 1 / 3 / 8 equipped slots (8 is the current MVP target).

## M04 Shop: pans + batter (server validate, client UI)
Status: TODO
## M05 Rebirth (server) + confirmation UI
Status: TODO
## M06 Zones unlock (Breakfast/Brunch/Dessert) + teleport pads
Status: TODO
## M07 Leaderboard + HUD (Syrup counter, per-sec, rebirth progress)
Status: TODO
## M08 Juice pass: flip feedback (see skills/roblox-juice.md)
Status: TODO
## M09 Critter models batch (Blender, see skills/roblox-modeling.md)
Status: TODO
## M10 VFX/SFX pass (see skills/roblox-vfx-sfx.md)
Status: TODO
## M11 Monetization: passes + products, ProcessReceipt server-side,
       idempotent grants, odds UI for paid luck
Status: TODO
## M12 Onboarding: first-60-seconds arrows/prompts, no text walls
Status: TODO

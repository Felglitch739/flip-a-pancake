# Modules — one per session, in order
Status: TODO | DOING | DONE (date) | BLOCKED (why)

Setup (2026-12-23): VERIFIED. Private GitHub main initialized and synchronized; Rojo 7.8.1 CLI and plugin installed; project builds; server responds at localhost:34872; Studio MCP sees the real local place; file-to-Studio live sync verified by creating and deleting a temporary empty folder. At the initial setup, every game module was TODO. Use GAME_CONTEXT.md for the current slot, rarity, and pity requirements.

## M01 DataService (server)
Status: DONE (2026-12-23)
ProfileStore wrapper. Load/save Syrup, critters, upgrades, rebirth,
lastSeen. Contract: GetProfile(player) -> profile | nil.
NOT: no game logic, no UI. Test: join/leave/rejoin keeps data;
kill server mid-save, data survives.
Design follow-up: DONE (2026-12-23) — reconciled v2 schema on `FlipAPancake_PlayerData_v1` for separate critter/pet inventories and equipment, `Force`, `Upgrades.Training`, `UnlockedZones`, `Pity`, `Purchases` (paid pet slots + processed receipts), `Rewards`, and `Obby`. Preserves original M01 status and existing player data.

## M02 FlipService (server) + timing bar (client)
Status: DONE (2026-12-23)
Client sends FlipIntent with timing value; server validates cooldown
+ zone/griddle access and Force/pan eligibility, rolls Perfect/Good/Burnt + critter, returns result event.
Home uses highest unlocked pool with reduced rates; public griddle uses visited zone pool. Pity design TODO; no thresholds yet.
NOT: no currency math beyond granting, no VFX yet (M08).
Test: spam clicks / fake Perfect from client -> server rejects.
Session note (2026-12-23): Implemented M02a (`FlipContract.luau`, `FlipService.luau`, `Main.server.luau`) and M02b (`FlipController.client.luau`) on `felix/m02-flip-service`. Verified via Rojo 7.8.1 build/live-sync + Studio playtest (all 12 client->server functional/anti-cheat checks, Pan/Force + `Critters[uid]` server check, clean console, `screen_capture` at `1386x851`, mobile bounds/touch-target `>=44px` across 4 phone sizes). Pending human diff review before commit; odds/prices/pity thresholds remain `-- TODO`.

## M03 Tower + Syrup/sec (server) / tower render (client)
Status: DONE (2026-12-23)
Critters stack as layers; income ticks server-side; offline calc
from lastSeen, capped 8h. Test: leave 10 min (mock clock), return,
correct Syrup. Includes server-authoritative per-zone Syrup puddle claims (coordinate with M06). Tower looks right with 1 / 3 / 8 equipped slots (8 is the current MVP target).
Session note (2026-12-23): Implemented M03a (`TowerContract.luau` 80L, `TowerService.luau` 125L, `Main.server.luau` +2L), M03b (`PuddleService.luau` 128L, `Main.server.luau` +2L), and M03c (`TowerController.client.luau` 133L) on `felix/m03-tower-income`. Verified via Rojo 7.8.1 build/live-sync + Studio Playtest: clean console, isolated server mock-clock/unit tests (10m exact, no same-session dup, >8h cap, 8-slot clamp, puddle expiry/atomic/scaling), live client->server equip & puddle anti-cheat + live Syrup/sec tick, and `screen_capture` for 1/3/8 slots with zero overlaps (`minGap = 0.04`). Economy multipliers/rewards/visual scales/positions remain `-- TODO` (`-- TODO (M06)` for plot anchor & puddle positions).

## M04 Shop: pans + batter (server validate, client UI)
Status: DONE (2026-12-24)
Design follow-up: tower slots, training upgrades/Force progression, flour bag purchase and pet rolls, pet equip/stat aggregation and fusion. Split into small scoped sub-sessions before implementation; use GAME_CONTEXT.md.
Session note (2026-12-23): Implemented M04.1 on `felix/m04-shop-upgrades` — M04a (`ShopContract.luau` 86L, `ShopService.luau` 108L, `Main.server.luau` +2L), M04b (`TrainingService.luau` 113L, `Main.server.luau` +2L), and M04c (`ShopController.client.luau` 167L). Verified via Rojo 7.8.1 build/live-sync + Studio playtest: zero console errors, 41/41 valid isolated server unit/anti-cheat checks (+ Training 2/3 insufficient-Syrup edge case re-verified), 18/18 live client->server anti-cheat & Force sync checks, live M03 puddle + M02 flip/tower earned 20 Syrup -> live `Slots 3->4` purchase accepted, and `screen_capture` (`M04_ShopClosed`, `M04_ShopOpen`) + mobile bounds audit (`>= 44x44px`, zero overlap across `320x568`..`667x317`). Prices/multipliers/cooldown/Force gains remain `-- TODO`; `-- TODO (M06)` gym proximity; M04.2 (Flour Bags, Companion Pets, equip/fusion) remains pending. Committed as `9174ce2`.
Session note (2026-12-24): Implemented M04.2 on `felix/m04-shop-and-pets` (renamed from `felix/m04-shop-upgrades`) — M04.2a (`PetContract.luau` 142L), M04.2b (`PetService.luau` 199L, `Main.server.luau` +2L), and M04.2c (`PetController.client.luau` 186L). Verified via Rojo 7.8.1 build/live-sync + Studio playtest: zero game console errors, 41/41 isolated server unit/anti-cheat checks (bag buy/deterministic RNG/odds match, equip/unequip 3..8 cap with `ExtraPetSlots` clamp & additive `AggregateStats`, fusion 5->1 `Normal->Golden->Rainbow` + `EquippedPetCannotFuse` rejection), 10/10 live client->server anti-cheat checks, live end-to-end Syrup earn (27 Syrup) -> `BasicFlourBag` buy -> `TodoPetCommon` roll -> equip (`+5%` Luck) -> unequip -> re-equip, and `screen_capture` (`M042_PetsClosed`, `M042_PetsOpen`) + mobile bounds audit (`>= 44x44px`, zero overlap with `ShopGui`/`FlipTimingGui` across `320x568`..`667x317`). Flour bag prices, pet catalog/odds, base stats, evolution multipliers, and pet pity remain `-- TODO`; M02/M03/TrainingService untouched. Pending human diff review before commit.
## M05 Rebirth (server) + confirmation UI
Status: DONE (2026-12-24)
Brunch unlocks after 1 rebirth; Dessert Bar after 2 is proposed and pending confirmation. Second cost/reset behavior TODO.
Session note (2026-12-24): Implemented M05a (`RebirthContract.luau` 96L, `RebirthService.luau` 119L, `Main.server.luau` +2L) and M05b (`RebirthController.client.luau` 155L) on `felix/m05-rebirth`. Verified via Rojo 7.8.1 build/live-sync + Studio playtest: zero game console errors, 29/29 isolated server unit/anti-cheat checks (forbidden keys, insufficient/NaN Syrup, atomic Tier 1 25,000 Syrup -> `Brunch` reset/keep, cooldown spam rejection, Tier 2 placeholder -> `DessertBar`, `MaxRebirthReached`, `NoProfile`), 7/7 live client->server RemoteEvent anti-cheat/sync/double-click checks, `screen_capture` (`M05_RebirthClosed`, `M05_RebirthModalOpen`), and 23/23 mobile touch-target (`>= 44x44px`) & zero-overlap checks across `320x568`..`667x317`. Tier 2 cost (`100,000` placeholder), Dessert Bar rule confirmation, and rebirth bonus multipliers remain `-- TODO`; M02/M03/M04 untouched. Pending human diff review before commit.
## M06 Zones unlock (Breakfast/Brunch/Dessert) + teleport pads
Status: DONE (2026-12-24; reviewed blockout)
Runtime 400x400 layout in MAP_SPEC.md: plaza, eight fixed home plots, three districts, public/home griddles, entry/return pads and shop/gym/obby references. ZoneContract defines layout, portal IDs and remotes; ZoneService validates profile unlocks, pad distance, cooldown and entrance crossings. ZoneController shows contextual travel controls.
Verified: Rojo build and live-sync, Studio playtest, layout dimensions, locked/allowed travel, invalid/spoofed payloads, pad distance and cooldown, plot assignment/release, and iPhone 7 landscape (200x48 travel button, no overlap with existing controls, tap reached home). ProfileStore used Studio fallback without persistent saves.
Physical integration (2026-12-24; verified in Studio with two clients): server resolves griddle context from proximity and plot ownership; both clients see the replicated towers on their assigned plots; zone puddles spawn at markers and grant once on eligible contact; training requires the assigned plot's station. Gym and Mini Obby remain layout references. Existing prices, rates and timing parameters carry through to the later balance pass.
## M07 Leaderboard + HUD (Syrup counter, per-sec, rebirth progress)
Status: DOING. Local HUD, touch controls, travel and separate collection panels. Leaderboard and applicable odds presentation pending.
Add My Plot, separate critter and companion pet inventory/equipment, stat display and applicable odds UI. Pity meter is hidden.
## M08 Juice pass: flip feedback (see skills/roblox-juice.md)
Status: DOING. Sky flip prototype with procedural hand grip, flight, height meter and reveal. R15 verified locally.
## M09 Critter models batch (Blender, see skills/roblox-modeling.md)
Status: TODO
Critter tower assets and distinct following companion pet models/visuals.
## M10 VFX/SFX pass (see skills/roblox-vfx-sfx.md)
Status: DOING. Local launch, streak of light, particle reveals, smoke, ambient steam and spatial audio. Published-device and multiplayer mix pending.
## M11 Monetization: passes + products, ProcessReceipt server-side,
       idempotent grants, odds UI for paid luck
Status: TODO
Deterministic paid pet slot upgrades from 3 to maximum 8 equipped. Prices provisional; do not implement before pricing approval.
## M12 Onboarding: first-60-seconds arrows/prompts, no text walls
Status: TODO
Scope follow-up: Mini Obby server checkpoint/cooldown/reward validation and one-time group membership reward. Split into dedicated sub-sessions; physical obby in M06.

## Progression after M06 · 2026-12-25
Status: DOING on felix/progression-plot from 5d746f1. M01 migration and gear, M04 shop/train, M02 weights, M05 repeatable Rebirth and M03 earnings built and synchronized. Local M06 plaza, west orchard and elevated lookout, Breakfast stalls and plot details integrated. No release.

### Shared sky prototype · 2026-12-25
Verified Rojo build and Studio with one R15 player and transient data. The navigation mesh found all nine sampled paths without jumps. Tested the four menu toggles and flip input in the iPhone 7 landscape simulator, checked portrait layout. Compared two Perfect launches in Breakfast (0 Force to 19 studs and 27 Force to 154). Checked 117 flight cases and band boundaries, invalid payloads, cooldown, cleanup and camera restoration. The build folder contains SkyFlip.rbxlx, SkyFlip-Comparacion.mp4 and Sunrise/Sky screenshots. Pending play together, R6 and hardware tests, economy review and human diff review.

### M08 · SkyMorph · 2026-12-25
Status DOING. Local Rooftops / Clouds sample with procedural flight morphs for all four rewards. Studio recordings in build/SkyMorph-PC.mp4 and SkyMorph-Movil.mp4, stills in SkyMorph-Comparacion.jpg. Same Breakfast camera, game HUD hidden. Server preview events used real Flight calculations and fixed Normal BerryBear (24) and Large Diamond BaconDragon (69), without granting items. Both returned to Custom FOV 70 and cleared props. Rejected injected Height. ProfileStore offline warning only. Other variants, hardware and multiplayer pending. Final M09 meshes and rollout to other scenery pending review.

### M08 · SkyShowcase · 2026-12-25
Status DOING. The Studio sample now covers all four species with the HUD on. BerryBear waves, BaconDragon exhales sparks, ButterBlob spreads at contact and the Titan lifts its crown with trailing syrup. The client defers creation of the reveal rig, restores each kitchen part's previous visibility and refreshes the meter only when displayed state changes. [Review clips, capture conditions and open questions](REVIEW.md). These are controlled presentation events. Balance, R6, simultaneous players and physical phone performance remain open.

### M08 · Roce con la nube
La muestra de 24 y 69 studs en Studio confirmó el roce y la cobertura visible durante la caída en el tiro alto, la ausencia de cobertura en el bajo y la restauración de cámara en ambos. Se retiraron los tejados flotantes de la escenografía. [Plan y comparación sin HUD](CLOUD-TRANSITION.md).

# Decisions (append-only; agents must not re-litigate these)
- 2026-12-23 Framework-less Luau + ProfileStore. No Knit (archived).
- 2026-12-23 One writer agent AT A TIME, not one fixed agent. Codex, Antigravity/Gemini, and Claude all have write access; switch when one runs out of usage (e.g. Codex out, continue with Antigravity). Never two writers at the same time.
- 2026-12-23 Syrup is the only MVP currency. Rebirth at 25,000.
- 2026-12-23 Felix authorized a private GitHub repository, document organization and Rojo configuration. This session is setup only; every game module remains pending.
- 2026-12-23 Rojo 7.8.1 CLI and matching plugin; source directories sync into ServerScriptService.Server, StarterPlayer.StarterPlayerScripts.Client and ReplicatedStorage.Shared. Local builds go in Git-ignored build/.
- 2026-12-23 Felix confirmed that pity applies across the rarity system. Exact thresholds, counters and multipliers remain TODO.
- 2026-12-23 M01: Vendored official `MadStudioRoblox/ProfileStore` (`ProfileStore.luau`) into `src/server/ProfileStore.luau` (branch `felix/m01-data-service`). `DataService` store name is `FlipAPancake_PlayerData_v1` with default template `{ Syrup = 0, Critters = {}, Upgrades = { Pan = 1, Batter = 1, Slots = 3 }, Rebirth = 0, LastSeen = 0 }`.

- Design update (Felix approved): 400x400 one-island map; fixed 24x24 home plots around spawn; public northern districts and home griddle using highest unlocked zone at a reduced rate. See MAP_SPEC.md; Dessert Bar's 2-rebirth gate remains proposed.
- Design update: critters are tower objects producing Syrup, distinct from following companion pets in the MVP. Critters start with 3 equipped slots and can reach 8 through upgrades.
- Design update: flour bags cost Syrup; pets follow the player, can give several additive stat bonuses and have separate equipment slots, 3 free and up to 5 paid (maximum 8). The 99 Robux starting price and 1.75x progression are provisional pending balance approval. Fusion consumes 5 identical pets; Normal/Golden/Rainbow ladder proposed. Pet odds and stat values TODO.
- Design update: keep pity subtle with no visible meter, server-side and separate for critter and pet systems. Final rules, counters, thresholds and odds TODO; display applicable odds accurately.
- Design update: zone puddles (~60s, first claimant, tiered Syrup), spawn Mini Obby (30-60s, 5 min luck boost, 10 min personal cooldown), and one-time verified group reward are MVP features. Amounts, frequency and multipliers TODO. Like is not a reliable verified condition.
- Documentation only: updated game and map contracts and planned later module scope. M01 status and existing source files remain intact; new persistence fields require separately scoped work.

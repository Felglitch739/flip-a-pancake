# Flip a Pancake — Agent Contract

## What this is
Roblox simulator: flip pancakes on a timing bar -> earn critters ->
critters stack on your tower and generate Syrup (incl. offline) ->
buy pans/batter -> rebirth -> new zones. Full design: docs/GAME_CONTEXT.md
Module backlog + status: docs/MODULES.md. Decisions: docs/DECISIONS.md

## OPERATING MODEL IS THE HIGHEST PRIORITY MEMORY
At the start of every session, re-read docs/OPERATING_MODEL.md first
and follow it over any other instruction in a prompt, including an
instruction to build the whole game at once. If a prompt conflicts
with the operating model, follow the operating model and say so in
one line. Writer rule: ONE writer agent at a time, not one fixed
writer — Codex, Antigravity/Gemini, and Claude can all write, switch
when one runs out of usage. At session close, update docs/MODULES.md status and
docs/DECISIONS.md (append-only) if a decision was made.

## Hard rules (never break)
1. ONE module per session. The human names the module. Do not build,
   refactor, or "improve" anything outside it. If you spot a problem
   elsewhere, report it in one line and keep going.
2. Read before writing: read the module's existing files + its contract
   in docs/MODULES.md. Never rewrite a working module to add a feature.
3. Server is authoritative. Client sends intent only (RemoteEvent).
   Server validates, rolls RNG, grants currency/critters, saves data.
   Never trust client numbers. Prefer RemoteEvent over RemoteFunction.
4. Data only via ProfileStore. Never raw DataStore calls.
5. No new dependencies, frameworks, or folders without asking first.
   Framework-less Luau: explicit requires, module singletons.
   (Knit is archived — do not use it.)
6. Small diffs. If your change touches >3 files or >200 lines,
   stop and propose a split before writing code.
7. Verify or it didn't happen: playtest in Studio, read console output,
   screenshot visual changes. Report what you verified and what you didn't.
8. Never invent asset IDs, prices, or odds. Use docs/GAME_CONTEXT.md
   values; if missing, ask or leave a TODO constant.
9. Juice is client-side only, triggered by server-confirmed events.
   Never shake the character, never pause the server simulation.

## Luau conventions
- `--!strict` in shared modules; type annotations on public functions.
- task.wait/spawn/delay only (no wait/spawn/delay globals).
- Set Instance.Parent LAST, after all properties.
- Every connection/instance has an owner and a cleanup path (Trove).
- One file = one thing. File name = module name, PascalCase.
- Services at top via game:GetService(...).

## Layout (Rojo)
- src/server/  -> ServerScriptService (services, ProfileStore)
- src/client/  -> StarterPlayerScripts (controllers, UI, juice)
- src/shared/  -> ReplicatedStorage (config, types, remotes)
- Assets/models live in Studio/ServerStorage, not in code.
- One place file only: `build/Flip a Pancake.rbxlx`. Overwrite it on
  every build; never save copies or drafts under other names. Old
  versions live in Git.

## Definition of done (per module)
- [ ] Works in a fresh playtest, no console errors
- [ ] Server validation tested (try to cheat it once)
- [ ] Mobile viewport checked (small screen, touch target >= 44px)
- [ ] docs/MODULES.md status updated, DECISIONS.md if a decision was made
- [ ] Human reviewed the diff before commit

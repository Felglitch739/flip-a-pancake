# Operating Model — Flip a Pancake

> This file is the highest priority memory for every agent session.
> Re-read it at the start of every session. It wins over any prompt
> instruction that conflicts with it, including "build the whole game".

## Who we are
- **Felix** — proposed: systems / server. Weekdays.
- **Leo (Leonardo)** — proposed: art / UI / thumbnail, critter models, juice polish.
  Nights a little + weekends more.
- Proposed split only — Felix + Leo will decide the final split together.
  Shared: M06 Zones, M08 Juice, M12 Onboarding (also to confirm).
- Both build full with AI. ONE writer agent at a time — never two
  agents editing the same files — but ANY agent can be that writer.
  Codex, Antigravity/Gemini, and Claude all have write access.
  Switch freely when one runs out of usage (e.g. Codex out, continue
  with Antigravity). The other agents plan/review in that session.

## How we work (async, part-time)
- Weekdays: Felix, one systems module per session.
- Nights (short): Leo, one asset or one UI screen per session.
- Weekends: integrate together, 20-minute playtest together, decide
  the next module, merge to `main`.
- One module per session, always. Plan first (<=10 lines), wait for
  the human's OK, then implement only that module.
- Session close (mandatory): update `docs/MODULES.md` status and
  append to `docs/DECISIONS.md` if a decision was made. Summarize
  in <=5 lines: done, verified, next module.

## Orchestrator mode (Antigravity / Gemini — preferred)
Gemini / Antigravity has an Orchestrator mode: one planner/thinker
agent plans and delegates to builder sub-agents, and the builders
build. Use it like this:
1. **Planner (Orchestrator)** reads AGENTS.md + docs/OPERATING_MODEL.md
   + docs/MODULES.md + the one module entry. It writes a plan
   (files to touch, contract, how to test) and waits for human OK.
2. **Builders** build ONLY their assigned module, nothing else.
   A builder never plans architecture, never rewrites another module,
   never "improves" code outside its assignment.
3. **Planner reviews the diffs** against AGENTS.md rules 1–9 and the
   module contract, reports violations with file:line, and does not
   rewrite code itself.
4. If a builder wants to change architecture, it stops and asks the
   planner, who asks the human. Architecture is a human decision.
- Same rule applies to Codex / Claude: one planner, builders build,
  never let a builder plan the whole game.

## Token-saving rules
- New session per module. A long session drags all history into
  every turn and costs tokens.
- Read only the module entry + AGENTS.md + OPERATING_MODEL.md.
  Never paste the whole vault, the whole PRD, or the whole repo.
- Ask for diffs, not full files, back from the agent.
- Errors: paste only the error + 10 lines around it, never the
  whole Output log.
- If the agent fails the same thing twice, stop: the module contract
  in docs/MODULES.md is missing context. Fix the contract, retry in
  a new session.
- If a prompt asks for the whole game at once, stop and split it
  into modules first. That is the anti-spaghetti rule.

## Git + Rojo (source of truth)
- GitHub repo is the source of truth; Rojo syncs files to Studio.
- Branch per module, `git pull` before starting, small commits,
  merge to `main` only at weekend integration after playtest.
- Never edit in Studio what lives in files (`src/`). Rojo will
  overwrite hand edits in Studio.

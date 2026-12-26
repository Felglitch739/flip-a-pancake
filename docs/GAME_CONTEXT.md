# Flip a Pancake — Game Context (source of truth for design values)

## Loop (30 seconds)
Stand at griddle -> timing bar sweeps -> tap to flip ->
Perfect / Good / Burnt -> critter chance (Perfect = rare boost) ->
critter joins your collection -> critters in your home pen generate Syrup/sec,
including offline -> spend Syrup on pans, batter, slots, training and flour bags ->
equip companion pets to improve stats -> rebirth at 25,000 Syrup (first rebirth) ->
visit Breakfast, Brunch and Dessert Bar in the same map (see MAP_SPEC.md).

## MVP scope (nothing beyond this until it ships)
- 1 currency: Syrup. 12 critters planned, plus the Secret entry (exact roster TODO); seven base rarity tiers below.
- Critter slots: start with 3 equipped, upgradeable — 3 is the start, NOT the cap.
  Pen slots grow with upgrades (target: up to 8 equipped in MVP).
- 3 pans, 3 batters (multipliers). First rebirth unlocks Brunch. Second rebirth for Dessert Bar is proposed (confirm). Leaderboard.
- Strength training: train Force with dumbbells,
  upgrade the training area (dumbbell -> bar -> machine). Force widens the
  Perfect window and powers heavier pans.
- Offline earnings (capped). Monetization catalog and exact number of passes/products TODO.
- Companion pets, flour bags, pet fusion and the spawn Mini Obby are in the MVP.
- Same-island districts, personal griddles, zone Syrup puddles and a one-time group reward are in the MVP.
- NOT in MVP: trading, PvP, additional minigames, second currency.

## Rarity system — 3 layers (proposed Dec 23, numbers TODO)
A critter roll has 3 independent layers. Total value = base x size x skin.
1. **Base rarity** (species): Common / Uncommon / Rare / Epic / Legendary / Mythic / Secret.
2. **Size tier** (same critter, bigger = rarer + more Syrup/sec):
   Normal -> Big -> Large -> Huge -> Immense -> Abyssal (and more if needed).
   Size is visual (scale) + a Syrup/sec multiplier. TODO: odds + multipliers per size.
3. **Skin / mutation** (visual + multiplier): Gold, Emerald, Ruby, Diamond,
   Toxic, Rainbow, Secret, etc. TODO: odds + multipliers per skin.
   Gold/Rainbow are the Steal a Brainrot / Steal an Egg language players already know.
- Odds for every layer must be shown to players and must match the server roll.
- Pity applies throughout the three rarity layers (base, size, skin). Detailed pity model: TODO — Felix is looking for the video that explains it.
  Do NOT invent pity thresholds until that video / decision is in DECISIONS.md.
  Pity will run server-side and has no visible progress meter. Final counter/reset rules and guarantees are TODO.
  Actual applicable roll probabilities must match the odds displayed to players. Flour bags have a separate proposed pity counter.

## Critters and companion pets (distinct collections)

- **Critters:** earned by flipping pancakes. They live in the home plot's pen while equipped and generate Syrup/sec, including offline. Equipped slots start at 3 and can increase to 8 through upgrades. New critters are granted to inventory at the plot; automatic equip when a slot is free is TODO.
- **Companion pets:** obtained by opening flour bags bought with Syrup. Pets follow the player and grant stat bonuses. Pet inventory/equipped slots are independent of the pen's critter inventory/equipped slots.
- Pets can have several attributes, with different strengths per species: Luck, Force/training and Syrup income. Aggregate bonuses add across equipped pets; exact stat definitions, coefficients, caps and interaction with pan/batter bonuses are TODO. Timing is a possible additional effect, subject to balance.
- Equip 3 pets for free, with up to 5 additional Robux-purchased slots, maximum 8 equipped pets. Paid slot pricing is provisional: begin at 99 Robux and increase by approximately 1.75x each successive slot (example tiers: 99, 173, 303, 531, 929). Actual products, rounding and prices require balance approval before implementation.
- Fusion consumes five identical pets of the same species and evolution to create one pet of the next evolution. Initial proposed evolution ladder is Normal -> Golden -> Rainbow (a Rainbow requires 25 Normal equivalents). Evolution bonuses and pet catalog/odds are TODO. Server validates ownership, matching evolution, consumption and grant.
- Flour bag prices, pools, odds, pet rarity taxonomy, inventory capacity and fusion eligibility for equipped pets are TODO. Server authoritatively rolls, grants, equips and fuses. Pet pity is independent of critter pity; exact behavior pending with the pity design.

## World loop and extra rewards

- Home is a fixed player plot; zones are visited in the same island. Home griddle uses the highest unlocked zone pool, with lower rates than public griddles (rate difference TODO). Zone-caught critters are granted to the player's home inventory.
- Syrup puddles spawn randomly in each zone, last approximately 60 seconds, and are claimed once by the first eligible player. Reward quantity scales Breakfast < Brunch < Dessert Bar; amounts and spawn frequency TODO.
- Mini Obby near spawn takes approximately 30-60 seconds, rewards Syrup and a 5-minute luck boost, and has a 10-minute per-player cooldown. Validate checkpoints and award server-side. Reward amount and boost strength TODO.
- One-time group reward: a starter critter plus Syrup. Verify group membership on server; a Like cannot be reliably verified, so a Like prompt is optional and not a verified grant condition. Identity/amount TODO.
- See MAP_SPEC.md for the 400x400 stud plan, locations and unresolved map decisions.

## Critters (name / rarity / base odds / Syrup per sec)
<!-- Fill from the PRD. Agents must copy values from here,
     never invent them. Odds shown to players must match server rolls. -->
<!-- TODO: fill the 12-critter table from the PRD (flip-a-pancake-prd).
     Known from the PRD so far: Butter Blob, Berry Bear, Bacon Dragon,
     Golden Syrup Titan (Mythic). Do NOT invent the other names, odds,
     or Syrup/sec values — fill them from the PRD table. -->

| # | Critter | Rarity | Base odds | Syrup/sec |
|---|---|---|---|---|
| 1 | TODO (from PRD) | TODO | TODO | TODO |
| 2 | TODO (from PRD) | TODO | TODO | TODO |
| 3 | TODO (from PRD) | TODO | TODO | TODO |
| 4 | TODO (from PRD) | TODO | TODO | TODO |
| 5 | TODO (from PRD) | TODO | TODO | TODO |
| 6 | TODO (from PRD) | TODO | TODO | TODO |
| 7 | TODO (from PRD) | TODO | TODO | TODO |
| 8 | TODO (from PRD) | TODO | TODO | TODO |
| 9 | TODO (from PRD) | TODO | TODO | TODO |
| 10 | TODO (from PRD) | TODO | TODO | TODO |
| 11 | TODO (from PRD) | TODO | TODO | TODO |
| 12 | TODO (from PRD) | TODO | TODO | TODO |
| S | Secret critter | Secret | TODO (Perfect Flip streak x5) | TODO |

## Economy anchors
- First critter: < 60 seconds from spawn. First upgrade: < 3 min.
- First rebirth: 25,000 Syrup. Second rebirth cost TODO. Offline cap: 8 hours.
- Paid luck must disclose odds (Roblox policy). No paid RNG without
  visible probabilities.

## Pans / batters
- 3 pans, 3 batters (multipliers). TODO: fill names, prices and
  multipliers from the PRD. Do not invent them.

## Visual identity
Chunky stylized, saturated breakfast colors, big readable shapes.
Thumbnail must show only what exists in-game on day 1 (no clickbait).
Reference images: refs/ folder (mockups + thumbnail concept).

## Team & cadence
2 people, part-time, async. Felix: systems/server (weekdays).
Leo: art/UI/thumbnail, nights + weekends. Weekly update target
once live; event slot Saturday 3 PM ET.

# Flip a Pancake — Game Context (source of truth for design values)

## Loop (30 seconds)
Stand at griddle -> timing bar sweeps -> tap to flip ->
Perfect / Good / Burnt -> critter chance (Perfect = rare boost) ->
critter joins your pancake tower -> tower generates Syrup/sec,
including offline -> spend Syrup on pans + batter -> rebirth at
25,000 Syrup -> zones: Breakfast -> Brunch -> Dessert Bar.

## MVP scope (nothing beyond this until it ships)
- 1 currency: Syrup. 12 critters, 4 rarities + 1 secret (base rarity — see below).
- Critter slots: start with 3 equipped, upgradeable — 3 is the start, NOT the cap.
  Tower / plate slots grow with upgrades (target: up to 8 equipped in MVP).
- 3 pans, 3 batters (multipliers). 1 rebirth. Leaderboard.
- Strength training (proposed Dec 23, to lock in): train Force with dumbbells,
  upgrade the training area (dumbbell -> bar -> machine). Force widens the
  Perfect window and powers heavier pans.
- Offline earnings (capped). 3 gamepasses + ~6 dev products.
- NOT in MVP: trading, pets following, minigames, second currency.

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
  Pity = guaranteed better roll after N flips without a rare, counter resets on a rare.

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
- Rebirth: 25,000 Syrup. Offline cap: 8 hours.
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

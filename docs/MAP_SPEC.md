# Flip a Pancake - Map specification (design)

## Layout
- One 400x400-stud island. Central spawn plaza 30x30; proposed 8 fixed 24x24 plots in a ring approximately 70 studs from spawn. Plot homes remain in place as zones unlock.
- Northern districts Breakfast, Brunch and Dessert Bar each occupy 80x60 studs, with physically distinct visual themes, public griddles and visible access arches.
- Paths from spawn and internal teleport pads connect districts. Return to home by path or a My Plot control. Server validates unlock/access and flip location.
- West of plaza: shop for pans, batter, pen slots, flour bags and training upgrades. East: shared gym location proposed; whether it permits training remains TODO.
- Each home plot has a collection/inventory, critter pen that earns Syrup, personal griddle and private training corner (dumbbell -> bar -> machine).
- Near spawn, south of plaza: Mini Obby and group reward prompt. Leaderboards in plaza. Exact footprints/coordinates for shop, gym, obby, routes and griddles TODO.

## Zone progression
- Breakfast opens from spawn. Brunch requires 1 rebirth. Dessert Bar requiring 2 rebirths is proposed and needs confirmation.
- Public griddles roll the visited district pool. Home griddle rolls the highest unlocked district pool at a lower rate; difference TODO.
- Critters from any district go to the home collection/pen; auto-equip with free slots is TODO. Companion pets follow the player across the island.
- Random Syrup puddles in each district last about 60 seconds; first eligible arrival claims once. Amount and spawn cadence TODO; reward increases with each district.
- Mini Obby duration 30-60s; server-valid checkpoints, reward Syrup + 5 min luck boost, per-player cooldown 10 min. Amount and boost strength TODO.

## Module ownership (design backlog)
- M06 map/plots, district access, travel, physical obby and puddle locations.
- M02 public/home flip context, rolls and Force/timing effects.
- M03 tower, income, server puddle claims; M04 shop, personal training, pet bag/equip/fusion progression (split before implementation).
- M05 rebirth requirements; M07 HUD, My Plot, inventory and leaderboards; M09 critter/pet assets; M08/M10 client feedback and VFX/SFX.
- M11 paid pet slots; M12 obby checkpoint/reward logic, onboarding and group reward; M01 profile extensions as future scoped work.
- GAME_CONTEXT.md and this spec supersede divergent proposals in the older Flip a Pancake Game Flow Graph.html (e.g. no home griddle, pet/critters conflation, alternative module numbering). The graph remains a design reference.

All layout measurements are planning targets; no map has been built or playtested as part of this document update.

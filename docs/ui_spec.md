# Thornvale UI spec (from the approved mockup, 2026-12-19)

Picture: `docs/ui_mockup.png`. Exact colours, sizes and every state (scrolls, panels): `docs/ui_mockup_source.dc.html` (a web mockup, read it as reference only, it is not Godot code). Sample numbers in it are made up.

## Identity
Hand-painted medieval, built around the title "Banners Over Thornvale". The world is the star: the HUD stays at the edges.
- Fonts: Cinzel (titles, names, numbers on the sundial ribbon), Alegreya Sans (everything else). Both free (SIL Open Font License) from Google Fonts.
- Colours: cloth panel #1f261c, stitched gold edge rgba(217,180,106,.6), gold text #f2d68c, light text #ebe3d0, muted #a89f8a, good #8fbf5a, bad #e8705a, wood plank #9a6838 -> #6b4320, parchment #f2e2b8.

## Pieces
1. **Banner menu** (top left): a wooden pole across the top. The first, larger banner is Thornvale's crest (rose in a ring of thorns) with the settlement name and rank. Then one cloth banner per menu: Build (#9a6a24), Jobs (#2f5687), Happiness (#3f7a34), Stores (#6b4a2a), Trade (#a07e22), Research (#5b3c7a), Military (#8e2318). Each has a V-cut tail, a stitched inner edge, a white line icon, its name and its key. The open one hangs lower (126 -> 150 px).
2. **Wooden tags** hang from the same pole: settlers, homes (with homeless count), happiness, meals, coins. Hover shows a breakdown tooltip. No wood or stone here: those live in the Stores scroll.
3. **Sundial** (top right): half dial with the sun moving from sunrise to sunset, a ribbon "Spring, day 3, 14:20" (turns red and says "Paused" when paused), and pause + 1x..5x buttons under it.
4. **Village needs** (bottom left): a parchment note nailed with two nails, slightly tilted, 3 short lines with a coloured diamond (red problem, amber warning, green done).
5. **Cloth panels** (settler, building, build menu): dark green cloth with a dashed gold stitched edge, rounded 6 px, shadow.
6. **Parchment scrolls** (Jobs, Happiness, Stores, Trade): a dark wooden rod with gold caps at top and bottom. The parchment is as long as its content; the mouse wheel moves the WHOLE scroll (the top rod stays at the top with a shadow under it and the paper slides beneath, bottom rod comes after the last line). No inner scrolling lists. Unroll animation about 0.25 s. Wax-seal close button, "Roll up the scroll" button at the end, Esc closes. While a scroll is open the game is paused and the world is dimmed; closing restores the player's own pause and speed.
7. **Build panel** (under the banners): tabs Housing, Production, Food, Storage, Roads, Demolish; 2-column cards with a small house picture, name and cost (red and greyed when not affordable); clicking a card shows its description, size and worker slots.
8. **Settler panel** (right): oval portrait, name, job and age, trait chips, tabs Overview / Jobs (job priorities 1-5 or off) / Skills. A passion shows as flames beside the skill (one Interested, two Burning; `PassionDef.icon`), also in the stranger scroll, the worker picker, the settler list and the Jobs tab. In the Jobs tab a Swap button on each grown settler, then "Swap with" on a second one, trades their jobs. **Building panel** (right): name, workers with their state, storage bar (a storehouse has a tick box per good plus Tick all / Untick all), Set work area (G), Demolish.

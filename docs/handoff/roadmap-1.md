# Banners Over Thornvale: Roadmap

*Rewritten 21 December 2026, new stages added 22 December. No dates: each stage is finished when its test passes. Design details and the old plans are on the second tab.*

## The game

A top-down settlement builder inspired by Bellwright. You gather, build, and give settlers jobs. Later comes a battle layer inspired by Bannerlord, with squads, raids and a Simulate Battle button. The last step is PvP for up to 4 players, including a fast “Blitz” mode (working name).

- Engine: Godot 4 with GDScript. Full 3D with a fixed top-down camera.
- Art: stylized hand-painted, using free premade packs first.
- Single-player first, built so multiplayer can be added.

## Where we are

Checked against GitHub on 22 December 2026. The new village features have not been playtested by you yet.

- **Settlement core:** building, roads, construction, haulers and storage, jobs, hunger, skills, traits, homes, births, merging map cells, seasons, farming, save and load, and the Thornvale interface.
- **Stage 1, economy (merged):** building upgrades for houses and the storehouse, a research tree, the Scholar’s hut and prospecting. Eight professions train Craftsmanship.
- **Stage 2, village life (merged):** winter warmth, village chronicle, letters with choices, feast days, evenings and the tavern, friendships and feuds.
- **Stage 3, land and hardship (merged):** mountains and hills, illness and a healer, fire and wells, tool wear and a blacksmith, animal pens and riding.
- **Stage 4, play it and fix it (merged, one check open):** the full-year test, autosave, new game with a seed, road removal and Shift placing. The year test found a stuck woodcutter and unreachable doors, both fixed. The suggested balance numbers are in. They come from scripted villages, so they need a check after you have played a year.
- **Stage 5, building and controls (merged, not yet played):** all its items, plus a planning mode where you place buildings as ghosts and start them later.
- **Stage 6, work and goods (merged, not yet played):** all ten items. The second crop is turnips, and upgrades now cover the woodcutter, quarry, sawmill and farmhouse.
- **Stage 7, your people (merged, not yet played):** all its items. You can also choose who lives in which house.
- **Stage 8, the village grows (merged, not yet played):** all its items. The village ranks are Hamlet, Village and Town. Market day comes every third day, once you are a Village with a storehouse.
- **Stage 9, the land (merged, not yet played):** all its items: beehives with honey and candles, orchards, tired soil with field rest, and a sacred grove.
- **Extra ideas already in the code:** fishing, hunting and wildlife, weather and floods, food rot and cellars, rivers and bridges, mountain passes, watchtowers, ruins, cats and dogs, day and night, apprentices, wishes, graveyard, masterworks, a bard, a village charter, gardens and statues, the Great Hall and naming places.

## What comes next

The stages are in build order. Each step inside a stage is planned and approved on its own. Every item from the [breakfast report](https://claude.ai/artifact/899Q95ZDuAbnfLrpZb8BMu) has a place below.

### Stage 4: Play it and fix it

- A test that runs a village for a full year with the new features on.
- A balance pass on winter fuel, food and the feast, after you play one full year.
- Autosave every morning, keeping the last three.
- New game with a random or typed map seed.
- Remove roads.
- Hold Shift to keep placing the same building.

**Done when:** you have played a full year and nothing you noticed is left broken.

### Stage 5: Building and controls

- Pick up a building type by pointing at it and pressing a key.
- Show the door on the placement preview and warn when it is blocked.
- Show the walk distance to the nearest storehouse while placing.
- Drag roads in a clean L shape with the total cost shown.
- Mark trees and stumps to clear.
- A “build this first” button on construction sites.
- Pause a construction site without cancelling it.
- Move a finished building for part of its cost.

**Done when:** laying out a village never makes you demolish and start again.

### Stage 6: Work and goods

- Job priorities per settler.
- Production limits, such as stop at 40 planks.
- A pause button for each workplace.
- Choose which goods each storehouse accepts.
- Show made and used per day in the Stores scroll.
- Show how many trees, bushes or stone tiles are left in a work area.
- Choose which food is eaten first.
- Upgrade tiers for workplaces.
- A second crop besides wheat, picked per farmhouse.
- Pick a specific worker for a building from a list sorted by skill.

**Done when:** you can run the village’s economy without moving workers by hand all day.

### Stage 7: Your people

- Newcomers at the gate: see a stranger’s passions, then accept or turn them away.
- Earned names, such as Anna the Roadmaker.
- Family houses with surnames and a small family tree.
- Elders who stop heavy work and help those nearby.
- A varied table: mixed foods lift mood and work.
- Happiness with visible reasons, which wakes up the Happiness banner.
- A sortable settler list with job, home and skills.
- Rename settlers.
- A key that makes the camera follow the selected settler.
- Click a friend’s or rival’s name to jump to them.
- Small icons over heads for hungry, cold or sleepy.
- Name labels on hover, with a setting to show all.
- Click a news message to jump to what happened.
- Choose who lives in which house.

**Done when:** you know a few settlers by name and care what happens to them.

### Stage 8: The village grows

- From hamlet to town: a village rank that unlocks things.
- Market day: barter surplus goods once a week.
- Silver and a treasury, later used to hire guards or specialists.
- Clothing from flax and wool, later padded armour.
- Different beginnings: start presets such as A hard winter or Ruined hamlet.

**Done when:** there is always a next goal, and two new games start differently.

### Stage 9: The land

- Beehives for honey and candles, which also help nearby fields.
- Orchards that take years and then give fruit for many more.
- Tired soil: rest a field or change the crop.
- A sacred grove that rewards you for leaving it standing.

**Done when:** where you put things on the map is a real decision.

### Stage 10: Battles

- Your workers are your army, and their skills carry over.
- Combat units, combat skills, selection, orders and formations.
- Raids, loot and recruits, with cavalry.
- Simulate Battle with a forecast before you confirm.
- Gear from your own smithy.
- Palisades and gates.
- A warning bell that sends everyone indoors or to arms.
- Your banner in battle, lifting morale while it stands.
- Scars and injuries that last.
- Bandit camps with capture, prison and recruiting, led by a rival who remembers you.

**Done when:** you can defend the village against a raid, by hand or simulated.

### Stage 11: Look, sound and game shell

- Hand-painted models and characters in place of placeholders.
- Night with glowing windows, snow on ground and roofs, chimney smoke.
- Simple chopping, hammering and mining movements.
- First sounds, and one music track per season.
- A title screen with New game, Continue and Load.
- A settings screen for window, interface size and volume.
- A key list and rebinding, and difficulty settings.
- Name your village and design its banner.
- A minimap.
- Recipes on build cards and tooltips on buildings.
- Move all text into translation files, so Polish is easy later.
- Friends playtest, then change the numbers in /data.

**Done when:** friends can play it without you explaining it.

### Stage 12: The wider world

- Scouting a neighbouring cell before you merge it.
- Named neighbour villages that like or dislike you.
- Outposts around scarce resources, with caravans that can be attacked and later trade.
- A culture tree that changes how armour looks.

**Done when:** a full game from first house to a final goal is playable.

### Stage 13: Multiplayer and Blitz

- A two-window test first, then commands over the network for 2 and later 4 players.
- Each Blitz player starts on their own world cell.
- Founding cards: each player picks one starting advantage.
- A prize in the middle cell that draws players together.
- Blitz rules: faster gathering, a match timer and a win condition.

**Done when:** four players finish a match without the game going out of sync.

Turned down: Lord’s demands (timed deliveries of goods for a reward).

## Risks and what can be cut

- **Scope** is the biggest risk. Settlement, battles and 4-player PvP are three games of work, so finish each stage before the next.
- **Art and animation** take long. Keep placeholders until the game is fun.
- **Multiplayer comes last.** It stays possible as long as rules stay separate from visuals, actions are commands and content is data.
- **First to cut if needed:** hero control mode, culture tree, outposts, extra terrain height.

# Banners Over Thornvale: Development Roadmaps

*Design details behind the roadmap, followed by the archive. The current plan is on the Roadmap tab.*

## The concept

A top-down settlement builder inspired by Bellwright: gather resources, build, recruit followers and assign them jobs. On top of that sits a battle layer inspired by Bannerlord: you command squads, defend against raids, and march out on expeditions. Loot and recruits from battles feed back into the settlement. The final product also has up to 4-player PvP with a faster-paced mode called "PvP Blitz" (working name), where resource gathering is accelerated and matches are short.

**Decided so far:**

- Working title: Banners Over Thornvale.
- Squad-based command first. An optional "take direct control of your hero" mode (Crimson Desert style) comes much later, if at all.
- Single-player first, but built so multiplayer can be added.
- Recommended engine: **Godot 4** (GDScript). Unity (C#) is a solid alternative. The art style is stylized hand-painted.
- Full 3D is the end goal. The settlement uses real 3D models seen through a fixed top-down camera, and combat encounters are full 3D with a close camera and no shortcuts.
- Characters are modular: one base human, armor in slots, and a small set of face models (up to 15, plus a few unique heads for heroes).
- Premade assets first. Custom modeling comes later, once the systems work.
- A Simulate Battle button (auto-resolve, as in Total War) lets players settle a fight instantly instead of playing it out in 3D. See the Simulate Battle section.

### Decisions along the way

- Keep the job system skeleton and refactor only when real jobs need it.
- Keep the current tile size.
- Pathfinding stays on AStarGrid2D with a weight per tile, never NavigationAgent.
- Road and path visuals (auto-tiles with diagonals, soft paths) wait for the textures phase.
- Claude commits and pushes each finished step to GitHub once tests pass (21 December 2026).
- 21 December 2026: the combat system moves to one of the last steps before multiplayer. Build order is now Phase 0, 1, 2, 3, 5 (connect the loop and polish), 4 (squad battles), 6 (multiplayer). Combat skills (melee, ranged, defense, leadership) wait for it.

### Ideas backlog

Brainstorm of 18 December 2026: finished, and the ideas are now worked into the phases of Roadmap A. Build order, to confirm step by step:

1. Finish Phase 3: tree chopping, forester, game clock, seasons, farming as the food source, hunger, then save and load.
2. Small early wins: people counter, homes and the homeless penalty; builders and haulers as workplaces with temporary fill-in workers; map generator world offset.
3. Skills, passions, traits and milestone perks; then children and newcomers.
4. Building upgrades and the shared research and culture tree setup.
5. Phase 4 battles, with horse riding and cavalry.
6. World of cells and merging; then outposts and caravans; then bandit camps, prison and prisoners; then husbandry beyond horses.

**NPC skills, passions and traits** (idea, 18 December 2026)

- Three skill groups. Job skills (woodcutting, building, hauling, farming, foresting) make that job faster or yield more. General skills (strength, agility, endurance) change carry capacity, move speed and how fast needs drain. Combat skills (melee, ranged, defense, leadership) feed both the 3D battles and Simulate Battle.
- Skills level up by doing the matching work and slowly fade when unused.
- Passions per skill set the level cap and the XP speed: none caps at 100, interested at 125, burning at 150 (XP for example 1x, 1.5x and 2x). Passions are the only thing visible when recruiting; traits are discovered later.
- Traits change stats and XP rates (for example Strong: +carry; Lazy: slower work; Brave: higher morale; Clumsy: slower building). Some traits could block a job.
- Fully data-driven, so a new skill or a number change never needs code: one SkillDef file per skill (id, name, category, XP per level, fade rate, what it boosts), listed in a skill catalog like the profession catalog. PassionDef files hold each passion’s cap and XP multiplier. TraitDef files list stat changes. The passion limit (3) and the homeless penalty sit in GameRulesDef. Each ProfessionDef names the skill it trains. The rules (XP, level-ups, fading, modifiers) go in /logic with tests.
- Level bonuses are data too: each SkillDef has a list of bonuses, each naming a stat (work speed, yield, carry capacity, move speed, damage...) and a Godot Curve from level 0 to 150 that gives the bonus at each level. The curve is drawn in the Inspector, so the shape (steady, fast early, big jump at 100) can be tuned without code.
- Milestone perks (decided): reaching set levels unlocks a one-off perk on top of the curve. Each perk is data on the SkillDef (level, perk). Examples: woodcutting 100 sometimes gives an extra log; building 50 lets a worker repair; hauling 125 carries one more load; melee 150 unlocks a special attack. Perks above 100 are only reachable with a passion, which makes passions worth chasing.
- When: job and general skills after the Phase 3 checkpoint; combat skills with Phase 4 (combat now comes late, just before multiplayer).

**Population, homes and children** (idea, 18 December 2026)

- A people counter in the top bar: adults, children and homeless.
- Every NPC has a home (or none). Homeless NPCs work slower, for example -20%, set in GameRulesDef.
- A starting house fits 2 adults and 1 child (adult and child slots on BuildingDef, so upgraded houses can hold more).
- Population grows two ways: newcomers arriving from outside, and children born to a couple (a man and a woman sharing a house) with a free child slot, with enough food. Children don’t work and grow into adults after a set time.
- Today each finished house spawns a worker. That would change to newcomers arriving when there is free housing.
- Needs the game clock and food first. The counter and the homeless penalty could come earlier.
- A child inherits up to 3 passions, picked at random from both parents’ passions.

**Builders and haulers as workplaces** (idea, 18 December 2026)

- The current workshop becomes a Builder’s workshop with 2 slots. Workers assigned there only do construction jobs.
- Storehouses get 2 slots. Workers assigned there only do hauling jobs.
- Both are new professions (builder, hauler) as data, with no code needed for the definitions. The code change: today an assigned worker goes inside and stays there, but builders and haulers must go out and take jobs from the job board, filtered by their profession.
- Unassigned workers (decided): they fill in automatically. Each one takes the closest workplace with a free slot and works there as a temporary worker. With no free slot anywhere (for example at game start), they take any open job directly, so the first buildings still get built. The Jobs tab marks temporary workers with an icon (and a different colour). When the player assigns someone to a full workplace, a temporary worker there gives up the slot.

**World made of cells** (idea, 18 December 2026)

- The world is a grid of cells, like RimWorld’s world map. One cell is one settlement map at today’s map size.
- When the settlement needs room, the player merges a neighbouring cell into it, and both show as one continuous map.
- Borders must line up: the map generator samples its noise at the cell’s world position, so a merged neighbour continues the same forests and stone.
- The world map also gives Phase 4 a home (raids come from other cells, expeditions go to them) and Phase 6 one (4 Blitz players on separate cells).
- Small prep that could come early: give the map generator a world offset. The full feature (world map screen, merging, growing the pathfinding grid) comes after the Phase 3 checkpoint.
- Merging (decided): any neighbouring cell can be merged, so L-shaped settlements are allowed. Pathfinding treats tiles outside owned cells as solid. Each merge unlocks at a population milestone and costs some food (milestones and food cost in GameRulesDef).

**Outposts** (idea, 18 December 2026, future)

- Small camps on world cells away from the main settlement, built around scarce resources such as gold mines and clay pits.
- Deposits are data: which resource, how rare on the world map, and which outpost building can work it. A new deposit type needs no code.
- Suggested: an outpost runs as a simple simulation on the world map (assigned workers, output per day, goods carried home), not as a second full map.
- Ties to Phase 4: outposts can be raided and need defending.
- Decided: goods travel home by caravan across the world map, and caravans can be attacked. The same caravan system is later reused for trade with other settlements. Outpost workers count towards population milestones.

**Bandit camps** (idea, 18 December 2026, much later, after the world map)

- Bandit camps sit on world cells and raid the settlement, caravans and outposts. This replaces the simple timed raids from Phase 4 with raids that come from a real place.
- The player can attack a camp (a 3D battle or Simulate Battle). Clearing it stops its raids and gives loot.
- Captured bandits can be killed, arrested or enslaved. Arrested bandits need a prison building. Enslaved ones do forced labour, with low morale and a chance to escape.
- Bandit types, camp sizes and raid frequency are data, so difficulty can tune them.
- Prison guards (a profession with prison workplace slots) can interrogate arrested bandits, which reveals information such as other camps’ locations or a planned raid, and can convince them to join the settlement. Both use a social skill from the skills system, so better guards succeed more often.

**Farming, husbandry and horse riding** (idea, 18 December 2026)

- Farming: the player drags out a field like a road. Farmers (a workplace at a farmhouse) plough, sow, tend and harvest it. Crops are data (CropDef: grow time, yield, which food it gives). The farming skill speeds work and raises yield. This becomes the main food source for the Phase 3 food and hunger step.
- Husbandry: animals are data (AnimalDef: chickens give eggs, sheep wool, cows milk, horses are mounts). They live in pens or pastures, need food, and breed using the same rules as the population system. An animal handling skill covers taming, care and breeding.
- Horse riding: a new skill. Off the battlefield it speeds travel and caravans on the world map. In battle it enables cavalry and adds to mounted combat. It is a SkillDef file like every other skill.
- Seasons (decided): a cycle of spring, summer, autumn and winter modelled on real-world seasons, running on the game clock. Crops are sown in spring, grow in summer and are harvested by autumn; nothing grows in winter, and animals need stored feed. Each season is a SeasonDef file (length in game days, crop growth multiplier, temperature, later snow and colour changes), so the cycle is tuned without code. Needs the game clock first.

**Building upgrades and research** (idea, 18 December 2026, basic layout to refine later)

Building upgrades:

- Each BuildingDef can name the building it upgrades to (for example House I → House II → House III) and the upgrade cost.
- Upgrading keeps the same footprint and door, and runs like a construction site on top of the building: materials are delivered, then builders work. The building keeps working while it upgrades.
- A higher tier gives more of what the building already does: more housing slots (House II: 4 adults, 2 children), more worker slots, more storage, faster production.
- Player action: UpgradeBuildingCommand. Some upgrades need a research first.

Research:

- A research building (for example a Scholar’s hut) with scholar slots. Scholars produce research points; a learning skill makes them faster.
- Each research is a ResearchDef file: name, research point cost, optional resource cost, prerequisites, and what it unlocks (a building, an upgrade tier, a crop or animal, a perk or a rule change). Adding research needs no code.
- The player picks one active research at a time in a research tab, which shows the tree of prerequisites.
- Early branches to sketch: Construction (upgrades, stone buildings), Agriculture (crops, animals, seasons), Logistics (roads, carts, caravans), Military (units, prison, cavalry).
- Scope note: the original cut list names the tech tree as droppable. Keeping the tree small at first (around 10 to 15 researches) keeps it safe.

One shared setup for research and the culture tree:

- Both trees are built from the same kind of data file: a tree node (ResearchDef and CultureNodeDef both extend one base, UnlockNodeDef).
- Each node lists its prerequisites (other nodes, with “needs all” or “needs any”), its extra requirements and its unlocks.
- Requirements are small reusable data pieces: population at least N, a building owned, a resource stockpiled, a season, a skill level reached.
- Unlocks are small reusable data pieces too: a building, an upgrade tier, a crop or animal, a perk, a rule change, a culture’s armour look.
- Each tree has its own catalog file listing its nodes. One piece of logic in /logic decides what is available, unlocked or locked for any tree, and one UI tree view draws any tree from its catalog.
- Adding a node or a dependency = a new or edited data file, no code. Adding a new kind of requirement or unlock = one small new class, reused by both trees.
- The culture tree (see the Art and Characters Plan) uses this setup for unlocking cultures and their variants.

## Shared foundations

These rules save months of pain later.

1. **Separate game logic from visuals.** The rules of the game (who owns what, where units are, what a building produces) should not depend on how things are drawn.
2. **Player actions are commands.** "Build house at tile X" or "Move squad 2 to Y" should be small pieces of data that get applied to the game. This is what makes multiplayer, save/load, and AI much easier.
3. **Define content as data.** Units, buildings, and resources live in data files or Godot Resources, not hard-coded into scripts.
4. **Use version control from day one.** Git with a GitHub repository, committing often.
5. **Keep a cut list.** Write down features you are willing to drop (hero mode, tech tree, extra biomes) so scope creep has somewhere to go.

---

# Art and Characters Plan

*Goal: full 3D for both the settlement and combat, built from premade assets while you are learning to model. The settlement uses real 3D models seen through a fixed top-down camera; combat uses the same models with a close camera. One pipeline for everything.*

## Early development (now)

- **One base human body** from a premade modular character pack, with a single shared skeleton.
- **Armor slots:** head, torso, arms, legs, feet. Each armor piece is its own mesh for one slot.
- **A couple of basic armor types** (for example light, medium and heavy), all using one consistent texture and one shared material.
- **Hide the body under armor:** when a piece covers a body region, hide that region instead of deleting geometry. This keeps the saving and keeps swapping armor easy.
- **Faction colors** through a tint on a color mask, so one texture serves every player in multiplayer.
- **Animations** from a free library such as Mixamo, applied to the shared skeleton. Check its current license terms.
- **Performance check:** place 50 units on screen early and measure before adding more detail.

## Later: the culture tree

Cultures change how armor looks. They should not require changes to combat code.

- **Separate stats from looks.** An armor type (for example Heavy) defines stats such as protection and weight. A culture skin defines the visuals for that type: meshes, texture variation and colors.
- **Lookup, not special cases:** the game finds the visuals by culture, armor type and slot. Adding a culture means adding data, not rewriting systems.
- **Cheapest to most expensive ways to make a culture feel different:**
  1. Palette and trim texture changes.
  2. Unique helmets and shoulder pieces.
  3. Fully custom armor sets.
- **Top-down readability:** from the settlement camera, units are seen mostly from above, so head, shoulders and color matter most. Make cultures distinct there first.
- **Scope:** start with two cultures. A culture is roughly four or five custom pieces on top of the shared base.
- **Culture tree progression** (how players unlock cultures or variants) is a design question for later. Keep it out of the early build.

## Face and head variety

Up to 15 face models plus a few unique heads for heroes keep armies from looking cloned while the asset count stays small.

- Heads are one more slot, attached to the skeleton's head bone, so animations drive them automatically.
- Variety multiplies: 15 heads with 5 skin tones and 5 hair colors give hundreds of looks. Tints provide the colors, not duplicate textures.
- Each unit gets its head, tint and a small height change from a stored seed, so every soldier looks the same each time the game loads.
- Closed helmets hide faces, so variety shows most on light and unarmored units. Spend effort on hair, beards and head shape before fine facial detail.
- From the settlement camera, faces are barely visible. Heads matter most in combat views; at a distance, color and silhouette do the work.
- Heroes get a unique face plus signature gear, color or silhouette, so players can pick them out in a crowd.
- Start with the heads from a premade modular character pack and recolor them. Custom heads come after the slot system works.

## Early development checklist

1. Pick a modular character pack and import one character.
2. Apply Mixamo animations to it and check that it plays correctly.
3. Build the slot system with body hiding.
4. Create the basic armor types as swappable pieces on one shared texture.
5. Add the faction tint.
6. Test 50 units and note the frame rate.

## Claude Code prompts for this stage

**Slot system**

```
In Godot 4 3D, create a character scene with a shared Skeleton3D and separate mesh slots for head, torso, arms, legs and feet. Write a script that equips a piece of armor into a slot and hides the body mesh region it covers. Define armor as an ArmorDef resource (slot, mesh, covered body regions, stats) in /data. Plan first and explain how skeletons are shared between pieces.
```

**Culture-ready visuals**

```
Separate armor stats from visuals. ArmorDef holds stats only. Create an ArmorSkin resource (mesh, material or texture variation, tint) and a CultureDef resource that maps each armor type and slot to an ArmorSkin. Add a lookup function that returns the right skin for a given culture, armor type and slot, with a default culture as fallback. Add tests for the lookup.
```

**Faction tint**

```
Add a faction color tint to the shared armor material using a mask texture, so the same model can be shown in four different player colors. Set the color per unit through a shader parameter, not by duplicating materials. Explain how it works.
```

**Crowd test**

```
Create a test scene that spawns [50] animated armored units in a grid, reports the frame rate on screen, and lets me change the unit count with a key. Do not optimize anything yet; just give me measurements and a short list of likely bottlenecks.
```

**Head variety**

```
Add a head slot to the character system. Create a HeadDef resource (mesh, default tint, hero flag) and a pool of [15] heads. When a unit spawns, pick a head, skin tone, hair color and a small height scale (about 3 percent) from a seed stored on the unit, so the same unit looks identical after save and load. Hero units use a specific HeadDef instead of a random one. Use shader parameters for tints and share one material. Add a debug scene that shows 40 random units in a row so I can judge the variety.
```

---

# Simulate Battle (Auto-Resolve)

*A button that settles a battle instantly instead of playing it out in 3D, like Total War's auto-resolve. It is useful for raids you don't want to fight by hand and for battles that don't need your full attention.*

## Design

- **Same data, two ways to fight.** The manual 3D battle and the simulation both read the same unit definitions, armor and combat rules from /logic, so results feel consistent.
- **Forecast before confirming.** The player sees both sides' strength, an estimated win chance and expected losses, then chooses Confirm, Fight Manually or Retreat.
- **Same consequences as a manual battle.** Casualties, loot, recruits and hero injuries go through the same code path.
- **Factors:** unit numbers and types, weapon and armor stats, morale, hero bonuses, defenders' advantages in a settlement, and a small amount of randomness from a seeded generator.
- **Keep manual play worthwhile.** Auto-resolve should be a little worse than a skilled manual fight, for example with extra casualties for the winner. Tune this later.
- **PvP:** decide later whether auto-resolve is allowed between players. For now, use it only for battles against AI.

## Two ways to build it

1. **Formula-based:** a round-based model that compares each side's damage output and armor, applies casualties and checks morale. Quick to build and easy to tune.
2. **Headless simulation:** run the real combat logic with no graphics at high speed. More consistent with manual fights and a bit more work. It depends on keeping logic separate from visuals, which the project already does.

Start with the formula-based version and switch to the headless one if the results feel off.

## Where it fits in the roadmap

Build it after combat units, stats and raids exist (the squad battle phase), and before linking loot and recruits, because its results feed into the same loot system.

## Claude Code prompts

**Auto-resolve logic**

```
Add an auto-resolve system in /logic that settles a battle between two armies without any graphics. Each army is a list of units with their UnitDef stats, armor, morale and a hero bonus. Use a round-based model: each round, each side deals damage based on its units' attack and the other side's armor, casualties reduce strength, and morale breaks the weaker side when it drops too low. Use a seeded random number generator so results can be reproduced. Return a result object with winner, casualties per unit type, loot and a short summary. Write tests with clear one-sided and even matchups. Plan first.
```

**Forecast and button**

```
Add a Simulate Battle button to the battle preview screen. When pressed, show a confirmation panel with both sides' total strength, an estimated win chance (run the auto-resolve [100] times with different seeds and report the win rate) and expected losses. Buttons: Confirm, Fight Manually, Retreat. Applying the result must use the same code path as a manual battle for casualties, loot and recruits.
```

**Headless version (later)**

```
Make the real combat system runnable without graphics at high speed, using the same unit and combat rules as the manual 3D battle. Add a function that runs a full battle in headless mode and returns the same result object as auto-resolve. Compare the results against the formula-based auto-resolve across [50] test matchups and report where they differ most.
```

# Archive

Older material, kept for reference and no longer kept up to date: the build history up to 20 December, the Claude Code guide and the prompt library.

## Progress

As of 20 December 2026 (checked against the code on GitHub), Phases 0 to 3 are done, plus seasons, farming, a first skills and traits system and the Thornvale HUD. Next: the skill system is built (passions with caps 100, 125 and 150, curve bonuses, milestone perks, fading, general skills and trait stat changes, all data-driven) and homes are in; open: the people counter and testing the skills in play, then Phase 5 (connect the loop and polish), then Phase 4 squad battles as one of the last steps before multiplayer (order changed on 21 December 2026: 0, 1, 2, 3, 5, 4, 6).

| Phase | Status | What exists |
| --- | --- | --- |
| 0: Setup | Done | Godot 4.8 project, Git, CLAUDE.md, project skills for Claude Code |
| 1: Learn the basics | Done | Learning by building, with each change explained in plain language |
| 2: First prototype | Done | Seeded noise map, fixed top-down camera (WASD, middle-drag, zoom), building placement with preview and rotation, resource bar |
| 3: Settlement core | Done | All steps done (see the Phase 3 table below) |
| 4: Squad battles | Not started | Moved late: runs after Phase 5, just before multiplayer (Phase 6) |
| 5: Connect the loop and polish | Not started |  |
| 6: Multiplayer and PvP Blitz | Not started |  |

### Phase 3 steps

| Step | Status | What exists |
| --- | --- | --- |
| Data definitions | Done | BuildingDef, ResourceDef, UnitDef, TerrainDef, RoadDef, GameRulesDef, ProfessionDef and catalogs, all editable in the Inspector |
| Worker jobs | Done | Job board with haul jobs, and workers who take the nearest job. Movement uses AStarGrid2D, not NavigationAgent |
| Construction | Done | Construction sites with reserved materials, builders, and a see-through ghost with a progress bar (barebones) |
| Job assignment and catalogue | Done | Jobs tab (J key) with assign, unassign and auto-assign. A new job only needs a workplace file and a profession |
| Tree chopping | Done | Woodcutters chop world trees into log piles and carry the logs to their building |
| Forester | Done | Foresters plant saplings that grow into trees. Woodcutters and foresters work inside a rectangle the player drags on the map (up to 20 tiles from the building) |
| Food and hunger | Done | Berry bushes and forager hut. Hunger drops on game time, workers walk to storage to eat, and without food they show “Hungry: no food” and work slower. The resource bar folds all food into one “meals” button |
| Game clock | Done | Days and hours, pause, speeds 1x to 5x, and a clock panel at the top |
| Save and load | Done | JSON save slots with an Esc pause menu and quick save/load keys. Saves map changes, buildings (incl. sites), roads, workers, hunger, clock, path wear and growth timers. Jobs are not saved; workers re-plan after loading |
| Checkpoint: runs 10 minutes untouched | Done | tests/test\_checkpoint.gd runs 600 s with the real systems (save and load halfway) and checks for stuck workers, rising wood and berries, and nobody hungry while food is stored |
| Readable workplace names | Done | Buildings have names, shown in the Jobs tab; clicking a name highlights the building and glides the camera to it |

### Built beyond the original roadmap

| Feature | What it does |
| --- | --- |
| Roads with weighted pathfinding | A dirt road is 12% faster than grass. Each tile’s path cost is 1 / speed, so workers prefer roads |
| Smooth movement | 8-direction paths, path smoothing, rounded corners, smooth turns, and soft bodies so workers don’t overlap |
| Worn paths | Grass under heavy foot traffic turns trampled, then into a dirt path that is slightly faster, and fades when unused (O key shows counts) |
| Demolish with refund | Refunds 50% of the cost (refund\_ratio in GameRulesDef, ready for difficulty levels). A demolished construction site refunds 100% of the materials delivered |
| Warehouse piles | A demolished warehouse leaves a 1x1 take-only pile that workers haul away. The game starts with a pile instead of a storehouse |
| Building entrances | Every building has a door tile. Workers walk to the door, and nothing can be built over it (E key shows doors) |
| Stockpile service | One total across warehouses and piles drives the resource bar and all costs. Goods are reserved only when a worker takes the job |

### Built 14 to 20 December 2026

| Date | Feature | What it does |
| --- | --- | --- |
| 20 Dec | Building panel and village needs | Click a building for its panel; a nailed “Village needs” note lists what the village lacks |
| 20 Dec | Safe saving | Atomic save writes, stable ids for unknown definitions, map generator version check |
| 20 Dec | Settler panel | Click a worker to see their profile, skills and traits |
| 20 Dec | Builder and hauler workplaces | Builder’s workshop and storehouse hauler slots |
| 20 Dec | Skills, traits and profiles | Job skills (building, farming, foraging, forestry, woodcutting) level up with work; traits such as Strong, Lazy and Hard worker; gender, age and names |
| 20 Dec | Lakes | The map generator makes lakes |
| 19 Dec | Thornvale HUD | Banner menu, rope tags, sundial clock, resources panel, parchment scrolls that pause the game, build menu with tabs and cards, speed keys 1 to 5 |
| 19 Dec | Seasons and farming | Four seasons, wheat, farmhouse and fields (save version 3) |
| 19 Dec | Hunger and save slots | Eating, meals button, JSON save slots with an Esc menu, 10-minute checkpoint test |
| 19 Dec | Forager and berries | Berry bushes and the forager hut, the first food source |
| 19 Dec | Game clock | Days and hours, pause, speeds 1x to 5x |
| 18 Dec | Forester and work areas | Saplings grow into trees; the player drags the work area for woodcutters and foresters |
| 17 Dec | Woodcutters | Chop trees into log piles and carry the logs home |

---

## Biggest risks

- **Scope.** Settlement building, tactical battles, and 4-player PvP are three games' worth of work. Hit each milestone before starting the next.
- **Multiplayer late in the project.** Avoid it by following the shared foundations above from day one.
- **Art and animation.** Use placeholder or asset-pack art until the gameplay is fun.

## Reference games to study

- **Bellwright:** settlement growth, followers, recruitment, and jobs.
- **Mount & Blade II: Bannerlord:** formation and squad commands, battle pacing.
- **Crimson Desert:** system depth and layering; also a cautionary example of too many systems with too little explanation.

---

# Roadmap B: Building with Claude Code

*For using Claude Code, an AI coding agent that works directly inside your project folder, to build the game. The key is balancing how much you let it do against how much you learn from it.*

## Why this pairs well with Godot

Godot projects are mostly plain text: scripts (.gd), scenes (.tscn), and resource files. That means an agent can read, search, and edit them like any other code. Keeping game logic separate from visuals (see the shared foundations above) also lets it test the rules without opening a game window.

## Phase 0: Setup (week 1)

- Install Claude Code and open it in your project folder. Check Anthropic's current documentation for install steps and plan requirements.
- Create the Godot project and a Git repository first. Commit before every Claude Code session so any change can be undone.
- Write a CLAUDE.md file in the project root. This is the instructions file Claude Code reads for your project. Starter template:

```
# Project: [working title]
Top-down settlement builder with squad battles and a 4-player PvP "Blitz" mode. Engine: Godot 4, GDScript.

## Architecture rules
- Game logic (rules, economy, combat) is separate from visuals and UI.
- Player actions are command objects applied to the game state.
- Units, buildings and resources are defined as data (Godot Resources), not hard-coded.

## Conventions
- Typed GDScript, one class per file, small functions.
- Folders: /logic, /data, /scenes, /ui, /tests
- Ask before adding plugins or changing the folder layout.

## Workflow
- Make one small change at a time, then explain what changed.
- Run the project or tests after changes and report the result.
- Never edit files outside this project.
```

- Update CLAUDE.md whenever a decision changes. It is the project's memory.

## The working loop

1. Pick one small task from your roadmap (for example, "camera pans with WASD").
2. Ask Claude Code to propose a plan first and wait for your approval.
3. Let it implement the plan.
4. Run the game yourself and check the result.
5. Read the changes (the Git diff) and ask about anything unclear.
6. Commit, then pick the next task.

Keep each task small enough that you can review it in a few minutes. Large multi-system requests are where things go wrong.

## Example prompts by phase

- **Prototype:** "Create a top-down tile map scene with a camera that pans with WASD and zooms with the scroll wheel. Keep input handling in its own script."
- **Settlement:** "Add a worker that walks to the nearest tree, collects wood, and delivers it to a storage building. Define the worker's job steps as data so I can add new jobs later."
- **Battles:** "Add squad selection with a drag box and move and attack commands. Implement orders as command objects, not direct calls."
- **Multiplayer:** "Make the command system work over Godot's multiplayer API so a second game instance can send commands to the host. Explain what is synced and why."
- **Blitz:** "Add a match rules resource with gather multiplier, match timer and win condition, and load Blitz as one preset."

## Testing

- Add a test framework for GDScript (such as GUT or gdUnit4) and ask Claude Code to write tests for logic like resource counting, construction, and combat damage.
- Because logic is separate from visuals, these tests can run without drawing anything.
- Visual and gameplay-feel issues still need you: play it, then describe what you saw or share a screenshot.

## Common pitfalls

- **Hand-edited scene files.** Godot scene files (.tscn) are easy to break. Build scenes in the editor, or have the agent create them from scripts, and check that they open.
- **It can't see your game** unless you show it. Share screenshots and exact error messages.
- **Drifting architecture.** Without clear rules, code slowly drifts. Keep CLAUDE.md current and review regularly.
- **Giant requests.** Break them down into small tasks.
- **Skipping commits.** Commit after every working step.

---

# Claude Code Prompt Library

*Copy-paste prompts for building the game step by step. They assume your CLAUDE.md file is in place (see Roadmap B). Paste one at a time, finish and test it, commit, then move on. Replace anything in \[square brackets\].*

## How to use these

- Tell Claude Code which phase you are in at the start of each session.
- Most prompts ask for a plan first. Read it, then reply approved or ask for changes.
- If a prompt feels too big, split it and send the parts one at a time.
- These prompts assume Godot 4.3 or newer. If your version is older, tell Claude Code which one you have, because some classes and node names differ between versions.
- After each finished task, use the CLAUDE.md update prompt at the end of this section.

## Setup

**Project structure**

```
I have an empty Godot 4 project in this folder. Create the folders /logic, /data, /scenes, /ui and /tests, a main scene (scenes/Main.tscn) that runs, and a short README.md describing the folder layout. Do not add any plugins. Before changing anything, tell me your plan in a few bullet points.
```

**Git ignore**

```
Create a .gitignore suited to a Godot 4 project (ignore the .godot cache folder and export output). Then show me the exact git commands to make my first commit.
```

## Phase 2: Prototype map and camera

**Camera**

```
Create a fixed-angle top-down camera for the main 3D scene using Camera3D, tilted about 55 degrees and looking at the ground. It pans with WASD and by dragging with the middle mouse button, zooms with the scroll wheel between a minimum and maximum distance, and is clamped to the map bounds. Keep input handling in scripts/camera_controller.gd and expose pan speed and zoom limits as exported variables. Plan first, then implement.
```

**Map**

```
Create a simple generated 3D map: flat grass terrain on a grid (using GridMap or a grid of placed meshes), with scattered trees and a few stone patches generated from noise with a fixed seed so it is repeatable. Put the generation code in /logic and keep the visuals in a scene. Use simple placeholder shapes (cubes and cylinders) if no 3D models exist yet. Explain how to change the seed and the map size.
```

**Building placement**

```
Add building placement: the player picks a building from a small panel, sees a semi-transparent preview that snaps to the grid (green if valid, red if blocked), and left-clicks to place it. Do not place buildings directly. Create a PlaceBuildingCommand object that holds the building type and grid position, and a game state function that validates and applies it. Plan first.
```

**Resources**

```
Add a resource stock to the game state with wood, stone and food. Add a bar at the top of the screen showing the amounts, updated through a signal when the stock changes. Add a debug key that adds 100 of each resource. Write unit tests for adding and removing resources, including the case where there is not enough.
```

## Phase 3: Settlement

**Data definitions**

```
Create Godot Resource classes for BuildingDef, ResourceDef and UnitDef in /data, with example .tres files for a house, a storage building, a woodcutter and a worker unit. Include fields for name, cost, build time and size, and for buildings what they produce or store. Refactor the existing code to read from these definitions instead of hard-coded values. Plan the refactor before touching any files.
```

**Worker jobs**

```
Add a worker unit with a job system. Jobs are data-driven steps: go to a resource node, gather for a set time, carry to the nearest storage building, deliver, repeat. Use NavigationAgent3D for movement. Keep the job logic in /logic and make it testable without the scene tree. Start with a Gather Wood job only, and explain how I would add a new job type.
```

**Construction**

```
Add construction. Placing a building creates a construction site that needs its cost in resources delivered by workers, then a build time to finish. Show a progress bar over the site. If resources are missing, workers should fetch them from storage. Plan first and list any assumptions you make.
```

**Needs**

```
Add a food need: each worker eats at set intervals, taking food from storage. If food runs out, workers slow down and a warning appears in the UI. Make the intervals and penalties data values I can tune in one file. Add tests for the hunger logic.
```

**Game clock**

```
Add a game clock with pause, normal and fast speeds (keys 1, 2 and 3). All simulation logic should use the game clock's delta, not real time, so that speed changes and pausing work everywhere. Check my existing code for anything that ignores the clock and fix those places.
```

**Save and load**

```
Add save and load. Serialize the game state (map seed, buildings, workers, resources, clock) to a JSON file in user://, and rebuild the game from it. Include a version number in the format. Write a test that saves, loads, and compares the state.
```

## Phase 4: Squad battles (moved late: do this after Phase 5, just before Phase 6)

**Units and combat**

```
Add combat units with health, damage, attack range, attack speed and move speed, defined as UnitDef resources. Create a combat system in /logic that handles targeting and damage without needing the scene tree, with tests. Add a Soldier and an Archer as examples. Plan first.
```

**Selection and orders**

```
Add RTS-style selection: click or drag a box to select your units, and right-click to order a move or an attack depending on what is under the cursor. Orders must be command objects (MoveCommand, AttackCommand), not direct function calls on units. Show selection circles and a simple order marker.
```

**Squads and formations**

```
Group selected units into squads. Add basic formation movement, where a squad moves as a block in a line or box formation, keeping spacing and arriving together. Add a hotkey to switch between two formations. Explain the approach you chose and its limits.
```

**Raid director**

```
Add a raid system: every [X] in-game minutes, a group of enemy units spawns at a map edge and attacks the settlement. Raid size scales with how long the game has run and how many buildings exist. Define this scaling in a data resource. Show a warning message shortly before the raid arrives.
```

**Loot and recruits**

```
When a raid is defeated, award loot and give a chance of a recruit joining the settlement. Define loot tables as data. Show a short result screen listing what was gained. Add tests for the loot table rolls using a fixed random seed.
```

## Phase 5: Polish

**Building tiers**

```
Add building upgrades: a second tier for the house and the woodcutter that improves output or capacity at a resource cost. Make it data-driven, with an upgrade button in the UI for the selected building. Plan first.
```

**UI pass**

```
Review the current UI for clarity and propose a layout (top resource bar, bottom panel for the selected object, side panel for build options). Then implement it with Godot Control nodes using anchors and containers so it scales to different resolutions. Use a single theme resource for fonts and colors.
```

## Phase 6: Multiplayer and PvP Blitz

**Multiplayer spike**

```
Create a small separate test scene (do not touch the main game) to learn Godot 4 multiplayer: one instance hosts using ENetMultiplayerPeer, another joins by IP, and each player controls a square that the other can see moving. Explain every part in simple terms, including what multiplayer authority means.
```

**Command replication**

```
Make the game server-authoritative. Clients send command objects to the host, the host validates and applies them to the game state, and the results are replicated to all clients. Do this for PlaceBuildingCommand and MoveCommand first. Explain exactly what is synced and what is not, and list the risks. Plan first and do not start until I approve.
```

**Lobby**

```
Add a simple lobby screen where one player hosts and others join by IP, each picks a color, and the host starts the match for up to 4 players. Show the connected player list and handle someone leaving.
```

**PvP Blitz rules**

```
Add a match rules resource with these fields: resource gather multiplier, starting resources, match length and win condition. Create two presets, Standard and PvP Blitz (3x gathering, a bigger starting stockpile, a 15 minute limit), and let the lobby host pick one. Apply the rules through the game state, not hard-coded checks.
```

**Desync debugging**

```
Add debugging tools for multiplayer: log every command with a tick number and a timestamp, compute a checksum of the game state every few seconds on each client, and warn in the log if a client's checksum differs from the host's. Explain how to use the logs to find a desync.
```

## Anytime prompts

**Explain (beginner mode)**

```
Explain the code you just wrote as if I am a beginner. Go file by file, say what each part does and why it is written that way, and mention one thing I could change to see how it behaves. Define any terms I might not know.
```

**Debug**

```
The game shows this error: [paste exact error]. Find the root cause instead of hiding the symptom. Explain what went wrong in plain language, show the fix, and tell me how to confirm it worked.
```

**Review before committing**

```
Review my changes since the last commit (git diff). Check for bugs, for anything that breaks the rules in CLAUDE.md (logic separate from visuals, commands, data-driven content), and for anything that would cause problems for multiplayer later. List the problems by importance and do not change any code yet.
```

**Write tests**

```
Write tests for [system name] covering normal cases, edge cases and failures. Keep them independent of the scene tree. Run them and report the result.
```

**Refactor**

```
Refactor [file or system] to be easier to read and extend without changing its behavior. Show a plan first, keep the change small, and run the tests before and after.
```

**Performance**

```
The game slows down when there are about [N] units. Find the likely bottlenecks by reading the code (pathfinding, per-frame loops, node counts), rank them, and suggest fixes. Do not change anything until I choose one.
```

**Update CLAUDE.md**

```
Update CLAUDE.md with the decisions we made this session, new conventions, and anything a future session needs to know. Keep it short and replace outdated lines instead of adding to them.
```

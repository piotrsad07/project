---
name: "balance-check"
description: "Check the settlement game's economy from the numbers in /data: can food, materials and workers keep up? Use for 'is this balanced', 'why do they starve', or before adding a building or resource."
---

# Balance check

Read-only: work the numbers out, then suggest. Change nothing until the person approves.

## Read first (never use remembered numbers)
- Time: `data/game_clock.tres` and `data/seasons/*.tres` (day length, season length, growth per season).
- Need: `data/hunger.tres`, `food_value` in `data/resources/*.tres`, `data/start_settings.tres`, `data/population.tres`.
- Supply: `data/crops`, `data/bushes`, `data/trees`, `data/deposits`, and each building's `production`, `worker_slots` and `cost` in `data/buildings`.
- A value missing from a .tres is the default in its Def script.

## Work out
1. Food one settler needs per game day, per season and per year.
2. What one staffed food building gives per day in each season. Include walking and carrying as a stated estimate, because timers alone overstate output.
3. How many workers must work on food just to break even, and how much must be stored before winter.
4. For each production chain: whether input rate matches output rate, and where goods pile up or run out.
5. Build costs compared with how fast the materials arrive.

## Report
- One short table: item, needed per day, made per day, verdict.
- At most 3 problems, worst first, each with the file, field and suggested new number, and what the player would feel.
- Say which numbers are estimates. For a claim that matters, offer to confirm it with a headless test that runs the simulation.
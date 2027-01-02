# Every number you can tune

Made by `tests/list_numbers.gd`; do not edit by hand. In Godot, double-click the file
in FileSystem and change the field in the Inspector. `a > b` means open a, then b.

## data/autosave.tres

- `hour` = 6: The game hour of the morning save (6 = 06:00).
- `keep` = 3: How many autosaves are kept; a new one pushes out the oldest. 0 = no autosaving.

## data/blight.tres

- `chance_per_day` = 0.06: Chance each growing day that an outbreak starts (only while none is going on).
- `min_planted_tiles` = 8: Fewer planted tiles than this in the whole village are never struck.
- `first_year` = 2: The first year it can strike.
- `spread_chance` = 0.5: Chance for each neighbour of the same crop to catch it overnight.
- `cut_seconds` = 3.0: Seconds a farmer needs to cut out one sick tile.

## data/camps.tres

- `from_day` = 20: No camp before this day.
- `respawn_days` = 12: Days without a camp after one falls.
- `min_distance` = 40: Tiles between the camp and the village, at least.
- `size_min` = 4
- `size_max` = 10
- `per_burned` = 2: Extra bandits for every camp burnt before.
- `approach_tiles` = 9: A marching, armed settler this near starts the fight.
- `trail_days` = 2: Days the footprints of a raid lead towards a camp nobody has found.
- `trail_step` = 3: Tiles between two footprints.
- `chest_silver` = 60
- `chest_goods > spear` = 2
- `chest_goods > sword` = 1
- `chest_goods > shield` = 2
- `surrender_chance` = 0.25
- `leader_surrender_chance` = 0.3
- `leader_surrender_per_burned` = 0.2: Added for each camp burnt while this leader was in charge.
- `prisoner_food` = 1.0: Food value one prisoner eats a day.
- `talk_per_day` = 0.2: Added to willingness (1.0 = ready to join) for each day a guard talks to a fed prisoner.
- `escape_chance` = 0.3: Chance per day that an unguarded prisoner escapes.

## data/candles.tres

- `days_per_candle` = 2: Game days one candle lasts.

## data/caravans.tres

- `max_distance` = 3: How many world cells from home an outpost spot may lie.
- `workers_max` = 4
- `days_per_cell` = 1: Days of travel for each world cell of distance.
- `every_days` = 3: A loaded caravan sets off on every day that divides by this.
- `food_per_head_day` = 1.0
- `heal_per_day` = 5: Health an outpost worker wins back each day.
- `ambush_chance` = 0.2: Only while there is a bandit camp.
- `outpost_raid_chance` = 0.03: Chance per day that bandits attack an outpost itself.
- `ambushers_min` = 2
- `ambushers_max` = 4
- `traders_max` = 3
- `sell_share` = 0.9: The village pays this share of a good's silver value and asks the other.
- `buy_share` = 1.15
- `wanted_bonus` = 1.25: Paid on top for a good the village wants.
- `opinion_step` = 0.05: Prices get this much better (or worse) for each point of opinion.
- `silver_per_person` = 8: Silver the village can pay, for each of its people.
- `village_stock` = 20: How much of each good it sells the village has.
- `opinion_gap_days` = 3: A good deal raises their opinion at most once in this many days.
- `their_chance` = 0.25: Chance per day that a village sends a caravan to another.
- `their_most` = 2: How many of theirs may be on the road at once.
- `load_min` = 8
- `load_max` = 20
- `silver_per_head_carried` = 2
- `people_per_guard` = 8: One guard for this many people in the village, within the limits.
- `guards_min` = 2
- `guards_max` = 6
- `raiders_max` = 4
- `escort_from` = 15: From this day a family may ask for an escort, with this chance per day.
- `escort_chance` = 0.06
- `escort_wait_days` = 5: Days they wait before giving up.
- `escorts_max` = 4
- `escort_ambush_chance` = 0.5: Chance of an ambush on the way home.
- `escort_child_age` = 8: Age of the child they bring.

## data/chronicle.tres

- `cold_repeat_days` = 4: A new "homes went cold" line is written only after this many days since the last one.
- `max_entries` = 5000: The most lines the chronicle keeps.

## data/clothing.tres

- `wear_days` = 12: Days one set lasts (a year is 12 days).

## data/combat.tres

- `max_health` = 100
- `injured_below` = 60: Below this a settler is injured: slower at work and on foot.
- `injured_work_multiplier` = 0.75
- `injured_walk_multiplier` = 0.8
- `spared_adults` = 3: A village down to this many adults has them knocked out, never killed.
- `charge_multiplier` = 2.0: A rider's first hit does this many times the damage.
- `camp_reach_tiles` = 14: Camp guards fight whoever is this near their camp.
- `heal_per_day` = 10: Healed per game day, and the extra a healer's care (one remedy) adds.
- `healer_heal_per_day` = 20
- `bleed_chance` = 0.3
- `bleed_per_hour` = 3
- `bleed_stops_after_hours` = 0: Game hours until a wound closes by itself (0 = only a healer can stop it).
- `notice_tiles` = 3: An enemy this close (in tiles) makes a grown settler drop their work and fight.
- `fist_damage_min` = 2
- `fist_damage_max` = 5
- `fist_seconds` = 1.5
- `melee_hit_chance` = 0.65
- `ranged_hit_chance` = 0.5
- `max_fight_seconds` = 600.0: A simulated fight that runs this long (game seconds) ends with the enemies leaving.
- `ration_tiles` = 25: Sent farther than this from every store, a settler packs a meal.
- `lie_hours` = 12: Game hours a knocked-out settler lies before getting up alone.
- `morale_start` = 60: A settler's nerve at the start of a fight. At 0 they run home.
- `morale_ally_lost` = 20: Lost for each comrade who falls.
- `banner_morale` = 30: Added to everyone while the banner stands.
- `banner_fall` = 30: Lost by everyone when the banner bearer falls, on top of losing the banner's lift.
- `forecast_runs` = 50: Practice fights behind a battle forecast. A big fight stops early, once it has run the minimum and used up the time.
- `forecast_min_runs` = 10
- `forecast_budget_ms` = 2500
- `night_arrow_penalty` = 0.15: Taken off every shot's chance to hit after dark, on top of the weather's arrow_penalty.
- `wall_cover` = 0.2: Taken off a shot at a settler standing beside a palisade or gate, or beside a tree.
- `tree_cover` = 0.15
- `friend_tiles` = 2: A settler with a friend fighting this close hits this much more often.
- `friend_hit_bonus` = 0.1
- `friend_lost_morale` = 15: Nerve lost when a friend falls, on top of morale_ally_lost.
- `drill_xp` = 20.0: Practice every armed settler gets on a day of rest, in each fighting skill.
- `raid_notice_tiles` = 4: Raiders on a raid only turn on settlers this close; the rest of the time they go for the goods.
- `loot_seconds` = 4.0: Seconds a raider spends loading at the storehouse door.
- `wall_damage` = 10: Taken off a wall or gate by one raider's blow.
- `raid_flee_losses` = 0.5: With this share of them beaten, the rest of a raid flees.
- `max_raid_seconds` = 1200.0: A simulated raid stops here (the walk in from the map edge is long).
- `guard_training_rate` = 0.5: How fast a guard on duty learns fighting (1 = as fast as a job).
- `melee_hit_per_level` = 0.002
- `melee_damage_per_level` = 0.003
- `ranged_hit_per_level` = 0.003
- `hunting_hit_per_level` = 0.001
- `defence_per_level` = 0.002: Taken off the chance of being hit hand to hand.
- `strength_damage_per_level` = 0.003
- `agility_speed_per_level` = 0.002: Faster attacks.
- `xp_per_swing` = 2.0: Seconds of skill training for one swing or shot (and, for Defence, one attack taken).
- `xp_per_fight` = 20.0: Leadership training for every fight survived.
- `scar_chance` = 0.5: Chance that a settler who was badly hurt keeps a lasting injury.
- `injuries 0 > work_multiplier` = 1.0
- `injuries 0 > walk_multiplier` = 1.0
- `injuries 0 > damage_multiplier` = 1.0: Damage dealt hand to hand.
- `injuries 0 > aim_multiplier` = 1.0: Chance to hit with a bow or crossbow.
- `injuries 1 > work_multiplier` = 1.0
- `injuries 1 > walk_multiplier` = 0.85
- `injuries 1 > damage_multiplier` = 1.0: Damage dealt hand to hand.
- `injuries 1 > aim_multiplier` = 1.0: Chance to hit with a bow or crossbow.
- `injuries 2 > work_multiplier` = 0.9
- `injuries 2 > walk_multiplier` = 1.0
- `injuries 2 > damage_multiplier` = 0.8: Damage dealt hand to hand.
- `injuries 2 > aim_multiplier` = 1.0: Chance to hit with a bow or crossbow.
- `injuries 3 > work_multiplier` = 1.0
- `injuries 3 > walk_multiplier` = 1.0
- `injuries 3 > damage_multiplier` = 1.0: Damage dealt hand to hand.
- `injuries 3 > aim_multiplier` = 0.6: Chance to hit with a bow or crossbow.
- `formations 0 > spacing` = 1: Tiles from one settler to the next.
- `formations 0 > block_bonus` = 0.0: Extra chance to block, for those with a shield standing at their post.
- `formations 0 > arrow_cover` = 0.0: Taken off the chance that an arrow hits someone standing at their post.
- `formations 1 > spacing` = 1: Tiles from one settler to the next.
- `formations 1 > block_bonus` = 0.2: Extra chance to block, for those with a shield standing at their post.
- `formations 1 > arrow_cover` = 0.1: Taken off the chance that an arrow hits someone standing at their post.
- `formations 2 > spacing` = 2: Tiles from one settler to the next.
- `formations 2 > block_bonus` = 0.0: Extra chance to block, for those with a shield standing at their post.
- `formations 2 > arrow_cover` = 0.2: Taken off the chance that an arrow hits someone standing at their post.
- `test_armed` = 4: Debug raider key: this many unarmed grown settlers are handed the test weapon.
- `oath_hit` = 0.1: A settler fighting the foe they swore revenge on: added chance to hit, and damage multiplier.
- `oath_damage` = 1.2

## data/daily_routine.tres

- `work_start_hour` = 6
- `work_end_hour` = 20
- `sleep_hour` = 22
- `day_work_multiplier` = 1.4: Work speed boost that makes up for the shorter day (1.0 = none).
- `sleep_hunger_multiplier` = 0.5: Hunger lost while asleep, compared with awake (0.5 = half).
- `tavern_chance` = 0.4: Chance that an adult goes to a tavern in the evening (if one has a free seat).
- `long_start_earlier` = 1: A workplace's own hours (SetHoursCommand): how much longer or shorter the day is.
- `long_end_later` = 2
- `short_start_later` = 1
- `short_end_earlier` = 2
- `shift_hours` = 2: How far an early or late shift moves the whole day, bedtime too.

## data/default_map_settings.tres

- `map_seed` = 12345: Change this number to get a different map. Same number = same map.
- `width` = 64: Map size in tiles, left to right.
- `height` = 64: Map size in tiles, top to bottom.
- `tile_size` = 1.5: Size of one tile in metres.
- `world_cell` = (0, 0): Which cell of the world map this map is (0, 0 = the starting cell). The generator samples its noise at the cell's place in the world, so neighbouring cells continue each other.
- `forest_frequency` = 0.08: How big the forest clumps are. Smaller = larger, smoother forests.
- `forest_threshold` = 0.2: Noise must be above this for a forest. Higher = fewer forests (range about -1 to 1).
- `tree_density` = 0.6: Chance (0 to 1) that a forest tile actually gets a tree, so forests aren't solid.
- `stone_frequency` = 0.12: How big the stone patches are. Smaller = larger patches.
- `stone_threshold` = 0.45: Noise must be above this for stone. Higher = fewer, smaller patches.
- `clay_frequency` = 0.1: How big the clay patches are. Smaller = larger patches.
- `clay_threshold` = 0.55: Noise must be above this for clay (on grass). Higher = fewer, smaller patches.
- `sand_frequency` = 0.1: How big the sand patches are. Smaller = larger patches.
- `sand_threshold` = 0.55: Noise must be above this for sand (on grass). Higher = fewer, smaller patches.
- `deposit_frequency` = 0.15: How big the deposit patches are. Smaller = larger patches.
- `deposit_threshold` = 0.55: Noise must be above this for a deposit. Higher = fewer, smaller patches.
- `bush_density` = 0.01: Chance (0 to 1) that a grass tile near a forest starts a bush cluster.
- `bush_edge_distance` = 2: How far from a tree (in tiles) a bush cluster may start: the forest edge.
- `bush_cluster_radius` = 1: A cluster covers tiles up to this many tiles from where it started.
- `bush_fill_chance` = 0.6: Chance (0 to 1) that each grass tile inside a cluster gets a bush.
- `river_count` = 1: 1 = a river runs north to south east of the start, 0 = none. Crossed at fords and bridges.
- `river_offset` = 15: How far east of the middle of the start cell the river runs, in tiles.
- `river_meander` = 5.0: How far (in tiles) a river swings to each side.
- `river_wander` = 70.0: How far (in tiles) a river wanders off its line away from the start.
- `river_spacing` = 150: Tiles between the home river and the rivers far to its west and east.
- `tributary_count` = 4: Side streams that run into the home river.
- `ford_every` = 24: A shallow crossing starts every this many tiles along a river.
- `ford_width` = 2: How long each crossing is, in tiles.
- `ridge_count` = 1: 1 = a mountain ridge with a few passes runs west to east north of the start, 0 = none.
- `ridge_offset` = 22: How far north of the middle of the start cell the ridge runs, in tiles.
- `ridge_gap_every` = 24: A pass through the ridge starts every this many tiles.
- `ridge_gap_width` = 4: How wide each pass is, in tiles.
- `massif_frequency` = 0.07: How big the other mountain clumps are. Smaller = larger clumps.
- `massif_threshold` = 0.45: Noise must be above this for a mountain clump. Higher = fewer, smaller clumps; 1 = none.
- `massif_keep_clear` = 18: No mountain clump this close (in tiles) to the middle of the start cell.
- `ruin_density` = 0.001: Chance (0 to 1) that a grass tile holds a ruin.
- `hill_height` = 2.4: Height of the hills and depth of the dips, in metres (about). 0 = flat ground.
- `hill_frequency` = 0.03: How wide hills are. Smaller = wider, gentler hills.
- `hill_flat_radius` = 14: Flat ground this many tiles around the middle of the start cell.
- `hill_ramp` = 8: Over how many tiles the flat start rises into hills.
- `hill_slowdown` = 0.6: How much slopes slow walking: speed is divided by 1 + this x the tile's rise in metres.
- `lake_count` = 3: How many lakes the map tries to have (0 = none). A lake that finds no room is skipped.
- `lake_radius_min` = 3: Smallest lake radius, in tiles.
- `lake_radius_max` = 5: Largest lake radius, in tiles.
- `lake_shore_roughness` = 0.35: How ragged the shore is: 0 = round lakes, 0.5 = very uneven.
- `lake_keep_clear` = 10: No water this close (in tiles) to the middle of the map, so the starting pile and the first workers always have dry land.
- `start_min_open_tiles` = 200: Settlers at the middle of the start cell must be able to walk to at least this many tiles. If they can't, trees, bushes, stone and ruins there are cleared (0 = never).

## data/drought.tres

- `first_year` = 2: The first year it can happen.
- `chance` = 0.4: Chance that such a year's season is dry.
- `thirsty_growth` = 0.15: Growth speed of a thirsty tile.
- `water_reach` = 2: A tile is watered within this many tiles of water or of a filled ditch.

## data/feast.tres

- `meals_per_settler` = 1.5: Meals of food taken from the stores per settler (one meal fills an empty belly).
- `work_speed_bonus` = 0.15: Extra work speed afterwards (0.15 = 15% faster).
- `bonus_days` = 3: How many game days the extra work speed lasts.

## data/fire.tres

- `daily_chance_per_flame` = 0.025: Chance per game day that one open flame starts a fire (before season and weather).
- `grace_days` = 6: No fires at all in the first days of a game.
- `min_days_between` = 4: Days that must pass between two fires breaking out.
- `start_flames` = 0.2: Size of a new fire (1 = the whole building is ablaze).
- `growth_per_second` = 0.02: How much the flames grow each second.
- `seconds_to_destroy` = 40.0: Seconds a fully ablaze building lasts before it is destroyed.
- `spread_flames` = 0.6: A fire this big can jump to buildings nearby.
- `spread_gap` = 1: Most empty tiles a fire can jump (1 = leaving 2 empty tiles is safe).
- `spread_chance_per_second` = 0.03: Chance per second to set each building in reach alight.
- `max_fighters` = 8: Most settlers carrying water to one burning building.
- `bucket_power` = 0.06: How much one bucket takes off the flames.
- `fill_seconds` = 1.0: Seconds to fill a bucket.
- `throw_seconds` = 0.5: Seconds to throw it on the fire.
- `lake_reach` = 25: How far (tiles) from a fire settlers look for a lake to draw water from. Wells count at any distance.
- `salvage_ratio` = 0.5: Share of a warehouse's goods saved from the ashes.
- `water_warning_distance` = 12: The "Village needs" note warns when a building that burns is farther than this from water.
- `repair_seconds` = 60.0: Work seconds a mender needs to repair a wholly damaged building.

## data/free_time.tres

- `pastime_chance` = 0.5: Chance that a grown-up who did not go to the tavern gardens or does a pastime in the evening.
- `pastime_happiness` = 3: Happiness from a pastime (lasts HappinessDef.moment_hours, never stacks).
- `fishing_reach` = 12: Settlers fish for fun at water this many tiles away or closer.
- `garden_tends_needed` = 4: Evenings (or rest days) of tending a garden needs before it gives food.
- `garden_chance` = 0.5: Chance that someone with a garden that still needs tending goes to it.
- `garden_yield_amount` = 4
- `story_listeners` = 5
- `story_passion_chance` = 0.05: Chance that a child catches a passion from one story (at most once in a childhood).

## data/game_clock.tres

- `seconds_per_game_hour` = 10.0: Real seconds one game hour lasts at 1x speed (10 means a 24-hour day lasts 4 minutes).
- `hours_per_day` = 24: Hours in one day.
- `start_hour` = 6: The hour of day 1 the game starts at (6 = 06:00).
- `forward_speed` = 5.0: How fast the "+1h" button plays its hour while paused.
- `max_step_seconds` = 0.05: The longest slice of game time the simulation is run in at once, in seconds. Bigger game time is split into slices this long, so every speed gives the same result.
- `sunrise_hour` = 6.0: The hour the sun rises and sets on the clock's sundial (only a display, no game rule).
- `sunset_hour` = 20.0
- `night_speed_multiplier` = 3: With "Faster nights" on, the chosen speed is multiplied by this while everyone sleeps.

## data/game_rules.tres

- `refund_ratio` = 0.5: Share of a building's cost paid back when it is demolished (0.5 = half, rounded down).
- `move_cost_ratio` = 0.3: Share of a building's cost needed to move it (0.3 = 30%, rounded up).
- `move_time_ratio` = 0.5: Share of a building's build time needed to move it (0.5 = half).
- `undo_seconds` = 10.0: Real seconds the "Undo (Ctrl+Z)" button shows after placing something (0 = no undo).
- `part_load_after_hours` = 24.0: Goods short of a full load are fetched anyway after lying this many game hours unchanged.
- `passion_limit` = 3: Most skills one settler can have a passion for.
- `homeless_work_multiplier` = 1.0: Work speed of a settler with no home (0.8 = 20% slower). 1.0 = no penalty: being homeless lowers happiness instead.
- `night_work_multiplier` = 0.0: Work speed between sunset and sunrise. 0 = settlers sleep (1.0 here so tests stay exact).
- `tavern_drink_points` = 5: Happiness that drink gives (only with HappinessDef).
- `flood_reach` = 2: How close (tiles) to water a spring flood stops work.
- `merge_food_cost` = 40: How much of `merge_food` one merge costs.
- `stump_clear_seconds` = 4.0: Seconds of work to dig out a stump (clearing marked land; a tree is chopped first).
- `max_builders_per_site` = 6: The most builders the player can send to one site. A building type whose `max_builders` is higher keeps its own number.
- `production_limit_step` = 10: How much one press of − or + changes a "stop at" limit.
- `march_rank_width` = 10: Settlers in one row when a group marches somewhere.
- `offered_road_max_tiles` = 15: The longest road (tiles) that is offered.
- `offered_road_seconds` = 20.0: Real seconds the offer stays on screen.

## data/grove.tres

- `distance_min` = 12: The middle of the grove lies between these two distances from the middle of the map (tiles).
- `distance_max` = 18
- `peace_points` = 8: Happiness for every settler while the grove is at peace.
- `mature_points` = 12: Happiness once it has stood at peace for `mature_days`.
- `mature_days` = 12: Days at peace (not counting disturbed days) until the grove is old friends with the village.
- `extra_heal_every_days` = 4: Once mature, the sick get one extra day of healing every this many days (4 = 25% faster).
- `quiet_radius` = 3: A building, field or road this close (tiles) to a grove tree pauses the reward.
- `wood_multiplier` = 3.0: How many times the usual wood a grove tree gives.
- `felled_points` = -15: Happiness after a grove tree was felled, and for how many days.
- `felled_days` = 12

## data/guide.tres

- `steps 0 > needs_worker` = false
- `steps 1 > needs_worker` = false
- `steps 2 > needs_worker` = true
- `steps 3 > needs_worker` = true

## data/happiness.tres

- `base_score` = 50
- `work_multiplier_at_0` = 0.85: Work speed at happiness 0, 50 and 100. In between it changes smoothly.
- `work_multiplier_at_50` = 1.0
- `work_multiplier_at_100` = 1.15
- `unhappy_below` = 35: Below this a settler counts as unhappy.
- `happy_from` = 70: From this a settler counts as happy.
- `home_points` = 10
- `homeless_points` = -20
- `hungry_points` = -20
- `cold_points` = -15
- `ill_points` = -10
- `clothes_points` = 10: Wearing warm clothes. Having none costs nothing.
- `candle_points` = 5: A candle burning at home. Going without costs nothing.
- `meals_remembered` = 4: How many of the last meals are remembered.
- `one_food_points` = -5: Only one kind of food in the last meals (counted from the second meal on).
- `two_foods_points` = 5
- `three_foods_points` = 15
- `friend_points` = 5
- `rival_points` = -5
- `ambition_points` = 5: For good, once a settler's ambition has come true.
- `beauty_cap` = 10: Each point of beauty (gardens, statues) adds one, up to this.
- `bard_points` = 5
- `wish_points` = 10
- `feast_points` = 10
- `moment_hours` = 72.0: How long a granted wish or a feast is remembered, in game hours.
- `long_hours_points` = -5: A settler whose workplace keeps long or short hours.
- `short_hours_points` = 5

## data/heroes.tres

- `heroes 0 > is_advisor` = true: True: comes only once the Great Banner Hall stands, and walks there to work.
- `heroes 0 > stationed` = false: True: comes only while a finished barracks has no leader yet, and waits there. Else one of a kind.
- `heroes 0 > amount` = -0.15
- `heroes 0 > lead_radius` = 0: Leaders: settlers fighting within this many tiles get these (0 = not a leader).
- `heroes 0 > morale_bonus` = 0
- `heroes 0 > hit_bonus` = 0.0
- `heroes 0 > min_age` = 28
- `heroes 0 > max_age` = 45
- `heroes 1 > is_advisor` = true: True: comes only once the Great Banner Hall stands, and walks there to work.
- `heroes 1 > stationed` = false: True: comes only while a finished barracks has no leader yet, and waits there. Else one of a kind.
- `heroes 1 > amount` = 0.1
- `heroes 1 > lead_radius` = 0: Leaders: settlers fighting within this many tiles get these (0 = not a leader).
- `heroes 1 > morale_bonus` = 0
- `heroes 1 > hit_bonus` = 0.0
- `heroes 1 > min_age` = 28
- `heroes 1 > max_age` = 45
- `heroes 2 > is_advisor` = true: True: comes only once the Great Banner Hall stands, and walks there to work.
- `heroes 2 > stationed` = false: True: comes only while a finished barracks has no leader yet, and waits there. Else one of a kind.
- `heroes 2 > amount` = 0.2
- `heroes 2 > lead_radius` = 0: Leaders: settlers fighting within this many tiles get these (0 = not a leader).
- `heroes 2 > morale_bonus` = 0
- `heroes 2 > hit_bonus` = 0.0
- `heroes 2 > min_age` = 28
- `heroes 2 > max_age` = 45
- `heroes 3 > is_advisor` = false: True: comes only once the Great Banner Hall stands, and walks there to work.
- `heroes 3 > stationed` = true: True: comes only while a finished barracks has no leader yet, and waits there. Else one of a kind.
- `heroes 3 > amount` = 0.0
- `heroes 3 > lead_radius` = 6: Leaders: settlers fighting within this many tiles get these (0 = not a leader).
- `heroes 3 > morale_bonus` = 20
- `heroes 3 > hit_bonus` = 0.1
- `heroes 3 > min_age` = 28
- `heroes 3 > max_age` = 45
- `heroes 3 > skill_levels > defence` = 40
- `heroes 3 > skill_levels > leadership` = 60
- `heroes 3 > skill_levels > melee` = 40
- `arrival_chance_per_day` = 0.08: Chance per day that a hero turns up at a door, when one can. A year is 12 days.
- `wait_days` = 3: Game days they wait for an answer.
- `return_days` = 12: After a hero is gone, this many days before another of the same kind.

## data/hunger.tres

- `max_hunger` = 100.0: The value a full worker starts with.
- `loss_per_game_hour` = 5.0: Hunger lost per GAME hour (does not drop while paused).
- `eat_below` = 30.0: Below this a worker goes to eat after its current small task.
- `eat_time_seconds` = 3.0: How long one meal takes, in real seconds at 1x.
- `hungry_work_multiplier` = 0.5: Work speed while hungry (hunger below eat_below).
- `hunger_per_food_value` = 25.0: Hunger restored per unit of food = ResourceDef.food_value * this.
- `max_units_per_meal` = 4: A worker eats at most this many units in one meal.

## data/illness.tres

- `daily_chance` = 0.04: Chance per day that a warm, fed settler with a home falls ill.
- `cold_chance_multiplier` = 2.5: The chance is multiplied by these while the settler is cold, hungry with no food, or homeless.
- `hungry_chance_multiplier` = 2.0
- `homeless_chance_multiplier` = 1.5
- `first_day` = 4: Nobody falls ill before this game day.
- `max_ill_share` = 0.5: At most this share of the village is ill at once (always at least one settler).
- `ill_days` = 4: Days an illness lasts without care.
- `days_healed_with_care` = 2: Days of illness one day of care takes away.
- `grave_after_days` = 2: Days without care after which the illness is grave.
- `grave_death_chance` = 0.2: Chance per day that a gravely ill adult dies.
- `min_adults` = 0: Nobody dies of illness while the village has this many adults or fewer.
- `ill_work_multiplier` = 0.7: Work and walking speed while ill, and while gravely ill.
- `ill_walk_multiplier` = 0.85
- `grave_work_multiplier` = 0.4
- `grave_walk_multiplier` = 0.7
- `remedy_per_patient` = 1
- `patients_per_healer` = 4: How many settlers one healer can care for in a day.

## data/journey.tres

- `chance_per_day` = 0.01: Chance each day, for each young single settler, to ask to leave.
- `min_age` = 16
- `max_age` = 22
- `min_settlers` = 8: The village needs this many settlers before anyone asks to leave.
- `min_years` = 2: Years away.
- `max_years` = 4
- `days_per_year` = 12
- `ask_days` = 2: Game days the question waits; with no answer they stay.
- `stay_penalty` = -5: Happiness lost (for a few days) when asked to stay.
- `skill_levels` = 20: What they may bring home: skill levels, silver, or a partner (needs a house with two free beds).
- `silver` = 20

## data/legacy.tres

- `place_spacing` = 4: No new name closer than this to an old one.
- `renowns 0 > needed` = 150
- `renowns 1 > needed` = 80
- `renowns 2 > needed` = 60
- `renowns 3 > needed` = 100
- `renowns 4 > needed` = 120
- `renowns 5 > needed` = 150
- `renowns 6 > needed` = 50
- `renowns 7 > needed` = 50
- `renown_switch` = 1.25: A new renown replaces the old one only when this many times stronger.
- `renown_points` = 3: Happiness while the village is known for something.
- `contest_luck` = 10: Random levels added to each contestant, so the best doesn't always win.
- `winner_points` = 8
- `contest_points` = 4
- `contest_hours` = 72.0: Game hours the good mood lasts.
- `frames_kept` = 48: Pictures kept (one a day); the oldest are dropped.

## data/letter_catalog.tres

- `first_day` = 3: The first game day a letter can arrive.
- `min_days_between` = 4: Days between answering one letter and the next one arriving (picked between these two).
- `max_days_between` = 6
- `earliest_hour` = 9: Letters only arrive from this hour of the day ...
- `latest_hour` = 19: ... up to (not including) this hour.
- `letters_kept` = 50: How many answered letters are kept to read again.

## data/life.tres

- `spoil_per_day` = 0.05: Share of each stored food that rots per day (rounded down per store).
- `cat_spoil_multiplier` = 0.7: Rot is multiplied by this with a cat. Cold stores have their own: BuildingDef.food_rot_multiplier.
- `food_per_salt` = 3
- `animals_at_start` = 8: Wild animals on a new map, and the most there can be.
- `animal_cap` = 14
- `animal_breed_chance` = 0.5: Chance per day that the animals have one young (needs at least two).
- `pet_chance` = 0.25: Chance per day that a stray cat (food stored) or dog (a hunter's lodge) moves in, and the most of each.
- `pet_cap` = 2
- `dog_hunt_bonus` = 1: Extra meat per hunt with a dog.
- `apprentice_below_age` = 22: Settlers younger than this learn faster beside a skilled one.
- `teacher_level_gap` = 3: How many levels better the teacher must be, how close (tiles) and the learning speed-up.
- `teacher_reach` = 5
- `apprentice_xp_multiplier` = 1.5
- `wish_every_days` = 3: Days between personal wishes, and what settlers can wish for.
- `wish_goods > berries` = 10
- `wish_goods > bread` = 8
- `wish_goods > fish` = 8
- `old_age` = 50: Settlers this old may die (0 = never), with this chance each day.
- `old_age_death_chance` = 0.05
- `masterwork_level` = 10: A settler this good at a job may make a named masterwork, with this chance each day.
- `masterwork_chance` = 0.05
- `elder_age` = 40: From this age a settler is an elder: no heavy work (see ProfessionDef.heavy_work) (0 = never).
- `elder_reach` = 5: Grown-ups this close (tiles) to an elder work faster, by this much. Elders don't add up.
- `elder_help_multiplier` = 1.15
- `bath_fuel_amount` = 1
- `bath_every_days` = 3
- `bath_chance` = 0.6
- `bath_happiness` = 5
- `bath_ill_multiplier` = 0.6: Chance of falling ill is multiplied by this while freshly bathed (bath_every_days).
- `watch_guard_radius` = 16: While someone keeps watch: wolves are driven off this far (tiles) from the watchtower, and the chance of a fire is multiplied by this.
- `watch_fire_multiplier` = 0.5
- `watch_happiness` = 2
- `lamp_reach` = 5: Homes this close (tiles) to a burning lamp are cheerier.
- `lamp_happiness` = 3
- `dog_friend_happiness` = 5: The dog picks one settler, who is happier for it.
- `fear_days` = 12: Days until a fright has healed, and what it costs meanwhile.
- `fear_happiness` = -5
- `debt_happiness` = 5: A life owed to a healer: the happiness of gratitude, and the days of illness taken off the healer when the debt is repaid.
- `debt_ill_days` = 2

## data/market.tres

- `every_days` = 3: A merchant comes on every day that divides by this (3 = days 3, 6, 9...).
- `arrive_hour` = 6: The merchant arrives at this hour and leaves at `leave_hour`.
- `leave_hour` = 20
- `sell_share` = 0.75: The merchant pays this share of a good's silver value...
- `buy_share` = 1.25: ...and charges this share of it.
- `stranger_sell_share` = 0.6: Before the village has a name the merchant pays and charges these shares instead...
- `stranger_buy_share` = 1.4
- `known_after_trades` = 3: ...until it has traded on this many market days, or is known for something it makes.
- `haggle_chance` = 0.5: Chance that haggling works; a try moves the price by between these two shares.
- `haggle_step_min` = 0.05
- `haggle_step_max` = 0.1
- `haggle_fails` = 2: The merchant stops after this many failures in a day; prices can't get better than this.
- `haggle_best` = 0.25
- `visitor_silver` = 60: The silver the merchant brings on each visit.
- `visitor_goods > wood` = 40
- `visitor_goods > stone` = 40
- `visitor_goods > plank` = 30
- `visitor_goods > cut_stone` = 20
- `visitor_goods > brick` = 20
- `visitor_goods > glass` = 10
- `visitor_goods > coal` = 20
- `visitor_goods > bread` = 20
- `visitor_goods > herbs` = 10
- `visitor_goods > wool` = 10
- `visitor_goods > cloth` = 6
- `visitor_goods > tools` = 4
- `visitor_goods > honey` = 10
- `visitor_goods > candles` = 6
- `visitor_goods > salt` = 20
- `food_reserve_days` = 3.0: Food is never sold below this many days of meals for the whole village.
- `keep_step` = 10: How much one press of − or + changes a "keep at least" amount.

## data/master.tres

- `chance_per_season` = 0.3: Chance when a season starts (at most one master a year).
- `first_year` = 2: No master before this year.
- `stay_days` = 3
- `xp_multiplier` = 1.5: Experience speed in the taught skill, for everyone, while the master stays.
- `food_value_per_day` = 5.0: Food the master eats from the stores each day, in food value (bread = 3).
- `ask_days` = 2: Game days the question waits; with no answer the master moves on.

## data/message_log.tres

- `capacity` = 200

## data/nature.tres

- `hunted_too_many` = 10.0: Animals taken lately that make the herds leave.
- `hunted_forgotten_per_day` = 1.5: How much of that is forgotten each day.
- `herds_away_days` = 3
- `autumn_leaving_share` = 0.3: Share of the game that moves off on the first day of autumn.
- `fallow_days` = 3: Days an old field lies untouched before trees take it.
- `seed_reach` = 2: A tree must stand within this many tiles.
- `saplings_per_day` = 2
- `fortune_lost` = 0.2
- `trader_delay_days` = 3
- `plague_first_year` = 3
- `plague_chance` = 0.06: Chance per season, from that year, that a plague starts.
- `plague_step_days` = 3: Days between one village and the next.
- `plague_death_share` = 0.3
- `plague_gate_days` = 6: Days it waits at your gates.
- `plague_entry_chance` = 0.35: Chance per such day that a traveller brings it in.
- `plague_days` = 6: Days it stays once inside.
- `plague_illness_multiplier` = 4.0
- `plague_death_multiplier` = 2.0
- `fates 0 > loot > wood` = 30
- `fates 0 > loot > stone` = 15
- `fates 0 > loot > tools` = 2
- `fates 1 > loot > stone` = 30
- `fates 1 > loot > tools` = 3
- `fates 2 > loot > food` = 25
- `fates 2 > loot > cloth` = 6
- `fates 2 > loot > tools` = 1
- `fates 3 > loot > plank` = 12
- `fates 3 > loot > herbs` = 6
- `fates 3 > loot > food` = 10
- `ruin_after_days` = 12: Days a burnt building waits to be rebuilt before it is only a ruin.
- `own_ruin_share` = 0.5: Share of the building's cost still lying in your own ruin.
- `resettle_after_days` = 12: Days a dead village stands empty before others may move in.
- `resettle_chance` = 0.25: Chance per season after that.
- `party_max` = 3
- `search_hours` = 4: Hours to search a ruin on your own land, before the walk.
- `scout_days_per_cell` = 1: Days a scouting party is away for each cell of distance from your land.
- `tiles_per_hour` = 10
- `food_per_head_day` = 2.0: Food value each member takes for every day away (at least one day).
- `risk_base` = 0.05: Chance something goes wrong: this, plus the next for each day away.
- `risk_per_day` = 0.05
- `risk_max` = 0.5
- `hurt_share` = 0.5: Of what goes wrong, how often someone comes back ill (else they find nothing).
- `hurt_days` = 3
- `village_loot_times` = 3: A dead village holds this many times a ruin's finds.

## data/path_wear.tres

- `stages 0 > threshold` = 0.0: How many footsteps a tile needs to reach this stage.
- `stages 0 > speed_multiplier` = 1.0: How much faster units walk on a tile at this stage than on plain grass (1.04 = 4% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `stages 1 > threshold` = 15.0: How many footsteps a tile needs to reach this stage.
- `stages 1 > speed_multiplier` = 1.04: How much faster units walk on a tile at this stage than on plain grass (1.04 = 4% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `stages 2 > threshold` = 40.0: How many footsteps a tile needs to reach this stage.
- `stages 2 > speed_multiplier` = 1.08: How much faster units walk on a tile at this stage than on plain grass (1.04 = 4% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `decay_per_second` = 0.02: How many footsteps every tile loses per second when nobody walks on it.

## data/population.tres

- `newcomer_chance_per_day` = 0.3: Chance per day that a stranger comes to the door, when a house has a free adult bed and food is enough.
- `stranger_wait_days` = 2: Game days a stranger waits for an answer before moving on.
- `days_to_know` = 3: Days a newcomer lives in the village before their traits show (0 = shown at once).
- `birth_chance_per_day` = 0.15: Chance per day that a couple (a man and a woman in the same house) with a free child bed has a baby.
- `meals_per_settler` = 3.0: Meals in the stockpile needed for each settler (counting the new one) before anyone arrives or is born.
- `days_per_year` = 12: Game days that make one year of age (12 days: a child grows up in 16 x 12 = 192 days).

## data/quality.tres

- `tiers 0 > days_multiplier` = 1.5: Days a tool or set of clothes lasts, times the plain one.
- `tiers 0 > price_multiplier` = 1.5: Silver value, times the plain one.
- `tiers 0 > work_multiplier` = 1.05: Work speed with a tool of this quality.
- `tiers 0 > combat_multiplier` = 1.1: Damage (weapons) or block chance (shields) in a fight.
- `tiers 1 > days_multiplier` = 2.0: Days a tool or set of clothes lasts, times the plain one.
- `tiers 1 > price_multiplier` = 2.0: Silver value, times the plain one.
- `tiers 1 > work_multiplier` = 1.1: Work speed with a tool of this quality.
- `tiers 1 > combat_multiplier` = 1.2: Damage (weapons) or block chance (shields) in a fight.
- `tiers 2 > days_multiplier` = 3.0: Days a tool or set of clothes lasts, times the plain one.
- `tiers 2 > price_multiplier` = 4.0: Silver value, times the plain one.
- `tiers 2 > work_multiplier` = 1.2: Work speed with a tool of this quality.
- `tiers 2 > combat_multiplier` = 1.35: Damage (weapons) or block chance (shields) in a fight.

## data/quarrel.tres

- `every_days` = 6: Days from one quarrel to the next at the earliest.
- `pair_days` = 12: Days before the same two bring a quarrel again.
- `wait_days` = 2: Days they wait for an answer.
- `winner_points` = 5
- `winner_days` = 3
- `loser_points` = -8
- `loser_days` = 6
- `closeness_after` = -5.0: Their closeness after a judgement: just short of a feud.

## data/quit_save.tres

- `hour` = 6: The game hour of the morning save (6 = 06:00).
- `keep` = 3: How many autosaves are kept; a new one pushes out the oldest. 0 = no autosaving.

## data/raid_story.tres

- `mark_days` = 12: Days until a scorched patch or a grave cross has faded away.
- `song_days` = 4: Days the song of a beaten raid cheers the village.
- `song_points` = 5
- `price_per_raider` = 40: Bandits ask this much silver for each raider.
- `price_growth` = 0.5: Each time they are paid they ask this much more (0.5 = +50%).
- `ransom` = 80
- `captive_days` = 8: A captive nobody pays for comes home after this many days.
- `return_health` = 40: A captive comes home with this much health.
- `trophy_points` = 2
- `trophy_max_points` = 6

## data/raids.tres

- `from_day` = 20: No raid before this day.
- `gap_days` = 6: At least this many days between two raids (a season is 3 days).
- `chance` = 0.06: Chance per day for a rich village (0 = no raids).
- `min_wealth` = 150: Silver worth of goods and coin: below the first nobody comes, the second counts as rich.
- `rich_wealth` = 600
- `min_adults` = 5: No raid on a village with fewer grown-ups than this.
- `size_min` = 3: The raid is not sized to the village's defences.
- `size_max` = 5
- `warning_hours` = 4: Game hours between the sighting and the raiders reaching the map.
- `guard_watch_hours` = 4: Added when a guard is standing at a watchtower.
- `watch_hours` = 4: Added to it when a watchtower stands.
- `loot_per_raider` = 30: Silver worth one raider carries off.
- `pen_raid_chance` = 0.5: How often a raid on a village with animals sends every second raider to a pen.

## data/region.tres

- `village_count` = 4
- `min_distance` = 2: How many world cells away a neighbour may be.
- `max_distance` = 3
- `people_min` = 10
- `people_max` = 30
- `step_days` = 3: The villages move on every this many days (a season).
- `shortage_chance` = 0.25
- `shortage_steps` = 2: How many steps a shortage lasts.
- `news_kept` = 100
- `shortage_price` = 1.6: Traders pay and charge this much more for a good a village has run short of.
- `rival_chance` = 0.15: Chance per season that a neighbour starts making one of `rival_goods` (good id -> building).
- `rival_price` = 0.6: Traders then pay only this share for that good.
- `help_chance` = 0.35: Chance per season that a neighbour writes asking for goods.
- `help_amount` = 15
- `aid_bread` = 20: Food a friendly neighbour sends a starving or burnt-out village, and planks after a fire.
- `aid_planks` = 20
- `aid_wait_days` = 6: Days before help can come again.
- `opinion_min` = -6
- `opinion_max` = 3
- `raid_opinion` = -3: At or below this a village sends raiders, and at or below the lower one it is at war.
- `war_opinion` = -5
- `help_opinion` = 1: Sending what a village asked for.
- `trade_opinion` = 1: A deal with the market merchant counts for the village they go to next, once per market day.
- `trade_min_silver` = 30
- `closed_road_opinion` = -1: Every `step_days` the road stays closed to travellers (not during a plague).
- `caravan_raid_opinion` = -2: For part 3 (raiding a village's caravan).
- `beaten_raid_opinion` = 1: Driving its raiders off with nothing.
- `peace_opinion` = -1: Where paying for peace leaves things, and what it costs in silver.
- `match_gift` = 20: Silver sent when asking a neighbour for a match.
- `match_days` = 3: Days until the partner arrives.
- `match_opinion_needed` = 1: The opinion a neighbour needs before they will send one (1 = friendly).
- `match_opinion` = 1: What the wedding adds to their opinion.
- `peace_price_hostile` = 100
- `peace_price_war` = 200
- `price_per_village` = 0.03: Each village that likes you betters the merchant's prices by this share; disliking worsens them.
- `hostile_raid_chance` = 0.15: Chance per day that a hostile village sends raiders (sizes and gap as in data/raids.tres).
- `war_raid_chance` = 0.4
- `war_raid_gap_days` = 3
- `war_raid_size_min` = 5
- `war_raid_size_max` = 7
- `theft_from_day` = 12
- `theft_chance` = 0.08: Chance per night for a fairly rich village with nobody to guard it (0 = no thieves).
- `theft_min_wealth` = 150: Silver worth of goods and coin: below the first nobody bothers, the second counts as rich.
- `theft_rich_wealth` = 600
- `theft_guard_per_adult` = 0.04: Each adult makes a theft this much less likely, down to this share; so does a watchtower.
- `theft_min_guard` = 0.3
- `theft_watchtower` = 0.4
- `theft_guards` = 0.5: Night theft is this much as likely while a guard watches or patrols.
- `theft_share` = 0.2: The share of a pile of goods (and of the silver) that goes.
- `trader_count` = 3
- `trader_min_silver` = 10: A trader stops for this much silver even if you have no spare goods they want.
- `traveller_chance` = 0.35: Chance per day that somebody walks across the map.
- `from_neighbour_chance` = 0.35: Chance that a welcomed stranger came from a neighbour (and may one day go home).
- `leave_happiness` = 35: Below this happiness a day counts as miserable.
- `leave_days` = 8: Miserable days in a row before a settler leaves.
- `leave_from_day` = 12: Nobody leaves before this day.
- `dream_leave_chance` = 0.2: Chance per day that someone whose dream is to leave goes, once it is ready.
- `hamlet_from_day` = 13
- `hamlet_chance` = 0.3: Chance per season, from that day, that the family arrives.
- `claim_radius` = 6
- `claim_keep_clear` = 20: The claim is at least this far from the middle of the start cell, in tiles.
- `raid_chance` = 0.25: Chance per season that bandits rob a neighbour.
- `raid_delay_days` = 6: Days a trader stays away from a robbed road.

## data/resource_catalog.tres

- `resources 21 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 21 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 21 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 21 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 21 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 21 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 21 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 21 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 21 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 21 > silver_value` = 12.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 21 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 21 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 21 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 21 > damage_min` = 0
- `resources 21 > damage_max` = 0
- `resources 21 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 21 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 21 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 21 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 21 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 22 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 22 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 22 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 22 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 22 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 22 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 22 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 22 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 22 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 22 > silver_value` = 16.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 22 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 22 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 22 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 22 > damage_min` = 0
- `resources 22 > damage_max` = 0
- `resources 22 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 22 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 22 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 22 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 22 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 23 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 23 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 23 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 23 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 23 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 23 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 23 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 23 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 23 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 23 > silver_value` = 32.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 23 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 23 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 23 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 23 > damage_min` = 0
- `resources 23 > damage_max` = 0
- `resources 23 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 23 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 23 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 23 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 23 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 30 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 30 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 30 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 30 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 30 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 30 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 30 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 30 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 30 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 30 > silver_value` = 15.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 30 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 30 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 30 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 30 > damage_min` = 0
- `resources 30 > damage_max` = 0
- `resources 30 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 30 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 30 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 30 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 30 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 31 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 31 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 31 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 31 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 31 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 31 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 31 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 31 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 31 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 31 > silver_value` = 20.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 31 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 31 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 31 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 31 > damage_min` = 0
- `resources 31 > damage_max` = 0
- `resources 31 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 31 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 31 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 31 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 31 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 32 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 32 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 32 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 32 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 32 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 32 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 32 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 32 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 32 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 32 > silver_value` = 40.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 32 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 32 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 32 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 32 > damage_min` = 0
- `resources 32 > damage_max` = 0
- `resources 32 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 32 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 32 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 32 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 32 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 45 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 45 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 45 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 45 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 45 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 45 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 45 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 45 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 45 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 45 > silver_value` = 9.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 45 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 45 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 45 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 45 > damage_min` = 8
- `resources 45 > damage_max` = 13
- `resources 45 > attack_seconds` = 1.6: Seconds of game time between two attacks.
- `resources 45 > reach` = 2: Tiles a melee weapon reaches (diagonals count as one).
- `resources 45 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 45 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 45 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 46 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 46 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 46 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 46 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 46 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 46 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 46 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 46 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 46 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 46 > silver_value` = 12.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 46 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 46 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 46 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 46 > damage_min` = 8
- `resources 46 > damage_max` = 13
- `resources 46 > attack_seconds` = 1.6: Seconds of game time between two attacks.
- `resources 46 > reach` = 2: Tiles a melee weapon reaches (diagonals count as one).
- `resources 46 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 46 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 46 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 47 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 47 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 47 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 47 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 47 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 47 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 47 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 47 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 47 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 47 > silver_value` = 24.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 47 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 47 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 47 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 47 > damage_min` = 8
- `resources 47 > damage_max` = 13
- `resources 47 > attack_seconds` = 1.6: Seconds of game time between two attacks.
- `resources 47 > reach` = 2: Tiles a melee weapon reaches (diagonals count as one).
- `resources 47 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 47 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 47 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 49 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 49 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 49 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 49 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 49 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 49 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 49 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 49 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 49 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 49 > silver_value` = 7.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 49 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 49 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 49 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 49 > damage_min` = 6
- `resources 49 > damage_max` = 10
- `resources 49 > attack_seconds` = 1.0: Seconds of game time between two attacks.
- `resources 49 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 49 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 49 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 49 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 50 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 50 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 50 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 50 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 50 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 50 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 50 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 50 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 50 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 50 > silver_value` = 10.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 50 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 50 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 50 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 50 > damage_min` = 6
- `resources 50 > damage_max` = 10
- `resources 50 > attack_seconds` = 1.0: Seconds of game time between two attacks.
- `resources 50 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 50 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 50 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 50 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 51 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 51 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 51 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 51 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 51 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 51 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 51 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 51 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 51 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 51 > silver_value` = 20.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 51 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 51 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 51 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 51 > damage_min` = 6
- `resources 51 > damage_max` = 10
- `resources 51 > attack_seconds` = 1.0: Seconds of game time between two attacks.
- `resources 51 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 51 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 51 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 51 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 53 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 53 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 53 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 53 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 53 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 53 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 53 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 53 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 53 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 53 > silver_value` = 21.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 53 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 53 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 53 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 53 > damage_min` = 10
- `resources 53 > damage_max` = 16
- `resources 53 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 53 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 53 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 53 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 53 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 54 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 54 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 54 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 54 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 54 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 54 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 54 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 54 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 54 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 54 > silver_value` = 28.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 54 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 54 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 54 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 54 > damage_min` = 10
- `resources 54 > damage_max` = 16
- `resources 54 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 54 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 54 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 54 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 54 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 55 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 55 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 55 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 55 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 55 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 55 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 55 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 55 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 55 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 55 > silver_value` = 56.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 55 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 55 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 55 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 55 > damage_min` = 10
- `resources 55 > damage_max` = 16
- `resources 55 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 55 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 55 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 55 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 55 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 57 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 57 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 57 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 57 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 57 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 57 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 57 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 57 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 57 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 57 > silver_value` = 33.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 57 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 57 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 57 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 57 > damage_min` = 18
- `resources 57 > damage_max` = 28
- `resources 57 > attack_seconds` = 2.6: Seconds of game time between two attacks.
- `resources 57 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 57 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 57 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 57 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 58 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 58 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 58 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 58 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 58 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 58 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 58 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 58 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 58 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 58 > silver_value` = 44.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 58 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 58 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 58 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 58 > damage_min` = 18
- `resources 58 > damage_max` = 28
- `resources 58 > attack_seconds` = 2.6: Seconds of game time between two attacks.
- `resources 58 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 58 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 58 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 58 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 59 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 59 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 59 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 59 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 59 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 59 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 59 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 59 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 59 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 59 > silver_value` = 88.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 59 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 59 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 59 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 59 > damage_min` = 18
- `resources 59 > damage_max` = 28
- `resources 59 > attack_seconds` = 2.6: Seconds of game time between two attacks.
- `resources 59 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 59 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 59 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 59 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 61 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 61 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 61 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 61 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 61 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 61 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 61 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 61 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 61 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 61 > silver_value` = 21.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 61 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 61 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 61 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 61 > damage_min` = 15
- `resources 61 > damage_max` = 24
- `resources 61 > attack_seconds` = 2.4: Seconds of game time between two attacks.
- `resources 61 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 61 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 61 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 61 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 62 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 62 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 62 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 62 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 62 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 62 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 62 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 62 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 62 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 62 > silver_value` = 28.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 62 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 62 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 62 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 62 > damage_min` = 15
- `resources 62 > damage_max` = 24
- `resources 62 > attack_seconds` = 2.4: Seconds of game time between two attacks.
- `resources 62 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 62 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 62 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 62 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 63 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 63 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 63 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 63 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 63 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 63 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 63 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 63 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 63 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 63 > silver_value` = 56.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 63 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 63 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 63 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 63 > damage_min` = 15
- `resources 63 > damage_max` = 24
- `resources 63 > attack_seconds` = 2.4: Seconds of game time between two attacks.
- `resources 63 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 63 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 63 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 63 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 65 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 65 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 65 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 65 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 65 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 65 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 65 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 65 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 65 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 65 > silver_value` = 15.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 65 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 65 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 65 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 65 > damage_min` = 12
- `resources 65 > damage_max` = 18
- `resources 65 > attack_seconds` = 1.9: Seconds of game time between two attacks.
- `resources 65 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 65 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 65 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 65 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 66 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 66 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 66 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 66 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 66 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 66 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 66 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 66 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 66 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 66 > silver_value` = 20.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 66 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 66 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 66 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 66 > damage_min` = 12
- `resources 66 > damage_max` = 18
- `resources 66 > attack_seconds` = 1.9: Seconds of game time between two attacks.
- `resources 66 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 66 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 66 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 66 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 67 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 67 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 67 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 67 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 67 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 67 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 67 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 67 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 67 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 67 > silver_value` = 40.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 67 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 67 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 67 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 67 > damage_min` = 12
- `resources 67 > damage_max` = 18
- `resources 67 > attack_seconds` = 1.9: Seconds of game time between two attacks.
- `resources 67 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 67 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 67 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 67 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 69 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 69 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 69 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 69 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 69 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 69 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 69 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 69 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 69 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 69 > silver_value` = 12.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 69 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 69 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 69 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 69 > damage_min` = 8
- `resources 69 > damage_max` = 14
- `resources 69 > attack_seconds` = 2.5: Seconds of game time between two attacks.
- `resources 69 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 69 > shot_range` = 8: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 69 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 69 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 70 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 70 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 70 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 70 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 70 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 70 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 70 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 70 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 70 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 70 > silver_value` = 16.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 70 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 70 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 70 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 70 > damage_min` = 8
- `resources 70 > damage_max` = 14
- `resources 70 > attack_seconds` = 2.5: Seconds of game time between two attacks.
- `resources 70 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 70 > shot_range` = 8: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 70 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 70 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 71 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 71 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 71 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 71 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 71 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 71 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 71 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 71 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 71 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 71 > silver_value` = 32.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 71 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 71 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 71 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 71 > damage_min` = 8
- `resources 71 > damage_max` = 14
- `resources 71 > attack_seconds` = 2.5: Seconds of game time between two attacks.
- `resources 71 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 71 > shot_range` = 8: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 71 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 71 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 73 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 73 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 73 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 73 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 73 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 73 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 73 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 73 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 73 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 73 > silver_value` = 24.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 73 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 73 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 73 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 73 > damage_min` = 14
- `resources 73 > damage_max` = 24
- `resources 73 > attack_seconds` = 4.0: Seconds of game time between two attacks.
- `resources 73 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 73 > shot_range` = 7: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 73 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 73 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 74 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 74 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 74 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 74 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 74 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 74 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 74 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 74 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 74 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 74 > silver_value` = 32.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 74 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 74 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 74 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 74 > damage_min` = 14
- `resources 74 > damage_max` = 24
- `resources 74 > attack_seconds` = 4.0: Seconds of game time between two attacks.
- `resources 74 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 74 > shot_range` = 7: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 74 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 74 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 75 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 75 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 75 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 75 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 75 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 75 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 75 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 75 > two_handed` = true: A weapon that needs both hands: no shield with it.
- `resources 75 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 75 > silver_value` = 64.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 75 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 75 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 75 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 75 > damage_min` = 14
- `resources 75 > damage_max` = 24
- `resources 75 > attack_seconds` = 4.0: Seconds of game time between two attacks.
- `resources 75 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 75 > shot_range` = 7: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 75 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 75 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 77 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 77 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 77 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 77 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 77 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 77 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 77 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 77 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 77 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 77 > silver_value` = 15.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 77 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 77 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 77 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 77 > damage_min` = 0
- `resources 77 > damage_max` = 0
- `resources 77 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 77 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 77 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 77 > block_chance` = 0.25: Shields: chance to stop an attack.
- `resources 77 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 78 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 78 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 78 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 78 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 78 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 78 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 78 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 78 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 78 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 78 > silver_value` = 20.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 78 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 78 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 78 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 78 > damage_min` = 0
- `resources 78 > damage_max` = 0
- `resources 78 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 78 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 78 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 78 > block_chance` = 0.25: Shields: chance to stop an attack.
- `resources 78 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 79 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 79 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 79 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 79 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 79 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 79 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 79 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 79 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 79 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 79 > silver_value` = 40.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 79 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 79 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 79 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 79 > damage_min` = 0
- `resources 79 > damage_max` = 0
- `resources 79 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 79 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 79 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 79 > block_chance` = 0.25: Shields: chance to stop an attack.
- `resources 79 > damage_reduction` = 0.0: Armour: share of every hit it takes away.
- `resources 83 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 83 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 83 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 83 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 83 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 83 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 83 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 83 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 83 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 83 > silver_value` = 21.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 83 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 83 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 83 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 83 > damage_min` = 0
- `resources 83 > damage_max` = 0
- `resources 83 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 83 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 83 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 83 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 83 > damage_reduction` = 0.25: Armour: share of every hit it takes away.
- `resources 84 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 84 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 84 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 84 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 84 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 84 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 84 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 84 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 84 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 84 > silver_value` = 28.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 84 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 84 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 84 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 84 > damage_min` = 0
- `resources 84 > damage_max` = 0
- `resources 84 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 84 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 84 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 84 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 84 > damage_reduction` = 0.25: Armour: share of every hit it takes away.
- `resources 85 > food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `resources 85 > eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `resources 85 > adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `resources 85 > heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `resources 85 > can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `resources 85 > has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `resources 85 > pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `resources 85 > two_handed` = false: A weapon that needs both hands: no shield with it.
- `resources 85 > quiver_size` = 20: How many of those a settler carries at most.
- `resources 85 > silver_value` = 56.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `resources 85 > keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `resources 85 > trade_lot` = 1: How many units one press of − or + offers or asks for.
- `resources 85 > reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `resources 85 > damage_min` = 0
- `resources 85 > damage_max` = 0
- `resources 85 > attack_seconds` = 1.5: Seconds of game time between two attacks.
- `resources 85 > reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `resources 85 > shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `resources 85 > block_chance` = 0.0: Shields: chance to stop an attack.
- `resources 85 > damage_reduction` = 0.25: Armour: share of every hit it takes away.

## data/rivalry.tres

- `chance_per_day` = 0.1: Chance each day that one new pair of craft rivals forms in the village.
- `skill_gap` = 10: Their levels in the trade's skill differ by at most this much.
- `work_multiplier` = 1.05: Work speed of both while both work in the trade.
- `boil_chance_per_day` = 0.03: Chance each day that the rivalry boils over into a feud.
- `length_days` = 12: After this many days without a feud it ends in respect (12 days = a year).

## data/road_word.tres

- `limit` = 5
- `welcome_points` = 1: Points for welcoming someone.
- `refusal_points` = 1: Points lost for turning someone away, or letting them give up waiting.
- `fade_days` = 6: Every this many days without news the score moves one step back to zero.
- `chance_per_point` = 0.04: Each point changes the daily chance of a stranger by this share.
- `good_from` = 3: From this score on a stranger may bring one extra passion.
- `bad_from` = -3: From this score down a stranger may bring one passion fewer.
- `passion_chance` = 0.15

## data/social.tres

- `friend_score` = 10.0: Closeness at which two settlers count as friends.
- `rival_score` = -10.0: Closeness at which two settlers count as rivals (a negative number).
- `max_score` = 30.0: Closeness never goes further than this, in either direction.
- `chemistry_min` = -1.0: Every pair rolls a chemistry between these two once. It is added to their closeness each day.
- `chemistry_max` = 1.5
- `daily_jitter` = 1.0: Random good or bad day: up to this much is added or taken away on top of the chemistry.
- `friend_work_multiplier` = 1.1: Work speed of a settler who has a friend at the same workplace.
- `rival_work_multiplier` = 0.9: Work speed of a settler who has a rival at the same workplace (they argue).
- `tavern_affinity` = 1.0: Closeness gained with everyone already sitting in the tavern you walk into.
- `feast_affinity` = 1.5: Closeness every pair at a harvest feast gains.

## data/soil.tres

- `max_tiredness` = 3: The most steps of tiredness a tile can have.
- `tired_from` = 2: From this many steps the tile is tired, so the next harvest of that crop is smaller.
- `tired_penalty` = 1: Units a tired tile gives less.
- `min_yield` = 1: The least a harvest gives, however tired the tile is.
- `rest_day_recovery` = 1: Steps a resting tile loses for each day of a growing season.
- `winter_recovery` = 1: Steps every tile loses when winter begins.
- `manure_recovery` = 2: Steps of tiredness one load of it takes off.

## data/speaker.tres

- `min_adults` = 6: Grown-ups the village needs before it picks a speaker.
- `work_speed > hard_worker` = 0.03
- `work_speed > strong` = 0.02
- `work_speed > lazy` = -0.02
- `move_speed > early_riser` = 0.03
- `hunger_drain > glutton` = 0.03
- `happiness > cheerful` = 3
- `happiness > glutton` = 3
- `happiness > lazy` = 3

## data/start_settings.tres

- `starting_amounts > wood` = 160
- `starting_amounts > stone` = 50
- `starting_amounts > food` = 50
- `starting_workers` = 4: Workers the game starts with. They have no home and stand at the starting pile, so the first buildings (a house, a storehouse) can be built at all.
- `standing_houses` = 0: Finished houses near the pile. Homeless settlers move in.
- `broken_houses` = 0: Broken houses: building sites with part of their materials already there.
- `broken_share` = 0.5: The share of a broken house's materials that is already there (0.5 = half price to repair).
- `ruins` = 0: Ruins near the start that can be searched for goods.

## data/ties.tres

- `godparent_passion_chance` = 0.25: Chance that a newborn picks up one of the godparent's passions.
- `birth_home_points` = 3: Happiness for living in the house where one was born.
- `house_memory_size` = 40: The most people one house remembers.
- `heirloom_work_bonus` = 0.05: How much faster the owner works at the heirloom's skill (0.05 = 5%).
- `heirloom_lost_points` = -8: Happiness (negative) when the heirloom burns with the house.
- `wedding_hours_early` = 2: Work ends this many hours early on the day of a wedding.
- `wedding_points` = 5
- `wedding_affinity` = 1.5: Closeness every pair of guests gains (the feast gives the same).

## data/tools.tres

- `work_days` = 4: Days in a tool job that one tool lasts (a year is 12 days).
- `worn_work_multiplier` = 0.6: Work speed with a worn-out tool (0.6 = 40% slower).

## data/trait_catalog.tres

- `custom_chance` = 0.4

## data/village_needs.tres

- `low_food_meals` = 4.0: Below this many meals in the storehouses the note says food is running low.
- `green_hold_hours` = 6.0: How many game hours a green "finished" line stays.
- `max_lines` = 3: The most lines the note shows.
- `dismiss_hours` = 24.0: Game hours a need stays hidden after the player right-clicks it away (fires can't be).
- `recompute_seconds` = 0.5: Real seconds between two checks of the settlement.
- `slow_after_hours` = 24.0: Game hours a workshop or site must wait for a good, while somebody makes it, before the maker is named as too slow or short of workers.
- `chart_samples_per_day` = 4: How often a game day the year chart notes food, wood and people.
- `chart_days` = 12: How many game days the year chart goes back.

## data/visitors.tres

- `guest_chance` = 0.5: Chance each day that travellers stay (there must be a finished inn).
- `guest_food_value` = 2.0: Food value one guest eats.
- `guest_silver` = 3: Silver one guest pays.
- `food_kept_per_settler` = 4.0: Food value per settler that visitors never touch.
- `players_chance` = 0.06
- `players_min_settlers` = 6
- `players_gap_days` = 10: Days before players come again.
- `players_food_value` = 8.0: Food value they eat.
- `players_points` = 6
- `players_stage_points` = 4: Extra points when the village has a bard's stage.
- `players_hours` = 72.0
- `piece_chance` = 0.35: Chance on a market day that the merchant has a piece.
- `piece_silver` = 15
- `pieces_needed` = 3
- `cache_min_distance` = 12: How far (tiles) from the middle of the map the cache is.
- `cache_max_distance` = 30
- `cache_loot > plank` = 15
- `cache_loot > tools` = 3
- `cache_loot > cloth` = 8
- `cache_silver` = 40
- `road_row_offset` = 9: Rows below the middle of the map it runs along.
- `road_end_gap` = 6: It ends this many tiles short of the middle.
- `road_guests` = 2: Extra inn guests and merchant silver once it is whole again.
- `road_silver` = 30
- `clothes_points` = 3: Happiness from dyed warm clothes, and from a painted door.
- `door_points` = 3

## data/warmth.tres

- `cold_work_multiplier` = 0.7: Work speed of a settler who is cold (their house has no fuel, or they have no home).
- `clothed_cold_work_multiplier` = 0.85: Work speed of a cold settler who wears warm clothes.
- `cold_walk_multiplier` = 0.85: Walking speed of a cold settler.

## data/weather_catalog.tres

- `calm_days` = 4: No severe weather up to and including this day.

## data/wilds.tres

- `hard_winter_percent` = 35: Chance (percent) that a year's winter is hard, and the first year it can be.
- `first_hard_year` = 2
- `hard_heat_multiplier` = 1.5: Houses burn this many times more fuel in a hard winter.
- `wolf_chance` = 0.2: Chance per winter day that wolves come to a pen.
- `hard_wolf_multiplier` = 2.0
- `dog_wolf_multiplier` = 0.5: Chance is multiplied by this when a dog lives in the village.
- `guard_radius` = 8: A watchtower this close (tiles) to a pen drives the wolves off.
- `wolves_leave` = 0: Wolves never take a herd below this, so it can breed again.
- `thin_ice_chance` = 0.15: Chance per winter day and staffed fisher's hut that the ice cracks and the fish in it are lost.
- `hunt_max_animals` = 6: Wild animals taken at most, and how many are always left to breed.
- `hunt_leave` = 3
- `meat_per_animal` = 3
- `drift_chance` = 0.6: Chance per game hour that an animal steps towards them, and how far it can sense them.
- `drift_reach` = 10
- `arrivals_per_day` = 1

## data/work_priorities.tres

- `levels` = 3: The highest number a priority can have.
- `build` = 2
- `haul` = 2
- `clear` = 3
- `kept_free` = 2: Grown settlers "Fill all workplaces" leaves without a job, to haul and build, while no builder's workshop has a worker.

## data/world_events.tres

- `wrong_chance` = 0.25: Chance that a rumour is wrong. Nothing tells the player which.
- `trader_rumour_chance` = 0.7: Chance that a trader, a passing traveller or a welcomed stranger has something to tell.
- `traveller_rumour_chance` = 0.25
- `stranger_rumour_chance` = 0.6
- `rumour_days` = 12: Only news this fresh is still talked about, in days.
- `wedding_chance` = 0.06: Chance per day of a wedding between two neighbours.
- `war_from_day` = 9
- `war_chance` = 0.04: Chance per day that two neighbours go to war.
- `war_min_days` = 6
- `war_max_days` = 12
- `peace_days` = 9: Days of peace before the next war can start.
- `spread_chance` = 0.05: Chance per day that a third village is drawn in.
- `grown_days` = 9: A war this old counts as grown (so does one with a third village).
- `step_in_chance` = 0.6: Chance that the lord steps in once a war has grown.
- `war_price` = 1.5
- `price_min` = 0.5: All price changes on a good, multiplied together, stay between these.
- `price_max` = 2.0
- `refugee_factor` = 2.0: Strangers come this many times as often during a war (the extra ones are refugees).
- `keep_days_min` = 2: How many days from the lord's keep the village can be (fixed by the map seed).
- `keep_days_max` = 6
- `lord_from_day` = 15
- `lord_min_days` = 24: A lord rules at least this many days, then may be replaced any day.
- `new_lord_chance` = 0.04
- `law_chance` = 0.05: Chance per day of a new law, at least law_gap_days after the last one.
- `law_gap_days` = 9
- `levy_food` = 1.5: Food value per settler the wartime levy takes.
- `chronicle_lines` = 5
- `deaths_worth_a_line` = 3: This many deaths in a year make your village worth a line.

## data/ambitions/close_friends.tres

- `goal` = 3
- `water_reach` = 3: HOME_BY_WATER: water this many tiles from any part of the house counts.
- `craft_level` = 30: MASTER_CRAFT: the skill level to reach.
- `friends_needed` = 2: CLOSE_FRIENDS: how many, and the closeness that makes a friend a close one.
- `friend_score` = 20.0
- `days_needed` = 12: SAVE_UP, MARRY_AWAY, GO_HOME: happy, fed days before the dream is ready.

## data/ambitions/go_home.tres

- `goal` = 6
- `water_reach` = 3: HOME_BY_WATER: water this many tiles from any part of the house counts.
- `craft_level` = 30: MASTER_CRAFT: the skill level to reach.
- `friends_needed` = 2: CLOSE_FRIENDS: how many, and the closeness that makes a friend a close one.
- `friend_score` = 20.0
- `days_needed` = 16: SAVE_UP, MARRY_AWAY, GO_HOME: happy, fed days before the dream is ready.

## data/ambitions/home_by_water.tres

- `goal` = 0
- `water_reach` = 3: HOME_BY_WATER: water this many tiles from any part of the house counts.
- `craft_level` = 30: MASTER_CRAFT: the skill level to reach.
- `friends_needed` = 2: CLOSE_FRIENDS: how many, and the closeness that makes a friend a close one.
- `friend_score` = 20.0
- `days_needed` = 12: SAVE_UP, MARRY_AWAY, GO_HOME: happy, fed days before the dream is ready.

## data/ambitions/marry_away.tres

- `goal` = 5
- `water_reach` = 3: HOME_BY_WATER: water this many tiles from any part of the house counts.
- `craft_level` = 30: MASTER_CRAFT: the skill level to reach.
- `friends_needed` = 2: CLOSE_FRIENDS: how many, and the closeness that makes a friend a close one.
- `friend_score` = 20.0
- `days_needed` = 12: SAVE_UP, MARRY_AWAY, GO_HOME: happy, fed days before the dream is ready.

## data/ambitions/master_craft.tres

- `goal` = 1
- `water_reach` = 3: HOME_BY_WATER: water this many tiles from any part of the house counts.
- `craft_level` = 30: MASTER_CRAFT: the skill level to reach.
- `friends_needed` = 2: CLOSE_FRIENDS: how many, and the closeness that makes a friend a close one.
- `friend_score` = 20.0
- `days_needed` = 12: SAVE_UP, MARRY_AWAY, GO_HOME: happy, fed days before the dream is ready.

## data/ambitions/own_family.tres

- `goal` = 2
- `water_reach` = 3: HOME_BY_WATER: water this many tiles from any part of the house counts.
- `craft_level` = 30: MASTER_CRAFT: the skill level to reach.
- `friends_needed` = 2: CLOSE_FRIENDS: how many, and the closeness that makes a friend a close one.
- `friend_score` = 20.0
- `days_needed` = 12: SAVE_UP, MARRY_AWAY, GO_HOME: happy, fed days before the dream is ready.

## data/ambitions/save_up.tres

- `goal` = 4
- `water_reach` = 3: HOME_BY_WATER: water this many tiles from any part of the house counts.
- `craft_level` = 30: MASTER_CRAFT: the skill level to reach.
- `friends_needed` = 2: CLOSE_FRIENDS: how many, and the closeness that makes a friend a close one.
- `friend_score` = 20.0
- `days_needed` = 16: SAVE_UP, MARRY_AWAY, GO_HOME: happy, fed days before the dream is ready.

## data/animals/chicken.tres

- `start_count` = 2: Animals a finished pen comes with, and the most it holds.
- `max_count` = 6
- `breed_chance` = 0.25: Chance per day that a fully fed herd of two or more has one young.
- `feed_per_day` = 1
- `starve_days` = 3: Days in a row without enough feed before one animal dies.
- `product_per_day` = 2.0
- `care_seconds` = 60.0: Seconds of herder work a day for the full product (less work gives less).
- `manure_per_day` = 0.2: Manure each fed animal leaves a day (needs no herder work).
- `mount_speed` = 0.0: How much faster a rider walks (0 = cannot be ridden).

## data/animals/cow.tres

- `start_count` = 2: Animals a finished pen comes with, and the most it holds.
- `max_count` = 4
- `breed_chance` = 0.25: Chance per day that a fully fed herd of two or more has one young.
- `feed_per_day` = 3
- `starve_days` = 3: Days in a row without enough feed before one animal dies.
- `product_per_day` = 4.0
- `care_seconds` = 60.0: Seconds of herder work a day for the full product (less work gives less).
- `manure_per_day` = 1.0: Manure each fed animal leaves a day (needs no herder work).
- `mount_speed` = 0.0: How much faster a rider walks (0 = cannot be ridden).

## data/animals/horse.tres

- `start_count` = 2: Animals a finished pen comes with, and the most it holds.
- `max_count` = 4
- `breed_chance` = 0.1: Chance per day that a fully fed herd of two or more has one young.
- `feed_per_day` = 2
- `starve_days` = 3: Days in a row without enough feed before one animal dies.
- `product_per_day` = 1.0
- `care_seconds` = 60.0: Seconds of herder work a day for the full product (less work gives less).
- `manure_per_day` = 0.0: Manure each fed animal leaves a day (needs no herder work).
- `mount_speed` = 1.6: How much faster a rider walks (0 = cannot be ridden).

## data/animals/sheep.tres

- `start_count` = 2: Animals a finished pen comes with, and the most it holds.
- `max_count` = 6
- `breed_chance` = 0.25: Chance per day that a fully fed herd of two or more has one young.
- `feed_per_day` = 2
- `starve_days` = 3: Days in a row without enough feed before one animal dies.
- `product_per_day` = 1.0
- `care_seconds` = 60.0: Seconds of herder work a day for the full product (less work gives less).
- `manure_per_day` = 0.5: Manure each fed animal leaves a day (needs no herder work).
- `mount_speed` = 0.0: How much faster a rider walks (0 = cannot be ridden).

## data/build_categories/clear_land.tres

- `kind` = 3: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/build_categories/defence.tres

- `kind` = 0: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/build_categories/demolish.tres

- `kind` = 2: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/build_categories/food.tres

- `kind` = 0: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/build_categories/housing.tres

- `kind` = 0: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/build_categories/layouts.tres

- `kind` = 5: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/build_categories/production.tres

- `kind` = 0: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/build_categories/roads.tres

- `kind` = 1: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/build_categories/storage.tres

- `kind` = 0: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/build_categories/upgrade.tres

- `kind` = 4: BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.

## data/buildings/apiary.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 25
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > extra_amounts > beeswax` = 1
- `production > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `field_help_radius` = 6: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.25: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.25: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > honey` = 20
- `storage > beeswax` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/bakery.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 20
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 10.0: Seconds per cycle (with one worker inside).
- `production > inputs > flour` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > flour` = 20
- `storage > bread` = 20
- `storage > apple` = 10
- `storage > honey` = 10
- `storage > mushrooms` = 10
- `storage > apple_pie` = 10
- `storage > honey_cake` = 10
- `storage > mushroom_pie` = 10
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/bard_stage.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = true: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/barracks.tres

- `footprint` = (3, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (1, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = true: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 2: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 30
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 4: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/bathhouse.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.5: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 4: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `cost > stone` = 20
- `build_time_seconds` = 18.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/brewery.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 20
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 15.0: Seconds per cycle (with one worker inside).
- `production > inputs > wheat` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wheat` = 20
- `storage > ale` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/brick_house.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.9: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > brick` = 20
- `cost > glass` = 10
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 4: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 3: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 4: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/brickworks.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 20
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 10.0: Seconds per cycle (with one worker inside).
- `production > inputs > clay` = 2
- `production > inputs > coal` = 1
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > clay` = 20
- `storage > coal` = 20
- `storage > brick` = 20
- `storage > charcoal` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/cellar.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 0.4: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 15
- `cost > stone` = 25
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/chandler.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.5: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 25
- `cost > stone` = 10
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `production > inputs > beeswax` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 2: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > beeswax` = 20
- `storage > candles` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/charcoal_kiln.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 10.0: Seconds per cycle (with one worker inside).
- `production > inputs > wood` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wood` = 20
- `storage > charcoal` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/chicken_coop.tres

- `footprint` = (3, 3): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (1, 3): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.3: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 20
- `build_time_seconds` = 12.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > manure` = 20
- `storage > wheat` = 30
- `storage > eggs` = 30
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/cold_cave.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.0: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 2: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 0.6: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 20
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/cow_pen.tres

- `footprint` = (3, 3): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (1, 3): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.3: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `build_time_seconds` = 12.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > manure` = 20
- `storage > wheat` = 30
- `storage > milk` = 30
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/dye_shed.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.3: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 25
- `cost > stone` = 5
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `production > inputs > berries` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 2: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > berries` = 20
- `storage > dye` = 10
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/farmhouse.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.4: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 10: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 24: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wheat` = 50
- `storage > turnip` = 50
- `storage > flax` = 50
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/fish_pond.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.2: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 20
- `cost > stone` = 10
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 2: How much it makes each cycle.
- `production > interval_seconds` = 20.0: Seconds per cycle (with one worker inside).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > fish` = 30
- `storage > clay` = 40
- `storage > sand` = 40
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/fisher_hut.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 3: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 2: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 25
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 3: How much it makes each cycle.
- `production > interval_seconds` = 15.0: Seconds per cycle (with one worker inside).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > fish` = 30
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/forager_hut.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.4: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 8: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 20: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > berries` = 20
- `storage > mushrooms` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/forester.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 8: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 20: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/garden.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.3: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 2: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 10
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/gate.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 2.2: Height of the placeholder box in metres.
- `model_shape` = 5: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = false: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = true: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 100: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 12
- `build_time_seconds` = 8.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/glassworks.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 20
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 10.0: Seconds per cycle (with one worker inside).
- `production > inputs > sand` = 2
- `production > inputs > coal` = 1
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > sand` = 20
- `storage > coal` = 20
- `storage > glass` = 20
- `storage > charcoal` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/graveyard.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.4: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = true: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 10
- `cost > stone` = 20
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/great_hall.tres

- `footprint` = (4, 4): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 4): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 5.0: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = true: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > plank` = 150
- `cost > cut_stone` = 120
- `cost > brick` = 100
- `cost > glass` = 60
- `build_time_seconds` = 300.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 6: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/healers_hut.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.4: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 8: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 20: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > herbs` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/house.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.4: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `build_time_seconds` = 10.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 2: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 1: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 6: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/hunter_lodge.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = true: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 3: How much it makes each cycle.
- `production > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 12: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 20: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > meat` = 30
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/ice_house.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.2: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 4: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 0.5: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 20
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/inn.tres

- `footprint` = (3, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (1, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.9: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 4: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 20
- `build_time_seconds` = 25.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/lamp_post.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 3: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = true: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 5
- `build_time_seconds` = 4.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/large_farmhouse.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > plank` = 30
- `cost > cut_stone` = 15
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 3: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 10: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 36: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wheat` = 100
- `storage > turnip` = 100
- `storage > flax` = 100
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/large_quarry.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > plank` = 30
- `cost > cut_stone` = 15
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 3: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 10: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 20: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > stone` = 80
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/large_sawmill.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 2.0: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > plank` = 30
- `cost > cut_stone` = 15
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 10.0: Seconds per cycle (with one worker inside).
- `production > inputs > wood` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 3: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wood` = 40
- `storage > plank` = 40
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/large_storehouse.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 2.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > plank` = 40
- `cost > cut_stone` = 20
- `cost > brick` = 20
- `build_time_seconds` = 40.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 3: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 3.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wood` = 400
- `storage > stone` = 200
- `storage > food` = 200
- `storage > berries` = 200
- `storage > wheat` = 200
- `storage > turnip` = 200
- `storage > apple` = 200
- `storage > herbs` = 200
- `storage > clay` = 200
- `storage > sand` = 200
- `storage > coal` = 200
- `storage > plank` = 200
- `storage > flour` = 200
- `storage > salt` = 200
- `storage > bread` = 200
- `storage > brick` = 200
- `storage > glass` = 200
- `storage > cut_stone` = 200
- `storage > charcoal` = 200
- `storage > fish` = 200
- `storage > tools` = 20
- `storage > spear` = 20
- `storage > dagger` = 20
- `storage > sword` = 20
- `storage > greatsword` = 20
- `storage > battle_axe` = 20
- `storage > mace` = 20
- `storage > bow` = 20
- `storage > crossbow` = 20
- `storage > shield` = 20
- `storage > padded_armour` = 20
- `storage > arrows` = 200
- `storage > bolts` = 200
- `storage > meat` = 200
- `storage > eggs` = 200
- `storage > milk` = 200
- `storage > wool` = 200
- `storage > cloth` = 200
- `storage > flax` = 200
- `storage > clothes` = 80
- `storage > honey` = 200
- `storage > ale` = 200
- `storage > mushrooms` = 200
- `storage > apple_pie` = 200
- `storage > mushroom_pie` = 200
- `storage > honey_cake` = 200
- `storage > beeswax` = 200
- `storage > manure` = 100
- `storage > dye` = 40
- `storage > candles` = 80
- `is_warehouse` = true: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/library.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 10
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 125: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/lockup.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.3: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 3: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `cost > stone` = 20
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/log_pile.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.3: Height of the placeholder box in metres.
- `model_shape` = 1: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = false: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = true: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/lumber_camp.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 2.0: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > plank` = 30
- `cost > cut_stone` = 15
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 3: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 10: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 20: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wood` = 150
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/meadow.tres

- `footprint` = (4, 4): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (1, 4): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.08: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 10
- `build_time_seconds` = 6.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 6: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 10: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/mill.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 20
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 10.0: Seconds per cycle (with one worker inside).
- `production > inputs > wheat` = 1
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wheat` = 20
- `storage > flour` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/mine_shaft.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 60
- `cost > stone` = 20
- `build_time_seconds` = 30.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 4: How much it makes each cycle.
- `production > interval_seconds` = 12.0: Seconds per cycle (with one worker inside).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > coal` = 40
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/orchard.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.2: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 10: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 16: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > apple` = 40
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/palisade.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.8: Height of the placeholder box in metres.
- `model_shape` = 4: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = true: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 150: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 3
- `build_time_seconds` = 3.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/pile.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.5: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = true: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/pit.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.0: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = true: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 8: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 20: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > clay` = 40
- `storage > sand` = 40
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/quarry.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.4: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 8: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 20: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > stone` = 40
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/salt_pan.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.0: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 2: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `cost > stone` = 10
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 15.0: Seconds per cycle (with one worker inside).
- `production > inputs > wood` = 1
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wood` = 20
- `storage > salt` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/sawmill.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 10.0: Seconds per cycle (with one worker inside).
- `production > inputs > wood` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wood` = 20
- `storage > plank` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/scholars_hut.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 10
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 1.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/school.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 10
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/sheep_pen.tres

- `footprint` = (3, 3): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (1, 3): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.3: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `build_time_seconds` = 12.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > manure` = 20
- `storage > wheat` = 30
- `storage > wool` = 30
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/smithy.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.5: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `cost > stone` = 20
- `build_time_seconds` = 25.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `production > inputs > wood` = 1
- `production > inputs > stone` = 1
- `other_recipes 0 > amount` = 1: How much it makes each cycle.
- `other_recipes 0 > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `other_recipes 0 > inputs > wood` = 2
- `other_recipes 0 > inputs > stone` = 1
- `other_recipes 1 > amount` = 1: How much it makes each cycle.
- `other_recipes 1 > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `other_recipes 1 > inputs > wood` = 1
- `other_recipes 1 > inputs > stone` = 1
- `other_recipes 2 > amount` = 1: How much it makes each cycle.
- `other_recipes 2 > interval_seconds` = 45.0: Seconds per cycle (with one worker inside).
- `other_recipes 2 > inputs > wood` = 1
- `other_recipes 2 > inputs > stone` = 3
- `other_recipes 2 > inputs > coal` = 1
- `other_recipes 3 > amount` = 1: How much it makes each cycle.
- `other_recipes 3 > interval_seconds` = 60.0: Seconds per cycle (with one worker inside).
- `other_recipes 3 > inputs > wood` = 1
- `other_recipes 3 > inputs > stone` = 5
- `other_recipes 3 > inputs > coal` = 2
- `other_recipes 4 > amount` = 1: How much it makes each cycle.
- `other_recipes 4 > interval_seconds` = 45.0: Seconds per cycle (with one worker inside).
- `other_recipes 4 > inputs > wood` = 2
- `other_recipes 4 > inputs > stone` = 3
- `other_recipes 4 > inputs > coal` = 1
- `other_recipes 5 > amount` = 1: How much it makes each cycle.
- `other_recipes 5 > interval_seconds` = 40.0: Seconds per cycle (with one worker inside).
- `other_recipes 5 > inputs > wood` = 1
- `other_recipes 5 > inputs > stone` = 3
- `other_recipes 6 > amount` = 1: How much it makes each cycle.
- `other_recipes 6 > interval_seconds` = 40.0: Seconds per cycle (with one worker inside).
- `other_recipes 6 > inputs > wood` = 2
- `other_recipes 6 > inputs > wool` = 1
- `other_recipes 7 > amount` = 1: How much it makes each cycle.
- `other_recipes 7 > interval_seconds` = 60.0: Seconds per cycle (with one worker inside).
- `other_recipes 7 > inputs > plank` = 2
- `other_recipes 7 > inputs > stone` = 1
- `other_recipes 7 > inputs > wool` = 1
- `other_recipes 8 > amount` = 1: How much it makes each cycle.
- `other_recipes 8 > interval_seconds` = 40.0: Seconds per cycle (with one worker inside).
- `other_recipes 8 > inputs > plank` = 2
- `other_recipes 8 > inputs > wool` = 1
- `other_recipes 9 > amount` = 10: How much it makes each cycle.
- `other_recipes 9 > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `other_recipes 9 > inputs > wood` = 1
- `other_recipes 9 > inputs > stone` = 1
- `other_recipes 10 > amount` = 10: How much it makes each cycle.
- `other_recipes 10 > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `other_recipes 10 > inputs > plank` = 1
- `other_recipes 10 > inputs > stone` = 1
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 2: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wood` = 10
- `storage > stone` = 10
- `storage > tools` = 10
- `storage > plank` = 10
- `storage > wool` = 10
- `storage > flax` = 10
- `storage > coal` = 10
- `storage > charcoal` = 10
- `storage > spear` = 10
- `storage > dagger` = 10
- `storage > sword` = 10
- `storage > greatsword` = 10
- `storage > battle_axe` = 10
- `storage > mace` = 10
- `storage > bow` = 10
- `storage > crossbow` = 10
- `storage > shield` = 10
- `storage > arrows` = 40
- `storage > bolts` = 40
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/stable.tres

- `footprint` = (3, 3): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (1, 3): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.3: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wheat` = 30
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/stakes.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.5: Height of the placeholder box in metres.
- `model_shape` = 4: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = false: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = true: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 30: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 2
- `build_time_seconds` = 2.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/statue.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 2.5: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 8: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > stone` = 40
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/stonemason_yard.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 20
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 10.0: Seconds per cycle (with one worker inside).
- `production > inputs > stone` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > stone` = 20
- `storage > cut_stone` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/storehouse.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 2.2: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 80
- `cost > stone` = 40
- `build_time_seconds` = 30.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 3.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wood` = 200
- `storage > stone` = 100
- `storage > food` = 100
- `storage > berries` = 100
- `storage > wheat` = 100
- `storage > turnip` = 100
- `storage > apple` = 100
- `storage > herbs` = 100
- `storage > clay` = 100
- `storage > sand` = 100
- `storage > coal` = 100
- `storage > plank` = 100
- `storage > flour` = 100
- `storage > salt` = 100
- `storage > bread` = 100
- `storage > brick` = 100
- `storage > glass` = 100
- `storage > cut_stone` = 100
- `storage > charcoal` = 100
- `storage > fish` = 100
- `storage > tools` = 10
- `storage > spear` = 10
- `storage > dagger` = 10
- `storage > sword` = 10
- `storage > greatsword` = 10
- `storage > battle_axe` = 10
- `storage > mace` = 10
- `storage > bow` = 10
- `storage > crossbow` = 10
- `storage > shield` = 10
- `storage > padded_armour` = 10
- `storage > arrows` = 100
- `storage > bolts` = 100
- `storage > meat` = 100
- `storage > eggs` = 100
- `storage > milk` = 100
- `storage > wool` = 100
- `storage > cloth` = 100
- `storage > flax` = 100
- `storage > clothes` = 40
- `storage > honey` = 100
- `storage > ale` = 100
- `storage > mushrooms` = 100
- `storage > apple_pie` = 100
- `storage > mushroom_pie` = 100
- `storage > honey_cake` = 100
- `storage > beeswax` = 100
- `storage > manure` = 100
- `storage > dye` = 40
- `storage > candles` = 40
- `is_warehouse` = true: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/tailor.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.5: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `cost > stone` = 10
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 30.0: Seconds per cycle (with one worker inside).
- `production > inputs > cloth` = 2
- `other_recipes 0 > amount` = 1: How much it makes each cycle.
- `other_recipes 0 > interval_seconds` = 45.0: Seconds per cycle (with one worker inside).
- `other_recipes 0 > inputs > cloth` = 2
- `other_recipes 0 > inputs > wool` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 2: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > cloth` = 20
- `storage > clothes` = 10
- `storage > wool` = 10
- `storage > padded_armour` = 10
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/tavern.tres

- `footprint` = (3, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (1, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 10
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 8: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/timber_house.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = true: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > plank` = 20
- `cost > cut_stone` = 10
- `build_time_seconds` = 15.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 3: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 2: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 6: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/warning_bell.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 2.4: Height of the placeholder box in metres.
- `model_shape` = 3: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = true
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 15
- `cost > stone` = 5
- `build_time_seconds` = 8.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/watchtower.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 4.0: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = true: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = true: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `cost > stone` = 20
- `build_time_seconds` = 0.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/watermill.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 2.0: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 2: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > plank` = 10
- `cost > stone` = 20
- `build_time_seconds` = 25.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 6.0: Seconds per cycle (with one worker inside).
- `production > inputs > wheat` = 1
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wheat` = 20
- `storage > flour` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/weaver.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.5: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 30
- `cost > stone` = 10
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 20.0: Seconds per cycle (with one worker inside).
- `production > inputs > wool` = 2
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 2: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wool` = 20
- `storage > flax` = 20
- `storage > cloth` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/well.tres

- `footprint` = (1, 1): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 1): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 0.6: Height of the placeholder box in metres.
- `model_shape` = 2: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = false: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = true: A well: buckets are filled here.
- `cost > wood` = 10
- `cost > stone` = 10
- `build_time_seconds` = 8.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 0: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/windmill.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 3.0: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = true: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `cost > stone` = 30
- `cost > cloth` = 4
- `build_time_seconds` = 25.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `production > amount` = 1: How much it makes each cycle.
- `production > interval_seconds` = 8.0: Seconds per cycle (with one worker inside).
- `production > inputs > wheat` = 1
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 1: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wheat` = 20
- `storage > flour` = 20
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/woodcutter.tres

- `footprint` = (2, 2): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 2): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.6: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 40
- `build_time_seconds` = 20.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 8: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 20: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `storage > wood` = 75
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/buildings/workshop.tres

- `footprint` = (2, 3): How many tiles the building covers (x = across, y = down the map).
- `entrance_offset` = (0, 3): The entrance: the walkable tile just outside the door, relative to the top-left tile of the unrotated footprint. It must touch one edge of the footprint, e.g. (0, 2) for a 2x2 building with its door on the south side, left column. Turns with the building when it is rotated.
- `height` = 1.8: Height of the placeholder box in metres.
- `model_shape` = 0: Shape of the placeholder model: a box, or logs lying on the ground (log piles).
- `solid` = true: False for things units can walk over (a log pile on a stump). Buildings are solid.
- `warns_weather` = false: True for a watchtower: it warns of storms and floods a day ahead.
- `needs_water_within` = 0: It may only stand within this many tiles of water (0 = anywhere): the fisher's hut.
- `needs_mountain_within` = 0: It may only stand within this many tiles of a mountain (0 = anywhere): the cold cave.
- `ice_amount` = 0: Catch per cycle while the water is frozen (0 = the same as the rest of the year): ice fishing.
- `wind_driven` = false: Its work goes at the speed of the day's wind (WeatherDef.wind): the windmill.
- `upgrade_when_dug_out` = false: It can only be upgraded once no clay or sand is left in its work area: the pit, into a pond.
- `hunts` = false: Each production cycle takes one wild animal within `work_radius`: the hunter's lodge.
- `food_rot_multiplier` = 1.0: A cold store: all stored food rot is multiplied by this (1 = not one). Each kind counts once.
- `beauty` = 0: How much it adds to the village's beauty (gardens, statues).
- `has_bard` = false: True for the bard's stage: its bard lifts the village's mood.
- `is_graveyard` = false: True for a graveyard: the dead are buried and remembered here.
- `is_great_hall` = false: True for the Great Banner Hall, where advisors work.
- `guest_beds` = 0: Travellers it can put up for a night (the inn); they eat and pay, see VisitorsDef.
- `bath_seats` = 0: Settlers who can bathe here at once in the evening (0 = not a bathhouse).
- `is_lamp` = false: A street lamp: burns candles in the dark seasons and cheers the homes near it.
- `keeps_watch` = false: One settler stands the night watch here.
- `drag_line` = false: Placed by dragging a line, one piece per tile; no door once built (the palisade).
- `is_gate` = false: Settlers walk through, raiders can't (give it `solid` false).
- `wall_health` = 0: Raiders with no way in can hack it down; this much damage does it (0 = they can't).
- `trap_damage` = 0: Stakes: the first raider to step on the tile takes this much and uses them up (0 = no trap; give it `solid` false).
- `holds_prisoners` = 0: The warning bell: rings when raiders are sighted. Captured bandits this building can hold (the Lockup).
- `rings_alarm` = false
- `is_barracks` = false: Its workers are guards (see GuardSystem), and one Captain can be stationed here.
- `max_count` = 0: At most this many may stand in the village (0 = as many as you like).
- `burns` = true: Wooden enough to catch fire (stone and brick don't).
- `has_open_fire` = false: Has a hearth, oven or kiln that can start a fire (houses only in winter, workplaces only staffed).
- `gives_water` = false: A well: buckets are filled here.
- `cost > wood` = 50
- `cost > stone` = 20
- `build_time_seconds` = 25.0: Seconds to construct. Not used by the rules yet (buildings appear instantly).
- `teaching_rate` = 0.8: Experience a pupil gains each second (1.0 = as fast as real work).
- `child_teaching_multiplier` = 1.5: Children learn this many times faster than adults.
- `school_age` = 6: Youngest age a child comes to school by themself.
- `teaches_up_to` = 50: The school teaches no higher than this level.
- `open_skill_cap` = 0: A library: skills without a passion can reach this level while it stands (0 = none).
- `field_help_radius` = 0: Field tiles within this many tiles (from the middle of the footprint) grow faster while a worker is assigned here (the apiary). 0 = helps nothing.
- `field_growth_bonus` = 0.0: How much faster they grow: 0.25 = 25% faster. Several helpers don't add up.
- `field_fruit_bonus` = 0.0: How much more fruit a tree in reach gives: 0.25 = a quarter more.
- `grazing_capacity` = 0: A meadow: animals of pens in reach graze here instead of eating stored feed, outside the `rests_in` seasons. Animals it can feed each day (0 = not a meadow).
- `graze_radius` = 0: How far (in tiles, centre to centre) a pen may be.
- `worker_slots` = 2: How many workers can be assigned to work here (0 = nobody works here).
- `max_builders` = 3: How many workers may build a construction site of this building at once (builders from a Builder's workshop plus a hauler holding its BUILD job). Their work adds up.
- `carry_multiplier` = 1.0: How much more its assigned workers can carry, e.g. 3.0 = storehouse haulers with a cart.
- `haul_load` = 0: Haulers fetch this building's output in loads of this size (0 = the usual full load). The Blacksmith makes few tools, so they are fetched 2 at a time.
- `work_radius` = 0: How far from the building (tiles, from the middle of its footprint) its workers look for trees.
- `max_work_distance` = 0: How far (tiles, from the middle of its footprint) the player may move its work area. Every tile of a chosen work area must be within this distance. 0 = no custom area (needs no work radius).
- `max_field_distance` = 0: Farms only: how far (tiles, from the middle of its footprint) its fields may be. 0 = not a farm.
- `max_field_tiles` = 0: Farms only: the most field tiles this building may own.
- `research_per_second` = 0.0: Research points each worker inside adds per second to the active research (the Scholar's hut).
- `is_warehouse` = false: True for a warehouse: its stored goods are the player's resource total, building costs are paid from warehouses, and workers deliver goods to them. Producers' own storage doesn't count.
- `is_pile` = false: True for a pile of goods left on the ground (see GameRulesDef.pile_type). Goods can only be taken out of a pile, never delivered into it, and it can't be demolished.
- `adult_beds` = 0: Beds for adults (age at or above the unit's `adult_age`). A building with any bed is a house.
- `child_beds` = 0: Beds for children. Homeless settlers move in when the house is finished; nobody spawns.
- `heat_per_day` = 0: Warmth this house needs per day in a heating season (ResourceDef.heat_value; 3 = 3 wood or 1 charcoal). 0 = never needs fuel.
- `seats` = 0: Seats for settlers spending the evening here. A building with any seat is a tavern.

## data/bushes/berry_bush.tres

- `berries_per_harvest` = 4: How much one full bush gives.
- `pick_time_seconds` = 3.0: Seconds a forager needs to pick one bush.
- `regrow_game_hours` = 12.0: Game hours (see GameClockDef) an empty bush needs to become full again.
- `full_tile` = 6: The tile of a bush with berries (solid).
- `empty_tile` = 7: The tile of a picked bush (solid).

## data/bushes/mushrooms.tres

- `berries_per_harvest` = 3: How much one full bush gives.
- `pick_time_seconds` = 4.0: Seconds a forager needs to pick one bush.
- `regrow_game_hours` = 12.0: Game hours (see GameClockDef) an empty bush needs to become full again.
- `full_tile` = 6: The tile of a bush with berries (solid).
- `empty_tile` = 7: The tile of a picked bush (solid).

## data/charter/common_pot.tres

- `night_work_bonus` = 0.0: Added to the night work speed (longer days).
- `hunger_multiplier` = 0.8: Multiplies how fast settlers get hungry.
- `rest_every_days` = 0: Every this many days nobody works (0 = never).
- `settlers_per_fuel` = 4: One unit of fuel a day for every this many settlers (rounded up).

## data/charter/long_days.tres

- `night_work_bonus` = 0.5: Added to the night work speed (longer days).
- `hunger_multiplier` = 1.2: Multiplies how fast settlers get hungry.
- `rest_every_days` = 0: Every this many days nobody works (0 = never).
- `settlers_per_fuel` = 4: One unit of fuel a day for every this many settlers (rounded up).

## data/charter/rest_day.tres

- `night_work_bonus` = 0.0: Added to the night work speed (longer days).
- `hunger_multiplier` = 1.0: Multiplies how fast settlers get hungry.
- `rest_every_days` = 7: Every this many days nobody works (0 = never).
- `settlers_per_fuel` = 4: One unit of fuel a day for every this many settlers (rounded up).

## data/charter/thrift.tres

- `night_work_bonus` = 0.0: Added to the night work speed (longer days).
- `hunger_multiplier` = 0.8: Multiplies how fast settlers get hungry.
- `rest_every_days` = 0: Every this many days nobody works (0 = never).
- `settlers_per_fuel` = 4: One unit of fuel a day for every this many settlers (rounded up).

## data/crops/apple.tres

- `grow_game_hours` = 48.0: Game hours from planting to ripe, at growth multiplier 1.0.
- `yield_per_tile` = 8: Units of `yields` one ripe tile gives.
- `plant_time_seconds` = 6.0: Seconds a farmer needs to plant one tile.
- `harvest_time_seconds` = 4.0: Seconds a farmer needs to harvest one tile.
- `barren_seasons` = 2: How many of those seasons pass without fruit after planting.
- `bearing_seasons` = 10: How many seasons it then gives fruit before it dies.

## data/crops/flax.tres

- `grow_game_hours` = 60.0: Game hours from planting to ripe, at growth multiplier 1.0.
- `yield_per_tile` = 2: Units of `yields` one ripe tile gives.
- `plant_time_seconds` = 3.0: Seconds a farmer needs to plant one tile.
- `harvest_time_seconds` = 3.0: Seconds a farmer needs to harvest one tile.
- `barren_seasons` = 2: How many of those seasons pass without fruit after planting.
- `bearing_seasons` = 10: How many seasons it then gives fruit before it dies.

## data/crops/turnip.tres

- `grow_game_hours` = 54.0: Game hours from planting to ripe, at growth multiplier 1.0.
- `yield_per_tile` = 4: Units of `yields` one ripe tile gives.
- `plant_time_seconds` = 3.0: Seconds a farmer needs to plant one tile.
- `harvest_time_seconds` = 3.0: Seconds a farmer needs to harvest one tile.
- `barren_seasons` = 2: How many of those seasons pass without fruit after planting.
- `bearing_seasons` = 10: How many seasons it then gives fruit before it dies.

## data/crops/wheat.tres

- `grow_game_hours` = 48.0: Game hours from planting to ripe, at growth multiplier 1.0.
- `yield_per_tile` = 3: Units of `yields` one ripe tile gives.
- `plant_time_seconds` = 3.0: Seconds a farmer needs to plant one tile.
- `harvest_time_seconds` = 3.0: Seconds a farmer needs to harvest one tile.
- `barren_seasons` = 2: How many of those seasons pass without fruit after planting.
- `bearing_seasons` = 10: How many seasons it then gives fruit before it dies.

## data/customs/frugal_table.tres

- `changes 0 > amount` = -0.15: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).
- `changes 1 > amount` = -0.05: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/customs/hill_walkers.tres

- `changes 0 > amount` = 0.15: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).
- `changes 1 > amount` = 0.1: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/customs/perfectionists.tres

- `changes 0 > amount` = -0.15: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).
- `changes 1 > amount` = 0.25: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).
- `changes 2 > amount` = 0.25: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/deposits/clay.tres

- `amount` = 8: How much one deposit tile holds (a worker carries home at most its carry capacity).
- `mine_time_seconds` = 6.0: Seconds a worker needs to mine one tile.
- `depleted_tile` = 0: The tile left behind when the deposit is used up (walkable ground).
- `hidden_until_researched` = false: True = deeper deposit that stays hidden (not on the map, no shaft allowed) until a prospecting research reveals it. Surface stone is false. Research itself comes later.

## data/deposits/coal.tres

- `amount` = 200: How much one deposit tile holds (a worker carries home at most its carry capacity).
- `mine_time_seconds` = 12.0: Seconds a worker needs to mine one tile.
- `depleted_tile` = 0: The tile left behind when the deposit is used up (walkable ground).
- `hidden_until_researched` = true: True = deeper deposit that stays hidden (not on the map, no shaft allowed) until a prospecting research reveals it. Surface stone is false. Research itself comes later.

## data/deposits/sand.tres

- `amount` = 8: How much one deposit tile holds (a worker carries home at most its carry capacity).
- `mine_time_seconds` = 5.0: Seconds a worker needs to mine one tile.
- `depleted_tile` = 0: The tile left behind when the deposit is used up (walkable ground).
- `hidden_until_researched` = false: True = deeper deposit that stays hidden (not on the map, no shaft allowed) until a prospecting research reveals it. Surface stone is false. Research itself comes later.

## data/deposits/stone.tres

- `amount` = 8: How much one deposit tile holds (a worker carries home at most its carry capacity).
- `mine_time_seconds` = 8.0: Seconds a worker needs to mine one tile.
- `depleted_tile` = 0: The tile left behind when the deposit is used up (walkable ground).
- `hidden_until_researched` = false: True = deeper deposit that stays hidden (not on the map, no shaft allowed) until a prospecting research reveals it. Surface stone is false. Research itself comes later.

## data/difficulties/calm.tres

- `raid_chance` = 0.0: Times the daily chance of a raid. 0 = nobody ever raids.
- `extra_raiders` = 0: Raiders added to every raid.
- `hunger` = 0.8: Times how fast settlers get hungry.
- `starting_goods` = 1.25: Times the goods in the starting pile.

## data/difficulties/hard.tres

- `raid_chance` = 1.7: Times the daily chance of a raid. 0 = nobody ever raids.
- `extra_raiders` = 1: Raiders added to every raid.
- `hunger` = 1.2: Times how fast settlers get hungry.
- `starting_goods` = 0.75: Times the goods in the starting pile.

## data/difficulties/normal.tres

- `raid_chance` = 1.0: Times the daily chance of a raid. 0 = nobody ever raids.
- `extra_raiders` = 0: Raiders added to every raid.
- `hunger` = 1.0: Times how fast settlers get hungry.
- `starting_goods` = 1.0: Times the goods in the starting pile.

## data/dishes/apple_pie.tres

- `ingredient_amount` = 1
- `invent_level` = 5

## data/dishes/honey_cake.tres

- `ingredient_amount` = 1
- `invent_level` = 12

## data/dishes/mushroom_pie.tres

- `ingredient_amount` = 1
- `invent_level` = 8

## data/earned_names/builder.tres

- `deed` = 4
- `threshold` = 6: How much of the deed earns the name.

## data/earned_names/reaper.tres

- `deed` = 3
- `threshold` = 60: How much of the deed earns the name.

## data/earned_names/roadmaker.tres

- `deed` = 0
- `threshold` = 25: How much of the deed earns the name.

## data/earned_names/stonebreaker.tres

- `deed` = 2
- `threshold` = 200: How much of the deed earns the name.

## data/earned_names/woodsman.tres

- `deed` = 1
- `threshold` = 40: How much of the deed earns the name.

## data/enemies/bandit_leader.tres

- `health` = 120
- `ammo` = 0: Arrows or bolts carried.
- `melee` = 45
- `ranged` = 0
- `defence` = 30
- `move_speed` = 2.2

## data/enemies/raider.tres

- `health` = 70
- `ammo` = 0: Arrows or bolts carried.
- `melee` = 20
- `ranged` = 0
- `defence` = 10
- `move_speed` = 2.2

## data/enemies/raider_archer.tres

- `health` = 60
- `ammo` = 15: Arrows or bolts carried.
- `melee` = 0
- `ranged` = 20
- `defence` = 0
- `move_speed` = 2.2

## data/hud_banners/build.tres

- `enabled` = true: False = greyed out and cannot be pressed yet.

## data/hud_banners/chronicle.tres

- `enabled` = true: False = greyed out and cannot be pressed yet.

## data/hud_banners/happiness.tres

- `enabled` = true: False = greyed out and cannot be pressed yet.

## data/hud_banners/jobs.tres

- `enabled` = true: False = greyed out and cannot be pressed yet.

## data/hud_banners/military.tres

- `enabled` = false: False = greyed out and cannot be pressed yet.

## data/hud_banners/research.tres

- `enabled` = true: False = greyed out and cannot be pressed yet.

## data/hud_banners/stores.tres

- `enabled` = true: False = greyed out and cannot be pressed yet.

## data/hud_banners/trade.tres

- `enabled` = true: False = greyed out and cannot be pressed yet.

## data/letters/family_asks.tres

- `choices 0 > newcomers` = 2: Adults who join the village. The answer needs that many free adult beds.
- `choices 0 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 0 > effect_days` = 0: How many game days the effect lasts.
- `choices 1 > cost > bread` = 6
- `choices 1 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 1 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 1 > effect_days` = 0: How many game days the effect lasts.
- `choices 2 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 2 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 2 > effect_days` = 0: How many game days the effect lasts.

## data/letters/fence_quarrel.tres

- `choices 0 > cost > wood` = 8
- `choices 0 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 0 > effect_amount` = 0.1: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 0 > effect_days` = 3: How many game days the effect lasts.
- `choices 1 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 1 > effect_amount` = -0.1: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 1 > effect_days` = 3: How many game days the effect lasts.

## data/letters/hungry_traveller.tres

- `choices 0 > cost > bread` = 4
- `choices 0 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 0 > effect_amount` = 0.1: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 0 > effect_days` = 3: How many game days the effect lasts.
- `choices 1 > newcomers` = 1: Adults who join the village. The answer needs that many free adult beds.
- `choices 1 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 1 > effect_days` = 0: How many game days the effect lasts.
- `choices 2 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 2 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 2 > effect_days` = 0: How many game days the effect lasts.

## data/letters/neighbour_firewood.tres

- `choices 0 > cost > wood` = 15
- `choices 0 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 0 > effect_amount` = 0.1: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 0 > effect_days` = 3: How many game days the effect lasts.
- `choices 1 > cost > wood` = 15
- `choices 1 > reward > stone` = 8
- `choices 1 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 1 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 1 > effect_days` = 0: How many game days the effect lasts.
- `choices 2 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 2 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 2 > effect_days` = 0: How many game days the effect lasts.

## data/letters/old_mason.tres

- `choices 0 > cost > bread` = 5
- `choices 0 > reward > stone` = 20
- `choices 0 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 0 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 0 > effect_days` = 0: How many game days the effect lasts.
- `choices 1 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 1 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 1 > effect_days` = 0: How many game days the effect lasts.

## data/letters/peddlers_offer.tres

- `choices 0 > cost > wood` = 15
- `choices 0 > reward > stone` = 10
- `choices 0 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 0 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 0 > effect_days` = 0: How many game days the effect lasts.
- `choices 1 > cost > wood` = 20
- `choices 1 > reward > plank` = 8
- `choices 1 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 1 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 1 > effect_days` = 0: How many game days the effect lasts.
- `choices 2 > newcomers` = 0: Adults who join the village. The answer needs that many free adult beds.
- `choices 2 > effect_amount` = 0.0: 0.1 = 10% more, -0.1 = 10% less (for hunger_drain, less is better).
- `choices 2 > effect_days` = 0: How many game days the effect lasts.

## data/outposts/clay_pit.tres

- `per_worker_day` = 4.0
- `cost > wood` = 20
- `cost > plank` = 5

## data/outposts/coal_pit.tres

- `per_worker_day` = 3.0
- `cost > wood` = 30
- `cost > plank` = 10

## data/outposts/silver_mine.tres

- `per_worker_day` = 2.0
- `cost > wood` = 40
- `cost > plank` = 20

## data/outposts/stone_quarry.tres

- `per_worker_day` = 4.0
- `cost > wood` = 25
- `cost > plank` = 5

## data/passions/burning.tres

- `level_cap` = 150: The highest level reachable in a skill with this passion.
- `xp_multiplier` = 2.0: Experience speed: 2.0 = levels twice as fast.
- `roll_weight` = 1.0: How likely it is among the passions rolled for a new worker (higher = more common).

## data/passions/interested.tres

- `level_cap` = 125: The highest level reachable in a skill with this passion.
- `xp_multiplier` = 1.5: Experience speed: 2.0 = levels twice as fast.
- `roll_weight` = 3.0: How likely it is among the passions rolled for a new worker (higher = more common).

## data/passions/none.tres

- `level_cap` = 100: The highest level reachable in a skill with this passion.
- `xp_multiplier` = 1.0: Experience speed: 2.0 = levels twice as fast.
- `roll_weight` = 0.0: How likely it is among the passions rolled for a new worker (higher = more common).

## data/professions/baker.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 0: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/bard.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = true: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/beekeeper.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = true: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/blacksmith.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/brewer.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 0: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/brickmaker.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/builder.tres

- `work_speed` = 1.5: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = true: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 1: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = true: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/chandler.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/charcoal_burner.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/digger.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = true: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/farmer.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 0: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/fisher.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 0: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/forager.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 0: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/forester.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/glassmaker.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/guard.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = true: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/hauler.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = true: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = true: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 1: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/healer.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = true: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/herder.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = true: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 0: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/hunter.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 0: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/miller.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 0: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/miner.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = true: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/pupil.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = true: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 9: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/salter.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 0: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/sawyer.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = true: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/scholar.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = true: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/stonecutter.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = true: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/stonemason.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/tailor.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/weaver.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = false: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/professions/woodcutter.tres

- `work_speed` = 1.0: How fast workers of this profession do their timed work (1.0 = normal, 1.5 = builders).
- `needs_no_tool` = false: True for jobs without tools (hauler, scholar, bard): nothing wears out and no penalty.
- `heavy_work` = true: Heavy work: elders (LifeDef.elder_age) leave this job and can't take it again.
- `staffing_order` = 2: "Fill all workplaces" fills lower numbers first (food jobs 0, hauler and builder 1).
- `builds_for_village` = false: True for jobs that build for the village (builder): while one is staffed, "Fill all workplaces" keeps nobody free.

## data/ranks/hamlet.tres

- `min_settlers` = 0: Settlers living here (0 = not asked).
- `everyone_housed` = false: Every settler has a home.
- `min_meals` = 0: Meals in storehouses and piles (0 = not asked).
- `min_happiness` = 0: The village's average happiness (0 = not asked).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/ranks/town.tres

- `min_settlers` = 16: Settlers living here (0 = not asked).
- `everyone_housed` = false: Every settler has a home.
- `min_meals` = 0: Meals in storehouses and piles (0 = not asked).
- `min_happiness` = 60: The village's average happiness (0 = not asked).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/ranks/village.tres

- `min_settlers` = 8: Settlers living here (0 = not asked).
- `everyone_housed` = true: Every settler has a home.
- `min_meals` = 40: Meals in storehouses and piles (0 = not asked).
- `min_happiness` = 0: The village's average happiness (0 = not asked).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/baking.tres

- `points` = 200.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/brick_building.tres

- `points` = 400.0: Research points needed (one scholar at normal speed makes 1 a second).
- `cost > brick` = 10
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/brickmaking.tres

- `points` = 240.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/charcoal_burning.tres

- `points` = 150.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/digging.tres

- `points` = 120.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/glassmaking.tres

- `points` = 240.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/great_stores.tres

- `points` = 360.0: Research points needed (one scholar at normal speed makes 1 a second).
- `cost > cut_stone` = 10
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/hill_folk.tres

- `shoulders` = false
- `sash` = false
- `points` = 150.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/hill_furs.tres

- `shoulders` = true
- `sash` = false
- `points` = 250.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/letters.tres

- `points` = 240.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/milling.tres

- `points` = 120.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/prospecting.tres

- `points` = 300.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/river_folk.tres

- `shoulders` = false
- `sash` = false
- `points` = 150.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/river_sash.tres

- `shoulders` = false
- `sash` = true
- `points` = 250.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/stonemasonry.tres

- `points` = 120.0: Research points needed (one scholar at normal speed makes 1 a second).
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/research/timber_framing.tres

- `points` = 240.0: Research points needed (one scholar at normal speed makes 1 a second).
- `cost > plank` = 10
- `needs_all` = true: True = all of the prerequisites, false = any one of them.

## data/resources/ale.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 4.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/apple.tres

- `food_value` = 1.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 25: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/apple_pie.tres

- `food_value` = 5.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 62: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 6.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/arrows.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.3: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 20: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 10: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/battle_axe.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = true: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 14.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 15
- `damage_max` = 24
- `attack_seconds` = 2.4: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/beeswax.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/berries.tres

- `food_value` = 1.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 10: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = true: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/bolts.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 20: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 10: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/bow.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = true: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 8.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 8
- `damage_max` = 14
- `attack_seconds` = 2.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 8: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/bread.tres

- `food_value` = 3.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 60: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 3.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/brick.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 20: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/candles.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 6.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 8: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/charcoal.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 3: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/clay.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 10: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/cloth.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 4.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/clothes.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 10.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/coal.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/crossbow.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = true: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 16.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 14
- `damage_max` = 24
- `attack_seconds` = 4.0: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 7: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/cut_stone.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 20: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/dagger.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 5.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 6
- `damage_max` = 10
- `attack_seconds` = 1.0: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/dye.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 3.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 0: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/eggs.tres

- `food_value` = 1.5: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 30: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/fish.tres

- `food_value` = 2.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 40: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = true: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 2.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/flax.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/flour.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/food.tres

- `food_value` = 1.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 70: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/glass.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 2.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 5: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/greatsword.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = true: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 22.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 18
- `damage_max` = 28
- `attack_seconds` = 2.6: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/herbs.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/honey.tres

- `food_value` = 1.5: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 35: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 2.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/honey_cake.tres

- `food_value` = 5.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 66: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 7.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/mace.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 10.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 12
- `damage_max` = 18
- `attack_seconds` = 1.9: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/manure.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/meat.tres

- `food_value` = 3.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 50: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = true: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 3.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/milk.tres

- `food_value` = 1.5: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 20: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/mushroom_pie.tres

- `food_value` = 5.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 64: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 6.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/mushrooms.tres

- `food_value` = 1.5: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 15: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/padded_armour.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 14.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.25: Armour: share of every hit it takes away.

## data/resources/plank.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 20: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/salt.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/sand.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 10: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/shield.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 10.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.25: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/spear.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 6.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 8
- `damage_max` = 13
- `attack_seconds` = 1.6: Seconds of game time between two attacks.
- `reach` = 2: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/stone.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = true: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 40: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 10: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/sword.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 14.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 10
- `damage_max` = 16
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/tools.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = true: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 8.0: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 1: How many units one press of − or + offers or asks for.
- `reserve_step` = 1: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/turnip.tres

- `food_value` = 1.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 35: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 10: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/wheat.tres

- `food_value` = 1.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 100: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = false: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 30: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 10: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/wood.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 1: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = true: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 0.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 100: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 10: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/resources/wool.tres

- `food_value` = 0.0: Hunger restored by one unit when eaten. 0 = not food (wood, stone).
- `eat_order` = 80: Where this food starts in the eating order: the lowest is eaten first. Only used for food. The player can reorder it in the Stores scroll.
- `adds_variety` = true: False = eating it never counts as a varied meal (raw wheat: the mill needs it).
- `heat_value` = 0: Warmth one unit gives when a house burns it. 0 = not a fuel.
- `can_be_salted` = false: True = salt keeps it from rotting (see LifeDef.food_per_salt).
- `has_quality` = false: True = crafters make it in the qualities of data/quality.tres.
- `pinned_by_default` = false: True = pinned to the screen corner until the player changes it.
- `two_handed` = false: A weapon that needs both hands: no shield with it.
- `quiver_size` = 20: How many of those a settler carries at most.
- `silver_value` = 1.5: What one unit is worth in silver. 0 = can't be traded on market day.
- `keep_default` = 4: Never sold below this many, until the player changes it in the Market scroll.
- `trade_lot` = 5: How many units one press of − or + offers or asks for.
- `reserve_step` = 10: How many units one press of − or + keeps back in the Stores scroll.
- `damage_min` = 0
- `damage_max` = 0
- `attack_seconds` = 1.5: Seconds of game time between two attacks.
- `reach` = 1: Tiles a melee weapon reaches (diagonals count as one).
- `shot_range` = 0: Above 0 it shoots this many tiles far and uses ammunition.
- `block_chance` = 0.0: Shields: chance to stop an attack.
- `damage_reduction` = 0.0: Armour: share of every hit it takes away.

## data/roads/bridge.tres

- `speed_multiplier` = 1.0: How much faster units walk on this road than on grass (1.12 = 12% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `on_water` = true: True for a bridge: it is laid on water (and only there).
- `carries_water` = false: True for a ditch: joined to water, it waters the fields beside it in a dry summer.
- `in_build_menu` = true: False for roads the player can't lay (the broken old road).
- `cost > wood` = 4

## data/roads/dirt_road.tres

- `speed_multiplier` = 1.12: How much faster units walk on this road than on grass (1.12 = 12% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `on_water` = false: True for a bridge: it is laid on water (and only there).
- `carries_water` = false: True for a ditch: joined to water, it waters the fields beside it in a dry summer.
- `in_build_menu` = true: False for roads the player can't lay (the broken old road).
- `cost > wood` = 1

## data/roads/ditch.tres

- `speed_multiplier` = 0.85: How much faster units walk on this road than on grass (1.12 = 12% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `on_water` = false: True for a bridge: it is laid on water (and only there).
- `carries_water` = true: True for a ditch: joined to water, it waters the fields beside it in a dry summer.
- `in_build_menu` = true: False for roads the player can't lay (the broken old road).
- `cost > wood` = 1

## data/roads/ferry.tres

- `speed_multiplier` = 0.5: How much faster units walk on this road than on grass (1.12 = 12% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `on_water` = true: True for a bridge: it is laid on water (and only there).
- `carries_water` = false: True for a ditch: joined to water, it waters the fields beside it in a dry summer.
- `in_build_menu` = true: False for roads the player can't lay (the broken old road).
- `cost > wood` = 1

## data/roads/old_road.tres

- `speed_multiplier` = 1.25: How much faster units walk on this road than on grass (1.12 = 12% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `on_water` = false: True for a bridge: it is laid on water (and only there).
- `carries_water` = false: True for a ditch: joined to water, it waters the fields beside it in a dry summer.
- `in_build_menu` = true: False for roads the player can't lay (the broken old road).
- `cost > stone` = 1

## data/roads/old_road_broken.tres

- `speed_multiplier` = 1.02: How much faster units walk on this road than on grass (1.12 = 12% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `on_water` = false: True for a bridge: it is laid on water (and only there).
- `carries_water` = false: True for a ditch: joined to water, it waters the fields beside it in a dry summer.
- `in_build_menu` = false: False for roads the player can't lay (the broken old road).

## data/roads/stone_road.tres

- `speed_multiplier` = 1.25: How much faster units walk on this road than on grass (1.12 = 12% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `on_water` = false: True for a bridge: it is laid on water (and only there).
- `carries_water` = false: True for a ditch: joined to water, it waters the fields beside it in a dry summer.
- `in_build_menu` = true: False for roads the player can't lay (the broken old road).
- `cost > cut_stone` = 1

## data/roads/track.tres

- `speed_multiplier` = 1.12: How much faster units walk on this road than on grass (1.12 = 12% faster). The pathfinding weight is worked out from this as 1 / speed_multiplier.
- `on_water` = false: True for a bridge: it is laid on water (and only there).
- `carries_water` = false: True for a ditch: joined to water, it waters the fields beside it in a dry summer.
- `in_build_menu` = false: False for roads the player can't lay (the broken old road).

## data/seasons/autumn.tres

- `length_days` = 3: How many game days this season lasts.
- `growth_multiplier` = 0.6: How fast things grow in this season (1.0 = normal, 0.0 = nothing grows).
- `needs_heating` = false: True in seasons when lived-in houses must burn fuel each day (see WarmthSystem).
- `freezes_water` = false: True when lakes freeze over: the fisher fishes through the ice.
- `fire_multiplier` = 1.0: How likely fires are in this season (1.0 = normal).

## data/seasons/spring.tres

- `length_days` = 3: How many game days this season lasts.
- `growth_multiplier` = 1.0: How fast things grow in this season (1.0 = normal, 0.0 = nothing grows).
- `needs_heating` = false: True in seasons when lived-in houses must burn fuel each day (see WarmthSystem).
- `freezes_water` = false: True when lakes freeze over: the fisher fishes through the ice.
- `fire_multiplier` = 1.0: How likely fires are in this season (1.0 = normal).

## data/seasons/summer.tres

- `length_days` = 3: How many game days this season lasts.
- `growth_multiplier` = 1.2: How fast things grow in this season (1.0 = normal, 0.0 = nothing grows).
- `needs_heating` = false: True in seasons when lived-in houses must burn fuel each day (see WarmthSystem).
- `freezes_water` = false: True when lakes freeze over: the fisher fishes through the ice.
- `fire_multiplier` = 1.8: How likely fires are in this season (1.0 = normal).

## data/seasons/winter.tres

- `length_days` = 3: How many game days this season lasts.
- `growth_multiplier` = 0.0: How fast things grow in this season (1.0 = normal, 0.0 = nothing grows).
- `needs_heating` = true: True in seasons when lived-in houses must burn fuel each day (see WarmthSystem).
- `freezes_water` = true: True when lakes freeze over: the fisher fishes through the ice.
- `fire_multiplier` = 1.0: How likely fires are in this season (1.0 = normal).

## data/skills/agility.tres

- `category` = 1
- `training` = 2
- `xp_per_level` = 30.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/animal_handling.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 60.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/building.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 20.0: Seconds of training needed for each level (before passion and trait multipliers).
- `perks 0 > level` = 50: The level that unlocks it.
- `perks 0 > amount` = 0.1: Added to the stat's multiplier (0.1 = 10% more).
- `perks 1 > level` = 50: The level that unlocks it.
- `perks 1 > amount` = 1.0: Added to the stat's multiplier (0.1 = 10% more).

## data/skills/craftsmanship.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 60.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/defence.tres

- `category` = 2
- `training` = 5
- `xp_per_level` = 20.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/endurance.tres

- `category` = 1
- `training` = 1
- `xp_per_level` = 30.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/farming.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 20.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/fishing.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 60.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/foraging.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 20.0: Seconds of training needed for each level (before passion and trait multipliers).
- `perks 0 > level` = 125: The level that unlocks it.
- `perks 0 > amount` = 0.25: Added to the stat's multiplier (0.1 = 10% more).

## data/skills/forestry.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 20.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/healing.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 60.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/hunting.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 60.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/leadership.tres

- `category` = 2
- `training` = 5
- `xp_per_level` = 20.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/melee.tres

- `category` = 2
- `training` = 5
- `xp_per_level` = 20.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/mining.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 60.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/music.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 60.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/ranged.tres

- `category` = 2
- `training` = 5
- `xp_per_level` = 20.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/riding.tres

- `category` = 1
- `training` = 4
- `xp_per_level` = 60.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/scholarship.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 60.0: Seconds of training needed for each level (before passion and trait multipliers).

## data/skills/strength.tres

- `category` = 1
- `training` = 3
- `xp_per_level` = 30.0: Seconds of training needed for each level (before passion and trait multipliers).
- `perks 0 > level` = 125: The level that unlocks it.
- `perks 0 > amount` = 0.2: Added to the stat's multiplier (0.1 = 10% more).
- `perks 1 > level` = 50: The level that unlocks it.
- `perks 1 > amount` = 1.0: Added to the stat's multiplier (0.1 = 10% more).

## data/skills/woodcutting.tres

- `category` = 0
- `training` = 0
- `xp_per_level` = 20.0: Seconds of training needed for each level (before passion and trait multipliers).
- `perks 0 > level` = 100: The level that unlocks it.
- `perks 0 > amount` = 0.25: Added to the stat's multiplier (0.1 = 10% more).

## data/starts/hard_winter.tres

- `starting_amounts > wood` = 120
- `starting_amounts > stone` = 40
- `starting_amounts > food` = 80
- `starting_workers` = 4: Workers the game starts with. They have no home and stand at the starting pile, so the first buildings (a house, a storehouse) can be built at all.
- `standing_houses` = 0: Finished houses near the pile. Homeless settlers move in.
- `broken_houses` = 0: Broken houses: building sites with part of their materials already there.
- `broken_share` = 0.5: The share of a broken house's materials that is already there (0.5 = half price to repair).
- `ruins` = 0: Ruins near the start that can be searched for goods.

## data/starts/ruined_hamlet.tres

- `starting_amounts > wood` = 150
- `starting_amounts > stone` = 40
- `starting_amounts > food` = 50
- `starting_workers` = 5: Workers the game starts with. They have no home and stand at the starting pile, so the first buildings (a house, a storehouse) can be built at all.
- `standing_houses` = 1: Finished houses near the pile. Homeless settlers move in.
- `broken_houses` = 2: Broken houses: building sites with part of their materials already there.
- `broken_share` = 0.5: The share of a broken house's materials that is already there (0.5 = half price to repair).
- `ruins` = 3: Ruins near the start that can be searched for goods.

## data/terrain/berry_bush.tres

- `tile` = 6: Which map tile this describes.
- `walkable` = false: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 0.5: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/berry_bush_empty.tres

- `tile` = 7: Which map tile this describes.
- `walkable` = false: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 0.5: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/clay.tres

- `tile` = 10: Which map tile this describes.
- `walkable` = true: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/field.tres

- `tile` = 8: Which map tile this describes.
- `walkable` = true: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 0.9: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/ford.tres

- `tile` = 14: Which map tile this describes.
- `walkable` = true: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 0.5: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/grass.tres

- `tile` = 0: Which map tile this describes.
- `walkable` = true: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/mountain.tres

- `tile` = 12: Which map tile this describes.
- `walkable` = false: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/ruin.tres

- `tile` = 13: Which map tile this describes.
- `walkable` = false: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/sand.tres

- `tile` = 11: Which map tile this describes.
- `walkable` = true: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/sapling.tres

- `tile` = 5: Which map tile this describes.
- `walkable` = true: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/stone.tres

- `tile` = 2: Which map tile this describes.
- `walkable` = false: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/stump.tres

- `tile` = 4: Which map tile this describes.
- `walkable` = true: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/trees.tres

- `tile` = 1: Which map tile this describes.
- `walkable` = false: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 0.5: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/void.tres

- `tile` = 9: Which map tile this describes.
- `walkable` = false: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/terrain/water.tres

- `tile` = 3: Which map tile this describes.
- `walkable` = false: False = solid: nothing can walk through this tile.
- `speed_multiplier` = 1.0: Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed). The pathfinding weight is worked out from this as 1 / speed_multiplier.

## data/traits/brave.tres

- `changes 0 > amount` = 0.5: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/traits/cheerful.tres

- `changes 0 > amount` = 0.1: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/traits/clumsy.tres

- `changes 0 > amount` = -0.25: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/traits/cowardly.tres

- `changes 0 > amount` = -0.4: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/traits/early_riser.tres

- `changes 0 > amount` = 0.05: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/traits/frail.tres

- `changes 0 > amount` = -0.2: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/traits/glutton.tres

- `changes 0 > amount` = 0.3: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/traits/hard_worker.tres

- `changes 0 > amount` = 0.1: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/traits/lazy.tres

- `changes 0 > amount` = -0.15: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/traits/strong.tres

- `changes 0 > amount` = 0.25: Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).

## data/trees/forest_tree.tres

- `wood_amount` = 15: How much of it one tree gives.
- `chop_time_seconds` = 6.0: Seconds a woodcutter needs to chop one tree down.
- `stump_tile` = 4: The tile left behind after chopping (walkable).
- `grow_time_seconds` = 180.0: Seconds a planted sapling needs to grow into a full tree.
- `sapling_tile` = 5: The tile a forester plants (a young tree, walkable).
- `planted_tile` = 1: The tile the sapling becomes once grown (the tree woodcutters chop).

## data/units/worker.tres

- `footprint` = (1, 1): How many tiles the unit occupies.
- `cost > food` = 20
- `train_time_seconds` = 15.0: Seconds to train.
- `move_speed` = 2.5: Tiles per second.
- `body_radius` = 0.3: Radius of the unit's soft body, in tiles. Two units closer than twice this are gently pushed apart on screen (only the model moves; tiles and routes stay the same).
- `carry_capacity` = 10: How much of one resource this unit can carry at a time.
- `adult_age` = 16: From this age on a unit is an adult: it works and takes an adult bed. Younger = child.
- `min_age` = 19: Youngest age a new unit of this kind can have, in years.
- `max_age` = 24: Oldest age a new unit of this kind can have, in years.
- `female_chance` = 0.5: Chance that a new unit is a woman (0 = never, 1 = always).
- `min_traits` = 1: Fewest traits a new unit gets.
- `max_traits` = 2: Most traits a new unit gets.
- `turn_speed` = 8.0: How quickly the model turns toward where it walks, in 1/seconds. 8 closes most of a quarter turn in about a third of a second. Higher = snappier.
- `corner_radius` = 0.35: How far before a corner (in tiles) the unit starts curving round it. 0 = no rounding.

## data/weather/clear.tres

- `weight` = 6: How likely it is compared with the others.
- `outdoor_work_multiplier` = 1.0: Work speed outdoors on such a day.
- `fire_multiplier` = 1.0: How likely fires are on such a day (1.0 = normal).
- `wind` = 1.0: How hard the wind blows: windmills work this many times as fast.
- `arrow_penalty` = 0.0: Taken off every shot's chance to hit on such a day.
- `waters_fields` = false: True = rain that waters every field in a dry summer.
- `is_severe` = false: True = watchtowers warn about it a day ahead.
- `causes_flood` = false: True = in spring it makes the river flood that day and the next.
- `light_energy` = 1.0

## data/weather/rain.tres

- `weight` = 3: How likely it is compared with the others.
- `outdoor_work_multiplier` = 0.8: Work speed outdoors on such a day.
- `fire_multiplier` = 0.2: How likely fires are on such a day (1.0 = normal).
- `wind` = 1.25: How hard the wind blows: windmills work this many times as fast.
- `arrow_penalty` = 0.1: Taken off every shot's chance to hit on such a day.
- `waters_fields` = true: True = rain that waters every field in a dry summer.
- `is_severe` = false: True = watchtowers warn about it a day ahead.
- `causes_flood` = false: True = in spring it makes the river flood that day and the next.
- `light_energy` = 0.7

## data/weather/snow.tres

- `weight` = 4: How likely it is compared with the others.
- `outdoor_work_multiplier` = 0.7: Work speed outdoors on such a day.
- `fire_multiplier` = 0.5: How likely fires are on such a day (1.0 = normal).
- `wind` = 1.25: How hard the wind blows: windmills work this many times as fast.
- `arrow_penalty` = 0.1: Taken off every shot's chance to hit on such a day.
- `waters_fields` = false: True = rain that waters every field in a dry summer.
- `is_severe` = false: True = watchtowers warn about it a day ahead.
- `causes_flood` = false: True = in spring it makes the river flood that day and the next.
- `light_energy` = 0.8

## data/weather/storm.tres

- `weight` = 1: How likely it is compared with the others.
- `outdoor_work_multiplier` = 0.5: Work speed outdoors on such a day.
- `fire_multiplier` = 0.5: How likely fires are on such a day (1.0 = normal).
- `wind` = 2.0: How hard the wind blows: windmills work this many times as fast.
- `arrow_penalty` = 0.2: Taken off every shot's chance to hit on such a day.
- `waters_fields` = true: True = rain that waters every field in a dry summer.
- `is_severe` = true: True = watchtowers warn about it a day ahead.
- `causes_flood` = true: True = in spring it makes the river flood that day and the next.
- `light_energy` = 0.5

## data/work/farm.tres

- `plow_time_seconds` = 4.0: Seconds to plow one tile.

## data/work/gather_herbs.tres

- `herbs_per_trip` = 2
- `gather_time_seconds` = 6.0: Seconds of work beside the tree for one trip.

## data/work/orchard.tres

- `plow_time_seconds` = 4.0: Seconds to plow one tile.

## data/work/plant_trees.tres

- `plant_time_seconds` = 4.0: Seconds the worker needs to plant one sapling.

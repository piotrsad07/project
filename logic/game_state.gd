class_name GameState
extends RefCounted
## Everything the game rules know about the current game.
## Change it only by passing commands to execute().

## Sent after a building has been added, so visuals can draw it.
## A command passed its check and is about to be applied (not sent while the simulation itself
## runs commands: a replay runs those again on its own).
signal command_accepted(command: Command)
signal building_placed(building: PlacedBuilding)
## Sent after a road tile has been added.
signal road_placed(cell: Vector2i, road: RoadDef)
## Sent after a road tile (or bridge tile) has been removed.
signal road_removed(cell: Vector2i, road: RoadDef)
## Sent after a building has been removed (demolished), so visuals and workers can react.
signal building_removed(building: PlacedBuilding)
## Sent after a building was moved to a new spot; `old_cells` are the tiles it left.
signal building_moved(building: PlacedBuilding, old_cells: Array[Vector2i])
## Sent after a construction site has turned into the real building (it now works normally).
## `site` is the finished ConstructionSite (its materials store is no longer used).
signal construction_finished(building: PlacedBuilding, site: ConstructionSite)
## Sent when a site is started, paused, resumed, or put (or taken off) first in line.
signal site_orders_changed(site: PlacedBuilding)
## Sent when a workplace is paused or resumed, or a production limit changes.
@warning_ignore("unused_signal")
signal work_orders_changed
## Sent after goods were switched on or off for a storehouse.
@warning_ignore("unused_signal")
signal storage_filter_changed(building: PlacedBuilding, resources: Array[ResourceDef], accepted: bool)
## Sent when a worker gets a workplace (`building`) or loses it (`building` is null).
signal worker_assignment_changed(worker: Worker, building: PlacedBuilding)
## Sent after a map tile changed kind during play (a tree was chopped into a stump).
signal tile_changed(cell: Vector2i)
## Sent after the player chose a new work area for a building (see SetWorkAreaCommand).
signal work_area_changed(building: PlacedBuilding)
## Sent after a world cell was added to the settlement (see merge_cell), once the map has grown.
signal world_cell_merged(cell: Vector2i)
## Sent after the player answered a letter. `choice.story` says what happened in one line;
## `arrived` are the settlers who joined because of the answer.
@warning_ignore("unused_signal")
signal letter_answered(letter: LetterDef, choice: LetterChoiceDef, arrived: Array[Worker])
## Sent after the player gave this settler what they wished for.
@warning_ignore("unused_signal")
signal wish_granted(settler_id: int)
## Sent after a harvest feast was held, with the settlers who took part.
@warning_ignore("unused_signal")
signal feast_held(settlers: Array[Worker])
## A stranger started or stopped waiting.
signal stranger_changed
@warning_ignore("unused_signal")
signal stranger_welcomed(worker: Worker)
## A stranger left without joining: turned away, or tired of waiting.
signal stranger_left(person: Worker, turned_away: bool)
## The player changed which strangers are welcomed automatically.
@warning_ignore("unused_signal")
signal welcome_rule_changed

var map: MapData
## True while game time is being stepped (see command_accepted).
var _simulating: bool = false
## Wishes, the charter, place names, memorials, animals and pets (see VillageLife).
var life: VillageLifeState = VillageLifeState.new()
## The player's resources: what their warehouses hold (see StockpileService).
var stockpile: StockpileService = StockpileService.new()
## The village's silver (hiring will spend from here too).
var treasury: Treasury = Treasury.new()
## What market day remembers: keep amounts and what is left of this visit.
var market: MarketState = MarketState.new()
## What the player keeps back from workshops and selling (set in the Stores scroll).
## Village needs the player hid: line key -> the game hour it shows again.
var dismissed_needs: Dictionary[String, float] = {}
## The player hid a Village need.
@warning_ignore("unused_signal")
signal need_dismissed
var reserves: ResourceReserves = ResourceReserves.new()
## Which food settlers eat first (the player sets it in the Stores scroll).
var food_order: FoodOrder = FoodOrder.new()
## How much of each resource was made and used per day (see DailyLedger).
var ledger: DailyLedger
## Day by day counts and samples behind the season report and year chart.
var season_log: SeasonLog
## Paused workplaces and production limits.
var orders: WorkOrders = WorkOrders.new(stockpile, market)
## Priorities for everyone and the automatic welcome.
var village_orders: VillageOrders = VillageOrders.new()
## Trees and stumps the player marked to be cleared.
var clearing: ClearingMarks = ClearingMarks.new()
## Views the player has remembered (the camera's, saved with the village).
var camera_spots: CameraSpots = CameraSpots.new()
## Groups saved under number keys (view only, see Squads).
var squads: Squads = Squads.new()
## The rules of this game (refund ratio and so on). Main gives it the chosen set.
var rules: GameRulesDef = GameRulesDef.new()
## How hard this village is (the usual one until New game or a save says otherwise).
var difficulty: DifficultyDef = DifficultyDef.new()
## The village's name and banner.
var identity := VillageIdentity.new()
## The game's time, pause and speed. Main gives it the chosen GameClockDef.
var clock: GameClock = GameClock.new()
## Farm fields: which tiles are fields, who owns them, and the crop on each (see FieldService).
var fields: FieldService
## The parchment letters (see LetterBox).
var letters: LetterBox = LetterBox.new()
## Which world cells the settlement owns (see MergeCellCommand).
var world: WorldMap = WorldMap.new()
## The settings the map was generated from. Needed to make the tiles of a merged cell; without
## them (some tests) a merge only records the cell.
var map_settings: MapSettings
## The deep deposits (coal) under the map and which are revealed.
var underground: UndergroundDeposits = UndergroundDeposits.new()
## Researched and locked things. Main gives it the catalog (see ResearchService).
var research: ResearchService
## The last placement, for UndoPlacementCommand.
var history: PlacementHistory = PlacementHistory.new()
## The village's rank (Hamlet, Village, Town).
var ranks: RankService
var buildings: Array[PlacedBuilding] = []
## The sacred grove of this village (empty when it has none).
var grove: SacredGrove
## Temporary village-wide bonuses and penalties (see VillageEffects).
var effects: VillageEffects = VillageEffects.new()
## Weddings to be held and heirlooms waiting for an heir.
var ties := TiesState.new()
## What the village's history remembers (VillageLegacy).
var legacy := LegacyState.new()
## Real seconds this village has been on screen, for the problem report.
var played_seconds: float = 0.0
## The year of the last harvest feast (0 = never held).
var last_feast_year: int = 0
## What travellers say about how strangers are treated here (see RoadWord).
var road_word := RoadWord.new()
## Who speaks for the village this year (see SpeakerSystem).
var speaker := SpeakerState.new()
## The quarrel waiting for the player (see QuarrelSystem).
var quarrel := QuarrelState.new()
## Who waits to be let in (null = nobody).
var stranger: Stranger
## The day the last fire broke out (see FireSystem).
var last_fire_day: int = 0
## What burnt down and can be rebuilt: {"type": BuildingDef (one tier lower), "position", "rotation", "day"}.
var burnt: Array[Dictionary] = []
## The village's history (see Chronicle).
var chronicle: Chronicle
## Kitchen gardens and fire stories (see FreeTime).
var free_time: FreeTimeState
## Map pieces, the old road and painted doors.
var visitors := VisitorState.new()
## The bandit leader, their camp and the prisoners.
var bandits := BanditState.new()
## What raids have left behind (see RaidStory).
var saga := Saga.new()
## The world around the village (see RegionSystem).
var region := RegionState.new()
## What the living world remembers: herds, old fields, plague, ruins.
var nature := NatureState.new()
## The news shown to the player (see MessageLog).
var messages: MessageLog
## "Pause when this is reached" (see PauseGoal).
var pause_goal := PauseGoal.new()
## Which building stands on each taken tile.
var _occupied: Dictionary[Vector2i, PlacedBuilding] = {}
## Which road lies on each road tile. Roads sit on top of the terrain (always grass).
var _roads: Dictionary[Vector2i, RoadDef] = {}
## Which building each assigned worker works in (workers with no workplace aren't listed).
var _workplaces: Dictionary[Worker, PlacedBuilding] = {}
## Optional question "is a unit standing on this tile?" (Callable taking a Vector2i, returning bool).
## The worker system sets it, so buildings can't be placed on top of workers.
var unit_tile_check: Callable = Callable()
## The same question for many tiles at once: returns every unit's tile (Array[Vector2i]).
var unit_tiles: Callable = Callable()
## func(cells: Array[Vector2i], entrance: Vector2i) -> bool: could someone walk to `entrance`
## once a building covers `cells`? Set by WorkerSystem; without it every door counts as reachable.
var door_reach_check: Callable = Callable()
## func(from: Vector2i, to: Vector2i, blocked: Array[Vector2i]) -> float: walking distance in
## tiles with `blocked` built over, -1.0 if there is no way. Set by WorkerSystem.
var walk_length_check: Callable = Callable()


func _init(game_map: MapData) -> void:
	map = game_map
	fields = FieldService.new(self)
	chronicle = Chronicle.new(self)
	free_time = FreeTimeState.new(self)
	messages = MessageLog.new(self)
	ledger = DailyLedger.new(self)
	season_log = SeasonLog.new(self)
	stockpile.spent.connect(func(cost: Dictionary[ResourceDef, int]) -> void: ledger.record_all(DailyLedger.USED, cost))
	research = ResearchService.new(self)
	ranks = RankService.new(self)
	grove = SacredGrove.new(self)
	building_placed.connect(stockpile.on_building_placed)
	building_removed.connect(stockpile.on_building_removed)
	construction_finished.connect(stockpile.on_construction_finished)


## Called around a step of game time.
func set_simulating(value: bool) -> void:
	_simulating = value


## Checks a command and applies it if allowed. Returns true if it was applied.
func execute(command: Command) -> bool:
	if not command.is_valid(self):
		return false
	if not _simulating:
		command_accepted.emit(command)
	command.apply(self)
	return true


## Starts (or restarts) a village-wide effect that lasts `duration_hours` game hours from now.
func end_stranger(turned_away: bool) -> void:
	var person := stranger.person
	stranger = null
	stranger_changed.emit()
	stranger_left.emit(person, turned_away)


func add_village_effect(id: StringName, stat: StringName, amount: float, duration_hours: float) -> bool:
	return effects.add(id, stat, amount, clock.total_hours + duration_hours)


## True if the rotation is allowed and every tile under the rotated
## building is on the map, grass, free, has no unit standing on it, and is not the entrance
## tile of another building (roads may be laid on entrances, buildings may not).
func can_place(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int = 0) -> bool:
	if type.max_count > 0 and buildings.filter(func(b: PlacedBuilding) -> bool: return b.type == type).size() >= type.max_count:
		return false
	if not Footprint.is_valid_rotation(rotation_degrees) or research.lock_for(type) != null \
			or ranks.lock_for(type) != null:
		return false
	for cell in Footprint.cells(type.footprint, grid_position, rotation_degrees):
		if not is_tile_buildable(cell) or _has_unit_on(cell) or is_entrance_tile(cell):
			return false
	if type.needs_water_within > 0 and not WeatherService.is_near_water(map, grid_position, type.needs_water_within):
		return false
	if type.needs_mountain_within > 0 and not WeatherService.is_near(map, grid_position, type.needs_mountain_within, MapData.Tile.MOUNTAIN):
		return false
	if lacks_door_route(type, grid_position, rotation_degrees):
		return false
	if not doors_cut_off(type, grid_position, rotation_degrees).is_empty():
		return false
	return not lacks_deposit(type, grid_position, rotation_degrees)


## True if nobody could walk to the door of a solid building placed here.
func lacks_door_route(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int = 0) -> bool:
	if not type.solid or not door_reach_check.is_valid():
		return false
	var cells := Footprint.cells(type.footprint, grid_position, rotation_degrees)
	var entrance := PlacedBuilding.new(type, grid_position, rotation_degrees).entrance_cell()
	return not door_reach_check.call(cells, entrance)


## The other buildings whose door can be reached now, but not once this one stands here.
func doors_cut_off(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int = 0) -> Array[PlacedBuilding]:
	var result: Array[PlacedBuilding] = []
	if not type.solid or not door_reach_check.is_valid():
		return result
	var cells := Footprint.cells(type.footprint, grid_position, rotation_degrees)
	var nothing: Array[Vector2i] = []
	for building in buildings:
		if _is_built_wall(building):
			continue
		if not building.type.solid or building.upgrade_of != null:
			continue
		var entrance := building.entrance_cell()
		if not door_reach_check.call(cells, entrance) and door_reach_check.call(nothing, entrance):
			result.append(building)
	return result


## The finished storehouse with the shortest walk from this spot's door, as
## {"building": PlacedBuilding, "tiles": float}. Empty if none can be walked to.
## `except` is left out of the search (a storehouse being moved).
func nearest_storehouse_walk(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int = 0,
		except: PlacedBuilding = null) -> Dictionary:
	var best: Dictionary = {}
	if not walk_length_check.is_valid():
		return best
	var entrance := PlacedBuilding.new(type, grid_position, rotation_degrees).entrance_cell()
	var blocked: Array[Vector2i] = []
	if type.solid:
		blocked = Footprint.cells(type.footprint, grid_position, rotation_degrees)
	for warehouse in stockpile.warehouses():
		if warehouse == except:
			continue
		var tiles: float = walk_length_check.call(entrance, warehouse.entrance_cell(), blocked)
		if tiles >= 0.0 and (best.is_empty() or tiles < best["tiles"]):
			best = {"building": warehouse, "tiles": tiles}
	return best


## True if the type needs a revealed deep deposit under it and the spot has none.
func lacks_deposit(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int = 0) -> bool:
	if type.requires_deposit == null:
		return false
	var cells := Footprint.cells(type.footprint, grid_position, rotation_degrees)
	return not underground.covers_revealed(cells, type.requires_deposit)


## "Needs a prospected coal deposit".
static func deposit_message(type: BuildingDef) -> String:
	return "Needs a prospected %s deposit" % type.requires_deposit.yields.display_name.to_lower()


## Makes the deep deposits of every owned world cell from the map settings.
func generate_underground() -> void:
	if map_settings == null:
		return
	for cell in world.owned_cells():
		_add_cell_deposits(cell)


func _add_cell_deposits(cell: Vector2i) -> void:
	var cell_settings := map_settings.duplicate() as MapSettings
	cell_settings.world_cell = cell
	underground.add_area(map_settings, Rect2i(MapGenerator.world_origin(cell_settings), Vector2i(map_settings.width, map_settings.height)))


## True if the tile is on the map, grass, and has no building or road on it.
func is_tile_buildable(cell: Vector2i) -> bool:
	if not is_on_map(cell):
		return false
	if map.get_tile(cell.x, cell.y) != MapData.Tile.GRASS:
		return false
	return not _occupied.has(cell) and not _roads.has(cell) and not region.claims(cell)


func is_on_map(cell: Vector2i) -> bool:
	return map.in_bounds(cell.x, cell.y)


## The building on a tile, or null.
func building_at(cell: Vector2i) -> PlacedBuilding:
	return _occupied.get(cell)


## The construction site on this tile: the unfinished building, or the upgrade site of the
## finished one. Null if there is neither.
func site_at(cell: Vector2i) -> PlacedBuilding:
	var building := building_at(cell)
	if building == null or building.is_under_construction():
		return building
	return building.upgrade_site if building.upgrade_site != null else building.move_site


## Why this planned building can't be started right now, or "" if it can.
func start_problem(site: PlacedBuilding) -> String:
	var missing := stockpile.missing(site.construction.cost())
	if not missing.is_empty():
		return "Needs %s more" % StockpileService.describe(missing)
	if site.type.solid and site.cells().any(_has_unit_on):
		return "Someone is standing there"
	if lacks_door_route(site.type, site.grid_position, site.rotation_degrees):
		return "Nobody can reach the door"
	return ""


## Turns a plan into an ordinary construction site, without checking: its materials are now
## reserved and its tiles block. Use execute(StartBuildingCommand) instead.
func start_site(site: PlacedBuilding) -> void:
	site.construction.planned = false
	stockpile.on_building_placed(site)
	site_orders_changed.emit(site)


## The road on a tile, or null.
func road_at(cell: Vector2i) -> RoadDef:
	return _roads.get(cell)


## Every tile with a road on it.
func road_cells() -> Array[Vector2i]:
	return _roads.keys()


## True if a road can go on this tile: same rules as a building (grass, free).
func can_place_road(cell: Vector2i, road: RoadDef = null) -> bool:
	if road != null and road.replaces != &"":
		var old := road_at(cell)
		return old != null and old.id == road.replaces
	if road != null and road.also_over != &"":
		var under := road_at(cell)
		if under != null and under.id == road.also_over:
			return true
	if road != null and road.on_water:
		return is_on_map(cell) and map.get_tile(cell.x, cell.y) == MapData.Tile.WATER and not _roads.has(cell)
	return is_tile_buildable(cell)


## Adds a road tile without checking. Use execute(PlaceRoadCommand) instead.
func add_road(road: RoadDef, cell: Vector2i) -> void:
	if _roads.has(cell):
		remove_road(cell)
	_roads[cell] = road
	road_placed.emit(cell, road)


## True while any tile holds this road.
func has_road_of(road: RoadDef) -> bool:
	return _roads.values().has(road)


## True if there is a road on this tile that can be removed. A bridge stays while a unit
## stands on it, or they would be left in the water.
func can_remove_road(cell: Vector2i) -> bool:
	var road := road_at(cell)
	return road != null and not (road.on_water and _has_unit_on(cell))


## Removes a road tile without checks or refunds. Use execute(RemoveRoadCommand) instead.
func remove_road(cell: Vector2i) -> void:
	var road := road_at(cell)
	if road == null:
		return
	_roads.erase(cell)
	road_removed.emit(cell, road)


## True if the player has enough resources for this building.
func can_afford(type: BuildingDef) -> bool:
	return stockpile.can_afford(type.cost)


## Adds a building without checking. Use execute(PlaceBuildingCommand) instead.
func add_building(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int = 0) -> PlacedBuilding:
	return _insert(PlacedBuilding.new(type, grid_position, rotation_degrees))


## Adds a construction site for a building, without checking. It blocks its tiles at once,
## but works only after its materials are delivered and a builder has finished it.
## Use execute(PlaceBuildingCommand) instead.
func add_construction_site(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int = 0,
		planned: bool = false, full_cost: Dictionary[ResourceDef, int] = {}) -> PlacedBuilding:
	var site := PlacedBuilding.new(type, grid_position, rotation_degrees)
	site.construction = ConstructionSite.new(type, 1.0, 1.0, full_cost)
	site.construction.planned = planned
	site.storage = site.construction.materials
	return _insert(site)


## True if the building can be upgraded now: finished, has a next tier, no upgrade running.
func can_upgrade(building: PlacedBuilding) -> bool:
	return building != null and buildings.has(building) and building.type.upgrade_to != null \
		and not building.is_under_construction() and building.upgrade_site == null \
		and building.move_site == null \
		and research.lock_for(building.type.upgrade_to) == null \
		and is_dug_out(building)


## True unless the upgrade waits for the work area to be dug out and clay or sand is left there.
func is_dug_out(building: PlacedBuilding) -> bool:
	if not building.type.upgrade_when_dug_out:
		return true
	return not building.work_area_cells().any(func(cell: Vector2i) -> bool:
		return is_on_map(cell) and [MapData.Tile.CLAY, MapData.Tile.SAND].has(map.get_tile(cell.x, cell.y)))


## Adds the construction site of a building's next tier on top of it, without checking. The
## building keeps its tiles and keeps working. Use execute(UpgradeBuildingCommand) instead.
func add_upgrade_site(building: PlacedBuilding) -> PlacedBuilding:
	var site := PlacedBuilding.new(building.type.upgrade_to, building.grid_position, building.rotation_degrees)
	site.upgrade_of = building
	site.construction = ConstructionSite.new(site.type)
	site.storage = site.construction.materials
	building.upgrade_site = site
	return _insert(site)


## Why this building can't be moved now, or "" if it can (the new spot is checked apart).
func move_problem(building: PlacedBuilding) -> String:
	if building == null or not buildings.has(building) or building.type.is_pile:
		return "Nothing to move"
	if building.is_under_construction():
		return "Finish building it first"
	if building.upgrade_site != null:
		return "It is being upgraded"
	if building.move_site != null:
		return "It is already being moved"
	if building.is_burning():
		return "It is on fire"
	return ""


## The materials a move of this building takes.
func move_cost(building: PlacedBuilding) -> Dictionary[ResourceDef, int]:
	return ConstructionSite.share_of(building.type.cost, rules.move_cost_ratio)


## Adds the construction site at a building's new spot, without checking. The building stays
## where it is and keeps working until the site is built. Use execute(MoveBuildingCommand) instead.
func add_move_site(building: PlacedBuilding, grid_position: Vector2i, rotation_degrees: int = 0) -> PlacedBuilding:
	var site := PlacedBuilding.new(building.type, grid_position, rotation_degrees)
	site.move_of = building
	site.herd = null   # the animals stay with the building until it arrives
	site.construction = ConstructionSite.new(building.type, rules.move_cost_ratio, rules.move_time_ratio)
	site.storage = site.construction.materials
	building.move_site = site
	return _insert(site)


## Turns a construction site into the real building: the delivered materials are used up,
## it gets its real (empty) storage, and `construction_finished` is sent.
func finish_construction(building: PlacedBuilding) -> void:
	if building.construction == null:
		return
	ledger.record_all(DailyLedger.USED, building.construction.delivered())   # built with
	if building.upgrade_of != null:
		_finish_upgrade(building)
		return
	if building.move_of != null:
		_finish_move(building)
		return
	var site := building.construction
	building.construction = null
	building.storage = BuildingStorage.new(building.type.storage)
	building.display_name = next_name_for(building.type, building)
	construction_finished.emit(building, site)


## The upgrade site goes away and the building under it becomes the next tier.
func _finish_upgrade(site: PlacedBuilding) -> void:
	var base := site.upgrade_of
	remove_building(site)
	var shut := base.worker_places() == 0 and base.closed_places > 0
	base.type = site.type
	if shut:
		base.closed_places = base.type.worker_slots   # a shut workplace stays shut
	base.storage.set_capacity(base.type.storage)
	base.display_name = next_name_for(base.type, base)
	construction_finished.emit(base, site.construction)


## The move site goes away and the building it was for jumps to its tiles. It stays the same
## object, so its workers, residents, goods, animals, level and name come with it.
func _finish_move(site: PlacedBuilding) -> void:
	var building := site.move_of
	var old_cells := building.cells()
	remove_building(site)
	for cell in old_cells:
		_occupied.erase(cell)
	building.grid_position = site.grid_position
	building.rotation_degrees = site.rotation_degrees
	for cell in building.cells():
		_occupied[cell] = building
	if building.has_custom_work_area and not building.is_area_in_reach(building.work_area):
		building.has_custom_work_area = false
		building.work_area = Rect2i()
	building_moved.emit(building, old_cells)


## The building of a running move is gone (it burned down): the site is removed and what was
## brought to it goes to the warehouses, the rest onto a pile.
func _drop_move_site(building: PlacedBuilding) -> void:
	var site := building.move_site
	var delivered := site.construction.delivered()
	remove_building(site)
	store_or_pile(delivered, site.entrance_cell())


## Changes what a map tile is (e.g. a chopped tree becomes a stump) and sends `tile_changed`,
## so pathfinding and the map view update. Without checks.
func set_tile(cell: Vector2i, tile: MapData.Tile) -> void:
	if map.get_tile(cell.x, cell.y) == tile:
		return
	map.set_tile(cell.x, cell.y, tile)
	tile_changed.emit(cell)


## Puts a pile of goods on the ground (see GameRulesDef.pile_type): a building whose storage
## holds exactly these goods. Without checks. Goods can only be taken out of it.
## With an `owner`, only that worker takes from it until it lets go (a woodcutter's log pile).
func add_pile(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int, goods: Dictionary[ResourceDef, int], owner: Worker = null) -> PlacedBuilding:
	var pile := PlacedBuilding.new(type, grid_position, rotation_degrees)
	pile.owner_worker = owner
	pile.storage = BuildingStorage.new(goods)
	for resource in goods:
		pile.storage.deposit(resource, goods[resource])
	return _insert(pile)


## Into the stores, the nearest to `near` first; what doesn't fit is left in a pile there.
## Returns what is still left (see drop_pile).
func store_or_pile(goods: Dictionary[ResourceDef, int], near: Vector2i) -> Dictionary[ResourceDef, int]:
	return drop_pile(stockpile.add_near(goods, near), near)


## Goods no store had room for go on a ground pile near `near`. Returns what is still left:
## nothing, or all of `goods` when there is no pile type or no free spot.
func drop_pile(goods: Dictionary[ResourceDef, int], near: Vector2i) -> Dictionary[ResourceDef, int]:
	if goods.is_empty() or rules == null or rules.pile_type == null:
		return goods
	var spot: Variant = find_building_spot(rules.pile_type, near)
	if spot == null:
		return goods
	add_pile(rules.pile_type, spot, 0, goods)
	return {}


## The name for a finished building of this type: "<type name> <n>" with the lowest number no
## other finished building of the type uses (`except` is ignored, so a building never clashes
## with itself).
func next_name_for(type: BuildingDef, except: PlacedBuilding = null) -> String:
	var used: Dictionary = _used_names(type, except)
	var number: int = 1
	var candidate: String = _format_name(type, number)
	while used.has(candidate):
		number += 1
		candidate = _format_name(type, number)
	return candidate


func _format_name(type: BuildingDef, number: int) -> String:
	var format: String = "%s %d"
	if rules != null:
		format = rules.building_name_format
	return format % [type.display_name, number]


func _used_names(type: BuildingDef, except: PlacedBuilding) -> Dictionary:
	var used: Dictionary = {}
	for other in buildings:
		if other == except or other.type != type:
			continue
		if other.construction != null or other.type.is_pile:
			continue
		used[other.display_name] = true
	return used


func _insert(building: PlacedBuilding) -> PlacedBuilding:
	buildings.append(building)
	if building.upgrade_of == null:
		for cell in building.cells():
			_occupied[cell] = building
		if not building.type.is_pile:
			_forget_burnt(building.cells())
	if building.construction == null and not building.type.is_pile:
		building.display_name = next_name_for(building.type, building)
	building_placed.emit(building)
	return building


## A building stands here now, so what burnt here no longer waits to be rebuilt.
func _forget_burnt(cells: Array[Vector2i]) -> void:
	burnt.assign(burnt.filter(func(entry: Dictionary) -> bool:
		var type: BuildingDef = entry["type"]
		return not Footprint.cells(type.footprint, entry["position"], entry["rotation"]).any(
				func(cell: Vector2i) -> bool: return cells.has(cell))))


## A free spot for a building, as near as possible to `near` (searching in widening
## squares), where it can be placed and its entrance tile can be walked on. Null if none.
func find_building_spot(type: BuildingDef, near: Vector2i, max_radius: int = 40,
		accept: Callable = Callable()) -> Variant:
	for radius in range(0, max_radius + 1):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var corner := near + Vector2i(dx, dy)
				if can_place(type, corner) and _entrance_is_free(type, corner) \
						and (not accept.is_valid() or accept.call(corner)):
					return corner
	return null


func _entrance_is_free(type: BuildingDef, corner: Vector2i) -> bool:
	var entrance := corner + type.entrance_offset
	return is_tile_buildable(entrance) and not Footprint.cells(type.footprint, corner, 0).has(entrance)


## True if some unit stands on this tile (see unit_tile_check).
func _has_unit_on(cell: Vector2i) -> bool:
	return unit_tile_check.is_valid() and unit_tile_check.call(cell)


## Removes a building and frees its tiles, without checks or refunds. Use
## execute(DemolishBuildingCommand) instead.
func remove_building(building: PlacedBuilding) -> void:
	for worker in assigned_workers(building):
		unassign_worker(worker)   # its workers become haulers again
	buildings.erase(building)
	if building.upgrade_of != null:
		building.upgrade_of.upgrade_site = null
	if building.move_of != null:
		building.move_of.move_site = null
	for cell in building.cells():
		if _occupied.get(cell) == building:
			_occupied.erase(cell)
	building_removed.emit(building)
	if building.move_site != null:
		_drop_move_site(building)


## A finished wall needs no door: nobody goes in.
func _is_built_wall(building: PlacedBuilding) -> bool:
	return building.type.drag_line and not building.is_under_construction()


## True if this tile is the entrance (the tile outside the door) of some building.
func is_entrance_tile(cell: Vector2i) -> bool:
	for building in buildings:
		if building.entrance_cell() == cell and not _is_built_wall(building):
			return true
	return false


## The building this worker works in, or null.
func workplace_of(worker: Worker) -> PlacedBuilding:
	return _workplaces.get(worker)


## The workers assigned to this building, in the order they were assigned.
func assigned_workers(building: PlacedBuilding) -> Array[Worker]:
	var result: Array[Worker] = []
	for worker in _workplaces:
		if _workplaces[worker] == building:
			result.append(worker)
	return result


## How many more workers this building can take (0 for construction sites).
func free_slots(building: PlacedBuilding) -> int:
	if building.is_under_construction():
		return 0
	return maxi(building.worker_places() - assigned_workers(building).size(), 0)


## True if the worker can be assigned here: the building stands and is finished, it has a free
## slot, and the worker doesn't already work there.
func can_assign_worker(worker: Worker, building: PlacedBuilding) -> bool:
	if worker == null or building == null or not buildings.has(building):
		return false
	return workplace_of(worker) != building and free_slots(building) > 0 and worker.can_work_as(building.type.required_profession)


## Gives the worker this workplace, without checks. Use execute(AssignWorkerCommand) instead.
func assign_worker(worker: Worker, building: PlacedBuilding) -> void:
	_workplaces.erase(worker)   # someone who moves joins at the end of the new crew
	_workplaces[worker] = building
	worker_assignment_changed.emit(worker, building)


## Puts the crews back in the order their members joined (used by loading): assigned_workers()
## then lists them in the order given here.
func restore_joining_order(workers_in_order: Array[Worker]) -> void:
	for worker in workers_in_order:
		var building: PlacedBuilding = _workplaces.get(worker)
		if building != null:
			_workplaces.erase(worker)
			_workplaces[worker] = building


## Adds a world cell to the settlement, without checks. Use execute(MergeCellCommand) instead.
func merge_cell(cell: Vector2i) -> void:
	if map_settings != null:
		MapGenerator.add_cell(map, map_settings, cell)
		_add_cell_deposits(cell)
	world.merge(cell)
	world_cell_merged.emit(cell)
	if map_settings != null:
		# After the signal: the walking grid must cover the new cell before tracks are laid on it.
		var cell_size := Vector2i(map_settings.width, map_settings.height)
		RegionPaths.lay(self, Rect2i(cell * cell_size, cell_size))


## Sets the building's work area, without checks. Use execute(SetWorkAreaCommand) instead.
func set_work_area(building: PlacedBuilding, rect: Rect2i) -> void:
	building.set_work_area(rect)
	work_area_changed.emit(building)


## Takes the worker off their workplace, without checks. Use execute(UnassignWorkerCommand) instead.
func unassign_worker(worker: Worker) -> void:
	if _workplaces.erase(worker):
		worker_assignment_changed.emit(worker, null)

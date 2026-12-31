class_name PlacedBuilding
extends RefCounted
## One building that exists on the map.

## Sent when `status` changes (the building's label listens to this).
signal status_changed
## Sent when a log pile's owner lets go of it (the resource bar counts it from then on).
signal owner_changed
## Sent when the player chooses a new work area for this building (see `set_work_area`).
signal work_area_changed

var type: BuildingDef
## Adult beds held by someone who is not a settler (the wandering master).
var guests: int = 0
## Grid tile of the building's top-left corner (after rotating).
var grid_position: Vector2i
## Clockwise rotation in degrees: 0, 90, 180 or 270.
var rotation_degrees: int
## What this building holds. Its capacity comes from the building's `storage` data.
var storage: BuildingStorage
## Not null while the building is still a construction site (see ConstructionSite). Then
## `storage` is the site's materials store; the real storage comes when it is finished.
var construction: ConstructionSite = null
## On an upgrade site: the building being upgraded. It keeps the tiles and keeps working.
var upgrade_of: PlacedBuilding = null
## On the building being upgraded: its upgrade site (null when none).
var upgrade_site: PlacedBuilding = null
## On a move site: the building that will come here once the site is built. Until then it
## stays where it is and keeps working.
var move_of: PlacedBuilding = null
## On the building being moved: the site at its new spot (null when none).
var move_site: PlacedBuilding = null
## A log pile's woodcutter: only it takes from the pile while it is set. Haulers, construction
## sites and the resource total ignore the pile until the owner lets go (see release_owner).
var owner_worker: Worker = null
## What is wrong right now, e.g. "No trees" ("" = nothing). Set by the rules, shown by the view.
## While the workplace is stopped it reads as `stop_reason`.
var status: String:
	get:
		return stop_reason if stop_reason != "" else _status
	set(value):
		_status = value
var _status: String = ""
## "Paused" or "Limit reached" (see WorkOrders), "" while it works.
var stop_reason: String = ""
## The player paused this workplace (see PauseWorkplaceCommand).
var work_paused: bool = false
## Worker places the player closed (see SetWorkerPlacesCommand).
var closed_places: int = 0
## This workplace's hours (see SetHoursCommand): length -1 short, 0 normal, 1 long.
var hours_length: int = 0
## -1 early shift, 0 normal, 1 late.
var hours_shift: int = 0
## Farms only: the crops sown in turn (empty = the one crop). See SetRotationCommand.
var rotation: Array[CropDef] = []
## Farms only: the player rests the fields, so nothing is plowed or sown (see SetCropCommand).
var fields_resting: bool = false
## Farms only: the crop the player picked (null = the farm's default, see FarmWork.crop_for).
var crop: CropDef
## Schools only: the skill taught (null = none picked). See SetLessonCommand.
var lesson: SkillDef
## The animals of a pen (null for other buildings).
var herd: Herd = null
## A house that got no fuel today in a heating season (see WarmthSystem).
var is_cold: bool = false
## Days of candlelight a house has left (see CandleSystem).
var candle_days: int = 0
## Size of the fire, 0..1 (0 = not burning). See FireSystem.
var flames: float = 0.0
## How much of the building the fire has eaten, 0..1 (1 = destroyed).
var fire_damage: float = 0.0
## The rectangle the player chose for its workers to work in (tiles). Only used while
## `has_custom_work_area` is true; otherwise the default circle (`type.work_radius`) applies.
var work_area: Rect2i = Rect2i()
var has_custom_work_area: bool = false
## The name the player sees, e.g. "Woodcutter 2". Sites and piles keep the type's name;
## GameState gives finished buildings a number (see GameState.next_name_for).
var display_name: String = ""


## Goods made here in the season that began on day `made_since` (see ProducedGoods).
var made: Dictionary[ResourceDef, int] = {}
var made_since: int = 0
## Who was born, lived and died here (see HouseMemory). Only houses fill it.
var past: Array[Dictionary] = []


func _init(building_type: BuildingDef, position_on_grid: Vector2i, degrees: int = 0) -> void:
	type = building_type
	display_name = building_type.display_name
	grid_position = position_on_grid
	rotation_degrees = degrees
	storage = BuildingStorage.new(building_type.storage)
	if building_type.herd != null:
		herd = Herd.new(building_type.herd)


## How many workers may work here now: the type's slots minus the places the player closed.
## Read this, not `type.worker_slots`.
func worker_places() -> int:
	return maxi(type.worker_slots - closed_places, 0)


## For a construction site: how many settlers may build here at once (the player's choice, or
## the type's `max_builders`).
func builder_limit() -> int:
	if construction != null and construction.builder_choice > 0:
		return construction.builder_choice
	return type.max_builders


## True while this is an unfinished construction site.
func is_under_construction() -> bool:
	return construction != null


## True for a construction site where goods may be brought and builders may work right now.
func can_be_worked_on() -> bool:
	if move_of != null and move_of.is_burning():
		return false   # a burning building isn't moved until the fire is out
	return construction != null and not construction.paused and not construction.planned


## True for a building that is only planned and not started yet.
func is_planned() -> bool:
	return construction != null and construction.planned


## True for the site the player wants built before the others.
func is_first_in_line() -> bool:
	return construction != null and construction.build_first


## True for a finished warehouse (a site never counts as a warehouse).
func is_warehouse() -> bool:
	return type.is_warehouse and construction == null


## The other good the player told a workshop to make (null = its own, see BuildingDef.other_recipes).
var making: ResourceDef


## What it makes now: the player's choice, or the building's own output.
func output() -> ResourceDef:
	return making if making != null else type.output


## The recipe that goes with output().
func recipe() -> ProductionDef:
	for other in type.other_recipes:
		if other.output == making:
			return other
	return type.production


## True if this good, lying here, counts as the village's stock: anything in a storehouse or a
## loose pile, and what a finished workplace has made itself (never its ingredients).
func offers(resource: ResourceDef) -> bool:
	if is_under_construction() or is_owned_pile():
		return false
	if type.is_pile or type.is_warehouse:
		return true
	return type.output != null and (QualityGoods.base_of(resource) in type.outputs() or resource in type.extra_outputs
			or resource in type.side_goods)


func is_burning() -> bool:
	return flames > 0.0


## True once a fire is out and its damage is not mended yet.
func needs_repair() -> bool:
	return fire_damage > 0.0 and not is_burning() and not is_under_construction()


## Every grid tile this building covers.
func cells() -> Array[Vector2i]:
	return Footprint.cells(type.footprint, grid_position, rotation_degrees)


## Width and depth in tiles after rotating.
func size() -> Vector2i:
	return Footprint.rotated_size(type.footprint, rotation_degrees)


## The tile just outside the door, where workers go to use this building. It turns with
## the building's rotation.
func entrance_cell() -> Vector2i:
	return grid_position + Footprint.rotate_offset(type.entrance_offset, type.footprint, rotation_degrees)


## Which way the door faces on the map, pointing from the building out to the entrance tile.
func door_direction() -> Vector2i:
	return Footprint.rotate_direction(type.door_direction(), rotation_degrees)


## True if the tile is inside this building's work area: the chosen rectangle, or (when none was
## chosen) the default circle around the building. The tree and planting searches use this.
func is_in_work_area(cell: Vector2i) -> bool:
	if has_custom_work_area:
		return work_area.has_point(cell)
	return TreeService.in_work_radius(type, grid_position, rotation_degrees, cell)


## Every tile of the work area (for the searches and for drawing it).
func work_area_cells() -> Array[Vector2i]:
	if not has_custom_work_area:
		return TreeService.work_area(type, grid_position, rotation_degrees)
	var result: Array[Vector2i] = []
	for y in range(work_area.position.y, work_area.end.y):
		for x in range(work_area.position.x, work_area.end.x):
			result.append(Vector2i(x, y))
	return result


## The middle of the footprint in tile units (the work distance is measured from here).
func footprint_centre() -> Vector2:
	return Vector2(grid_position) + Vector2(size()) / 2.0


## True if every tile of the rectangle is at most `type.max_work_distance` tiles from the middle
## of the footprint (measured to the middle of the tile). An empty rectangle is never in reach.
func is_area_in_reach(rect: Rect2i) -> bool:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return false
	var centre := footprint_centre()
	for x in [rect.position.x, rect.end.x - 1]:
		for y in [rect.position.y, rect.end.y - 1]:
			if centre.distance_to(Vector2(x, y) + Vector2(0.5, 0.5)) > type.max_work_distance:
				return false
	return true


## Chooses the work area. The caller (SetWorkAreaCommand) has already checked it.
func set_work_area(rect: Rect2i) -> void:
	work_area = rect
	has_custom_work_area = true
	work_area_changed.emit()


## Short text about what is wrong, shown above the building (e.g. "No trees"); "" when all is well.
## The status without the stop reason over it (for saving).
func own_status() -> String:
	return _status


func set_status(text: String) -> void:
	if text == _status:
		return
	_status = text
	if stop_reason == "":
		status_changed.emit()


func set_stop_reason(text: String) -> void:
	if text == stop_reason:
		return
	stop_reason = text
	status_changed.emit()


## Hands a log pile over to everyone: haulers may now take from it (its woodcutter left).
func release_owner() -> void:
	if owner_worker == null:
		return
	owner_worker = null
	owner_changed.emit()


## True for a pile that only its woodcutter may take from (see `owner_worker`).
func is_owned_pile() -> bool:
	return type.is_pile and owner_worker != null

class_name WorkOrders
extends RefCounted
## The player's orders to workplaces: a pause per building (PlacedBuilding.work_paused) and a
## "stop at N" limit per good for the whole village. This is the one place that answers
## "is this workplace stopped now?" (`is_stopped`). The limit counts what the player's stores
## hold (StockpileService.total), so it can overshoot by the loads still on the way.

## Shown above a building the player paused.
const PAUSED_REASON := "Paused"
## Shown above a building whose goods have all reached their limits.
const LIMIT_REASON := "Limit reached"

## Good -> amount at which the village stops making it. Goods not listed have no limit.
var limits: Dictionary[ResourceDef, int] = {}
var _market: MarketState

var _stockpile: StockpileService


func _init(stockpile: StockpileService, market: MarketState = null) -> void:
	_stockpile = stockpile
	_market = market


## The limit of a good (0 = none).
func limit_of(resource: ResourceDef) -> int:
	return limits.get(resource, 0)


## Sets the limit of a good; 0 removes it. Use execute(SetProductionLimitCommand) in play.
func set_limit(resource: ResourceDef, amount: int) -> void:
	if amount > 0:
		limits[resource] = amount
	else:
		limits.erase(resource)


func is_limit_reached(resource: ResourceDef) -> bool:
	if not limits.has(resource):
		return false
	# Every quality counts, but not what is kept for the merchant.
	var have := 0
	for good in [resource] + QualityGoods.variants(resource):
		if _market == null or not _market.is_for_trade(good):
			have += _stockpile.total(good)
	return have >= limits[resource]


## The goods this workplace makes (none for haulers, builders, scholars and the like).
static func goods_made(building: PlacedBuilding) -> Array[ResourceDef]:
	if building.type.worker_slots <= 0:
		return []
	if building.type.work != null:
		return building.type.work.goods(building)
	var made := outputs_of(building.type)
	if building.making != null:
		made[0] = building.making
	return made


## A building type's `output` and `extra_outputs`.
static func outputs_of(type: BuildingDef) -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	if type.output != null:
		result.append(type.output)
	result.append_array(type.extra_outputs)
	return result


## Why the workplace makes nothing new right now, or "" if it works.
func stop_reason(building: PlacedBuilding) -> String:
	if building.work_paused:
		return PAUSED_REASON
	var made := goods_made(building)
	if made.is_empty():
		return ""
	for resource in made:
		if not is_limit_reached(resource):
			return ""   # something it makes is still wanted
	return LIMIT_REASON


## True if the workplace is paused, or everything it makes has reached its limit.
func is_stopped(building: PlacedBuilding) -> bool:
	return stop_reason(building) != ""

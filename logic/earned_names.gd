class_name EarnedNames
extends RefCounted
## Counts what each settler does and gives them a name for it, such as "Anna the Roadmaker".
## A settler gets one earned name and keeps it: the first they qualify for. The names and their
## limits are EarnedNameDef files in /data/earned_names. No nodes.

## A settler earned a name. `old_name` is what they were called before.
signal name_earned(worker: Worker, old_name: String)

var catalog: EarnedNameCatalog = load("res://data/earned_name_catalog.tres")
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_system = system
	state.fields.crop_harvested.connect(func(_cell: Vector2i, _crop: CropDef, farmer: Worker) -> void:
		if farmer != null:
			add(farmer, EarnedNameDef.Deed.HARVESTS, 1))


## Counts `amount` of a deed for this settler. `resource` is what was gathered (GATHERED only).
func add(worker: Worker, deed: EarnedNameDef.Deed, amount: int, resource: ResourceDef = null) -> void:
	if catalog == null or worker.is_child() or not worker.epithet.is_empty():
		return
	for def in catalog.names:
		if not def.counts(deed, resource):
			continue
		worker.deeds[def.id] = worker.deeds.get(def.id, 0) + amount
		if worker.deeds[def.id] >= def.threshold:
			_give(worker, def)
			return


func _give(worker: Worker, def: EarnedNameDef) -> void:
	var old_name := worker.display_name
	_system.family.change_name(worker, worker.first_name, worker.surname, def.title)
	name_earned.emit(worker, old_name)

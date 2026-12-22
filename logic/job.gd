class_name Job
extends RefCounted
## One piece of work on the job board.
## HAUL: carry some of a resource from a source building to a target building.
## BUILD: walk to a construction site (source and target are both the site) and work there
## until it is finished. A BUILD job has no resource and amount 0, and promises nothing.

enum Type { HAUL, BUILD }
## CANCELLED: the job can no longer be done (e.g. its target is walled in) and was removed.
enum State { OPEN, CLAIMED, DONE, CANCELLED }

var id: int
var type: Type = Type.HAUL
## Where the goods are picked up.
var source: PlacedBuilding
## Where the goods are delivered (the "target building").
var target: PlacedBuilding
var resource: ResourceDef
var amount: int
var state: State = State.OPEN
## Whoever claimed it (a Worker), or null while open.
var claimed_by: RefCounted
## True while the goods at the source and the room at the target are promised to this job.
## That only happens while a worker has claimed it: an open job is just a request.
var reserved: bool = false
## True for a trip that carries a switched-off good from one storehouse to another. It comes
## after all other hauling, and other jobs may still ask for the same goods and room.
var moves_out: bool = false


func _init(job_id: int, haul_source: PlacedBuilding, haul_target: PlacedBuilding,
		haul_resource: ResourceDef, haul_amount: int) -> void:
	id = job_id
	source = haul_source
	target = haul_target
	resource = haul_resource
	amount = haul_amount

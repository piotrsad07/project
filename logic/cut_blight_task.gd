class_name CutBlightTask
extends FieldWorkTask
## A farmer cuts out a sick tile it has claimed, so the blight cannot spread from it.


func work_state() -> Worker.State:
	return Worker.State.HARVESTING


func wanted_state() -> FieldService.CropState:
	return FieldService.CropState.BLIGHTED


func work_time() -> float:
	return _fields.blight.cut_seconds


func complete() -> void:
	_fields.cut_blight(cell)


func work_label() -> String:
	return "Cutting out blight"

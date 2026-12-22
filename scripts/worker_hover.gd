class_name WorkerHover
extends Node
## Every frame, tells the WorkersView which settlers to label: the one under the mouse and the
## selected one.

var _view: WorkersView
var _selector: WorkerSelector
var _camera_rig: CameraController


func setup(view: WorkersView, selector: WorkerSelector, camera_rig: CameraController) -> void:
	_view = view
	_selector = selector
	_camera_rig = camera_rig


func _process(_delta: float) -> void:
	if _view != null:
		_view.set_focus(hovered(), _selector.selected())


## The settler under the mouse, or null (also while the mouse is over a panel).
func hovered() -> Worker:
	if get_viewport().gui_get_hovered_control() != null:
		return null
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	return _selector.worker_near(hit as Vector3) if hit != null else null

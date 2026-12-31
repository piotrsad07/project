class_name GroupPanel
extends PanelContainer
## The panel on the right while several settlers are selected: their names (click one to open
## that settler) and the "Put to work at..." button. Only shows; GroupControls does the work.

## A name was clicked.
signal settler_clicked(worker: Worker)
## "Put to work at..." was pressed (or its Cancel).
signal work_pressed
## "Release" was pressed.
signal release_pressed
signal stance_pressed
signal formation_pressed
signal close_requested

const WORK_TEXT := "Put to work at..."
const PICKING_TEXT := "Cancel: click a workplace"
## Gap kept below the panel.
const SCREEN_MARGIN := 18.0
const MIN_LIST_HEIGHT := 120.0

var _title := Label.new()
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _work := Button.new()
var _release := Button.new()
var _stance := Button.new()
var _formation := Button.new()


func _init() -> void:
	custom_minimum_size = Vector2(420, 0)
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.add_child(_make_header())
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	column.add_child(_scroll)
	_work.name = "PutToWork"
	_work.text = WORK_TEXT
	_work.focus_mode = Control.FOCUS_NONE
	_work.pressed.connect(func() -> void: work_pressed.emit())
	column.add_child(_work)
	_release.name = "Release"
	_release.text = "Release"
	_release.tooltip_text = "Leave the post and go back to normal life"
	_release.focus_mode = Control.FOCUS_NONE
	_release.pressed.connect(func() -> void: release_pressed.emit())
	column.add_child(_release)
	var orders := HBoxContainer.new()
	_stance.name = "Stance"
	_stance.tooltip_text = "In a fight: hold your ground, or go after the enemy"
	_formation.name = "Formation"
	_formation.tooltip_text = "How they stand when you right-click the ground"
	for button: Button in [_stance, _formation]:
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		orders.add_child(button)
	_stance.pressed.connect(func() -> void: stance_pressed.emit())
	_formation.pressed.connect(func() -> void: formation_pressed.emit())
	column.add_child(orders)


## Same spot as the settler and building panels.
func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -438.0
	offset_right = -18.0
	offset_top = 200.0
	offset_bottom = 200.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN


## Lists these settlers (an empty list hides the panel).
func show_members(state: GameState, members: Array[Worker], combat: CombatDef) -> void:
	visible = not members.is_empty()
	var fighters := members.filter(func(worker: Worker) -> bool: return worker.can_march())
	_stance.get_parent().visible = not fighters.is_empty()
	if not fighters.is_empty():
		_stance.text = "Charge" if fighters[0].charge else "Hold"
		_formation.text = combat.formation(fighters[0].formation).display_name
	_release.visible = members.any(func(worker: Worker) -> bool: return worker.has_post())
	for row in _list.get_children():
		_list.remove_child(row)
		row.queue_free()
	_title.text = "1 settler" if members.size() == 1 else "%d settlers" % members.size()
	for worker in members:
		var row := Button.new()
		row.text = _row_text(state, worker)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.clip_text = true
		row.focus_mode = Control.FOCUS_NONE
		row.pressed.connect(func() -> void: settler_clicked.emit(worker))
		_list.add_child(row)
	_fit_height()


func set_picking(on: bool) -> void:
	_work.text = PICKING_TEXT if on else WORK_TEXT


func row_texts() -> Array[String]:
	var result: Array[String] = []
	for row: Button in _list.get_children():
		result.append(row.text)
	return result


static func _row_text(state: GameState, worker: Worker) -> String:
	var job := "free" if state.workplace_of(worker) == null else WorkerText.profession_name(worker)
	return "%s · %s" % [worker.display_name, job]


func _fit_height() -> void:
	if not is_inside_tree() or _list.get_child_count() == 0:
		return
	var rows := _list.get_combined_minimum_size().y
	var room := get_viewport_rect().size.y - offset_top - SCREEN_MARGIN - 230.0
	_scroll.custom_minimum_size.y = minf(rows, maxf(room, MIN_LIST_HEIGHT))
	reset_size.call_deferred()


func _make_header() -> Control:
	var row := HBoxContainer.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_title)
	var close := Button.new()
	close.name = "Close"
	close.text = "X"
	close.tooltip_text = "Close (Esc)"
	close.custom_minimum_size = Vector2(32, 32)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: close_requested.emit())
	row.add_child(close)
	return row

class_name BuildPanel
extends PanelContainer
## The build menu: tabs from the build category catalog, a grid of cards for the open tab,
## and the details of the chosen card.
## It only shows things and sends signals; the stockpile says what can be afforded.
## The Planning toggle (or the plan_mode key) lets any building be chosen and placed as a plan;
## "Start all planned" starts the plans. "Walking map" asks for the walking-time view.

## Sent when the player picks a building card they can afford.
signal building_selected(type: BuildingDef)
## Sent when the player picks a road card they can afford.
signal road_selected(road: RoadDef)
## Sent when the player picks the Demolish card.
signal demolish_selected
## Planning mode was switched on or off.
signal planning_toggled(on: bool)
## "Start all planned" was pressed.
signal start_all_requested
## "Tired soil" was pressed.
signal soil_view_requested
## Sent when the player picks the Clear land card.
signal clear_selected
## The "Walking map" button was pressed.
signal walk_map_requested
## The player picked the Upgrade card.
signal upgrade_selected
signal layout_save_requested
signal layout_selected(layout_name: String)
signal layout_delete_requested(layout_name: String)
## The "Rebuild burnt" button.
signal rebuild_requested

const DEMOLISH_ID := &"demolish"
const CLEAR_ID := &"clear_land"
const UPGRADE_ID := &"upgrade"
const SAVE_LAYOUT_ID := &"save_layout"
## Gap between the panel's bottom edge and the "Village needs" note under it.
const NOTE_GAP := 14.0
## Gap to the bottom of the window when the note is hidden.
const BOTTOM_MARGIN := 18.0
## The card list never gets shorter than this, however small the window.
const MIN_CARDS_HEIGHT := 100.0
## A card's least height, and the space around what is on it.
const CARD_HEIGHT := 66.0
const CARD_PADDING := 10

@onready var _tabs: HFlowContainer = $Margin/Content/Tabs
@onready var _scroll: ScrollContainer = $Margin/Content/Scroll
@onready var _cards: GridContainer = $Margin/Content/Scroll/Cards
@onready var _details: VBoxContainer = $Margin/Content/Details

var _stockpile: StockpileService
var _buildings: BuildingCatalog
var _roads: RoadCatalog
var _categories: BuildCategoryCatalog

var _tab_group := ButtonGroup.new()
var _tab_buttons: Dictionary[StringName, Button] = {}
var _current_tab: StringName = &""
## Where each tab was scrolled to (tab id -> pixels).
var _tab_scrolls: Dictionary[StringName, int] = {}
var _card_group := ButtonGroup.new()
## One entry per card of the open tab: id, button, name, cost_label, cost (Dictionary), kind, def.
var _entries: Array[Dictionary] = []
var _selected_id: StringName = &""
var _note_label: Label
var _refresh_queued: bool = false
var _note_below: Control
var _research: ResearchService
var _ranks: RankService
var _planning := false
var _plan_button: Button
var _rebuild_button: Button
var _layouts: LayoutBook
var _start_all_button: Button
var _soil_button: Button
var _planned_state: GameState
var _walk_map_button: Button
var _system: WorkerSystem
## What the lock is waiting for, listed under the note.
var _progress_box: VBoxContainer
var _progress_shown := ""
var _since_refresh := 0.0

## Seconds between updates of the counts and lock progress while the panel is open.
const REFRESH_SECONDS := 0.5


func _ready() -> void:
	_add_plan_row()
	_add_view_row()
	minimum_size_changed.connect(_fit_height)
	get_viewport().size_changed.connect(_fit_height)
	visibility_changed.connect(_fit_height)
	visibility_changed.connect(_queue_refresh)   # status lines are skipped while closed
	if _categories != null:
		_build_tabs()
	_fit_height.call_deferred()


## Writes the keys on the buttons again, after the player changed one.
func refresh_keys() -> void:
	_soil_button.text = "Tired soil (%s)" % KeyBindings.label(&"toggle_soil_view")
	_plan_button.text = "Planning (%s)" % KeyBindings.label(&"plan_mode")
	_walk_map_button.text = "Walking map (%s)" % KeyBindings.label(&"walk_map")


## The Planning toggle and "Start all planned", under the title.
func _add_plan_row() -> void:
	var row := HBoxContainer.new()
	_plan_button = Button.new()
	_plan_button.name = "Planning"
	_plan_button.text = "Planning (%s)" % KeyBindings.label(&"plan_mode")
	_plan_button.toggle_mode = true
	_plan_button.focus_mode = Control.FOCUS_NONE
	_plan_button.toggled.connect(set_planning)
	row.add_child(_plan_button)
	_start_all_button = Button.new()
	_start_all_button.name = "StartAllPlanned"
	_start_all_button.focus_mode = Control.FOCUS_NONE
	_start_all_button.pressed.connect(func() -> void: start_all_requested.emit())
	_start_all_button.visible = false
	row.add_child(_start_all_button)
	_rebuild_button = Button.new()
	_rebuild_button.name = "RebuildBurnt"
	_rebuild_button.focus_mode = Control.FOCUS_NONE
	_rebuild_button.pressed.connect(func() -> void: rebuild_requested.emit())
	_rebuild_button.visible = false
	row.add_child(_rebuild_button)
	var content: VBoxContainer = $Margin/Content
	content.add_child(row)
	content.move_child(row, 1)


## The map view toggles, on their own row under the Planning row.
func _add_view_row() -> void:
	var row := HBoxContainer.new()
	_walk_map_button = Button.new()
	_walk_map_button.name = "WalkMap"
	_walk_map_button.text = "Walking map (%s)" % KeyBindings.label(&"walk_map")
	_walk_map_button.toggle_mode = true
	_walk_map_button.focus_mode = Control.FOCUS_NONE
	_walk_map_button.pressed.connect(func() -> void: walk_map_requested.emit())
	row.add_child(_walk_map_button)
	_soil_button = Button.new()
	_soil_button.name = "SoilView"
	_soil_button.text = "Tired soil (%s)" % KeyBindings.label(&"toggle_soil_view")
	_soil_button.toggle_mode = true
	_soil_button.focus_mode = Control.FOCUS_NONE
	_soil_button.pressed.connect(func() -> void: soil_view_requested.emit())
	row.add_child(_soil_button)
	var content: VBoxContainer = $Margin/Content
	content.add_child(row)
	content.move_child(row, 2)


## Shows the "Walking map" button as on or off, without asking for the view.
func set_walk_map_pressed(on: bool) -> void:
	_walk_map_button.set_pressed_no_signal(on)


## Keeps the button pressed in while the view shows.
func set_soil_view_pressed(on: bool) -> void:
	_soil_button.set_pressed_no_signal(on)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plan_mode", false, true):   # not Ctrl+Z
		set_planning(not _planning)
		get_viewport().set_input_as_handled()


func set_planning(on: bool) -> void:
	if on == _planning:
		return
	_planning = on
	_plan_button.set_pressed_no_signal(on)
	_queue_refresh()
	planning_toggled.emit(on)


func is_planning() -> bool:
	return _planning


## Lets the panel count the planned buildings for "Start all planned", and how many of each
## building the player has.
func watch_plans(state: GameState) -> void:
	_planned_state = state
	state.building_placed.connect(_queue_refresh.unbind(1))
	state.building_removed.connect(_queue_refresh.unbind(1))
	state.construction_finished.connect(_queue_refresh.unbind(2))
	_queue_refresh()
	state.building_placed.connect(_update_start_all.unbind(1))
	state.building_removed.connect(_update_start_all.unbind(1))
	state.site_orders_changed.connect(_update_start_all.unbind(1))
	_update_start_all()


func _update_start_all() -> void:
	var count := _planned_state.buildings.filter(func(b: PlacedBuilding) -> bool: return b.is_planned()).size()
	_start_all_button.text = "Start all planned (%d)" % count
	_start_all_button.visible = count > 0


## Polled with the rest: the fire notes what burnt after the building is already gone.
func _update_rebuild() -> void:
	var count := _planned_state.burnt.size() if _planned_state != null else 0
	_rebuild_button.text = "Rebuild burnt (%d)" % count
	_rebuild_button.visible = count > 0


## A plan costs nothing yet, so in planning mode any unlocked building can be chosen.
func _can_pick(entry: Dictionary) -> bool:
	if _lock_text(entry) != "":
		return false
	return (_planning and entry["kind"] == &"building") or _stockpile.can_afford(entry["cost"])


## Stretches the panel down to just above the note set with set_note_below (or the window's bottom
## while that is hidden); cards that do not fit scroll (mouse wheel).
func _fit_height() -> void:
	if _scroll == null or not visible:
		return
	var bottom := get_viewport_rect().size.y - BOTTOM_MARGIN
	if _note_below != null and _note_below.visible:
		bottom = _note_below.position.y - NOTE_GAP
	var rest := get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	_scroll.custom_minimum_size.y = maxf(bottom - position.y - rest, MIN_CARDS_HEIGHT)
	# A Control does not shrink by itself when its contents do.
	size.y = 0.0


## The panel ends above this note and follows it as it grows, shrinks or hides.
func set_note_below(note: Control) -> void:
	_note_below = note
	note.item_rect_changed.connect(_fit_height)
	note.visibility_changed.connect(_fit_height)
	_fit_height()


## Gives the panel what it shows. Call once after the panel is in the scene.
func setup(stockpile: StockpileService, buildings: BuildingCatalog, roads: RoadCatalog, categories: BuildCategoryCatalog) -> void:
	_stockpile = stockpile
	_buildings = buildings
	_roads = roads
	_categories = categories
	_stockpile.changed.connect(_queue_refresh)
	if is_node_ready():
		_build_tabs()


## Buildings still locked by research are shown greyed out and can't be picked.
func set_research(research: ResearchService) -> void:
	_research = research
	research.completed.connect(func(_done: ResearchDef) -> void: _queue_refresh())


## Buildings the village rank doesn't open yet are greyed out too. With the worker system a
## locked card says what the rank still asks for.
func set_ranks(ranks: RankService, system: WorkerSystem = null) -> void:
	_ranks = ranks
	_system = system
	ranks.changed.connect(_queue_refresh)


## Lock progress moves without any signal (settlers, meals, study points), so it is polled.
func _process(delta: float) -> void:
	_since_refresh += delta
	if _since_refresh >= REFRESH_SECONDS and is_visible_in_tree():
		_since_refresh = 0.0
		_refresh()


## The line under a card's cost: what a locked one is waiting for, else how many are owned.
func _status_text(entry: Dictionary) -> String:
	if entry["kind"] != &"building":
		return ""
	var type: BuildingDef = entry["def"]
	var rank := _ranks.lock_for(type) if _ranks != null else null
	if rank != null:
		return UnlockProgress.rank_short(_ranks, rank, _system) if _system != null else ""
	var research := _research.lock_for(type) if _research != null else null
	if research != null:
		return UnlockProgress.research_short(_research, research)
	return BuildingCount.text(_planned_state, type) if _planned_state != null else ""


func _progress_lines(entry: Dictionary) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if entry["kind"] != &"building":
		return none
	var type: BuildingDef = entry["def"]
	var rank := _ranks.lock_for(type) if _ranks != null else null
	if rank != null:
		return UnlockProgress.rank_lines(_ranks, rank, _system) if _system != null else none
	var research := _research.lock_for(type) if _research != null else null
	return UnlockProgress.research_lines(_research, research) if research != null else none


## Why this card can't be picked yet (rank or research), or "".
func _lock_text(entry: Dictionary) -> String:
	if entry["kind"] != &"building":
		return ""
	var rank := _ranks.lock_for(entry["def"]) if _ranks != null else null
	if rank != null:
		return "Needs a %s" % rank.display_name
	var research := _research.lock_for(entry["def"]) if _research != null else null
	return "Research %s first" % research.display_name if research != null else ""


## Opens the tab with this id (clears the chosen card).
func select_tab(id: StringName) -> void:
	if not _tab_buttons.has(id):
		return
	_tab_buttons[id].button_pressed = true
	_open_tab(id)


func current_tab() -> StringName:
	return _current_tab


func tab_button(id: StringName) -> Button:
	return _tab_buttons.get(id)


func tab_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_tab_buttons.keys())
	return ids


## Where the Layouts tab reads its cards from.
func set_layouts(book: LayoutBook) -> void:
	_layouts = book
	refresh_layouts()


## Call after a layout was saved or deleted.
func refresh_layouts() -> void:
	var category := _categories.find(_current_tab) if _categories != null else null
	if category != null and category.kind == BuildCategoryDef.Kind.LAYOUTS:
		_open_tab(_current_tab)


## The card with this id (building, road or "demolish"); opens the tab that holds it. Null if none.
func card_for(id: StringName) -> Button:
	var entry := _entry(id)
	if entry.is_empty():
		var tab := _tab_holding(id)
		if tab == &"":
			return null
		select_tab(tab)
		entry = _entry(id)
	return entry["button"] if not entry.is_empty() else null


func selected_card_id() -> StringName:
	return _selected_id


## All the texts in the details area, one per line.
func details_text() -> String:
	var lines: PackedStringArray = []
	for child in _details.get_children():
		if child is Label:
			lines.append((child as Label).text)
		for line in child.get_children():
			lines.append((line as Label).text)
	return "\n".join(lines)


func is_card_affordable(id: StringName) -> bool:
	var entry := _entry(id)
	return not entry.is_empty() and _stockpile.can_afford(entry["cost"])


# --- tabs ---

func _build_tabs() -> void:
	for category in _categories.categories:
		var button := Button.new()
		button.text = category.display_name
		button.theme_type_variation = &"BuildTabButton"
		button.toggle_mode = true
		button.button_group = _tab_group
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_tab_pressed.bind(category.id))
		_tabs.add_child(button)
		_tab_buttons[category.id] = button
	if not _categories.categories.is_empty():
		select_tab(_categories.categories[0].id)


## A tab clicked by the player. The Demolish tab has one card, so clicking the tab picks it
## straight away (each click sends demolish_selected; Main turns the mode on or off).
func _on_tab_pressed(id: StringName) -> void:
	_open_tab(id)
	var category := _categories.find(id)
	if category != null and category.kind == BuildCategoryDef.Kind.DEMOLISH:
		_on_card_pressed(DEMOLISH_ID)
	elif category != null and category.kind == BuildCategoryDef.Kind.CLEAR:
		_on_card_pressed(CLEAR_ID)
	elif category != null and category.kind == BuildCategoryDef.Kind.UPGRADE:
		_on_card_pressed(UPGRADE_ID)


func _open_tab(id: StringName) -> void:
	if _current_tab != &"":
		_tab_scrolls[_current_tab] = _scroll.scroll_vertical
	_current_tab = id
	_clear_cards()
	_selected_id = &""
	_show_details(&"")
	var category := _categories.find(id)
	if category == null:
		return
	match category.kind:
		BuildCategoryDef.Kind.BUILDINGS:
			for type in _buildings.buildings:
				if type.build_category == category:
					_add_building_card(type)
		BuildCategoryDef.Kind.ROADS:
			for road in _roads.roads:
				if road.in_build_menu:
					_add_road_card(road)
		BuildCategoryDef.Kind.DEMOLISH:
			_add_demolish_card(category)
		BuildCategoryDef.Kind.CLEAR:
			_add_clear_card(category)
		BuildCategoryDef.Kind.UPGRADE:
			_add_tool_card(UPGRADE_ID, category, &"upgrade", HousePicture.Shape.HOUSE)
		BuildCategoryDef.Kind.LAYOUTS:
			_add_layout_cards(category)
	_refresh()
	# Deferred: the new cards must be laid out before the list can scroll that far.
	_scroll.set_deferred("scroll_vertical", _tab_scrolls.get(id, 0))


func _tab_holding(id: StringName) -> StringName:
	if id == DEMOLISH_ID:
		return _first_tab_of_kind(BuildCategoryDef.Kind.DEMOLISH)
	if id == CLEAR_ID:
		return _first_tab_of_kind(BuildCategoryDef.Kind.CLEAR)
	if id == UPGRADE_ID:
		return _first_tab_of_kind(BuildCategoryDef.Kind.UPGRADE)
	if id == SAVE_LAYOUT_ID:
		return _first_tab_of_kind(BuildCategoryDef.Kind.LAYOUTS)
	if _roads != null and _roads.find(id) != null:
		return _first_tab_of_kind(BuildCategoryDef.Kind.ROADS)
	var type := _buildings.find(id) if _buildings != null else null
	return type.build_category.id if type != null and type.build_category != null else &""


func _first_tab_of_kind(kind: BuildCategoryDef.Kind) -> StringName:
	for category in _categories.categories:
		if category.kind == kind:
			return category.id
	return &""


# --- cards ---

func _clear_cards() -> void:
	for entry in _entries:
		(entry["button"] as Button).queue_free()
		_cards.remove_child(entry["button"])
	_entries.clear()
	_card_group = ButtonGroup.new()


func _add_building_card(type: BuildingDef) -> void:
	var picture := _make_picture(HousePicture.Shape.HOUSE, type.color)
	var cost_text := StockpileService.describe(type.cost)
	_add_card(type.id, type.display_name, cost_text, type.cost, picture, &"building", type)


func _add_road_card(road: RoadDef) -> void:
	var picture := _make_picture(HousePicture.Shape.ROAD, road.color)
	var cost_text := "%s a tile" % StockpileService.describe(road.cost)
	_add_card(road.id, road.display_name, cost_text, road.cost, picture, &"road", road)


func _add_demolish_card(category: BuildCategoryDef) -> void:
	var picture := _make_picture(HousePicture.Shape.DEMOLISH)
	var no_cost: Dictionary[ResourceDef, int] = {}
	_add_card(DEMOLISH_ID, category.display_name, category.card_note, no_cost, picture, &"demolish", category)


func _add_clear_card(category: BuildCategoryDef) -> void:
	var picture := _make_picture(HousePicture.Shape.STUMP)
	var no_cost: Dictionary[ResourceDef, int] = {}
	_add_card(CLEAR_ID, category.display_name, category.card_note, no_cost, picture, &"clear", category)


## A card with no cost that starts a map tool.
func _add_tool_card(id: StringName, category: BuildCategoryDef, kind: StringName, shape: HousePicture.Shape) -> void:
	var no_cost: Dictionary[ResourceDef, int] = {}
	_add_card(id, category.display_name, category.card_note, no_cost, _make_picture(shape), kind, category)


func _add_layout_cards(category: BuildCategoryDef) -> void:
	var no_cost: Dictionary[ResourceDef, int] = {}
	_add_card(SAVE_LAYOUT_ID, "Save a new layout", category.card_note, no_cost,
			_make_picture(HousePicture.Shape.HOUSE), &"save_layout", category)
	if _layouts == null:
		return
	for layout in _layouts.layouts:
		var text := "%d buildings, %d road tiles" % [layout["buildings"].size(), layout["roads"].size()]
		_add_card(StringName(str(layout["name"])), layout["name"], text, no_cost,
				_make_picture(HousePicture.Shape.HOUSE), &"layout", category)


func _make_picture(shape: HousePicture.Shape, tint: Color = Color.WHITE) -> HousePicture:
	var picture := HousePicture.new()
	picture.show_picture(shape, tint)
	return picture


func _add_card(id: StringName, title: String, cost_text: String, cost: Dictionary[ResourceDef, int],
		picture: HousePicture, kind: StringName, def: Resource) -> void:
	var button := Button.new()
	button.name = "Card_%s" % id
	button.toggle_mode = true
	button.button_group = _card_group
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0.0, CARD_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, CARD_PADDING)
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name_label := _make_label(title)
	var cost_label := _make_label(cost_text)
	cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(name_label)
	texts.add_child(cost_label)
	var recipe := RecipeText.short(def) if kind == &"building" else ""
	if recipe != "":
		var recipe_label := _make_label(recipe)
		recipe_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		recipe_label.theme_type_variation = &"MutedLabel"
		texts.add_child(recipe_label)
	var status_label := _make_label("")
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.theme_type_variation = &"MutedLabel"
	status_label.visible = false
	texts.add_child(status_label)
	row.add_child(texts)
	button.add_child(row)
	row.minimum_size_changed.connect(_grow_card.bind(button, row))
	button.pressed.connect(_on_card_pressed.bind(id))
	_cards.add_child(button)
	_entries.append({"id": id, "button": button, "name": name_label, "cost_label": cost_label,
		"status_label": status_label, "cost": cost, "kind": kind, "def": def})


## A button does not grow with its children: a card with a long, wrapped cost is made taller.
func _grow_card(button: Button, row: Control) -> void:
	button.custom_minimum_size.y = maxf(CARD_HEIGHT, row.get_combined_minimum_size().y + 2.0 * CARD_PADDING)


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _entry(id: StringName) -> Dictionary:
	for entry in _entries:
		if entry["id"] == id:
			return entry
	return {}


func _queue_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	_refresh.call_deferred()


## Updates the card styles and the note under the details to what the player can afford now.
func _refresh() -> void:
	_refresh_queued = false
	_update_rebuild()
	for entry in _entries:
		var ok := _can_pick(entry)
		(entry["button"] as Button).theme_type_variation = &"BuildCard" if ok else &"BuildCardUnaffordable"
		(entry["name"] as Label).theme_type_variation = &"CardNameLabel" if ok else &"CardNameBadLabel"
		(entry["cost_label"] as Label).theme_type_variation = &"CardCostLabel" if ok else &"CardCostBadLabel"
		if not is_visible_in_tree():
			continue
		var status_label: Label = entry["status_label"]
		status_label.text = _status_text(entry)
		status_label.visible = status_label.text != ""
	_update_note()


func _on_card_pressed(id: StringName) -> void:
	var entry := _entry(id)
	if entry.is_empty():
		return
	(entry["button"] as Button).button_pressed = true
	_selected_id = id
	_show_details(id)
	_show_selected_card()
	if not _can_pick(entry):
		return
	match entry["kind"]:
		&"building":
			building_selected.emit(entry["def"])
		&"road":
			road_selected.emit(entry["def"])
		&"demolish":
			demolish_selected.emit()
		&"clear":
			clear_selected.emit()
		&"upgrade":
			upgrade_selected.emit()
		&"save_layout":
			layout_save_requested.emit()
		&"layout":
			layout_selected.emit(String(id))


# --- details ---

func _show_details(id: StringName) -> void:
	for child in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	_note_label = null
	_progress_box = null
	_progress_shown = ""
	var entry := _entry(id)
	_details.visible = not entry.is_empty()
	if entry.is_empty():
		return
	_add_detail_label(_title_of(entry), &"DetailTitleLabel")
	_add_detail_label(_size_text(entry), &"MutedLabel")
	if entry["kind"] == &"building" and RecipeText.full(entry["def"]) != "":
		_add_detail_label(RecipeText.full(entry["def"]), &"").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var body := _add_detail_label(_description_of(entry), &"")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_label = _add_detail_label("", &"")
	_progress_box = VBoxContainer.new()
	_details.add_child(_progress_box)
	if entry["kind"] == &"layout":
		var delete := Button.new()
		delete.name = "DeleteLayout"
		delete.text = "Delete this layout"
		delete.focus_mode = Control.FOCUS_NONE
		delete.pressed.connect(func() -> void: layout_delete_requested.emit(String(id)))
		_details.add_child(delete)
	_update_note()


func _add_detail_label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	if variation != &"":
		label.theme_type_variation = variation
	_details.add_child(label)
	return label


func _update_note() -> void:
	if _note_label == null:
		return
	var entry := _entry(_selected_id)
	if entry.is_empty():
		return
	var cost: Dictionary[ResourceDef, int] = entry["cost"]
	var lock := _lock_text(entry)
	_update_progress(entry)
	if lock != "":
		_note_label.theme_type_variation = &"DetailNoteBadLabel"
		_note_label.text = lock
	elif _stockpile.can_afford(cost):
		_note_label.theme_type_variation = &"DetailNoteGoodLabel"
		_note_label.text = _good_note(entry["kind"])
	else:
		_note_label.theme_type_variation = &"DetailNoteBadLabel"
		_note_label.text = "Needs %s more" % StockpileService.describe(_stockpile.missing(cost))


## One line per thing the lock waits for. Rebuilt only when a line changes.
func _update_progress(entry: Dictionary) -> void:
	var lines := _progress_lines(entry)
	var shown := str(lines)
	if shown == _progress_shown:
		return
	_progress_shown = shown
	for child in _progress_box.get_children():
		_progress_box.remove_child(child)
		child.queue_free()
	# What is done shares one line, so a long list stays clear of the note under the panel.
	var done: PackedStringArray = []
	for line in lines:
		if line["met"]:
			done.append(line["text"])
		else:
			_add_progress_label("To do: %s" % line["text"], &"DetailNoteBadLabel")
	if not done.is_empty():
		_add_progress_label("Done: %s" % ", ".join(done), &"DetailNoteGoodLabel")


func _add_progress_label(text: String, variation: StringName) -> void:
	var label := _make_label(text)
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_progress_box.add_child(label)


## The details make the card list shorter: keep the chosen card in sight.
func _show_selected_card() -> void:
	var entry := _entry(_selected_id)
	if not entry.is_empty() and is_visible_in_tree():
		await get_tree().process_frame
		if is_instance_valid(entry["button"]) and (entry["button"] as Button).is_inside_tree():
			_scroll.ensure_control_visible(entry["button"])


func _good_note(kind: StringName) -> String:
	match kind:
		&"road":
			return "You can afford it. Click or drag on the map to lay it."
		&"demolish":
			return "Click a building, or drag a box over several."
		&"clear":
			return "Drag a rectangle over trees and stumps."
		&"upgrade":
			return "Click a building, or drag a box over several."
		&"save_layout":
			return "Drag a rectangle over buildings and roads."
		&"layout":
			return "Click on the map to place it."
	return "You can afford it. Click on the map to place it."


func _title_of(entry: Dictionary) -> String:
	return (entry["name"] as Label).text


func _size_text(entry: Dictionary) -> String:
	match entry["kind"]:
		&"building":
			var type: BuildingDef = entry["def"]
			return "%d x %d, %s" % [type.footprint.x, type.footprint.y, _workers_text(type.worker_slots)]
		&"road":
			return "1 x 1, %s" % _workers_text(0)
	return "Any size"


func _workers_text(count: int) -> String:
	return "%d worker%s" % [count, "" if count == 1 else "s"]


func _description_of(entry: Dictionary) -> String:
	return KeyBindings.fill(entry["def"].description)

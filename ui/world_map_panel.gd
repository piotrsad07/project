class_name WorldMapPanel
extends ParchmentScroll
## The world map: a wide parchment (WorldMapView) between two upright wooden rollers, under the
## banners, and a box bottom left about the clicked cell, with Scout for unknown land and Merge for
## scouted land next to yours (MergeCellCommand).
## Built on ParchmentScroll for the opening, closing and pausing; its paper is not shown.
## Open and close it with the world map key (M).

## A cell was merged (the message to show the player).
signal merged(message: String)
## Send a party to the dead village in this cell, or to scout it (ExpeditionSystem.SCOUT).
signal expedition_wanted(cell: Vector2i, place: int)

## Start an outpost in this world cell.
signal outpost_wanted(cell: Vector2i)

## Send a trade caravan to this village.
signal trade_wanted(place: int)

## Rob the caravan this village sent out.
signal raid_wanted(place: int)

## Found a new village (the old one stands empty).
signal found_wanted
## "Arrange a match" with this neighbour.
signal match_wanted(place: int)

const BOX_WIDTH := 420.0
const MARGIN := 16.0
## The rollers: their thickness, their room from the sides and how far the paper stops short
## of their ends.
const ROLLER := 60.0
const ROLLER_INSET := 24.0
const PAPER_INSET := 20.0
const ROLLER_ART := preload("res://assets/ui/scroll_top.png")

var _state: GameState
## Callable returning how many settlers the settlement has.
var _population: Callable
## Callable (cell) -> true if scouts are on their way there.
var _scouting: Callable
var _view := WorldMapView.new()
var _title := Label.new()
var _details := Label.new()
var _merge := Button.new()
var _scout := Button.new()
var _explore := Button.new()
var _travellers := Button.new()
var _found := Button.new()
var _peace := Button.new()
var _outpost := Button.new()
var _trade := Button.new()
var _raid := Button.new()
var _match := Button.new()
var _caravans: CaravanSystem
var _numbers: RegionDef = load("res://data/region.tres")


func _ready() -> void:
	unroll_seconds = 0.0
	super()
	anchor_left = 0.0
	anchor_right = 1.0
	offset_left = 0.0
	offset_right = 0.0
	for part: Control in [%Sheet, %PinnedRod, %RollShadow]:
		part.modulate.a = 0.0
		part.process_mode = Node.PROCESS_MODE_DISABLED
	%Sheet.visible = false
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The paper runs on under the middle of each roller.
	var side := ROLLER_INSET + ROLLER / 2.0
	_view.offset_left = side
	_view.offset_right = -side
	_view.offset_top = PAPER_INSET
	_view.offset_bottom = -PAPER_INSET
	_view.cell_clicked.connect(select_cell)
	_add_rollers()
	_add_box()
	opened.connect(refresh)


## Connects the panel to the game. `population` is a Callable that returns the settler count.
func setup(state: GameState, population: Callable, scouting: Callable = Callable()) -> void:
	_state = state
	_population = population
	_scouting = scouting
	_view.setup(state)
	state.world_cell_merged.connect(_on_world_changed.unbind(1))
	state.world.cell_scouted.connect(_on_world_changed.unbind(1))
	state.stockpile.changed.connect(_on_world_changed)
	state.region.changed.connect(_on_world_changed)
	refresh()


func refresh() -> void:
	if _state == null:
		return
	_view.queue_redraw()
	_fill_box()


func select_cell(cell: Vector2i) -> void:
	_view.selected = cell
	refresh()


## Outposts and caravans: shown on the map and in the box.
func set_caravans(caravans: CaravanSystem) -> void:
	_caravans = caravans
	_view.caravans = caravans
	caravans.changed.connect(_on_world_changed)
	refresh()


## The outpost button, if `cell` is the selected one and has a spot or an outpost (else null).
func outpost_button(cell: Vector2i) -> Button:
	return _outpost if _view.selected == cell and _outpost.visible else null


## The Merge button, if `cell` is the selected one and can be merged (else null).
func merge_button(cell: Vector2i) -> Button:
	return _merge if _view.selected == cell and _merge.visible else null


## True if the cell is drawn as part of the settlement.
func shows_owned(cell: Vector2i) -> bool:
	return _state.world.owns(cell) and _view.covers(cell)


## The Scout button, if `cell` is the selected one and is still unknown (else null).
func scout_button(cell: Vector2i) -> Button:
	return _scout if _view.selected == cell and _scout.visible else null


## Why this cell can't be merged now ("" if it can).
func blocked_reason(cell: Vector2i) -> String:
	var village := _state.region.place_in_cell(cell)
	if village != null:
		return "%s lies here" % village.name
	if not _state.world.is_scouted(cell):
		return "Scout it first"
	var rules := _state.rules
	var needed := rules.merge_population_needed(_state.world.merges_done())
	if _settlers() < needed:
		return "Needs %d settlers (you have %d)" % [needed, _settlers()]
	if not _state.stockpile.can_afford(rules.merge_cost()):
		return "Needs %s" % StockpileService.describe(rules.merge_cost())
	return ""


func _settlers() -> int:
	return int(_population.call()) if _population.is_valid() else 0


func _on_world_changed() -> void:
	if is_open():
		refresh()


## The scroll's wooden roller, stood upright at each side. The art itself is turned (not the
## node), so the node's rectangle is where it shows.
func _add_rollers() -> void:
	var image := ROLLER_ART.get_image()
	image.rotate_90(CLOCKWISE)
	image.generate_mipmaps()
	var art := ImageTexture.create_from_image(image)
	art.set_size_override(Vector2i(Vector2(image.get_size()) / ParchmentScroll.ART_DENSITY))
	for i in 2:
		var roller := NinePatchRect.new()
		roller.texture = art
		roller.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		roller.patch_margin_top = 56
		roller.patch_margin_bottom = 56
		add_child(roller)
		roller.anchor_left = float(i)
		roller.anchor_right = float(i)
		roller.anchor_bottom = 1.0
		var left := ROLLER_INSET if i == 0 else -ROLLER_INSET - ROLLER
		roller.offset_left = left
		roller.offset_right = left + ROLLER


func _add_box() -> void:
	var box := PanelContainer.new()
	box.theme_type_variation = &"ParchmentPanel"
	box.custom_minimum_size.x = BOX_WIDTH
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	var clear := ROLLER_INSET + ROLLER
	box.offset_left += clear
	box.offset_right += clear
	box.offset_bottom -= PAPER_INSET
	box.offset_top -= PAPER_INSET
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var rows := VBoxContainer.new()
	box.add_child(rows)
	_title.theme_type_variation = &"ParchmentHeadingLabel"
	_details.theme_type_variation = &"ParchmentMutedLabel"
	for label: Label in [_title, _details]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = BOX_WIDTH - MARGIN * 2.0
		rows.add_child(label)
	_merge.theme_type_variation = &"ParchmentButton"
	_merge.pressed.connect(_on_merge_pressed)
	rows.add_child(_merge)
	_scout.theme_type_variation = &"ParchmentButton"
	_scout.text = "Scout"
	_scout.pressed.connect(func() -> void: expedition_wanted.emit(_view.selected, ExpeditionSystem.SCOUT))
	rows.add_child(_scout)
	_explore.theme_type_variation = &"ParchmentButton"
	_explore.text = "Send an expedition"
	_explore.pressed.connect(_on_explore_pressed)
	rows.add_child(_explore)
	_peace.theme_type_variation = &"ParchmentButton"
	_peace.pressed.connect(func() -> void:
		_state.execute(PayForPeaceCommand.new(_state.region.place_in_cell(_view.selected).id))
		refresh())
	rows.add_child(_peace)
	_outpost.theme_type_variation = &"ParchmentButton"
	_outpost.pressed.connect(_on_outpost_pressed)
	rows.add_child(_outpost)
	_trade.theme_type_variation = &"ParchmentButton"
	_trade.text = "Send caravan"
	_trade.pressed.connect(func() -> void: trade_wanted.emit(_state.region.place_in_cell(_view.selected).id))
	rows.add_child(_trade)
	_raid.theme_type_variation = &"ParchmentButton"
	_raid.text = "Raid their caravan"
	_raid.pressed.connect(func() -> void: raid_wanted.emit(_caravans.their_caravan_in(_view.selected)["from"]))
	rows.add_child(_raid)
	_match.theme_type_variation = &"ParchmentButton"
	_match.pressed.connect(func() -> void: match_wanted.emit(_state.region.place_in_cell(_view.selected).id))
	rows.add_child(_match)
	_travellers.theme_type_variation = &"ParchmentButton"
	_travellers.tooltip_text = "While the road is closed the neighbours think worse of you, except during a plague"
	_travellers.pressed.connect(func() -> void:
		_state.execute(SetTravellersCommand.new(not _state.nature.travellers_closed))
		refresh())
	rows.add_child(_travellers)
	_found.theme_type_variation = &"ParchmentButton"
	_found.text = "Found a new village"
	_found.pressed.connect(func() -> void: found_wanted.emit())
	rows.add_child(_found)
	var close_button := Button.new()
	close_button.theme_type_variation = &"ParchmentButton"
	close_button.text = "Close map"
	close_button.pressed.connect(close)
	rows.add_child(close_button)


func _fill_box() -> void:
	_merge.visible = false
	_peace.visible = false
	_outpost.visible = false
	_trade.visible = false
	_match.visible = false
	_raid.visible = _caravans != null and _view.selected != null \
			and not _caravans.their_caravan_in(_view.selected).is_empty()
	_scout.visible = _view.selected != null and not _state.world.is_scouted(_view.selected)
	if _scout.visible:
		_scout.disabled = _scouting.is_valid() and bool(_scouting.call(_view.selected))
		_scout.tooltip_text = "Scouts are on their way" if _scout.disabled else ""
	_found.visible = _state.region.fallen != 0
	_travellers.text = "Let travellers in" if _state.nature.travellers_closed else "Turn travellers away"
	var dead: RegionPlace = _state.region.place_in_cell(_view.selected) if _view.selected != null else null
	_explore.visible = dead != null and not dead.alive() and not _state.nature.searched_places.has(dead.id)
	if _view.selected == null:
		_title.text = "World map"
		_details.text = "Click the land to look at it. Drag to move, wheel to zoom."
		return
	var cell: Vector2i = _view.selected
	var village := _state.region.place_in_cell(cell)
	var hamlets := _state.region.living().filter(func(item: RegionPlace) -> bool: return item.hamlet and item.cell == cell)
	if _state.world.owns(cell):
		_title.text = "Home" if cell == _state.region.home else "Your land"
		_details.text = "\n".join(hamlets.map(_describe))
		_fill_outpost(cell)
		return
	if village != null:
		_title.text = village.name
		_details.text = _describe(village) + _scouted_line(cell)
		_match.visible = village.alive() and village.opinion >= _numbers.match_opinion_needed
		if _match.visible:
			_match.text = "Arrange a match (%d silver)" % _numbers.match_gift
			_match.disabled = not _state.region.match_pending.is_empty() or not _state.treasury.can_pay(_numbers.match_gift)
			_match.tooltip_text = "A match is already on its way" if not _state.region.match_pending.is_empty() \
					else "Not enough silver" if _match.disabled else ""
		_trade.visible = village.alive() and not _numbers.at_war(village.opinion) and _state.rules.market != null
		_peace.visible = village.alive() and _numbers.sends_raiders(village.opinion)
		if _peace.visible:
			var price := _numbers.peace_price(village.opinion)
			_peace.text = "Pay for peace (%d silver)" % price
			_peace.disabled = not _state.treasury.can_pay(price)
		return
	_title.text = "Open land"
	var away := _state.world.distance(cell)
	_details.text = "%d day%s away" % [away, "" if away == 1 else "s"] + _scouted_line(cell)
	if _state.world.can_merge(cell):
		var reason := blocked_reason(cell)
		_merge.visible = true
		_merge.text = "Merge"
		_merge.disabled = not reason.is_empty()
		_merge.tooltip_text = reason
		_details.text += "\n" + (reason if not reason.is_empty()
				else "Costs %s" % StockpileService.describe(_state.rules.merge_cost()))
	_fill_outpost(cell)


## Adds the outpost, or the spot for one, to the box. Unknown land shows nothing.
func _fill_outpost(cell: Vector2i) -> void:
	if _caravans == null or not _state.world.is_scouted(cell):
		return
	var outpost := _caravans.outpost_at(cell)
	var kind: OutpostDef = _caravans.sites().get(cell) if outpost.is_empty() else _caravans.kind_of(outpost["kind"])
	if kind == null:
		return
	var days := _caravans.travel_days(cell)
	var lines: PackedStringArray = [_details.text] if not _details.text.is_empty() else []
	_outpost.visible = true
	if outpost.is_empty():
		lines.append("A spot for a %s: %s, %d day%s away." % [kind.display_name.to_lower(), kind.yield_name(),
				days, "" if days == 1 else "s"])
		lines.append("Costs %s." % StockpileService.describe(kind.cost))
		_outpost.text = "Start a %s" % kind.display_name.to_lower()
		_outpost.disabled = not _state.stockpile.can_afford(kind.cost)
		_outpost.tooltip_text = "Not enough materials" if _outpost.disabled else ""
	else:
		lines.append("Your %s: %d settlers, %d %s waiting for the caravan." % [kind.display_name.to_lower(),
				outpost["members"].size(), int(outpost["stock"]), kind.yield_name()])
		_outpost.text = "Call them home"
		_outpost.disabled = false
		_outpost.tooltip_text = ""
	_details.text = "\n".join(lines)


func _on_outpost_pressed() -> void:
	if _caravans.outpost_at(_view.selected).is_empty():
		outpost_wanted.emit(_view.selected)
		return
	_state.execute(RecallOutpostCommand.new(_caravans, _view.selected))
	refresh()


func _scouted_line(cell: Vector2i) -> String:
	return "\n" + ScoutReport.describe(_state, cell) if _state.world.is_scouted(cell) else ""


func _describe(item: RegionPlace) -> String:
	if not item.alive():
		return "Nobody lives here any more."
	var lines: PackedStringArray = []
	if item.hamlet:
		lines.append("%s: %d people" % [item.name, item.people])
	else:
		lines.append("%d people, %d days away, led by the %ss" % [item.people, item.days_away(), item.surname])
		lines.append("%s" % ("Struggling" if item.fortune < 0.35 else "Doing well" if item.fortune > 0.65 else "Getting by"))
		lines.append("Wants %s. Sells %s." % [", ".join(item.wants), ", ".join(item.sells)])
		lines.append("To you: %s" % _numbers.opinion_word(item.opinion))
	if item.short_of != &"":
		lines.append("Running short of %s" % item.short_of)
	return "\n".join(lines)


func _on_explore_pressed() -> void:
	var village := _state.region.place_in_cell(_view.selected)
	expedition_wanted.emit(_view.selected, village.id)


func _on_merge_pressed() -> void:
	if _view.selected != null and _state.execute(MergeCellCommand.new(_view.selected, _settlers())):
		merged.emit("The land grows: a new cell was merged")

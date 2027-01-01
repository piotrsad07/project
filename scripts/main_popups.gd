class_name MainPopups
extends RefCounted
## Main's parchment scrolls: making them and unrolling the ones that are due.

const PARLEY_KEY := "parley"

var _question_kind: String = ""
## The question already unrolled on its own, so closing it doesn't bring it back.
var _question_shown: String = ""
## The settler ids on the quarrel parchment, in the order of its buttons.
var _quarrel_ids := Vector2i.ZERO

var _main: Main


## The fight whose forecast has already been shown.
var _forecast_battle: Battle


func _init(owner: Main) -> void:
	_main = owner


func add_forecast_scroll() -> void:
	_main.forecast_scroll = (load("res://ui/ForecastScroll.tscn") as PackedScene).instantiate() as ForecastScroll
	_main.get_node("UI").add_child(_main.forecast_scroll)
	_main.get_node("UI").move_child(_main.forecast_scroll, _main._pause_menu.get_index())
	_main.forecast_scroll.simulate_pressed.connect(func() -> void:
		_main.forecast_scroll.close()
		_main.game_state.execute(SimulateBattleCommand.new(_main.worker_system)))
	_main.forecast_scroll.retreat_pressed.connect(func() -> void:
		_main.forecast_scroll.close()
		_main.game_state.execute(RetreatCommand.new(_main.worker_system)))


## A raid under way, or an attack on the camp, unrolls its forecast once, as soon as nothing
## that must be answered is open.
func show_due_forecast() -> void:
	var raid := _main.worker_system.raids.raid
	var combat := _main.worker_system.combat
	var camp := combat.is_fighting() and combat.battle.guard_tile != Worker.NO_POST
	var raided := raid != null and raid.stage == Raid.Stage.ATTACKING and combat.is_fighting()
	if not camp and not raided:
		if _main.forecast_scroll.is_open():
			_main.forecast_scroll.close()
		return
	if combat.battle == _forecast_battle or _main.is_menu_open() or not _main._scrolls.can_replace():
		return
	_forecast_battle = combat.battle
	_main.forecast_scroll.show_forecast(BattleForecast.of(combat.snapshot()),
			_main.game_state.bandits.leader if camp else raid.origin, camp)


## The stranger's parchment sits under the pause menu, like the letter.
func add_season_report() -> void:
	_main.season_report = preload("res://ui/SeasonReportPanel.tscn").instantiate()
	_main.get_node("UI").add_child(_main.season_report)
	_main.get_node("UI").move_child(_main.season_report, _main._pause_menu.get_index())
	_main.season_report.setup(_main.game_state, _main.resource_catalog)
	_main.season_report.opened.connect(_main._report_button.mark_read)


## Opens the season report, over the Village scroll too.
func open_season_report() -> void:
	if _main._scrolls.can_replace() and not _main.is_menu_open():
		_main.season_report.open()


func add_stranger_scroll() -> void:
	_main.stranger_scroll = (load("res://ui/StrangerScroll.tscn") as PackedScene).instantiate() as StrangerScroll
	_main.get_node("UI").add_child(_main.stranger_scroll)
	_main.get_node("UI").move_child(_main.stranger_scroll, _main._pause_menu.get_index())
	_main.stranger_scroll.welcome_pressed.connect(_answer_stranger.bind(WelcomeStrangerCommand.new(_main.worker_system)))
	_main.stranger_scroll.turn_away_pressed.connect(_answer_stranger.bind(TurnAwayStrangerCommand.new()))
	_main.stranger_scroll.welcome_rule_chosen.connect(func(rule: int) -> void:
		_main.game_state.execute(SetAutoWelcomeCommand.new(rule)))
	# Also when the automatic welcome lets them in: the parchment is about nobody then.
	_main.game_state.stranger_changed.connect(func() -> void:
		if _main.game_state.stranger == null:
			_main.stranger_scroll.close())


## The questions of fortune seekers and the wandering master, under the pause menu too.
func add_expedition_scroll() -> void:
	_main.expedition_scroll = (load("res://ui/ExpeditionScroll.tscn") as PackedScene).instantiate() as ExpeditionScroll
	_main.get_node("UI").add_child(_main.expedition_scroll)
	_main.get_node("UI").move_child(_main.expedition_scroll, _main._pause_menu.get_index())
	_main.expedition_scroll.setup(_main.stories.expeditions)
	_main.expedition_scroll.send_pressed.connect(func(ids: Array, cell: Vector2i, place: int) -> void:
		if _main.game_state.execute(SendExpeditionCommand.new(_main.stories, ids, cell, place)):
			_main.expedition_scroll.close())


## Who goes to an outpost.
func add_caravan_scroll() -> void:
	_main.caravan_scroll = (load("res://ui/CaravanScroll.tscn") as PackedScene).instantiate() as CaravanScroll
	_main.get_node("UI").add_child(_main.caravan_scroll)
	_main.get_node("UI").move_child(_main.caravan_scroll, _main._pause_menu.get_index())
	_main.caravan_scroll.setup()


func show_outpost(cell: Vector2i) -> void:
	var caravans: CaravanSystem = _main.stories.caravans
	var kind: OutpostDef = caravans.sites().get(cell)
	if kind == null or not _main._scrolls.can_replace():
		return
	var days := caravans.travel_days(cell)
	_main.caravan_scroll.show_party("Start a %s" % kind.display_name.to_lower(), "%d days' walk" % days,
			caravans.candidates(), func(ids: Array) -> Array:
				return ["Pick up to %d. They stay until you call them home, and eat from your stores. Armed settlers fight off bandits. Costs %s." % [
						caravans.def.workers_max, StockpileService.describe(kind.cost)], caravans.found_problem(cell, ids)],
			func(ids: Array) -> bool:
				return _main.game_state.execute(FoundOutpostCommand.new(caravans, cell, ids)))


## Who goes after a neighbour's caravan.
func show_match(place_id: int) -> void:
	var matches: MatchSystem = _main.stories.matches
	var place: RegionPlace = _main.game_state.region.place(place_id)
	if place == null or not _main._scrolls.can_replace():
		return
	var single := matches.candidates()
	var note := "Pick one unmarried settler. Their partner arrives in %d days." % matches.def.match_days \
			if not single.is_empty() else "Every grown-up here is married."
	_main.caravan_scroll.show_party("A match with %s" % place.name, "Gift: %d silver" % matches.def.match_gift,
			single, func(ids: Array) -> Array:
				return [note, "Pick one" if ids.size() != 1 else matches.problem(place_id, ids[0])],
			func(ids: Array) -> bool:
				return _main.game_state.execute(ArrangeMatchCommand.new(matches, place_id, ids[0])),
			null, "Send the gift")


func show_raid(place_id: int) -> void:
	var caravans: CaravanSystem = _main.stories.caravans
	var place: RegionPlace = _main.game_state.region.place(place_id)
	if place == null or not _main._scrolls.can_replace():
		return
	var armed := caravans.candidates().filter(func(w: Worker) -> bool: return w.weapon != null)
	_main.caravan_scroll.show_party("Raid %s's caravan" % place.name, "%d days there" % caravans.raid_days(place_id),
			armed, func(ids: Array) -> Array:
				return ["Pick up to %d armed settlers. %d guards. Chance to win: %d%%. %s will think worse of you, win or lose." % [
						caravans.def.raiders_max, caravans.guards_of(place_id).size(), caravans.raid_odds(place_id, ids),
						place.name], caravans.raid_problem(place_id, ids)],
			func(ids: Array) -> bool:
				return _main.game_state.execute(RaidCaravanCommand.new(caravans, place_id, ids)))


## Who fetches the family that asked for an escort.
func show_escort() -> void:
	var caravans: CaravanSystem = _main.stories.caravans
	var place := caravans.plea_place()
	if place == null or not _main._scrolls.can_replace():
		return
	var armed := caravans.candidates().filter(func(w: Worker) -> bool: return w.weapon != null)
	_main.caravan_scroll.show_party("Escort a family", "From %s, %d days there and back" % [place.name, caravans.escort_days()],
			armed, func(ids: Array) -> Array:
				return ["Pick up to %d armed settlers, taking %d food. Bandits may be on the road." % [
						caravans.def.escorts_max, ceili(caravans.escort_food(maxi(ids.size(), 1)))],
						caravans.escort_problem(ids)],
			func(ids: Array) -> bool:
				return _main.game_state.execute(EscortFamilyCommand.new(caravans, ids)))


## Goods and people for a trip to a neighbour village.
func show_trade(place_id: int) -> void:
	var caravans: CaravanSystem = _main.stories.caravans
	var place: RegionPlace = _main.game_state.region.place(place_id)
	if place == null or not _main._scrolls.can_replace():
		return
	var scroll: CaravanScroll = _main.caravan_scroll
	var give: Dictionary[ResourceDef, int] = {}
	var take: Dictionary[ResourceDef, int] = {}
	var rows := VBoxContainer.new()
	for good in _main.resource_catalog.resources:
		var spare: int = caravans.market().sellable(_main.game_state, good)
		if spare > 0:
			_goods_row(rows, "Sell %s (%.1f silver, %d spare)" % [good.display_name.to_lower(),
					caravans.sell_price(place, good), spare], spare, good, give)
	for good in caravans.village_goods(place):
		_goods_row(rows, "Buy %s (%.1f silver)" % [good.display_name.to_lower(), caravans.buy_price(place, good)],
				caravans.def.village_stock, good, take)
	scroll.show_party("Trade with %s" % place.name, "%d days each way" % (place.days_away() * caravans.def.days_per_cell),
			caravans.candidates(), func(ids: Array) -> Array:
				var silver := caravans.balance(place, give, take)
				return ["Pick goods and up to %d settlers. You %s %d silver. They have %d. Food for the road: %d." % [
						caravans.def.traders_max, "get" if silver >= 0 else "pay", absi(silver),
						caravans.village_silver(place), ceili(caravans.trade_food(place, maxi(ids.size(), 1)))],
						caravans.trade_problem(place_id, give, take, ids)],
			func(ids: Array) -> bool:
				return _main.game_state.execute(SendCaravanCommand.new(caravans, place_id, give.duplicate(), take.duplicate(), ids)),
			rows)


## One good with a number box; the amount is kept in `into`.
func _goods_row(rows: VBoxContainer, text: String, most: int, good: ResourceDef, into: Dictionary[ResourceDef, int]) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.theme_type_variation = &"ParchmentLabel"
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := SpinBox.new()
	box.max_value = most
	box.value_changed.connect(func(value: float) -> void:
		if value > 0:
			into[good] = int(value)
		else:
			into.erase(good)
		_main.caravan_scroll.refresh())
	row.add_child(label)
	row.add_child(box)
	rows.add_child(row)


func show_expedition(cell: Vector2i, place: int) -> void:
	if _main._scrolls.can_replace():
		_main.expedition_scroll.show_target(cell, place)


func add_question_scroll() -> void:
	_main.question_scroll = (load("res://ui/QuestionScroll.tscn") as PackedScene).instantiate() as QuestionScroll
	_main.get_node("UI").add_child(_main.question_scroll)
	_main.get_node("UI").move_child(_main.question_scroll, _main._pause_menu.get_index())
	_main.question_scroll.yes_pressed.connect(_answer_question.bind(true))
	_main.question_scroll.no_pressed.connect(_answer_question.bind(false))
	_main.question_scroll.stay_out_pressed.connect(func() -> void:
		if _main.game_state.execute(JudgeQuarrelCommand.new(_main.stories, 0)):
			_main.question_scroll.close())


## Unrolls a waiting question (VillageNeeds.JOURNEY_KEY, MASTER_KEY or QUARREL_KEY), if it still waits.
func show_question(kind: String) -> void:
	if _main._scrolls.is_open() or _main.is_menu_open():
		return
	_question_kind = kind
	var price := _main.worker_system.raid_story.parley_price()
	if kind == PARLEY_KEY and price > 0:
		var raid := _main.worker_system.raids.raid
		_main.question_scroll.show_parley(raid.origin, raid.kinds.size(), price, _main.game_state.treasury.can_pay(price))
	elif kind == VillageNeeds.JOURNEY_KEY and _main.stories.journey.asker() != null:
		_main.question_scroll.show_journey(_main.stories.journey.asker(), _main.stories.journey.ask_days_left)
	elif kind == VillageNeeds.MASTER_KEY and _main.stories.master.phase == MasterSystem.Phase.ASKING:
		var master := _main.stories.master
		_main.question_scroll.show_master(master.skill, master.days_left, master.def.stay_days, master.can_accept())
	elif kind == VillageNeeds.QUARREL_KEY and not _main.stories.quarrels.pair().is_empty():
		var two := _main.stories.quarrels.pair()
		_quarrel_ids = Vector2i(two[0].settler_id, two[1].settler_id)
		_main.question_scroll.show_quarrel(two[0], two[1], _main.game_state.quarrel.days_left)


## A new question unrolls by itself once, like a letter.
func show_due_question() -> void:
	# A quarrel only unrolls when clicked, but must not stay open after it is over.
	if _question_kind == VillageNeeds.QUARREL_KEY and _main.question_scroll.is_open():
		var two := _main.stories.quarrels.pair()
		if two.is_empty() or Vector2i(two[0].settler_id, two[1].settler_id) != _quarrel_ids:
			_main.question_scroll.close()
	var kind := ""
	var key := ""
	var sighted := _main.worker_system.raid_story.parley_price() > 0
	if _question_kind == PARLEY_KEY and not sighted and _main.question_scroll.is_open():
		_main.question_scroll.close()
	if sighted:
		kind = PARLEY_KEY
		key = "parley %d" % _main.worker_system.raids.last_raid_day
	elif _main.stories.journey.asker() != null:
		kind = VillageNeeds.JOURNEY_KEY
		key = "journey %d" % _main.stories.journey.asker_id
	elif _main.stories.master.phase == MasterSystem.Phase.ASKING:
		kind = VillageNeeds.MASTER_KEY
		key = "master %d" % _main.stories.master.last_year
	if key.is_empty():
		_question_shown = ""
	if key.is_empty() or key == _question_shown or _main._scrolls.is_open() or _main.is_menu_open():
		return
	_question_shown = key
	show_question(kind)


func _answer_question(yes: bool) -> void:
	var command: Command
	if _question_kind == PARLEY_KEY:
		if not yes:
			_main.question_scroll.close()
			return
		command = ParleyCommand.new(_main.worker_system)
	elif _question_kind == VillageNeeds.JOURNEY_KEY:
		command = BlessJourneyCommand.new(_main.stories)
		if not yes:
			command = AskToStayCommand.new(_main.stories)
	elif _question_kind == VillageNeeds.QUARREL_KEY:
		command = JudgeQuarrelCommand.new(_main.stories, _quarrel_ids.x if yes else _quarrel_ids.y)
	else:
		command = AcceptMasterCommand.new(_main.stories)
		if not yes:
			command = DeclineMasterCommand.new(_main.stories)
	if _main.game_state.execute(command):
		_main.question_scroll.close()


## Unrolls the parchment about the waiting stranger, if there is one.
func show_stranger() -> void:
	if _main.game_state.stranger == null or _main._scrolls.is_open() or _main.is_menu_open():
		return
	_main.stranger_scroll.show_stranger(_main.game_state.stranger, WelcomeStrangerCommand.new(_main.worker_system).is_valid(_main.game_state),
			_main.game_state.village_orders.welcome, _main.game_state.road_word.describe())


func _answer_stranger(command: Command) -> void:
	if _main.game_state.execute(command):
		_main.stranger_scroll.close()


## The letter parchment sits under the pause menu, so Esc can open the menu over a letter.
## The settler list scroll, opened by clicking the settlers tag on the pole.
func add_settler_list() -> void:
	_main.settler_list = (load("res://ui/SettlerListPanel.tscn") as PackedScene).instantiate() as SettlerListPanel
	_main.get_node("UI").add_child(_main.settler_list)
	_main.get_node("UI").move_child(_main.settler_list, _main._pause_menu.get_index())
	_main.settler_list.setup(_main.worker_system, _main.game_state)
	_main.settler_list.settler_clicked.connect(_on_listed_settler_clicked)
	_main.hud_tags.tag_pressed.connect(_on_tag_pressed)


func add_building_list() -> void:
	_main.building_list = (load("res://ui/BuildingListPanel.tscn") as PackedScene).instantiate() as BuildingListPanel
	_main.get_node("UI").add_child(_main.building_list)
	_main.get_node("UI").move_child(_main.building_list, _main._pause_menu.get_index())
	_main.building_list.setup(_main.game_state)
	_main.building_list.building_clicked.connect(_on_listed_building_clicked)


func add_compare_panel() -> void:
	_main.compare_panel = (load("res://ui/ComparePanel.tscn") as PackedScene).instantiate() as ComparePanel
	_main.get_node("UI").add_child(_main.compare_panel)
	_main.get_node("UI").move_child(_main.compare_panel, _main._pause_menu.get_index())
	_main._settler_panel.compare_requested.connect(_on_compare_requested)


func _on_compare_requested(first: Worker, second: Worker) -> void:
	if _main._scrolls.can_replace():
		_main.compare_panel.show_pair(first, second)


## Added after the building menu, so a right-click clears the highlight first.
func add_goods_highlight() -> void:
	var highlight := GoodsHighlight.new()
	highlight.name = "GoodsHighlight"
	_main.goods_highlight = highlight
	_main.add_child(highlight)
	highlight.setup(_main.game_state, _main._map_view)
	highlight.set_workers(_main.worker_system)
	_main._resources_panel.show_where_requested.connect(_on_show_where)
	_main._scrolls.opening.connect(highlight.show_good.bind(null))


func _on_show_where(good: ResourceDef) -> void:
	_main._resources_panel.close()
	_main.goods_highlight.show_good(good)
	if GoodsHolders.buildings(_main.game_state, good).is_empty() \
			and GoodsHolders.carriers(_main.worker_system.workers, good).is_empty():
		_main._message_label.show_message("Nobody holds any %s." % good.display_name.to_lower())


func _on_listed_building_clicked(building: PlacedBuilding) -> void:
	_main.building_list.close()
	_main.open_building(building)


func _on_tag_pressed(tag_id: StringName) -> void:
	if tag_id == &"buildings" and _main._scrolls.can_replace():
		_main.building_list.toggle()
		return
	if tag_id == &"settlers" and _main._scrolls.can_replace():
		_main.settler_list.toggle()


func _on_listed_settler_clicked(worker: Worker) -> void:
	_main.settler_list.close()
	if _main.jump_to_worker(worker) and _main._followed_before_scroll:
		_main.toggle_follow()   # opening the list let go of the one followed before


func add_letter_scroll() -> void:
	_main.game_state.letters.catalog = _main.letter_catalog
	_main.letter_scroll = (load("res://ui/LetterScroll.tscn") as PackedScene).instantiate() as LetterScroll
	_main.get_node("UI").add_child(_main.letter_scroll)
	_main.get_node("UI").move_child(_main.letter_scroll, _main._pause_menu.get_index())
	_main.letter_scroll.choice_pressed.connect(_on_letter_choice)


## Delivers a letter when one is due and unrolls it once no other scroll or menu is open.
func show_due_letter() -> void:
	if _main.game_state.region.fallen != 0:
		return
	_main.game_state.letters.update(_main.game_state.clock)
	var letter := _main.game_state.letters.waiting()
	if letter == null or _main._scrolls.is_open() or _main.is_menu_open():
		return
	var reasons: Array[String] = []
	for i in letter.choices.size():
		reasons.append(answer_command(i).unavailable_reason(_main.game_state, letter.choices[i]))
	_main.letter_scroll.show_letter(letter, reasons)


func answer_command(index: int) -> AnswerLetterCommand:
	return AnswerLetterCommand.new(index, _main.worker_system, _main.pathfinding, _main.start_settings.starting_worker_unit)


func _on_letter_choice(index: int) -> void:
	var command := answer_command(index)
	if not _main.game_state.execute(command):
		return
	_main.letter_scroll.close()


## Unrolls the summary once no other scroll or menu is open (after What is new, before a letter).
func show_due_summary() -> void:
	if not _main._summary_due or _main._scrolls.is_open() or _main.is_menu_open():
		return
	_main._summary_due = false
	_main.village_needs.tick(_main.village_needs_def.recompute_seconds)
	var needs := PackedStringArray()
	for line in _main.village_needs.lines():
		needs.append(line.text)
	_main.summary_scroll.show_summary(LoadSummary.village(_main.game_state, _main.settlement_summary), needs,
			LoadSummary.lately(_main.game_state.chronicle))


func add_summary_scroll() -> void:
	_main.summary_scroll = (load("res://ui/LoadSummaryScroll.tscn") as PackedScene).instantiate() as LoadSummaryScroll
	_main.get_node("UI").add_child(_main.summary_scroll)
	_main.get_node("UI").move_child(_main.summary_scroll, _main._pause_menu.get_index())
	var view_settings := ViewSettings.new()
	view_settings.load_or_default()
	_main._pause_menu.set_load_summary(view_settings.load_summary)
	_main._pause_menu.load_summary_toggled.connect(_set_load_summary)
	_main.summary_scroll.turn_off_pressed.connect(func() -> void:
		_set_load_summary(false)
		_main._pause_menu.set_load_summary(false)
		_main.summary_scroll.close())


func _set_load_summary(on: bool) -> void:
	var view_settings := ViewSettings.new()
	view_settings.load_or_default()
	view_settings.set_load_summary(on)

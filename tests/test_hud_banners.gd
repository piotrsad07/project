extends SceneTree
## Checks the banner menu: standalone (HudBanners.tscn with the catalog) and inside the real Main scene
## (clicks and keys toggle the Build panel, the Jobs tab and the Resources panel). No window needed.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_hud_banners.gd

const ORDER: Array[StringName] = [&"build", &"jobs", &"happiness", &"stores", &"trade", &"research", &"military", &"chronicle"]
const DISABLED: Array[StringName] = [&"military"]
const KEYS: Dictionary[StringName, String] = {&"jobs": "J", &"happiness": "H", &"stores": "I", &"trade": "T", &"research": "U", &"military": "N", &"chronicle": "C"}

var _failures: int = 0
var _pressed: Array[StringName] = []


func _initialize() -> void:
	await _test_standalone()
	await _test_in_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_standalone() -> void:
	var catalog: HudBannerCatalog = load("res://data/hud_banner_catalog.tres")
	var banners: HudBanners = (load("res://ui/HudBanners.tscn") as PackedScene).instantiate()
	root.add_child(banners)
	banners.setup(catalog)
	await process_frame
	var seen: Array[StringName] = []
	banners.banner_pressed.connect(func(id: StringName) -> void: seen.append(id))
	_check_catalog_order(catalog)
	for id in ORDER:
		_check(banners.banner(id) != null, "(standalone) a banner exists for '%s'" % id)
	_check(banners.banner(&"build").size.x == 74.0, "(standalone) banners are 74 wide")
	_check_key_badges(banners)
	_check(banners.press(&"jobs") and seen == [&"jobs"], "(standalone) press() on jobs emits banner_pressed")
	banners.banner(&"stores").pressed.emit()
	_check(seen == [&"jobs", &"stores"], "(standalone) a click on stores emits banner_pressed")
	seen.clear()
	for id in DISABLED:
		var button := banners.banner(id)
		_check(button.disabled and button.tooltip_text == "Coming later", "(standalone) '%s' is disabled with the tooltip" % id)
		_check(not banners.press(id), "(standalone) press('%s') returns false" % id)
	_check(seen.is_empty(), "(standalone) disabled banners emit nothing")
	_check(not banners.press(&"nothing"), "(standalone) an unknown id returns false")
	_check(banners.banner_height(&"jobs") == HudBanners.CLOSED_HEIGHT, "(standalone) closed height is 126")
	_check(banners.slide_target(&"jobs", true) == HudBanners.CLOSED_HEIGHT + HudBanners.HOVER_DROP, "(standalone) a hovered banner slides down")
	_check(banners.slide_target(&"military", true) == HudBanners.CLOSED_HEIGHT, "(standalone) a disabled banner does not")
	banners.set_open(&"jobs", true)
	_check(banners.is_open(&"jobs") and banners.banner_height(&"jobs") == HudBanners.OPEN_HEIGHT, "(standalone) open height target is 150")
	banners.set_open(&"jobs", false)
	_check(not banners.is_open(&"jobs") and banners.banner_height(&"jobs") == 126.0, "(standalone) closing goes back to 126")
	banners.queue_free()
	await process_frame


func _test_in_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var banners: HudBanners = main.get_node_or_null("UI/HudBanners")
	if banners == null:
		_check(false, "(main) UI/HudBanners exists (Main wiring missing)")
		return
	var build_panel: Control = main.get_node("UI/BuildPanel")
	var jobs_panel: Control = main.get_node("UI/JobsPanel")
	var stores: Control = main.get_node("UI/ResourcesPanel")
	_pressed.clear()
	banners.banner_pressed.connect(func(id: StringName) -> void: _pressed.append(id))
	_check_key_badges(banners)

	_check(not build_panel.visible, "(main) the build panel starts hidden")
	banners.banner(&"build").pressed.emit()
	await process_frame
	_check(build_panel.visible and banners.is_open(&"build") and banners.banner_height(&"build") == 150.0, "(main) Build click opens the panel and the banner")
	banners.banner(&"build").pressed.emit()
	await process_frame
	_check(not build_panel.visible and not banners.is_open(&"build") and banners.banner_height(&"build") == 126.0, "(main) Build click again closes both")

	banners.banner(&"jobs").pressed.emit()
	await process_frame
	_check(jobs_panel.visible and banners.is_open(&"jobs"), "(main) Jobs click opens the tab and the banner")
	_press_action(main, "toggle_jobs")
	await process_frame
	_check(not jobs_panel.visible and not banners.is_open(&"jobs"), "(main) the J key closes both")
	_press_action(main, "toggle_jobs")
	await process_frame
	_check(jobs_panel.visible and banners.is_open(&"jobs"), "(main) the J key opens both")
	_press_action(main, "toggle_jobs")
	await process_frame

	_check(not stores.visible, "(main) the Resources panel starts hidden")
	banners.banner(&"stores").pressed.emit()
	await process_frame
	_check(stores.visible and banners.is_open(&"stores"), "(main) Resources (stores) click shows the panel and opens the banner")
	_press_action(main, "toggle_stores")
	await process_frame
	_check(not stores.visible and not banners.is_open(&"stores"), "(main) the I key hides both")
	_press_action(main, "toggle_stores")
	await process_frame
	_check(stores.visible, "(main) the I key shows the Resources panel")
	_press_action(main, "toggle_jobs")
	await process_frame
	_check(jobs_panel.visible and not stores.visible and banners.is_open(&"jobs") and not banners.is_open(&"stores"), "(main) J while Resources is open switches scrolls and the lowered banner moves")
	_press_action(main, "toggle_jobs")
	await process_frame

	_pressed.clear()
	for id in DISABLED:
		_check(banners.banner(id).disabled and banners.banner(id).tooltip_text == "Coming later", "(main) '%s' is disabled" % id)
		_check(not banners.press(id), "(main) press('%s') returns false" % id)
		_press_action(main, "toggle_%s" % id)
		await process_frame
		_check(not banners.is_open(id), "(main) the '%s' key does nothing" % id)
	_check(_pressed.is_empty(), "(main) no banner_pressed for disabled banners")
	main.queue_free()
	await process_frame


func _check_catalog_order(catalog: HudBannerCatalog) -> void:
	var ids: Array[StringName] = []
	for def in catalog.banners:
		ids.append(def.id)
	_check(ids == ORDER, "the catalog lists the 8 banners in order")


func _check_key_badges(banners: HudBanners) -> void:
	for id in ORDER:
		var badge := banners.banner(id).find_child("KeyBadge", true, false) as Label
		if id == &"build":
			_check(badge == null, "Build has no key badge")
		else:
			_check(badge != null and badge.text == KEYS[id], "'%s' shows the key %s" % [id, KEYS[id]])


func _press_action(main: Node, action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	main._unhandled_input(event)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

class_name HudBanners
extends Control
## The banner menu at the top left: the village crest and one cloth banner per menu.
## It only shows buttons and says which was pressed; Main decides what opens.

signal banner_pressed(banner_id: StringName)

const CLOSED_HEIGHT: float = 126.0
const OPEN_HEIGHT: float = 150.0
const BANNER_WIDTH: float = 74.0
const CREST_SIZE := Vector2(104.0, 198.0)
const GAP: float = 4.0
const ICON_SIZE: float = 26.0
const CREST_ICON_SIZE: float = 62.0
const TWEEN_SECONDS: float = 0.12
## How far a hovered banner slides down.
const HOVER_DROP: float = 8.0
const CREST_ICON: Texture2D = preload("res://ui/icons/banners/crest.svg")

var _catalog: HudBannerCatalog
var _buttons: Dictionary[StringName, BaseButton] = {}
var _open: Dictionary[StringName, bool] = {}
var _crest_cloth: BannerCloth
var _crest_icon: TextureRect
var _crest_title: Label
var _rank_label: Label
var _tweens: Dictionary[StringName, Tween] = {}


func setup(catalog: HudBannerCatalog) -> void:
	_catalog = catalog
	for child in get_children():
		child.queue_free()
	_buttons.clear()
	_open.clear()
	_build_crest()
	var x := CREST_SIZE.x + GAP
	for def in catalog.banners:
		var button := _make_banner(def)
		button.position = Vector2(x, 0.0)
		add_child(button)
		_buttons[def.id] = button
		_open[def.id] = false
		x += BANNER_WIDTH + GAP


## The village's own name and banner on the crest.
func set_identity(identity: VillageIdentity) -> void:
	_crest_cloth.colour = VillageBanner.CHOICES.cloth(identity.cloth)
	_crest_cloth.trim = VillageBanner.CHOICES.trim(identity.trim)
	_crest_cloth.pattern = identity.pattern
	_crest_icon.texture = VillageBanner.CHOICES.emblem(identity.emblem)
	_crest_title.text = identity.village_name
	_crest_title.remove_theme_font_size_override("font_size")
	var font := _crest_title.get_theme_font("font")
	var font_size := _crest_title.get_theme_font_size("font_size")
	while font_size > 11 and font.get_string_size(identity.village_name, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size).x > CREST_SIZE.x - 6.0:
		font_size -= 1
		_crest_title.add_theme_font_size_override("font_size", font_size)


## The rank under the settlement's name on the crest.
func set_rank(rank_name: String) -> void:
	_rank_label.text = rank_name


func rank_text() -> String:
	return _rank_label.text


## Same as a click: emits `banner_pressed` only for an enabled banner. Returns whether it did.
func press(banner_id: StringName) -> bool:
	var button: BaseButton = _buttons.get(banner_id)
	if button == null or button.disabled:
		return false
	banner_pressed.emit(banner_id)
	return true


func set_open(banner_id: StringName, open: bool) -> void:
	if not _buttons.has(banner_id) or _open[banner_id] == open:
		return
	_open[banner_id] = open
	_slide(banner_id)


func is_open(banner_id: StringName) -> bool:
	return _open.get(banner_id, false)


func banner(banner_id: StringName) -> BaseButton:
	return _buttons.get(banner_id)


## The height the banner has (or is moving to).
func banner_height(banner_id: StringName) -> float:
	return OPEN_HEIGHT if is_open(banner_id) else CLOSED_HEIGHT


## Where a banner should hang: an open one stays put, a hovered closed one drops a little.
func slide_target(banner_id: StringName, hovered: bool) -> float:
	var hovering := hovered and not is_open(banner_id) and not _buttons[banner_id].disabled
	return banner_height(banner_id) + (HOVER_DROP if hovering else 0.0)


## Moves a banner to its height: lower while open, and a little lower under the mouse.
func _slide(banner_id: StringName) -> void:
	var button := _buttons[banner_id]
	var target := slide_target(banner_id, button.is_hovered())
	if _tweens.has(banner_id):
		_tweens[banner_id].kill()
	_tweens[banner_id] = create_tween()
	_tweens[banner_id].tween_property(button, "size:y", target, TWEEN_SECONDS)


## Greys a banner out with a reason as its tooltip, or with "" lets it be pressed again.
## Banners that their data file disables stay disabled.
func set_locked(banner_id: StringName, reason: String) -> void:
	var button: BaseButton = _buttons.get(banner_id)
	if button == null:
		return
	for def in _catalog.banners:
		if def.id == banner_id and def.enabled:
			button.disabled = not reason.is_empty()
			button.tooltip_text = reason


## Writes the keys on the banners again, after the player changed one.
func refresh_keys() -> void:
	for def in _catalog.banners:
		var badge := _buttons[def.id].find_child("KeyBadge", true, false) as Label
		if badge != null:
			badge.text = KeyBindings.label(def.input_action)


func _build_crest() -> void:
	var crest := Control.new()
	crest.name = "Crest"
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest.size = CREST_SIZE
	var cloth := BannerCloth.new()
	_crest_cloth = cloth
	cloth.colour = UiPalette.CREST_CLOTH
	cloth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crest.add_child(cloth)
	var column := _make_column(CREST_SIZE.x, 14.0)
	var icon := _make_icon(CREST_ICON, CREST_ICON_SIZE)
	_crest_icon = icon as TextureRect
	column.add_child(icon)
	var title := _make_label(_catalog.crest_title, &"CrestTitleLabel")
	column.add_child(title)
	_crest_title = title
	_rank_label = _make_label(_catalog.crest_subtitle, &"MutedLabel")
	column.add_child(_rank_label)
	crest.add_child(column)
	add_child(crest)


func _make_banner(def: HudBannerDef) -> BaseButton:
	var button := BaseButton.new()
	button.name = String(def.id)
	button.focus_mode = Control.FOCUS_NONE
	button.size = Vector2(BANNER_WIDTH, CLOSED_HEIGHT)
	button.custom_minimum_size = Vector2(BANNER_WIDTH, 0.0)
	button.disabled = not def.enabled
	button.tooltip_text = def.disabled_tooltip if not def.enabled else ""
	button.pressed.connect(banner_pressed.emit.bind(def.id))
	button.mouse_entered.connect(_slide.bind(def.id))
	button.mouse_exited.connect(_slide.bind(def.id))
	var cloth := BannerCloth.new()
	cloth.colour = def.colour
	cloth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(cloth)
	var column := _make_column(BANNER_WIDTH, 22.0)
	column.add_child(_make_icon(def.icon, ICON_SIZE))
	column.add_child(_make_label(def.display_name, &"BannerLabel"))
	var letter := KeyBindings.label(def.input_action)
	if letter != "":
		var badge := _make_label(letter, &"BannerKeyLabel")
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge.name = "KeyBadge"
		column.add_child(badge)
	button.add_child(column)
	return button


func _make_column(width: float, top: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.add_theme_constant_override("separation", 6)
	column.position = Vector2(0.0, top)
	column.size = Vector2(width, 0.0)
	return column


func _make_icon(texture: Texture2D, icon_size: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return icon


func _make_label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_FILL
	return label

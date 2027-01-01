class_name VillageBanner
extends Control
## A village's banner: the cloth and its emblem. Only draws.

const CHOICES: BannerChoicesDef = preload("res://data/banner_choices.tres")

var cloth := BannerCloth.new()
var emblem := TextureRect.new()


func _init(size_px: Vector2 = Vector2(52, 96)) -> void:
	custom_minimum_size = size_px
	size = size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	cloth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cloth)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	emblem.anchor_left = 0.15
	emblem.anchor_right = 0.85
	emblem.anchor_bottom = 0.75
	add_child(emblem)


func show_identity(identity: VillageIdentity) -> void:
	cloth.colour = CHOICES.cloth(identity.cloth)
	cloth.trim = CHOICES.trim(identity.trim)
	cloth.pattern = identity.pattern
	emblem.texture = CHOICES.emblem(identity.emblem)

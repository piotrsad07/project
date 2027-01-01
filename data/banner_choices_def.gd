class_name BannerChoicesDef
extends Resource
## What a village banner can be made of (data/banner_choices.tres). The first of each is the
## usual banner. A number out of range picks the nearest end.

## The patterns BannerCloth can draw, in the order of its numbers.
@export var patterns: PackedStringArray = []
@export var cloths: PackedColorArray = []
@export var trims: PackedColorArray = []
@export var emblems: Array[Texture2D] = []


func cloth(index: int) -> Color:
	return cloths[clampi(index, 0, cloths.size() - 1)]


func trim(index: int) -> Color:
	return trims[clampi(index, 0, trims.size() - 1)]


func emblem(index: int) -> Texture2D:
	return emblems[clampi(index, 0, emblems.size() - 1)]

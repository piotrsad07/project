class_name SendExpeditionCommand
extends Command
## "Set off": up to three settlers go to search a ruin (place 0) or a dead village.

var _stories: LifeStories
var ids: Array
var cell: Vector2i
var place: int


func _init(stories: LifeStories, member_ids: Array, ruin: Vector2i, place_id: int = 0) -> void:
	_stories = stories
	ids = member_ids
	cell = ruin
	place = place_id


func is_valid(_state: GameState) -> bool:
	return _stories.expeditions.blocked_reason(ids, cell, place).is_empty()


func apply(_state: GameState) -> void:
	_stories.expeditions.send(ids, cell, place)

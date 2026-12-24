class_name DeclineMasterCommand
extends Command
## "Send the master on."

var _stories: LifeStories


func _init(stories: LifeStories) -> void:
	_stories = stories


func is_valid(_state: GameState) -> bool:
	return _stories.master.phase == MasterSystem.Phase.ASKING


func apply(_state: GameState) -> void:
	_stories.master.decline()

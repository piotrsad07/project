class_name AcceptMasterCommand
extends Command
## "Take the master in": a bed and food for a season.

var _stories: LifeStories


func _init(stories: LifeStories) -> void:
	_stories = stories


func is_valid(_state: GameState) -> bool:
	return _stories.master.can_accept()


func apply(_state: GameState) -> void:
	_stories.master.accept()

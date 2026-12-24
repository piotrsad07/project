class_name AskToStayCommand
extends Command
## "Ask them to stay": they do, a little less happy for a few days.

var _stories: LifeStories


func _init(stories: LifeStories) -> void:
	_stories = stories


func is_valid(_state: GameState) -> bool:
	return _stories.journey.asker() != null


func apply(_state: GameState) -> void:
	_stories.journey.ask_to_stay()

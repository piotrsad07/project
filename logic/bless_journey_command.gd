class_name BlessJourneyCommand
extends Command
## "Give your blessing": the young settler leaves to seek their fortune.

var _stories: LifeStories


func _init(stories: LifeStories) -> void:
	_stories = stories


func is_valid(_state: GameState) -> bool:
	return _stories.journey.asker() != null and _stories.journey.away == null


func apply(_state: GameState) -> void:
	_stories.journey.bless()

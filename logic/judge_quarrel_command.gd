class_name JudgeQuarrelCommand
extends Command
## "Side with this one in the waiting quarrel" (winner_id 0 = stay out of it).

var winner_id: int
var _stories: LifeStories


func _init(stories: LifeStories, winner: int) -> void:
	_stories = stories
	winner_id = winner


func is_valid(state: GameState) -> bool:
	return not _stories.quarrels.pair().is_empty() \
			and winner_id in [0, state.quarrel.first_id, state.quarrel.second_id]


func apply(_state: GameState) -> void:
	_stories.quarrels.judge(winner_id)

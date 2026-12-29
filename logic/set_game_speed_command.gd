class_name SetGameSpeedCommand
extends Command
## "Run the game at this speed." Valid only if the step is one of the clock's allowed
## `speed_steps` (0.5x to 5x by default).

## The speed step the player chose (1 = normal).
var step: float


func _init(speed_step: float) -> void:
	step = speed_step


func is_valid(state: GameState) -> bool:
	return state.clock.def.speed_steps.has(step)


func apply(state: GameState) -> void:
	state.clock.set_speed(step)

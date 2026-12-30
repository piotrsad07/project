class_name MessageLogDef
extends Resource
## The message log: how many lines it keeps and which kinds of news there are.

@export var capacity: int = 200
## Every kind of news (id -> the name the player sees). A new kind is one line here.
@export var kinds: Dictionary[StringName, String] = {
	&"newcomer": "Newcomers",
	&"stranger": "Strangers at the gate",
	&"birth": "Births",
	&"illness": "Illness",
	&"death": "Deaths",
	&"fire": "Fires",
	&"skill": "Skill levels",
	&"name": "Earned names",
	&"village": "Village news",
	&"research": "Research",
	&"rank": "Village rank",
	&"merchant": "Merchant",
	&"letter": "Letter answers",
	&"built": "Finished buildings",
	&"food_low": "Low food",
	&"goal": "Goals reached",
	&"people": "Settlers' lives",
	&"region": "The world around",
}

class_name TiesDef
extends Resource
## Numbers and sentences for godparents, house memory, heirlooms and weddings (data/ties.tres).

@export_group("Godparents")
## Chance that a newborn picks up one of the godparent's passions.
@export_range(0.0, 1.0) var godparent_passion_chance: float = 0.25
@export var godparent_text: String = "{godparent} is godparent to {child}."
@export var orphan_text: String = "{godparent} took {child} into their home."

@export_group("Houses")
## Happiness for living in the house where one was born.
@export var birth_home_points: int = 3
## The most people one house remembers.
@export_range(5, 200) var house_memory_size: int = 40

@export_group("Heirlooms")
## How much faster the owner works at the heirloom's skill (0.05 = 5%).
@export_range(0.0, 1.0) var heirloom_work_bonus: float = 0.05
## Happiness (negative) when the heirloom burns with the house.
@export var heirloom_lost_points: int = -8
## Skill id -> what the tool is called.
@export var heirloom_names: Dictionary[StringName, String] = {
	&"woodcutting": "fine axe", &"forestry": "fine spade", &"farming": "fine sickle",
	&"mining": "fine pick", &"construction": "fine hammer", &"craftsmanship": "fine chisel",
	&"cooking": "fine ladle", &"foraging": "fine basket", &"hunting": "fine bow",
	&"fishing": "fine rod", &"healing": "fine satchel", &"animal_handling": "fine crook",
}
@export var heirloom_default_name: String = "fine tool"
@export var heirloom_made_text: String = "{name} made an heirloom: {item}."
@export var heirloom_passed_text: String = "{item} passed to {name}."
@export var heirloom_lost_text: String = "{item} was lost in the fire."

@export_group("Weddings")
## Work ends this many hours early on the day of a wedding.
@export_range(0, 8) var wedding_hours_early: int = 2
@export var wedding_points: int = 5
## Closeness every pair of guests gains (the feast gives the same).
@export_range(0.0, 10.0) var wedding_affinity: float = 1.5
@export var wedding_text: String = "The village gathered at {place} for the wedding of {first} and {second}."

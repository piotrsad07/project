class_name LifeDef
extends Resource
## The numbers of village life (data/life.tres): food rot, animals, pets, people and the village.
## GameRulesDef.life points at it; without one none of this happens.

@export_group("Food rot")
## Share of each stored food that rots per day (rounded down per store).
@export_range(0.0, 1.0) var spoil_per_day: float = 0.05
## Rot is multiplied by this with a cat. Cold stores have their own: BuildingDef.food_rot_multiplier.
@export_range(0.0, 1.0) var cat_spoil_multiplier: float = 0.7
## Salt keeps food that can be salted: one unit saves this many from rotting (no salt = none).
@export var salt: ResourceDef
@export_range(1, 20) var food_per_salt: int = 3

@export_group("Animals and pets")
## Wild animals on a new map, and the most there can be.
@export_range(0, 100) var animals_at_start: int = 8
@export_range(0, 100) var animal_cap: int = 14
## Chance per day that the animals have one young (needs at least two).
@export_range(0.0, 1.0) var animal_breed_chance: float = 0.5
## Chance per day that a stray cat (food stored) or dog (a hunter's lodge) moves in, and the most of each.
@export_range(0.0, 1.0) var pet_chance: float = 0.25
@export_range(0, 10) var pet_cap: int = 2
## Extra meat per hunt with a dog.
@export_range(0, 10) var dog_hunt_bonus: int = 1

@export_group("People")
## Settlers younger than this learn faster beside a skilled one.
@export_range(0, 60) var apprentice_below_age: int = 22
## How many levels better the teacher must be, how close (tiles) and the learning speed-up.
@export_range(1, 50) var teacher_level_gap: int = 3
@export_range(1, 20) var teacher_reach: int = 5
@export_range(1.0, 5.0) var apprentice_xp_multiplier: float = 1.5
## Days between personal wishes, and what settlers can wish for.
@export_range(1, 60) var wish_every_days: int = 3
@export var wish_goods: Dictionary[ResourceDef, int] = {}
## Settlers this old may die (0 = never), with this chance each day.
@export_range(0, 200) var old_age: int = 70
@export_range(0.0, 1.0) var old_age_death_chance: float = 0.05
## A settler this good at a job may make a named masterwork, with this chance each day.
@export_range(1, 100) var masterwork_level: int = 10
@export_range(0.0, 1.0) var masterwork_chance: float = 0.05

@export_group("Elders")
## From this age a settler is an elder: no heavy work (see ProfessionDef.heavy_work) (0 = never).
@export_range(0, 200) var elder_age: int = 40
## Grown-ups this close (tiles) to an elder work faster, by this much. Elders don't add up.
@export_range(1, 30) var elder_reach: int = 5
@export_range(1.0, 3.0) var elder_help_multiplier: float = 1.15

@export_group("Charter")
## The rules the player can switch on.
## The village rank that opens the charter ("" = open from the start).
@export var charter_rank: StringName = &""
@export var charter: Array[CharterRuleDef] = []

@export_group("Bathhouse")
## What one bath burns, how often a settler wants one, and the chance per evening they go.
@export var bath_fuel: ResourceDef
@export_range(1, 10) var bath_fuel_amount: int = 1
@export_range(1, 30) var bath_every_days: int = 3
@export_range(0.0, 1.0) var bath_chance: float = 0.6
@export_range(0, 50) var bath_happiness: int = 5
## Chance of falling ill is multiplied by this while freshly bathed (bath_every_days).
@export_range(0.0, 1.0) var bath_ill_multiplier: float = 0.6

@export_group("Night watch and lamps")
## While someone keeps watch: wolves are driven off this far (tiles) from the watchtower,
## and the chance of a fire is multiplied by this.
@export_range(0, 60) var watch_guard_radius: int = 16
@export_range(0.0, 1.0) var watch_fire_multiplier: float = 0.5
@export_range(0, 50) var watch_happiness: int = 2
## Homes this close (tiles) to a burning lamp are cheerier.
@export_range(0, 20) var lamp_reach: int = 5
@export_range(0, 50) var lamp_happiness: int = 3

@export_group("Dog, fears and debts")
## The dog picks one settler, who is happier for it.
@export_range(0, 50) var dog_friend_happiness: int = 5
## Days until a fright has healed, and what it costs meanwhile.
@export_range(1, 60) var fear_days: int = 12
@export_range(-50, 0) var fear_happiness: int = -5
## Fright kind -> the reason shown ("fire" also keeps them out of the bucket line).
@export var fear_names: Dictionary[String, String] = {
	"fire": "Afraid of fire", "wolves": "Afraid of wolves", "ice": "Afraid of the ice"}
## A life owed to a healer: the happiness of gratitude, and the days of illness taken off the
## healer when the debt is repaid.
@export_range(0, 50) var debt_happiness: int = 5
@export_range(0, 10) var debt_ill_days: int = 2

@export_group("Wilds")
## Hard winters, wolves, the autumn hunt and roaming game (null = none of them).
@export var wilds: WildsDef

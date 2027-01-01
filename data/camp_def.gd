class_name CampDef
extends Resource
## The bandit camp, its leader, the Lockup's prisoners and the loot (data/camps.tres).

@export_group("Camp")
## No camp before this day.
@export_range(1, 500) var from_day: int = 20
## Days without a camp after one falls.
@export_range(1, 200) var respawn_days: int = 12
## Tiles between the camp and the village, at least.
@export_range(10, 300) var min_distance: int = 40
@export_range(1, 40) var size_min: int = 4
@export_range(1, 40) var size_max: int = 10
## Extra bandits for every camp burnt before.
@export_range(0, 10) var per_burned: int = 2
## A marching, armed settler this near starts the fight.
@export_range(2, 30) var approach_tiles: int = 9
## Days the footprints of a raid lead towards a camp nobody has found.
@export_range(1, 30) var trail_days: int = 2
## Tiles between two footprints.
@export_range(1, 10) var trail_step: int = 3
@export var leader_kind: EnemyDef
@export var leader_names: Array[String] = []
## Names for captured bandits.
@export var bandit_names: Array[String] = []

@export_group("Loot")
@export var chest_silver: int = 60
@export var chest_goods: Dictionary[ResourceDef, int] = {}

@export_group("Prison")
@export_range(0.0, 1.0) var surrender_chance: float = 0.25
@export_range(0.0, 1.0) var leader_surrender_chance: float = 0.3
## Added for each camp burnt while this leader was in charge.
@export_range(0.0, 1.0) var leader_surrender_per_burned: float = 0.2
## Food value one prisoner eats a day.
@export var prisoner_food: float = 1.0
## Added to willingness (1.0 = ready to join) for each day a guard talks to a fed prisoner.
@export_range(0.0, 1.0) var talk_per_day: float = 0.2
## Chance per day that an unguarded prisoner escapes.
@export_range(0.0, 1.0) var escape_chance: float = 0.3

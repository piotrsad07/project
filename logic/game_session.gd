class_name GameSession
extends RefCounted
## The logic objects that make up one running game (STUB: owner = agent 8).
## Main fills one to save; SaveLoadService.load_game returns one.

var settings: MapSettings
var state: GameState
var pathfinding: PathfindingService
var worker_system: WorkerSystem
var path_wear: PathWearSystem
var hunger_system: HungerSystem
## Friendships and feuds (null without a SocialDef).
var social: SocialSystem
var warmth_system: WarmthSystem

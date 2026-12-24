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
## Ambitions, craft rivals, fortune seekers and the wandering master.
var stories: LifeStories
## A small picture of the screen for the save list (base64 PNG), "" for none. Only written out.
var picture: String = ""
## The save file's text this game was loaded from ("" for a new game). For the action recording.
var source_text: String = ""

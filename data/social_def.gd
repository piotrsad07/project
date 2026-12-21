class_name SocialDef
extends Resource
## Friendships and feuds (see SocialSystem). Settlers who share a house or a workplace grow
## closer or further apart once per game day.

## Closeness at which two settlers count as friends.
@export_range(1.0, 100.0) var friend_score: float = 10.0
## Closeness at which two settlers count as rivals (a negative number).
@export_range(-100.0, -1.0) var rival_score: float = -10.0
## Closeness never goes further than this, in either direction.
@export_range(1.0, 200.0) var max_score: float = 30.0
## Every pair rolls a chemistry between these two once. It is added to their closeness each day.
@export_range(-10.0, 0.0) var chemistry_min: float = -1.0
@export_range(0.0, 10.0) var chemistry_max: float = 1.5
## Random good or bad day: up to this much is added or taken away on top of the chemistry.
@export_range(0.0, 10.0) var daily_jitter: float = 1.0
## Work speed of a settler who has a friend at the same workplace.
@export_range(1.0, 2.0) var friend_work_multiplier: float = 1.1
## Work speed of a settler who has a rival at the same workplace (they argue).
@export_range(0.1, 1.0) var rival_work_multiplier: float = 0.9
## Closeness gained with everyone already sitting in the tavern you walk into.
@export_range(0.0, 10.0) var tavern_affinity: float = 1.0
## Closeness every pair at a harvest feast gains.
@export_range(0.0, 10.0) var feast_affinity: float = 1.5

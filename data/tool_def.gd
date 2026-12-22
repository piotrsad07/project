class_name ToolDef
extends Resource
## Tools that wear out (data/tools.tres). A settler's tool wears by one day for each day they hold a
## job that needs one (ProfessionDef.needs_no_tool), and a worn one is swapped for a new
## one from the storehouses or piles. Who makes tools is the Blacksmith's building.

## What a new tool is, as goods in the storehouse.
@export var resource: ResourceDef
## Days in a tool job that one tool lasts (a year is 12 days).
@export_range(1, 100) var work_days: int = 4
## Work speed with a worn-out tool (0.6 = 40% slower).
@export_range(0.1, 1.0) var worn_work_multiplier: float = 0.6

class_name PopulationDef
extends Resource
## How the population grows: newcomers arriving from outside, children born to a couple, and
## children growing up. All checked once per game day (see PopulationSystem).

## Chance per day that one newcomer arrives, when a house has a free adult bed and food is enough.
@export_range(0.0, 1.0) var newcomer_chance_per_day: float = 0.3
## Chance per day that a couple (a man and a woman in the same house) with a free child bed has a baby.
@export_range(0.0, 1.0) var birth_chance_per_day: float = 0.15
## Meals in the stockpile needed for each settler (counting the new one) before anyone arrives or is born.
@export_range(0.0, 50.0) var meals_per_settler: float = 3.0
## Game days that make one year of age (12 days: a child grows up in 16 x 12 = 192 days).
@export_range(1, 365) var days_per_year: int = 12

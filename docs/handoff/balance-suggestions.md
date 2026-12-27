# Balance suggestions

Dec 23, 2026

Nothing in the game has been changed. These are suggestions to compare with your friends’ feedback.

## What I would change

I would change the wheat harvest and stop animal pens dying out first. The other four are smaller.

| Change | Now | Suggested | Where in Godot | Why | Tried in test villages |
| --- | --- | --- | --- | --- | --- |
| Wheat per field tile | 3 | 4 | data/crops/wheat.tres, yield\_per\_tile | 57% less starving. Bread then clearly beats turnips. | Yes |
| Pens that are not fed | Lose every animal, for good | Never drop below 2 | Needs a code change | The chickens died out in all 20 test villages. An empty pen never refills. | Problem seen, fix not tried |
| Fisher’s hut, time per 3 fish | 15 s | 30 s | data/buildings/fisher\_hut.tres, production, interval\_seconds | One fisher can feed 5 to 14 settlers. | No |
| Hunter’s lodge, meat per animal | 3 | 6 | data/buildings/hunter\_lodge.tres, production, amount | A village got about 5 meat a year from it. | No |
| Sheep, wheat eaten a day | 2 | 1 | data/animals/sheep.tres, feed\_per\_day | One set of warm clothes costs up to 8 wheat in feed. | No |
| Apple trees, autumns without fruit | 2 | 1 | data/crops/apple.tres, barren\_seasons | First apples only come in the third autumn. | No |

## What the test villages showed

Most villages are fine for three years and go hungry in years four and five. “Starving hours” below means one settler with an empty stomach for one game hour.

| Year | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| Starving hours per village (5 maps, wheat only) | 0 | 77 | 204 | 354 | 665 |

**Late stalls.** The population keeps growing after the food supply stops growing. A child or newcomer only needs 3 meals in store per settler on that one day. My scripted player also stops adding farms after about 20 buildings, so a real player would do somewhat better.

**Never switching crops.** On the same 4 maps, switching villages had 35% fewer starving hours (1753 against 2695). Making soil tire later helped only 9%, which is within chance. So most of the gain is the turnip itself: 4 per tile instead of 3, and it can also be sown in autumn.

**Bread villages.** Over five years they were not hungrier than wheat villages (4727 against 6201 starving hours on 4 maps). More settlers died in them (16 against 4), and I don’t know why. The old trap is still there: a mill with no baker turns food into flour nobody can eat. One village made 88 flour and 3 bread in a year.

**Other ways to cut hunger.**

| Same 4 maps, five years | Starving hours | Settlers at the end |
| --- | --- | --- |
| Today | 2695 | 13 to 17 |
| Wheat 4 per tile | 1165 | 13 to 17 |
| 5 meals in store needed for a new settler, instead of 3 | 9 | 8 to 14 |

The last row ends hunger mostly by keeping villages small, so I left it out of the table above. It is meals\_per\_settler in data/population.tres if your friends complain about hunger.

**Possible bug.** In 2 villages a settler stayed on the way to work for days without arriving (maps 1 and 3, around day 55 to 60). I have not looked into it.

## Honey, candles, apples, clothes and silver

Honey and candles are fine; clothes and apples are expensive or slow. These villages got free food and materials so that every workshop could run.

| Good | One workplace in a year | Verdict |
| --- | --- | --- |
| Honey | About 65, under 2 days of food for 14 settlers | Fine as a bonus |
| Candles | 25 to 35 made, 24 to 42 burned | Well matched |
| Warm clothes | 22 to 26 made, about 14 put on | Tailor is enough, wool is the limit |
| Wool | 86 to 107 from one sheep pen | Its sheep ate 144 wheat a year, two full 24-tile harvests. Flax is far cheaper. |
| Apples | 112, first seen in year 5 | Slow to start |

**Silver.** The merchant brings 60 silver, four times a year, so you can earn at most 240. Eight sets of warm clothes already empty one visit. Making more goods therefore earns nothing extra. I would leave this until your friends say whether silver matters to them. The test villages never traded, so this comes from the game’s numbers.

## What I would leave alone, and how sure I am

- **Soil tiring.** Switching crops should be rewarded, and softening it barely helped.
- **Bread recipe.** With wheat at 4, a tile gives 6 food as bread, against 4 as turnips.
- **Firewood.** Houses almost never went cold. It could go from 6 to 8 per day, but wait for your friends.
- **Candles and bees.** Supply and use match.

The numbers come from a scripted player on 5 maps, five years each. It never trades, stops at about 14 housed adults and builds from a fixed list. Results swing a lot between maps: wheat villages had 196 to 1465 starving hours in year five. Trust the large differences, not the small ones.

Your friends’ version and today’s game have the same balance numbers. No file in data/ has changed since it.

## Every food value and recipe

A settler needs about 4 food a day, called one meal in the game. A year is 12 days (3 per season).

| Food | Food value | Comes from | Merchant value (silver) |
| --- | --- | --- | --- |
| Bread | 3 | Bakery | 3 |
| Meat | 3 | Hunter’s lodge: 3 every 30 s, needs a wild animal | 3 |
| Fish | 2 | Fisher’s hut: 3 every 15 s, needs water | 2 |
| Eggs | 1.5 | Chicken: 2 a day for 1 wheat | 1.5 |
| Milk | 1.5 | Cow: 4 a day for 3 wheat | 1.5 |
| Honey | 1.5 | Apiary: 1 honey and 1 beeswax every 30 s, not in winter | 2 |
| Berries | 1 | Forager hut: 4 per bush, regrows in 12 hours | 0.5 |
| Turnips | 1 | 4 per field tile, 54 hours to grow | 0.5 |
| Apples | 1 | 8 per tree each autumn, from the third autumn | 0.5 |
| Wheat | 1 | 3 per field tile, 48 hours to grow | 0.5 |
| Travel rations | 1 | Start goods and ruins | 1 |

Flour, flax, wool and cloth can’t be eaten.

| Workshop | Makes | From | Time per batch |
| --- | --- | --- | --- |
| Mill | 1 flour | 1 wheat | 10 s |
| Bakery | 1 bread | 2 flour | 10 s |
| Sawmill | 1 plank | 2 wood | 10 s |
| Stonemason’s yard | 1 cut stone | 2 stone | 10 s |
| Charcoal kiln | 1 charcoal | 2 wood | 10 s |
| Brickworks | 1 brick | 2 clay, 1 coal | 10 s |
| Glassworks | 1 glass | 2 sand, 1 coal | 10 s |
| Blacksmith | 1 tool | 1 wood, 1 stone | 30 s |
| Weaver | 1 cloth | 2 wool or flax | 20 s |
| Tailor | 1 warm clothes | 2 cloth | 30 s |
| Chandler | 1 candles | 2 beeswax | 30 s |

Times are for one worker inside. Each sheep gives 1 wool a day and eats 2 wheat. Flax gives 2 per field tile.

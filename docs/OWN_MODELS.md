# Your own models

Your character, the five vehicles, the ten kinds of traffic and the 45 kinds of things on the streets can each be swapped for a model of yours with
[ModelOverride](https://github.com/JyveAFK/ModelOverride) (`addons/model_override/`). Your models live in `user_models/`, which git
ignores, so they never go to GitHub. Anything you haven't swapped stays a placeholder.

## Swapping one

1. In the editor, open the **Models** dock. Its tab is beside the Inspector, Signals and Groups; if you can't see it, press the small arrow at
   the end of those tabs. It lists the ids below.
2. Pick an id, then your `.glb`, `.tscn` or mesh next to **Model**. Or skip the dock: a file named after its id, such as
   `user_models/scenes/player/car.glb`, is found by itself.
3. Open `game/models/model_showroom.tscn` and press **F6**. Left and Right go through them all as the game will show them, with
   their size beside the placeholder's.
4. Drive it in `game/player/test/vehicle_test.tscn` (F6), or start the game.

Models face **-Z** and are in metres. If yours comes out backwards (Blender exports often do), set Rotation y to 180 in the dock.
Its size and position can be put right there too.

## Your character and the vehicles

| Id | Placeholder's width x height x length | Origin |
| --- | --- | --- |
| `player/person` | 0.7 x 1.8 x 0.3 m | on the ground, between the feet |
| `player/bicycle` | 0.6 x 1.2 x 1.7 m | on the ground |
| `player/hoverbike` | 0.7 x 0.9 x 2.2 m | the middle of the body |
| `player/car` | 1.9 x 1.7 x 4.3 m | on the ground |
| `player/jetski` | 1.1 x 1.0 x 3.1 m | the middle, at the waterline |
| `player/microlight` | 10.6 x 3.0 x 3.7 m | on the ground |

What they bump into is the game's own shape, so it doesn't change with your model.

Parts move if they are separate objects with these names, each with its origin where it turns. All are optional, and capitals count
(except in "wheel"):

| Name | What it does |
| --- | --- |
| anything with `wheel` in it | spins, and the front ones steer (car and bicycle; not if it also has `steering` in it) |
| `LegL`, `LegR`, `ArmL`, `ArmR` | swing as you walk, swim and climb; origins at the hips and shoulders |
| `Rider` | only shown while you are on. Without one, the placeholder's rider sits there; an empty named `Rider` leaves it out |
| `Delivery` | the pizza box or bag: the steam rises from the middle of its top, or from an empty by this name. Without one, it rises from where the placeholder's is |
| `Headlight` | an empty here says where the headlight shines from. A light of your own by this name is used as it is. Without either, it shines from where the placeholder's does |
| `Trike`, `Propeller` | the microlight's pod, which swings under the wing, and its propeller |

A character with a skeleton is shown, but its walk cycle isn't played: only the four limbs above move.

## The traffic

| Id | Width x height x length |
| --- | --- |
| `traffic/saloon` | 1.8 x 1.45 x 4.5 m |
| `traffic/hatchback` | 1.7 x 1.5 x 3.8 m |
| `traffic/sports_car` | 1.85 x 1.15 x 4.4 m |
| `traffic/van` | 1.95 x 2.2 x 5.2 m |
| `traffic/truck` | 2.3 x 3.1 x 7.6 m |
| `traffic/police_car` | 1.85 x 1.5 x 4.7 m (also parked at police checkpoints) |
| `traffic/motorbike` (with its rider) | 0.7 x 1.6 x 2.1 m |
| `traffic/bus` | 2.55 x 3.15 x 12 m |
| `traffic/big_truck` (the cab) | 2.5 x 3.6 x 6 m |
| `traffic/big_truck_trailer` | 2.55 x 4.0 x 11.5 m |

Origins are on the ground, in the middle. Keep near these sizes: the space cars leave each other, and what you crash into, stay the same.
The trailer hangs on a pin 1.7 m behind the middle of the cab and 4.7 m in front of its own middle, so leave the cab's back low there.
Each kind is drawn as one still mesh, many at a time, so wheels don't turn and animations and particles don't show. Every material is one
more thing to draw for each kind, so a few are better than many.

Materials keep their own look, except those with these names, which the game paints and lights (capitals, spaces and numbers don't matter):

| Material's name | What it becomes |
| --- | --- |
| `Paint` | the car's random colour |
| `Headlight`, `Taillight` | lit; the tail lights brighten as it brakes |
| `IndicatorLeft`, `IndicatorRight` | flash when it turns |
| `PoliceBlue`, `PoliceRed` | flash in a chase |
| `Underglow` | the neon under it, in the paint's colour |
| `Inside` | windows lit from inside, as on the bus |
| `Blind` | the bus's lit destination board |

## The streets

What stands on the pavements, in the gaps between buildings and on their walls, close to you. Width is along the thing, length from its
front to its back; the front faces **-Z**. Origins are on the ground in the middle, except for things on a wall: theirs are on the wall.

| Id | Placeholder's width x height x length | Where it goes |
| --- | --- | --- |
| `street/bin` | 0.6 x 1.1 x 0.6 | the pavement and parks |
| `street/dumpster` | 2.1 x 1.4 x 1.1 | gaps and alleys, its back to the wall |
| `street/trash_bag` | 0.7 x 0.6 x 0.7 | heaps by walls, bins and dumpsters |
| `street/crate` | 0.6 x 0.5 x 0.5 | the same, some stacked 0.52 m up |
| `street/pallet` | 1.2 x 0.15 x 1.0 | stacks, one every 0.145 m |
| `street/bench` | 1.8 x 0.9 x 0.6 | round parks and squares, by the water, at bus stops; whoever sits on it looks the front's way |
| `street/bus_shelter` | 4.5 x 3.3 x 1.6 | bus stops, front to the road |
| `street/hydrant` | 0.4 x 0.8 x 0.4 | the kerb |
| `street/bollard` | 0.2 x 1.0 x 0.2 | the kerb, in rows |
| `street/newspaper_box` | 0.5 x 1.2 x 0.4 | the kerb, front to the pavement |
| `street/phone_booth` | 1.0 x 2.3 x 1.0 | the kerb, front to the pavement |
| `street/junction_cabinet` | 1.1 x 1.2 x 0.5 | the kerb, front to the pavement |
| `street/vending_machine` | 1.0 x 1.9 x 0.8 | against a wall |
| `street/food_stall` | 2.6 x 2.5 x 1.8 | near a wall, customers in front |
| `street/manhole` | 0.8 x 0.04 x 0.8 | the middle of a lane |
| `street/steam_vent` | 0.9 x 0.1 x 0.6 | the road by the kerb, under the steam |
| `street/cone` | 0.4 x 0.6 x 0.4 | roadworks |
| `street/barrier` | 1.8 x 1.2 x 0.7 | roadworks, and across roads the news closes |
| `street/road_hole` | 3.0 x 0.4 x 1.3 | roadworks on the pavement |
| `street/wall_vent` | 0.7 x 0.6 x 0.6 | a wall, 3 m up |
| `street/power_box` | 0.6 x 3.3 x 0.3 | a wall; origin at the box's middle, 1.6 m up |
| `street/phone_box` | 0.5 x 3.0 x 0.1 | a wall; origin at the box's middle, 1.5 m up |
| `street/air_conditioner` | 0.9 x 1.4 x 0.5 | a wall; origin at its middle |
| `street/fire_escape` | 4.3 x 4.3 x 1.1 | a wall; one storey, stacked every 3.5 m; origin on the landing's floor |
| `street/wall_pipe` | 0.2 x 3.0 x 0.2 | a wall; stacked every 3.0 m; origin at its foot |
| `street/poster_gig`, `street/poster_noodles`, `street/poster_wanted` | about 0.8 x 1.1 x 0.03 | a wall; origin at its middle |
| `street/parked_saloon`, `street/parked_hatchback`, `street/parked_sports_car`, `street/parked_van` | as the traffic's | half on the kerb. Without a model here they use yours for `traffic/saloon` and so on |
| `street/sign_` with `stop_all_way`, `give_way`, `roundabout`, `left_only`, `right_only`, `left_or_right`, `no_left_turn`, `no_right_turn`, `do_not_enter`, `one_way`, `dead_end`, `no_passing`, `road_work` | about 0.9 x 2.9 x 0.1 m | the kerb, front to the traffic |

Each is drawn many at a time as one still mesh, like the traffic. Keep near these sizes: the solid ones (dumpsters, benches, bus shelters, hydrants,
bollards, booths, cabinets, vending machines, stalls, parked cars) keep the placeholder's shape to bump into, in
`game/world/street/street_kinds.gd` (the shelter's is in `game/city/city_bus_stops.gd`). Bins, bags, boxes, pallets, newspaper boxes, cones, barriers and signs fly when a vehicle hits them, in the
size of your model. The placeholders' colours vary (dumpsters, vending machines, stalls, cars); yours take that on too if their material
uses vertex colours as albedo. The steam can't be swapped.

## Exporting the game

`user_models/` is in a normal export. To keep your models out of a build, add `user_models/*` to **Filters to exclude files/folders
from project** in the export preset (Resources).

## Updating ModelOverride

`addons/model_override/` is an untouched copy, in its own code style. Replace the folder with the new one; make any change in its own repo.

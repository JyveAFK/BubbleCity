# Your own models

Your character, the five vehicles, the ten kinds of traffic and the bus shelters can each be swapped for a model of yours with
[ModelOverride](https://github.com/JyveAFK/ModelOverride) (`addons/model_override/`). Your models live in `user_models/`, which git
ignores, so they never go to GitHub. Anything you haven't swapped stays a placeholder.

## Swapping one

1. In the editor, open the **Models** dock. Its tab is beside the Inspector, Signals and Groups; if you can't see it, press the small arrow at
   the end of those tabs. It lists the 17 ids below.
2. Pick an id, then your `.glb`, `.tscn` or mesh next to **Model**. Or skip the dock: a file named after its id, such as
   `user_models/scenes/player/car.glb`, is found by itself.
3. Open `game/models/model_showroom.tscn` and press **F6**. Left and Right go through all 17 as the game will show them, with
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
| `traffic/police_car` | 1.85 x 1.5 x 4.7 m |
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

## The street

| Id | Placeholder's width x height x depth | Origin |
| --- | --- | --- |
| `street/bus_shelter` | 4.5 x 3.3 x 1.6 m | on the ground, in the middle; the open side faces the road, -Z |

Every shelter is the same mesh, drawn many at a time, with your own materials. What you bump into stays the placeholder's back, end and roof.

## Exporting the game

`user_models/` is in a normal export. To keep your models out of a build, add `user_models/*` to **Filters to exclude files/folders
from project** in the export preset (Resources).

## Updating ModelOverride

`addons/model_override/` is an untouched copy, in its own code style. Replace the folder with the new one; make any change in its own repo.

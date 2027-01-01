# Your own models

Your character, the nine vehicles, the seventeen kinds of traffic, the parts of the vehicle kit and the 45 kinds of things on the streets can each be swapped for a model of yours with
[ModelOverride](https://github.com/JyveAFK/ModelOverride) (`addons/model_override/`). Your models live in `user_models/`, which git
ignores, so they never go to GitHub. Anything you haven't swapped stays a placeholder.

## Swapping one

1. In the editor, open the **Models** dock. Its tab is beside the Inspector, Signals and Groups; if you can't see it, press the small arrow at
   the end of those tabs. It lists the ids below.
2. Pick an id, then your `.glb`, `.tscn` or mesh next to **Model**. Or skip the dock: a file named after its id, such as
   `user_models/scenes/player/car.glb`, is found by itself.
3. Open `game/showroom/model_showroom.tscn` and press **F6**. Left and Right go through them all as the game will show them, with
   their size beside the placeholder's.
4. Drive it in `neon_vehicles/player/test/vehicle_test.tscn` (F6), or start the game.

Models face **-Z** and are in metres. If yours comes out backwards (Blender exports often do), set Rotation y to 180 in the dock.
Its size and position can be put right there too.

## Your character and the vehicles

| Id | Placeholder's width x height x length | Origin |
| --- | --- | --- |
| `player/person` | 0.7 x 1.8 x 0.3 m | on the ground, between the feet |
| `player/bicycle` | 0.6 x 1.2 x 1.7 m | on the ground |
| `player/hoverbike` | 0.7 x 0.9 x 2.2 m | the middle of the body |
| `player/car` | 1.9 x 1.7 x 4.3 m | on the ground |
| `player/coupe` | 1.9 x 1.5 x 4.7 m | on the ground |
| `player/wedge` | 2.0 x 1.3 x 4.7 m | on the ground |
| `player/big_van` | 2.1 x 2.4 x 5.6 m | on the ground |
| `player/4wd_van` | 2.0 x 2.6 x 5.1 m | on the ground |
| `player/hearse` | 2.0 x 1.9 x 6.0 m | on the ground |
| `player/long_buggy` | 2.5 x 1.9 x 5.6 m | on the ground |
| `player/small_truck` | 2.2 x 2.6 x 4.7 m | on the ground |
| `player/six_wheel_van` | 2.2 x 2.9 x 6.0 m | on the ground |
| `player/giant_camper` | 2.7 x 2.9 x 6.0 m | on the ground |
| `player/hauler` | 2.7 x 3.0 x 9.1 m | on the ground |
| `player/tanker` | 2.7 x 3.2 x 9.3 m | on the ground |
| `player/interceptor` | 2.4 x 1.4 x 5.0 m | on the ground |
| `player/dragster` | 2.5 x 1.9 x 5.3 m | on the ground |
| `player/salt_racer` | 2.3 x 1.7 x 5.1 m | on the ground |
| `player/engine_racer` | 2.4 x 1.5 x 4.9 m | on the ground |
| `player/armoured_coupe` | 2.5 x 1.7 x 4.7 m | on the ground |
| `player/rover_buggy` | 2.5 x 1.9 x 5.4 m | on the ground |
| `player/tiny_jet_car` | 2.0 x 1.9 x 3.8 m | on the ground |
| `player/stretched_van` | 2.2 x 1.9 x 6.3 m | on the ground |
| `player/scrambler`, `fat_tyre_bike`, `big_wheel_bike` | 0.6 x 1.4 x 3.0 m | on the ground |
| `player/sleek_bike`, `light_bike` | 0.6 x 1.1 x 2.7 m | on the ground |
| `player/jet_bike`, `jet_pod` | 0.9 x 0.6 x 3.4 m | the middle of the body |
| `player/jetski` | 1.1 x 1.0 x 3.1 m | the middle, at the waterline |
| `player/microlight` | 10.6 x 3.0 x 3.7 m | on the ground |

The coupe, the wedge and the two vans are made from the vehicle kit (below), so swapping its parts changes them too. A whole model here replaces all
of it, and then the stripes picked on the start screen don't show on it.

What they bump into is the game's own shape, so it doesn't change with your model.

Parts move if they are separate objects with these names, each with its origin where it turns. All are optional, and capitals count
(except in "wheel"):

| Name | What it does |
| --- | --- |
| anything with `wheel` in it | spins, and the front ones steer (cars, vans and bicycle; not if it also has `steering` in it) |
| `LegL`, `LegR`, `ArmL`, `ArmR` | swing as you walk, swim and climb; origins at the hips and shoulders |
| `Rider` | only shown while you are on. Without one, the placeholder's rider sits there; an empty named `Rider` leaves it out |
| `Delivery` | the pizza box or bag: the steam rises from the middle of its top, or from an empty by this name. Without one, it rises from where the placeholder's is |
| `Headlight` | an empty here says where the headlight shines from. A light of your own by this name is used as it is. Without either, it shines from where the placeholder's does |
| `Trike`, `Propeller` | the microlight's pod, which swings under the wing, and its propeller |

A character with a skeleton is shown, but its walk cycle isn't played: only the four limbs above move.

## The guards on the walls

| Id | Placeholder's width x height x length | Origin |
| --- | --- | --- |
| `people/wall_guard` | about 0.9 x 2.6 x 0.5 m with the halberd | on the ground, between the feet, looking along -Z |

The placeholder wears its faction's colours; a model of your own is the same for every faction.

## The traffic

| Id | Width x height x length |
| --- | --- |
| `traffic/saloon` | 1.8 x 1.45 x 4.5 m |
| `traffic/hatchback` | 1.7 x 1.5 x 3.8 m |
| `traffic/sports_car` | 1.85 x 1.15 x 4.4 m |
| `traffic/van` | 1.95 x 2.2 x 5.2 m |
| `traffic/truck` | 2.3 x 3.1 x 7.6 m |
| `traffic/police_car` | 1.85 x 1.5 x 4.7 m (also parked at police checkpoints, as are `armoured_truck` and `armoured_carrier` below) |
| `traffic/motorbike` (with its rider) | 0.7 x 1.6 x 2.1 m |
| `traffic/bus` | 2.55 x 3.15 x 12 m |
| `traffic/big_truck` (the cab) | 2.5 x 3.6 x 6 m |
| `traffic/big_truck_trailer` | 2.55 x 4.0 x 11.5 m |
| `traffic/coupe`, `lifted_van`, `fastback`, `two_door`, `cruising_wagon`, `cruising_van`, `wedge` | made from the vehicle kit (below) |
| `traffic/wide_sports_car` | 2.5 x 1.2 x 4.8 m |
| `traffic/long_buggy` | 2.5 x 1.9 x 5.6 m |
| `traffic/hauler` | 2.7 x 3.0 x 9.1 m |
| `traffic/armoured_truck` | 2.6 x 3.3 x 9.1 m |
| `traffic/crew_pickup` | 2.2 x 2.4 x 5.7 m |
| `traffic/offroad_coupe` | 2.5 x 1.5 x 4.7 m |
| `traffic/small_truck` | 2.2 x 2.6 x 4.7 m |
| `traffic/armoured_carrier` | 2.7 x 3.2 x 7.7 m |
| `traffic/six_wheel_van` | 2.2 x 2.9 x 6.0 m |
| `traffic/rover_buggy` | 2.5 x 1.9 x 5.4 m |
| `traffic/giant_camper` | 2.7 x 2.9 x 6.0 m |
| `traffic/tiny_jet_car` | 2.0 x 1.9 x 3.8 m |
| `traffic/interceptor` | 2.4 x 1.4 x 5.0 m |
| `traffic/open_buggy` | 2.5 x 2.0 x 4.9 m |
| `traffic/salt_racer` | 2.3 x 1.7 x 5.1 m |
| `traffic/armoured_coupe` | 2.5 x 1.7 x 4.7 m |
| `traffic/long_hood_car` | 2.7 x 2.1 x 5.3 m |
| `traffic/stretched_van` | 2.2 x 1.9 x 6.3 m |
| `traffic/raised_camper` | 2.4 x 3.1 x 5.1 m |
| `traffic/engine_racer` | 2.4 x 1.5 x 4.9 m |
| `traffic/dragster` | 2.5 x 1.9 x 5.3 m |
| `traffic/desert_hauler` | 2.9 x 2.4 x 6.8 m |
| `traffic/tanker` | 2.7 x 3.2 x 9.3 m |

Origins are on the ground, in the middle. Keep near these sizes: the space cars leave each other, and what you crash into, stay the same.
The trailer hangs on a pin 1.7 m behind the middle of the cab and 4.7 m in front of its own middle, so leave the cab's back low there.
Each kind is drawn as one still mesh, many at a time, so the wheels of a whole vehicle of yours don't turn, and animations and particles don't show.
(On vehicles from the kit they do turn. A wheel part of yours, `kit/wheel_...`, turns in the traffic only where its materials have the names below.) Every material is one
more thing to draw for each kind, so a few are better than many.

Materials keep their own look, except those with these names, which the game paints and lights (capitals, spaces and numbers don't matter):

| Material's name | What it becomes |
| --- | --- |
| `Paint` | the car's random colour |
| `Striped Paint` | the same, with the faction's stripes on it. The game works out where they go; the sides must face sideways |
| `StripeA`, `StripeB`, `StripeC` | the faction's three colours, for stripes you model yourself |
| `Headlight`, `Taillight` | lit; the tail lights brighten as it brakes |
| `IndicatorLeft`, `IndicatorRight` | flash when it turns |
| `PoliceBlue`, `PoliceRed` | flash in a chase |
| `Underglow` | the neon under it, in the paint's colour |
| `Inside` | windows lit from inside, as on the bus |
| `Blind` | the bus's lit destination board |

## The vehicle kit: parts to mix and match

The coupe, lifted van, fastback, two-door, wagon, big van and wedge are put together from shared parts, and yours and the traffic's are the same. Each
part has an id, so your own takes its place on every vehicle that has it. You can also add parts of your own beside mine.

The easiest way to put parts together is the vehicle editor: [VEHICLE_EDITOR.md](../../neon_vehicles/docs/VEHICLE_EDITOR.md). What follows is what it saves, to change by hand.

**A vehicle is a recipe**: a file in `neon_vehicles/kit/recipes/`, such as `wedge.tres`. Click it and the Inspector shows the body, the wheels (their size
too, and different ones at the back if you like), how far the body is lifted, and **Fittings**: a part and the mount it goes on, moved,
turned or stretched if you want. To make a new kind of car: duplicate a recipe, give it a new name, change it, then open
`bubble_city/traffic/traffic_settings.tres` and add it to **More Vehicles**. Its **Era** and **Where** say which choice of the option "Road vehicles" it goes
with, and whether it keeps to highways, to the roads outside the city, or never comes out by itself.

**Swap a part**: pick its id in the Models dock, or name your file after it: `user_models/scenes/kit/wheel_road.glb`.

**Add a part**: save it as `user_models/scenes/kit/my_turbine.glb` and type `my_turbine` in a fitting's Part. A wheel goes in the recipe's Wheel. A body
is saved as `body_my_truck.glb`, and is `my_truck` in the recipe.

Make every part for the **right-hand** side, facing **-Z** (so its outer side is **+X**). The left one is made by mirroring it. Metres, at these sizes:

| Id | Width x height x length | Origin |
| --- | --- | --- |
| `kit/wheel_road`, `wheel_offroad`, `wheel_race`, `wheel_spoked`, `wheel_slick`, `wheel_tractor`, `wheel_disc` | 0.4 x 1.0 x 1.0: always 1 m across, the recipe sets the real size | the hub, in the middle |
| `kit/bumper`, `bumper_chrome` | 1.0 x 0.13 x 0.16, stretched to the car's width | the middle |
| `kit/bumper_heavy` | 1.0 x 0.3 x 0.24, stretched to the car's width | the middle |
| `kit/engine_block` | 0.8 x 0.55 x 0.7 | the middle of its foot |
| `kit/engine_bare` | 0.9 x 0.6 x 1.0 | the middle of its foot |
| `kit/engine_jet`, `engine_turbine` | 0.5 x 0.5 x 1.0, 0.5 x 0.5 x 1.4 | see them in `model_showroom.tscn` |
| `kit/tank_side`, `tank_big` | 0.4 x 0.4 x 0.8, 1.9 x 2.1 x 3.5 | see them in `model_showroom.tscn` |
| `kit/bull_bar`, `roll_cage`, `turret`, `beacons`, `stacks`, `fin`, `antenna`, `cases`, `jerrycans`, `spare_wheel`, `lamps_roof`, `lamp_round` | see them in `model_showroom.tscn` | there too |
| `kit/light_bar` | 1.0 x 0.22 x 0.13 | the middle of its foot |
| `kit/scoop_hood` | 0.42 x 0.13 x 0.46 | the middle of its foot |
| `kit/scoop_side` | 0.2 x 0.18 x 0.7 | the middle |
| `kit/slats` | 1.05 x 0.03 x 0.8, tilted by the mount to lie on the back window | the middle of its foot |
| `kit/rack_cargo`, `rack_rails` | 1.4 x 0.25 x 2.7, stretched to the roof | the middle of its foot |
| `kit/wing_lip`, `wing_posts`, `wing_race` | 1.5 wide, up to 0.35 high, 0.2 to 0.45 long | the middle of its foot |
| `kit/mirror` | 0.16 x 0.11 x 0.09 | the middle |
| `kit/porthole` | 2.4 x 2.4 across, flat, facing +X; about 0.2 times that on the car | the middle |
| `kit/lamp_square`, `lamp_twin`, `lamp_tail` | 0.3 x 0.13 x 0.06 | the middle |
| `kit/indicator` | 0.09 x 0.12 x 0.08 | the middle |
| `kit/seat`, `saddle` | 0.34 x 0.12 x 0.9, 0.16 x 0.06 x 0.26 | the middle of its foot |
| `kit/handlebars` | 0.7 x 0.06 x 0.06 | the middle |
| `kit/fairing`, `cowl` | 0.52 x 0.34 x 0.5, 0.52 x 0.34 x 0.9 | the middle |
| `kit/exhaust` | 0.15 x 0.15 x 0.8 | the middle |
| `kit/glow_strip` | 0.03 x 0.05 x 2.0 | the middle |
| `kit/hover_pad` | 0.72 x 0.14 x 0.55 | the middle |
| `kit/propeller` | 1.7 x 0.16 x 0.1; it turns about the line from front to back | the hub |
| `kit/sail` | 10.5 x 0.4 x 3.7 | where the pod hangs from it |
| `kit/body_hoverbike`, `body_jetski`, `body_microlight`, `body_bicycle`, `body_motorbike` | the vehicle's; see it in `model_showroom.tscn` | the hoverbike's in its middle, the jetski's in its middle at the waterline, the others' on the ground |
| `kit/body_tank` | 3.4 x 2.6 x 6.8 m, turret, gun and tracks in one; its road wheels are `wheel_disc` | on the ground, in the middle |
| `kit/body_coupe`, `body_lifted_van`, `body_fastback`, `body_two_door`, `body_wagon`, `body_cruiser_van`, `body_wedge`, `body_hearse`, and the cyberpunk set's `body_long_buggy` and so on | the vehicle's; see it in `model_showroom.tscn` | on the ground, in the middle |

**The mounts of your own body** are empties named `Mount_` and one of these. Without any, a body that replaces one of mine keeps that one's mounts.

| Mount | What goes there |
| --- | --- |
| `Mount_Wheel_Front_R`, `Mount_Wheel_Back_R` | the wheels, at the middle of the tyre. Their height doesn't matter: a wheel always stands on the road |
| `Mount_Wheel_Mid_R`, `Mount_Wheel_Mid2_R` | a third and fourth axle, for six and eight wheels |
| `Mount_Lamp_R`, `Mount_Tail_R`, `Mount_Indicator_Front_R`, `Mount_Indicator_Back_R` | lamps |
| `Mount_Bumper_Front`, `Mount_Bumper_Back`, `Mount_Mirror_R`, `Mount_Side_R`, `Mount_Porthole_R` | |
| `Mount_Hood`, `Mount_Engine`, `Mount_Roof`, `Mount_Roof_Front`, `Mount_Rack`, `Mount_Back_Window`, `Mount_Wing` | on the body's surface |
| `Mount_Sign` | the pizza sign on yours |
| `Mount_Nose`, `Mount_Seat`, `Mount_Bars`, `Mount_Exhaust_R`, `Mount_Glow_R`, `Mount_Pad_Front`, `Mount_Pad_Back`, `Mount_Sail`, `Mount_Propeller` | on bikes, the jetski and the microlight |
| `Mount_Rider`, `Mount_Hands_R`, `Mount_Feet`, `Mount_Delivery`, `Mount_Headlight` | not for parts: where the rider sits, holds on and has the feet, the pizza box, and where the light shines from. Without `Mount_Rider` nobody is seen on it |

An empty that is turned or scaled turns and stretches the part. Only the `_R` ones are needed: the left side is mirrored, unless you add an `_L` too. Without `_R`
or `_L` there is just one, in the middle: `Mount_Wheel_Front` and `Mount_Wheel_Back` for something on two wheels. You can invent mounts:
an empty `Mount_Turret` is `Turret` in a fitting.

### Flying craft

Hulls and parts for flying craft are swapped the same way. Metres; mounts make them larger or smaller.

| Id | Width x height x length | Origin |
| --- | --- | --- |
| `kit/fan_cowled` | 1.98 x 0.46 x 1.99 | the hub |
| `kit/fan_open` | 1.95 x 0.80 x 1.85 | the hub |
| `kit/fan_tucked` | 1.85 x 0.31 x 1.85 | the hub |
| `kit/rotor_main` | 1.92 x 0.40 x 1.83 | the foot of its mast; blades turn about the line up |
| `kit/rotor_twin` | 1.92 x 0.65 x 1.83 | the foot of its mast |
| `kit/rotor_tail` | 0.30 x 1.52 x 1.52 | where it meets the fin; turns about the line from side to side |
| `kit/thruster_round` | 0.98 x 1.03 x 2.00 | the middle |
| `kit/thruster_square` | 1.00 x 0.84 x 2.03 | the middle |
| `kit/thruster_slim` | 0.92 x 0.81 x 2.00 | the middle |
| `kit/rocket_engine` | 0.86 x 0.86 x 1.95 | the middle of its front end; flame at the back (+Z) |
| `kit/lift_jet` | 0.70 x 0.30 x 0.70 | the middle of its top |
| `kit/arm_strut` | 1.06 x 0.17 x 0.37 | the end at the hull, reaching to the right; its mount stretches it to its length |
| `kit/arm_beam` | 1.05 x 0.22 x 0.48 | the end at the hull, reaching to the right; its mount stretches it to its length |
| `kit/arm_wing` | 1.05 x 0.16 x 1.19 | the end at the hull, reaching to the right; its mount stretches it to its length |
| `kit/arm_wing_swept` | 1.05 x 0.14 x 1.57 | the end at the hull, reaching to the right; its mount stretches it to its length |
| `kit/tailfin_tall` | 0.11 x 1.05 x 1.12 | the middle of its foot; the mount leans it |
| `kit/tailfin_swept` | 0.12 x 1.05 x 1.50 | the middle of its foot; the mount leans it |
| `kit/tailfin_plate` | 0.10 x 0.69 x 1.50 | the middle of its foot; the mount leans it |
| `kit/gear_leg` | 0.31 x 1.05 x 0.54 | the top, exactly 1 m above the ground; its mount stretches it to reach |
| `kit/gear_foot` | 0.39 x 1.06 x 0.54 | the top, exactly 1 m above the ground; its mount stretches it to reach |
| `kit/gear_skid` | 0.11 x 1.05 x 1.00 | the top, exactly 1 m above the ground; its mount stretches it to reach |
| `kit/lamp_row` | 0.80 x 0.18 x 0.10 | the middle |
| `kit/searchlight` | 0.59 x 0.71 x 0.60 | the middle of its top |
| `kit/beacons_air` | 1.10 x 0.24 x 0.26 | the middle of its foot |
| `kit/beacons_white` | 1.10 x 0.18 x 0.26 | the middle of its foot |
| `kit/running_light` | 0.06 x 0.07 x 1.00 | the middle |
| `kit/hatch` | 1.00 x 0.90 x 0.11 | the middle, facing back |
| `kit/hardpoint` | 0.20 x 0.32 x 0.74 | the middle of its top |
| `kit/cargo_pod` | 0.96 x 0.79 x 2.55 | the middle of its top |
| `kit/cargo_stack` | 4.84 x 5.22 x 12.04 | the middle of its foot |
| `kit/container` | 2.40 x 2.60 x 5.94 | the middle of its top |
| `kit/crane_sling` | 2.18 x 1.03 x 5.90 | the top, 1 m above its frame |
| `kit/marking_bands` | 0.04 x 1.00 x 1.00 | the middle, flat, facing +X |
| `kit/marking_teeth` | 0.05 x 0.52 x 1.00 | the middle, flat, facing +X |
| `kit/marking_hexagon` | 0.07 x 0.87 x 1.00 | the middle, flat, facing +X |
| `kit/marking_pulse` | 0.06 x 0.48 x 1.00 | the middle, flat, facing +X |
| `kit/gun_chin` | 0.49 x 0.35 x 1.46 | the middle of its top |
| `kit/gun_pod` | 0.38 x 0.54 x 2.05 | the middle of its top |
| `kit/missile_rack` | 0.62 x 0.61 x 1.24 | the middle of its top |
| `kit/body_air_taxi` and the other hulls | see the next line | under its middle, on the ground it stands on: the hull itself is up in the air, on its landing gear |

Hulls: `body_air_taxi` 1.9 x 1.6 x 4.7, `body_rocket_frame` 1.6 x 1.4 x 4.1, `body_dart_frame` 0.8 x 1.3 x 4.7, `body_sky_racer` 1.7 x 1.7 x 5.5, `body_needle` 1.7 x 1.5 x 7.3, `body_twin_tail` 2.2 x 1.6 x 6.0, `body_sky_truck` 4.3 x 3.1 x 12.4, `body_long_lifter` 3.8 x 2.9 x 18.0, `body_bubble_lifter` 4.2 x 2.6 x 10.0, `body_fork_nose` 3.8 x 2.3 x 14.0, `body_gunship` 2.5 x 2.7 x 11.0, `body_air_apc` 3.4 x 2.8 x 8.1, `body_sky_ambulance` 2.8 x 2.3 x 12.0, `body_sky_limo` 2.5 x 1.5 x 9.6, `body_skimmer` 3.0 x 2.3 x 9.9, `body_airliner` 4.1 x 4.2 x 34.0, `body_freighter` 7.2 x 6.2 x 32.0, `body_cargo_ship` 20.0 x 16.8 x 72.0, `body_blimp` 17.3 x 20.0 x 60.4, `body_skycrane` 5.6 x 3.4 x 15.4.

Mounts of a hull, besides the ones above: `Mount_Arm_R` and `Mount_Tip_R` (or `_Front`, `_Mid`, `_Back` between, as `Mount_Arm_Front_R`), `Mount_Thrust_R`, `Mount_Main`, `Mount_Rotor`, `Mount_Rotor_Tail`,
`Mount_Lift_Front_R`, `Mount_Lift_Back_R`, `Mount_Tailfin`, `Mount_Tailfin_Low_R`, `Mount_Gear_Front_R`, `Mount_Gear_Back_R`, `Mount_Skid_R`, `Mount_Hardpoint_R`, `Mount_Chin`, `Mount_Search`, `Mount_Belly`, `Mount_Hatch`,
`Mount_Marking_R`, `Mount_Glow_R` and `Mount_Cargo`. Scale an arm's mount to the arm's length and a landing gear's to its height above the ground. Without any, a hull that replaces one of
mine keeps that one's mounts.

Blades turn in the city if their material is named `Blades` (they turn about the line straight up through the part's own origin) or `SideBlades` (about the line from side to side
through it). Put the part's origin at the hub.

The material names above work on every part: `Striped Paint` on a body takes the faction's stripes, and `IndicatorRight` on a right-hand part becomes
the left one's by itself. A recipe is joined into one model while the game loads. Each extra material on your parts is one more
thing to draw for each kind of car, so share a few materials between your parts.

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
| `street/parked_saloon`, `street/parked_hatchback`, `street/parked_sports_car`, `street/parked_van`, `street/parked_police` | as the traffic's | half on the kerb. Without a model here they use yours for `traffic/saloon` and so on |
| `street/headstone`, `street/headstone_cross` | 0.8 x 1.0 x 0.3, 0.7 x 1.4 x 0.4 | rows in a graveyard, some leaning; a slab may lie in front |
| `street/grave_slab` | 1.0 x 0.3 x 2.0 | in front of a headstone |
| `street/grave_railing` | 2.5 x 1.7 x 0.05 | on the graveyard's stone wall, end to end; origin on the wall's top |
| `street/grave_lantern` | 0.4 x 2.9 x 0.4 | beside a graveyard's paths |
| `street/tree_bare` | about 6 m high | a graveyard's lawns |
| `street/field_gate` | 3.9 x 1.2 x 0.1 | a gap in a hedge or fence, closed or swung open |
| `street/hay_bale` | 1.2 x 1.4 x 1.4 | stubble fields |
| `street/scarecrow` | 1.7 x 2.2 x 0.8 | crops |
| `street/water_trough` | 2.2 x 0.75 x 0.8 | pasture |
| `street/tractor` | 2.0 x 2.4 x 3.6 | fields; solid |
| `street/cactus` | 1.9 x 3.8 x 0.6 | the desert's sand, far apart; solid |
| `street/cactus_small` | 1.1 x 0.8 x 0.9 | the same, lower |
| `street/desert_scrub` | 1.9 x 0.7 x 1.9 | the desert, the commonest of them |
| `street/desert_rock` | 2.5 x 1.3 x 2.1 | the desert; solid |
| `street/desert_bones` | 1.2 x 0.6 x 2.6 | the desert, rare |
| `street/tumbleweed` | 0.9 x 0.9 x 0.9 | the desert |
| `street/mailbox` | 0.3 x 1.4 x 0.5 | where a farm's track meets the road |
| `street/sign_` with `stop_all_way`, `give_way`, `roundabout`, `left_only`, `right_only`, `left_or_right`, `no_left_turn`, `no_right_turn`, `do_not_enter`, `one_way`, `dead_end`, `no_passing`, `road_work` | about 0.9 x 2.9 x 0.1 m | the kerb, front to the traffic |

Each is drawn many at a time as one still mesh, like the traffic. Keep near these sizes: the solid ones (dumpsters, benches, bus shelters, hydrants,
bollards, booths, cabinets, vending machines, stalls, parked cars) keep the placeholder's shape to bump into, in
`bubble_city/world/street/street_kinds.gd` (the shelter's is in `bubble_city/city/city_bus_stops.gd`). Bins, bags, boxes, pallets, newspaper boxes, cones, barriers and signs fly when a vehicle hits them, in the
size of your model. The placeholders' colours vary (dumpsters, vending machines, stalls, cars); yours take that on too if their material
uses vertex colours as albedo. The steam and the graveyards' mist can't be swapped. Stains, skid marks and pasted posters are pictures, not models: change `bubble_city/decals/marks.png` and `posters.png`.

## One sheet for everything

One texture sheet (an atlas) paints all the buildings and any of your models with **one material**. The game comes with a plain one, in
`bubble_city/world/materials/default_sheet/`: colour, glow, metallic and roughness, without a normal map. It is used unless you pick another, so nothing needs installing.
It is flat blocks of colour with a few even lines, with each kind of stuff where `sheet_layout.tres` has it, so models made for your own sheet get like colours here,
but none of its signs or details.
`bubble_city/tools/make_default_sheet.gd` draws it, all from numbers; change them there, or paint over the pictures.

**A sheet of your own**: put the files here, in the project; git ignores the folder, so they never go to GitHub:

| Folder | Files |
| --- | --- |
| `user_models/shared_sheet/` | the colour map, and the glow (emissive) map |
| `user_models/shared_sheet/mine/` | your own metallic and roughness maps |
| `user_models/shared_sheet/clean/` | the clean metallic, roughness and normal maps |

- The names don't matter as long as each has one of these words in it: `colour`, `color`, `albedo` or `diffuse`; `emissive` or `glow`; `metallic`; `roughness`; `normal`.
- Any size will do, and they needn't match. 4096 loads faster than 8K or 16K and looks the same, as 4096 is the most that is used.
- Then pick it in **Options, Picture, Building textures**. Yours is listed once it is installed, with your own maps and with the clean ones, beside the game's own
  sheet and off. With your sheet, the windows' glass always has the metal and roughness of your own maps, if they are there.
- If the files are gone again, the game's own sheet is used. Off is the plain look from before there were sheets.

**Your models**: name the material `Shared Sheet` in Blender, with the UVs on the sheet as usual. The game swaps it for the shared one, glow and all.
Other materials stay as they are, and so does this one when the sheets are off.

**Paint on your vehicles**: on a vehicle, the red and yellow panels take the vehicle's paint. Only the panel's own colour changes, as light or dark as it was, so
its gaps, rivets and vents keep theirs, and so does everything on other parts of the sheet: windows, tyres, lights, bare metal, signs. Lay the bodywork's UVs on a
red or yellow panel, and anything that should never change somewhere else. It is still the one material.

- **Traffic** (`traffic/...`) and **parked cars**: each car's own paint, as for the game's own.
- **Parts of the vehicle kit** (`kit/...`): the paint picked in the vehicle editor, or the traffic's.
- **The ones you ride or drive** (`player/...`): the sheet's own colours, unless you give the vehicle one in **Dic Vehicles** in `neon_vehicles/models/vehicle_paint.tres`. Repainting it at the
  start of a shift puts it in the faction's colour. There are no stripes on it.
- Everything else (street things, the person) keeps the sheet's colours.

Which areas take paint is **Dic Paint** in `sheet_layout.tres`: add, move or remove areas there (at most 16). **Flt Paint** is how strongly, 0 for off.

**The game's own vehicles**, on the ground and in the air, are painted from the sheet too: the red panels in each one's paint and stripes, the steel sheet for metal,
the tyres' tread, and the windows' glass. In `sheet_layout.tres`, under **The game's own vehicles**, you can pick other areas, their size on cars and on giant craft, and
how metallic they are. Lights, the rider, the pizza box and cloth stay as they were.

**What is where** on the sheet is in `bubble_city/world/materials/sheet_layout.tres` (click it, and see the Inspector): the areas that repeat, how many metres each covers,
which ones walls, roofs, trim, metal and struts get, where the glass is, and which glowing blocks light the windows. Places are in pixels of a 4096 picture.

## Exporting the game

`user_models/` is in a normal export. To keep your models out of a build, add `user_models/*` to **Filters to exclude files/folders
from project** in the export preset (Resources).

## Updating ModelOverride

`addons/model_override/` is an untouched copy, in its own code style. Replace the folder with the new one; make any change in its own repo.

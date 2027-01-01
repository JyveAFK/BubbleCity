# The vehicles: code map

Everything in `neon_vehicles/`. It may name itself and `neon_shared/`, never a city or a game.
Vehicles made in the editor are saved in `own_vehicles/`, at the top of the project they are made in.

## neon_vehicles/player/ (the vehicles and how they drive, M5)

- `rides.gd` (`Rides`): every vehicle by number (`Mode`, 0 is on foot) and what is the same for all players of it: names, camera, outline, weight, wheels, and which are cars, hovering or flying.
- `vehicle_options.gd` (`VehicleOptions`): the options the vehicles read (steering, crash damage).
- `car_controller.gd`: VehicleControllers' `CarController` (make any fix there too, but these are only here: `knock`, `nudge`, `_run_into_wall`, the steering through `SteerRamp`). `bicycle_controller.gd`: the same rolling ball, with `handling/bicycle.tres`'s values.
- `hoverbike_controller.gd`: the hoverbike, from VehicleControllers' `hoverbike.gd`, reworked for the city (floats over water, fits the drains; thruster or jump by `fltAllowThrust`, `_thrust`; `_stop_at_water`, `_run_into_walls`). `walk_controller.gd`: walking, jumping, stepping up kerbs and stairs at full speed (`_step_up`; `feet_drawn` is what the camera follows), swimming and climbing out of the water (`fltClimbReach`: how high).
- `microlight_controller.gd`: the microlight, from VehicleControllers' `glider_controller.gd` (its microlight only), reworked for the city: solid, bumps along walls (`_bump`), frees a jammed wing (`_free_wing`), lands and takes off anywhere. Where it comes to when called: `CityPlayer._microlight_spot`.
- `jetski_controller.gd`: the jetski, on water only. `jetski_wake.gd` (+ `wake.gdshader`, `wake.gdshaderinc`): its foam and spray.
- `steer_ramp.gd`: steering with keys: a tap is a little, holding builds up (`SteerRamp`); sticks go straight through. Every vehicle uses it; its numbers are in the handling files.
- `hits/`: how hard a hit is. `hit_feel.gd` (`HitFeel`): one Crashes option, two graphs (angle and speed) and what the hardest hit does; `forgiving.tres`, `normal.tres`, `tough.tres`. `hit_feels.gd` (+ `hit_feels.tres`): the list the options card shows. `vehicle_hit.gd`: the report of one hit (angle, speeds, hardness), passed along in signals. `wall_touch.gd`: which wall a vehicle is on, so a scrape is one hit.
- `vehicle_wear.gd`: damage, fuel and smoke of every vehicle: takes the hits (`hit_wall`, `knocked`; milder with a frame or ram bar), slows the vehicle and stalls it, burns fuel (`power`, `fill`, `mend`). `wear_settings.gd` (+ `wear_settings.tres`): the numbers.
- `handling/`: how each vehicle drives, one file each to edit in the Inspector (`car.tres`, `coupe.tres`, `wedge.tres`, `big_van.tres`, `off_roader.tres`, `bicycle.tres`, `motorbike.tres` (only for the vehicle editor's), `hearse.tres`, `tank.tres` (only lent), one for each of the 15 cyberpunk ones and the six rare ones in `player_vehicles.gd`, `hoverbike.tres`, `jetski.tres`, `microlight.tres`). They win over the numbers in the controllers. `vehicle_handling.gd`: copies a file's values onto a vehicle by name (`apply_to`); `car_handling.gd` (all cars and vans, and the bicycle), `hoverbike_handling.gd`, `jetski_handling.gd`, `microlight_handling.gd`: which values there are.
- `test/vehicle_test.tscn` (+ `vehicle_test.gd`, `test_grid.gdshader`): a small place to drive all of them without the city (circuit, cones, ramps, hill, street corners, lake). Run it with F6, or from the vehicle editor with its vehicle (`resTry`); it reads a handling or crash file again when you save it, and shows the angle, speed and result of the last hit.
- `player_vehicles.gd`: the 15 cyberpunk vehicles you can buy (the two nine metre trucks among them) and the hearse and the six rare ones, which have to be earned, a row each (`PlayerVehicles`): recipe, size, camera, tank, words, and `make_body`. Also yours from the vehicle editor that are for sale (`load_own`, `all`, `is_own`), numbered after `Rides.Mode`: loop with `Rides.vehicles()`. To add one, see its header.
- `player_models.gd`: placeholder person, bicycle, hoverbike, car, jetski and microlight, built in code (`make`), and vehicles from the vehicle kit with the parts that move (`from_recipe`; `striped` for the coupe, wedge and vans, `fit_stripes`; `painted` and `fit_paint` for one in a faction's paint). Yours instead: `neon_vehicles/models/own_models.gd`.

## neon_vehicles/kit/ (vehicles from shared parts)

- `vehicle_kit.gd`: puts a vehicle together (`mesh`, or `body` and `wheels` apart for yours) from a recipe: finds each part (yours or the kit's), the body's mounts (`mounts`, `spots`), mirrors the left side, joins it all into one mesh (or gives it piece by piece: `pieces`), measures it (`size`), counts its parts and adds up what they cost (`count_parts`, `cost`). Marks the traffic's wheels for `traffic.gdshader` to turn (`_note_wheel`).
- `vehicle_recipe.gd` with `kit_fitting.gd`: what a recipe says: body, wheels, parts, colours, which controller drives it (`Drive`, `handling`). How fast pizzas cool in it (`fltCooling`). `recipes/*.tres`: the seven striped cars and vans, the hearse, the 30 cyberpunk vehicles, a hoverbike, jetski, microlight, bicycle and motorbike to start from in the editor, and 29 flying craft (`Drive.FLYING`, with `intRole`). Also when it is from (`Era`) and where it drives (`Where`). Yours are saved in `vehicles/`; `bolForSale` puts one in the shop (`PlayerVehicles.load_own`).
- `editor/vehicle_editor.tscn` (+ `vehicle_editor.gd`): the vehicle editor, F6, not in the game: undo, saving, costs table, Drive (to `vehicle_test.tscn` and back). `editor_view.gd`: its 3D side (picking, dragging, arrows, camera). `editor_panel.gd`: its right-hand side. For flying craft: a role, "Safe to fly", Make one up. `part_pictures.gd`: the parts' little pictures. How to use it: [neon_vehicles/docs/VEHICLE_EDITOR.md](docs/VEHICLE_EDITOR.md).
- `kit_library.gd`: all parts (the kit's and yours) by group, which mount a part goes on, the saved vehicles, saving, and which of yours are in the traffic (`in_traffic`).
- `kit_costs.gd` (+ `kit_costs.tres`): what each part costs. The shop asks the total for the coupe, wedge and vans (`LoadoutSettings.price`).
- `kit_colours.gd`: a recipe's and a part's own colours put into the mesh (own paint: vertex colour with alpha 0, see `traffic.gdshader`), and colours in words.
- `kit_craft.gd`: the bodies that aren't cars: hoverbike, jetski, microlight, bicycle, motorbike, and their mounts.
- `kit_cyber.gd`: the 23 bodies with four wheels or more of the cyberpunk set, and their mounts, and the tank's; `kit_cyber_bikes.gd`: its seven bikes and jets.
- Flying craft (in the city they fly by `bubble_city/air/`): `flyer_maker.gd`: makes one up for a role from a number (`make`; what fits which hull: `DIC_FITS`). `flyer_check.gd`: says what is unsafe about one (`problems`: lift, balance, blades, overlaps, weapons). `kit_flyer.gd`: the 20 hulls and their mounts. `kit_flyer_parts.gd`: fans, rotors, thrusters, arms, fins, landing gear, weapons, markings and the rest.
- `kit_bodies.gd`: the seven striped car and van bodies and the hearse's as cross-sections, and where their mounts are. `kit_parts.gd`: the wheels, lamps, bumpers, racks, wings, engines, tanks, turret and the rest. A new part needs its name in `STR_PARTS` and a ModelSlot in `model_showroom.tscn`.

## neon_vehicles/models/ (your own models, ModelOverride)

- `vehicle_slots.tscn`: nothing but ModelSlots, which put the vehicles', traffic's and parts' ids in the Models dock.
- `own_models.gd`: gives the person, the vehicles (`player`), the traffic (`traffic`), the kit's parts (`mesh`) and the things on the streets (through `StreetThings.own_mesh`) your model if there is one, else the placeholder. Their ids; turning parts, a borrowed rider and headlight; joining any id's model into one mesh for a MultiMesh (`mesh`), with paint, stripes and lights by material name for the traffic.
- `addons/model_override/`: Jyve's ModelOverride, an untouched copy (own repo). How to use it here: [neon_shared/docs/OWN_MODELS.md](../neon_shared/docs/OWN_MODELS.md).
- `addons/land_surveys/`: at every export, has `bubble_city/tools/make_surveys.gd` make the first seed's land surveys and puts them in the exported game.

## Checks

- `neon_vehicles/tools/check_flyers.gd`: checks the flying craft: every hull and way to fly, 60 made up for each role, the ready-made ones, and that each kit part has a cost and a place in the Models dock. No window needed.

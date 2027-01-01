# BubbleCity code map

A one-page guide to where things are, so you can open two or three scripts instead of searching.
Status, repos and rules are in [handover.md](handover.md); the design is in [docs/DESIGN.md](docs/DESIGN.md).
**Keep this file current:** a PR that adds, moves, renames or repurposes a script updates it.

## The flow

Title (`game/title/title_scene.gd`) saves the choices, then loads `game/world.tscn` (`game/courier/pizza_world.gd`).
The world sets up `CityGen` with a `CityLayout`, then `CityStreamer` asks for each district cell near the camera.
On a worker thread: `CityLayout.make_cell` makes a `CityCellData` (plain data), then `CityBlockout`, `CityStreets` and `CityBuildings` fill `CityMeshBuilder` arrays from it.
On the main thread: `CityChunk` turns those arrays into meshes (and collision when the camera is near) and the streamer adds it to the scene.
`CityOrigin` shifts everything when the camera strays far (floating origin).
`PizzaWorld` extends the city's world (`game/world/city_world.gd`) with everything of the game.
`CityPlayer` (F) puts you on the street and carries the same camera behind you, so everything above keeps following the camera.

## Four parts that stay apart

Jyve, 2027-01-01: the city, the vehicles and the pizza game are to be projects of their own one day, so they are kept apart here already. **The city and the vehicles never name each other or the game; the game names both and joins them up.** `tools/check_layers.gd` checks it, by folder:

| Part | Folders in `game/` | May name |
| --- | --- | --- |
| The city | `city`, `terrain`, `world`, `traffic`, `air`, `camera`, `sound`, `decals`, `city_demo.tscn` | itself and shared |
| The vehicles | `kit`, `player`, `models` | themselves and shared |
| Shared | `shared` | only itself |
| The pizza game | everything else | everything |

What the city or the vehicles need from a game they ask for through something of their own, which does nothing until the game fills it in:

- `TrafficFleet.objNow` (which vehicles drive and park), `SkyFleet.objNow` (which craft fly), `WreckRules.resNow` (what wrecking does), `VehicleEditor.cbIsSold`: filled in by `GameLinks.join()` (`game/fleet/`), first thing in `GameSettings.setup()`.
- `StreetEvents` (news on the streets), `Rider` (you), `CityWorld` (the world): the game extends them as `CityNews`, `CityPlayer`, `PizzaWorld`.
- `CityOptions` and `VehicleOptions` hold the options each reads; `GameSettings` saves them all. `StartUp` runs the script named in the project settings as `game/start_up`, so a scene of the city's or the vehicles' own gets the options too.

## game/city/ (what the city is: pure data, no nodes)

- `city_gen.gd`: the one place the rest of the game asks about the city; holds the running layout, overrides, `ground_height(x, z)` (hills from `game/terrain/`, levelled for airports and shaped by golf courses; 0 on the title; `natural_height` is before levelling, for the highways and the airport search; a worker task can use its own copy of the terrain settings, `use_task_terrain()`).
- `city_layout.gd`: the generator (the biggest script). Voronoi districts, streets, blocks, lots, water, shores, bridges. Cell in, `CityCellData` out, deterministic from the seed.
- `city_cell_data.gd`: one cell's layout as plain arrays and constants. The contract between layout and meshing.
- `city_district_style.gd`: values for one district style (grid, block size, height profile); styles include Waterfront and Industrial area (picked in `city_layout.gd` `pick_style` / `_is_industrial`), and Suburb and Keys homes (only where a placed area or a district override asks for them).
- `city_homes.gd`: the houses of the Suburb and Keys homes styles: where each stands in its yard (`LotType.HOUSE` lot), its garage, driveway, entry, roof kind, pool and fence (`home`). `settle` turns a plot no house fits into a garden. Built by `world/city_homes_mesh.gd`.
- `city_people.gd`: one people's values (dwarves, elves, orcs...): which districts they lean to, and their walls, metal, trim and lights. Edited in `city_settings.tres`, "Peoples".
- `city_communities.gd`: who lives where: communities of a few blocks, and each building's people (`Lot.intPeople`; `assign`, at the end of `make_cell`), which one is the orc nightclub (`Lot.bolNightclub`), and which skyscraper is a dragon tower (`Lot.bolDragonTower`, `dragon_here`). Ask `CityGen.people_at(x, z)` for a spot, `block_people` for a block's community.
- `city_walled_blocks.gd`: the rare walled block of one people: which districts have one (`walled_here`) and its lots (`plan`, in `make_cell`: the ring of houses, the gatehouse, the tower, the courtyard; `Lot.intWalled` says which). `gate_in` finds its gate.
- `city_crossings.gd`: the rare buildings over the road of one people: bridges joining two or three blocks, and gate towers. Which districts have them (`bridged_here`, `gate_here`), where they stand and the lots at their sides (`plan`, in `make_cell`, after the walled block), and `near` for things that must keep clear.
- `city_options.gd` (`CityOptions`): the options the city reads (seed, map, time, weather, traffic...).
- `city_settings.gd` (+ `city_settings.tres`): seed, sub-seeds and city values.
- `city_geom.gd`: small 2D convex polygon helpers.
- `city_names.gd`: made-up street names.
- `city_addresses.gd`: every building's door, house number and street, its stable id, and which building is the pizza shop (M6). Made at the end of `make_cell`; ask `of_cell`, `find`, `pick`.
- `city_landmarks.gd`: landmark buildings (M6): the kinds by district style, which districts have one (`kinds_of`, from the ids alone, for map searches) and where they stand (`plan`, in `make_cell`).
- `city_landmark_areas.gd`: whole landmark districts (M6): which districts are one (`area_of`, `find_area`, from the ids alone), their street grid (`adjust`) and the parts in their blocks (`plan`, in `make_cell`).
- `city_garages.gd`: where garages stand and how their ground is split into pumps, shop and repair bay (`plan`, `pumps`, `bay`). Called near the end of `make_cell`; `city_addresses.gd` puts the pizza shop near it. `add_water_garages`: the ones for the jetski, on the piers `city_port.gd` made for them.
- `city_airports.gd`: airports, skyports and golf courses (M6): where they are from the seed, or by the spot a region preset gives (`site`, `near_cell`), the level ground (`level_ground`, asked by `CityGen.ground_height`), district styles by the runway, the road round the wall, and low buildings under the way in (`ceiling`).
- `city_graveyard.gd` (`CityGraveyard`): the Undead's graveyards, one of the whole landmark districts: which districts are one (`here`), walls, gates, paths, mausoleum, chapel and tombs (`fill`), their addresses, the main gate and the nearest ones (`near`, for missions); no drawing.
- `city_golf.gd` (`CityGolf`): what is where on one golf course, from its seed: holes, ponds, bunkers, cart paths, driving range, clubhouse, the shape of the ground and where trees stand. `of(site)` gives a course; no drawing.
- `land_survey.gd` (`LandSurvey`): keeps the airport search out of the way of the start: saves what was found for each city in `user://surveys/` (known by `key()`: the settings that matter, the scripts and Godot's version), reads the ones shipped with an export, and has the title search ahead (`prepare`, `take`). Also makes the city settings from the title's choices (`settings_now`).
- `city_country.gd`: outside the city (M6): service stations beside the highways and single-lane mountain roads to one lone place; finds their way (`lane_of_station`, `lane_of_village`), the villages near a spot (`villages_near`) and their names (`village_name`), and fills cells with no city (`plan`). `CityHighways._place_station` picks the spot on the highway.
- `city_finder.gd`: the nearest airport, skyport, golf course, beach, landmark, whole landmark district, service station, mountain road, village, orc nightclub, a people's community, dragon tower, walled block, bridged blocks, gate tower or gate in a giant wall to a spot, for the debug "Find nearest" (M6). Slow: worker thread only.
- `city_route.gd`: the way along the streets between two spots, over the districts it is given (M6).
- `city_long_way.gd` (`CityLongWay`): the way to and from the desert: streets to the ramps, along the highways, by the service stations and up the farm tracks. `CityWaypoint` uses it where `CityRoute` has no answer; also for the length of the desert's orders.
- `city_shore.gd`: traces a shore district's coast (used by layout).
- `city_port.gd`: piers, quays, cranes plan for the working waterfront, and the ones for water garages.
- `city_shore_ways.gd`: ways out of the water along the waterfront: boat ramps, stairs and beaches where the parapet opens (`plan`, near the end of `make_cell`; `kept_spans` tells `CityStreets` where the parapet stays). Stored in `CityCellData.arrWaysOut`.
- `city_beach.gd`: long beaches on the open sea's coast (Miami): which shore is beach (`amount`: open sea in front, and a slow roll along the coast), and a district's sand (`plan`, after `CityShore.build`; `CityCellData.pckSand`, `pckBeachShore`). `touches()` keeps piers and ways out off it. Drawn by `world/city_beach_mesh.gd`.
- `city_bus_stops.gd`: bus stops along the main roads: where (`plan`, at the end of `make_cell`; `CityCellData.arrBusStops`), the shelter, painted bay, bench and collision (`build`, `make_shelter`). Anything put on the pavement keeps clear with `near()`.
- `city_villages.gd`: villages and farms in the farmland and plains bands: where they are, their lanes, houses and yards.
- `city_desert.gd` (`CityDesert`): the desert: which lone farms are homesteads and what stands there, pizza doors out there (`homesteads_near`, `diners_near`), and the desert pizza parlor (`find_parlor`).
- `city_country_roads.gd` (`CityCountryRoads`, `CityCountry.objRoads`): the roads that join villages, service stations, wall openings and the city's edge, and the farm tracks (`ways_in`, `tracks_in`). Kept once found.
- `city_fields.gd` (`CityFields`, `CityCellData.objFields`): a farmland district's fields, what grows in each, the hedges and fences between them, and what room is taken. Drawn by `world/city_fields_mesh.gd`.
- `city_highways.gd`: the big loops, one object for the highways and one for the giant walls (`CityLayout.objHighways`, `objWalls`): regions (or a preset's own closer loops, `loop_region_at`), whole routes (curve, height, ramps, crossings), interchanges and their one-way links, steeper and winding round the sides in the mountains; where walls stand, their gates and corners, the extra-wide gates where highways go through (`arrPasses`, `_meet_highways`), and where downtown highways end at one (old saves only); `near()` gives what reaches a district, `road_below()` the lane under a spot (docs/DESIGN.md "Highways and walls").
- `city_highway_streets.gd`: fits a district's streets round the highways and giant walls: frontage roads, junctions where streets end, roads under the deck, ramp feet, side roads round a wall's end, cleared lots.
- `city_wall_gates.gd` (`CityWallGates`): sums for the giant walls' gates: each gate and whose it is (`plan`, in `make_cell`, `CityCellData.arrWallGates`), the spiral ramp up inside a tower (`Climb`), where towers break the walkway (`breaks`), the walkway's height (`top_at`, `top_below`), where guards stand (`door_posts`, `top_posts`) and the nearest gates (`near`).
- `city_sea_wall.gd`: the optional giant sea wall (walled cities): tells sea from lakes, the pieces of wall in a district, and the openings bridges and highways need.
- `city_sewer.gd`: the storm drains of one cell (M7): tunnels under every arterial, diagonal and street, trench entrances in low lots, where tunnel walls open into each other, `carve` (holes in the road sheet and slabs). Stored in `CityCellData.objSewer`; made at the end of `make_cell`. Also the roof's arch (`vault_y`), the manholes up to the street (`Manhole`, `_plan_manholes`, about every 100 m) and the cisterns under parks (`Cistern`, `_plan_cisterns`).
- `city_subway.gd`: the subway's data (M8): stations at district corners on a 2 km grid, loop lines on a 6 km grid with interchanges, smoothed paths, track depth, entrances, hall kinds, platform stairs (`accesses_of`, dogleg stairs at interchanges), hub size (`hub_radius`), and the extra rooms and corridors at interchanges (`plan_rooms`: a room at each line's stair heads, junction rooms for loop corridors), train timetable (`train_at`), street holes (`holes_for`); asked per district by the mesher (`stations_of`, `loops_near`, `entrance_shafts`).
- `region/`: `city_region.gd` says what land or water any spot is; `city_region_preset.gd` and `city_region_edge.gd` hold its band values (a preset can also carry placed areas, placed roads, an area highways keep out of, a closer highway network and where airports go, as `presets/miami.tres` does). `city_land_curve.gd` (`CityLandCurve`) is the land drawn as a line from the side, on a map of the player's own, and `city_drawn_land.gd` (`CityDrawnLand`) works out any spot of it and where on it the start goes; `city_region.gd` asks it instead of its bands. `city_terrain_type.gd`: the terrain type of land with no city (open country, farmland, plains, desert, foothills, mountains, water); ask `CityGen.terrain_at(x, z)` for a spot, `CityGen.cell_terrain(cell)` or `CityCellData.intTerrain` for a district.
- `overrides/`: value-only overrides (cell, block, water, and a rule-based provider). Applied through `CityGen`. A region preset can also hold `city_area_override.gd` (a stretch of city by shape: style, people, density, street angle) and `city_road_override.gd` (an avenue through set points that bridges any water; laid by `CityLayout._place_roads`).

## game/terrain/ (the ground, M4a)

- `city_terrain_settings.gd`: the height function: gentle hills (faded out towards water, cut back to the road grade limit), the region's mountains, and the pits, mounds, canyons and mesas.
- `city_landform.gd` (`CityLandform`): one pit, mound, canyon or mesa put on a map, as its region preset holds it. `city_landforms.gd` (`CityLandforms`, `CityRegion.objForms`): all of a map's as changes to the ground, and the scattered canyons and mesas.
- `editor/`: the terrain editor, behind "Edit terrain live" on Change map. `terrain_editor.tscn` and `.gd` (`TerrainEditor`; open it with `open`): the flying, "Show the city", saving, the way back. `terrain_panel.gd` (`TerrainPanel`): the column with the sliders. `shapes_panel.gd` (`ShapesPanel`): its second page, for pits, mounds, canyons and mesas. `land_marks.gd` (`LandMarks`): their names and rims over the land. `land_preview.gd` (`LandPreview`) and `land_preview.gdshader`: the bare land round the camera, with height lines and the main roads' lines, made again on a worker as a slider moves.
- `city_mountain_lakes.gd`: the occasional lakes and ponds in the mountains, each at its own height (not in `CityRegion.is_water`): where they are, their outline, and the ground dug for them. Ask `CityGen.mountain_lake_at(x, z)`.
- `city_forest.gd`: where trees may grow (M4b, used by `world/city_flora.gd` past the city): cover from moisture, height, tree line and slope, and the keep-roll limit; NoisyTerrain's rules.
- `noise_terrain_settings.gd`, `noise_terrain_cell_override.gd`: from NoisyTerrain, converted to the coding rules (`thread_copy()` is NoisyTerrain's per-thread copy).
- `own_maps.gd` (`OwnMaps`): the maps made in the terrain editor, one file each in `user://maps/`, numbered from 1001, and the one place that turns a map's number into its region preset (`preset`). `land_values.gd` (`LandValues`): the values those can change, with their sliders' ranges and words, the San Francisco starting point, and the placed pits, mounds, canyons and mesas as numbers. `map_layout.gd` (`MapLayout`): the values of a map made from scratch (what lies each way and how far off, or the lines the land is drawn with and how they run; city size, lakes, mountain height) and how they go into a region preset.
- `region_picture.gd`: the small map of a region and seed, or of a map not saved yet, made from `CityRegion` on a worker (the title's cards and the terrain editor).

## game/player/ (the vehicles and how they drive, M5)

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
- `player_models.gd`: placeholder person, bicycle, hoverbike, car, jetski and microlight, built in code (`make`), and vehicles from the vehicle kit with the parts that move (`from_recipe`; `striped` for the coupe, wedge and vans, `fit_stripes`; `painted` and `fit_paint` for one in a faction's paint). Yours instead: `game/models/own_models.gd`.

## game/courier/ (the pizza game: you, the deliveries, the factions)

- `pizza_world.gd` (`PizzaWorld`, + `game/world.tscn`): the game's world, which extends `CityWorld`: you, your pizza place, the news, deliveries, missions, garages, the screen, the start and end of a shift, saving.
- `city_player.gd`: the hub. F to the street (or the highway below the camera, or into open water, swimming) or back to flying, getting on and off, passing keys and pad to whoever is moving, chase camera (its slow drift back and V's lock: `_follow_heading`), bringing vehicles (`bring_vehicle`, `why_not`), being put on a road (teleport, water, stuck), holding bodies until the city below is solid, catching anyone who falls through the world (`_catch_fall`), taking a bike on the subway.
- `city_waypoint.gd`: where you are heading (a spot clicked on a map, or an address): the beam (`waypoint_beam.gdshader`), and the route and pin for the maps.
- `city_delivery.gd`: the deliveries: the orders waiting at the pizza place (`arrOffers`), the ones you carry (`arrOrders`; `doors()` for the maps), handing them over, your credits. G, only with `bolDebugTools` on the World node, hands you one near you. `delivery_order.gd`: one order (time left, pizza, saving it). `delivery_settings.gd` (+ `delivery_settings.tres`): distances, times, cooling, pay and tips, and the sums.
- `city_factions.gd`: the six factions, which peoples they are, their rivals and how well each likes you (`delivered_to`, with more for a fast one; `price_text`). `faction_settings.gd` (+ `faction_settings.tres`): what a delivery is worth, and prices and times by standing.
- `garage_service.gd`: being at a garage or service station: filling up, repairs, their price and time (`start_job`, `nearest`, `cheapest`), its signs and lights; also the landing pads for what flies (`CityAirports.pads`, `BlimpDeck`). `garage_settings.gd` (+ `garage_settings.tres`): the usual prices and times.
- `city_home.gd`: your pizza place (the shop nearest the start): finds it, its sign and bay, the shift's messages, and `break_ready` when you stop there after a shift.
- `shift_bases.gd` (`ShiftBases`): the pizza places a shift can start from: City Pizzas, Desert Pizzas (and a place kept for Sky Pizzas): names, words, which are open. `CityHome` has their doors (`use_base`), `ui/start_screen.gd` the choice, `CityDelivery._desert_order` the desert's orders.
- `wall_gates.gd` (`WallGates`): the working doors of the walls' gates near you, their signs, the guards, and what they make of you by your standing with their faction (`mood`). Its numbers are in `faction_settings.tres`.

## game/fleet/ (which vehicles the game puts in the city)

- `game_links.gd` (`GameLinks`): joins the city and the vehicles to this game (`join`).
- `pizza_traffic.gd` (`PizzaTraffic`, extends `TrafficFleet`): the cars on the roads and parked along them, from `TrafficModels`: what each is for, how common, whose stripes.
- `fleet_settings.gd` (+ `fleet_settings.tres`) with `band_cars.gd`: which vehicles drive in which of the traffic's bands, and your own ones and meshes.
- `pizza_sky.gd` (`PizzaSky`, extends `SkyFleet`) with `kit_sky_craft.gd`: the craft in the air, made with `FlyerMaker`.

## game/showroom/

- `model_showroom.tscn` (+ `model_showroom.gd`): look over all of them without the city (F6). Its ModelSlots put the ids in the Models dock.

## game/loadout/ (what you ride and carry with)

- `courier_kit.gd`: what you own (vehicles, boxes, upgrades, trinkets) and which factions' things are for sale to you, each vehicle's loadouts (box, engine, gadget), each striped vehicle's stripes, this shift's box, room, cooling and range (`owns`, `begin`, `room_on`, `cooling`, `is_too_full`, `reach`, buying, saving; `_renumbered`: yours from the vehicle editor by their files), and what a mission can still bring and whose colours it wears (`can_earn`, `earn`, `paint`, `unpaint`), and which colours you may repaint it in (`paints`, `paint_next`). The screen for it is `game/ui/start_screen.gd`.
- `loadout_settings.gd` (+ `loadout_settings.tres`): vehicle prices (-2: what its parts cost), how many units each has room for with a box (`room_on`; the numbers are the recipes' `intCarries`, the car's is here), the boxes (`pizza_box.gd`: how much room it adds, how fast they cool, price, whose it is), the upgrades (`vehicle_upgrade.gd`: whose, price, place, which vehicles, what it does), how many loadouts, how far bicycle orders are.
- `cargo_item.gd` (+ `items/*.tres`): a kind of thing to carry: the units it takes (a pizza is 1), how fragile it is, and how often, how many and for how much it is ordered. Another kind is another file there; the pizza place and the mission editor find it by themselves.
- `gadget_key.gd`: the gadget key (X): night sight (+ `night_sight.gdshader`) and the side step. What the other upgrades do is where it happens: `CityPlayer.fit_upgrades` (boost, grip, wing), `vehicle_wear.gd` (fuel, damage), `garage_service.gd` (fuel price), `game/news/` (flood, wind, checkpoints).

## game/trinkets/ (what you wear)

- `courier_trinkets.gd`: the trinkets you have earned, the two you wear and what they do (`standing_more`, `tip_times`, `pay_times`, `more_orders`, `check_times`, `opens_lockdown`); a suit's rain and crashes; saving.
- `trinket_settings.gd` (+ `trinket_settings.tres`): every trinket (`trinket.gd`) and how many at once. The missions that bring them: `game/missions/list/`.
- `trinket_looks.gd`: shows them on the placeholder person and riders, the flag on a car, and the factions' suits (`cloth`, also for the vehicles' liveries).

## game/missions/ (news and jobs, and their editor)

- `mission.gd`: everything about one mission: when, the job, damage, reward, words. Extends `game/news/news_kind.gd`, which is what it changes in the city.
- `list/`: every mission, one file each. `mission_library.gd`: finds, loads and saves them.
- `mission_runner.gd`: runs the jobs: which are open to you, finding the places on a worker, offering, fetching, lending, time, cargo damage, the reward. `PizzaWorld` has one for jobs with the news and one for jobs by phone, which also runs the missions for a whole shift: their parts, one after another (`resWhole`, `_plan_whole`, `_next_part`). `vehicle_damage_times()`, `caused_times()`: asked by `vehicle_wear.gd`, `city_traffic.gd` and `street_things.gd`. `is_wrecking()`: whether you flatten what you hit.
- `wreck_settings.gd` (+ `wreck_settings.tres`): what each wrecked thing adds to a damage bill, and which cars can be crushed.
- `mission_settings.gd` (+ `mission_settings.tres`): how often jobs come, and how long you have to answer.
- `mission_try.gd`: Try it: `PizzaWorld` starts straight into one mission, and saves nothing.
- `editor/mission_editor.tscn` (+ `mission_editor.gd`): the mission editor, F6, not in the game (docs/MISSION_EDITOR.md). `mission_fields.gd`: a line for each setting on the screen. `mission_form.gd`: the tabs made from those. `mission_checks.gd`: what can't work, and a mission in plain words.

## game/kit/ (vehicles from shared parts)

- `vehicle_kit.gd`: puts a vehicle together (`mesh`, or `body` and `wheels` apart for yours) from a recipe: finds each part (yours or the kit's), the body's mounts (`mounts`, `spots`), mirrors the left side, joins it all into one mesh (or gives it piece by piece: `pieces`), measures it (`size`), counts its parts and adds up what they cost (`count_parts`, `cost`). Marks the traffic's wheels for `traffic.gdshader` to turn (`_note_wheel`).
- `vehicle_recipe.gd` with `kit_fitting.gd`: what a recipe says: body, wheels, parts, colours, which controller drives it (`Drive`, `handling`). How fast pizzas cool in it (`fltCooling`). `recipes/*.tres`: the seven striped cars and vans, the hearse, the 30 cyberpunk vehicles, a hoverbike, jetski, microlight, bicycle and motorbike to start from in the editor, and 29 flying craft (`Drive.FLYING`, with `intRole`). Also when it is from (`Era`) and where it drives (`Where`). Yours are saved in `vehicles/`; `bolForSale` puts one in the shop (`PlayerVehicles.load_own`).
- `editor/vehicle_editor.tscn` (+ `vehicle_editor.gd`): the vehicle editor, F6, not in the game: undo, saving, costs table, Drive (to `vehicle_test.tscn` and back). `editor_view.gd`: its 3D side (picking, dragging, arrows, camera). `editor_panel.gd`: its right-hand side. For flying craft: a role, "Safe to fly", Make one up. `part_pictures.gd`: the parts' little pictures. How to use it: [docs/VEHICLE_EDITOR.md](docs/VEHICLE_EDITOR.md).
- `kit_library.gd`: all parts (the kit's and yours) by group, which mount a part goes on, the saved vehicles, saving, and which of yours are in the traffic (`in_traffic`).
- `kit_costs.gd` (+ `kit_costs.tres`): what each part costs. The shop asks the total for the coupe, wedge and vans (`LoadoutSettings.price`).
- `kit_colours.gd`: a recipe's and a part's own colours put into the mesh (own paint: vertex colour with alpha 0, see `traffic.gdshader`), and colours in words.
- `kit_craft.gd`: the bodies that aren't cars: hoverbike, jetski, microlight, bicycle, motorbike, and their mounts.
- `kit_cyber.gd`: the 23 bodies with four wheels or more of the cyberpunk set, and their mounts, and the tank's; `kit_cyber_bikes.gd`: its seven bikes and jets.
- Flying craft (in the city they fly by `game/air/`): `flyer_maker.gd`: makes one up for a role from a number (`make`; what fits which hull: `DIC_FITS`). `flyer_check.gd`: says what is unsafe about one (`problems`: lift, balance, blades, overlaps, weapons). `kit_flyer.gd`: the 20 hulls and their mounts. `kit_flyer_parts.gd`: fans, rotors, thrusters, arms, fins, landing gear, weapons, markings and the rest.
- `kit_bodies.gd`: the seven striped car and van bodies and the hearse's as cross-sections, and where their mounts are. `kit_parts.gd`: the wheels, lamps, bumpers, racks, wings, engines, tanks, turret and the rest. A new part needs its name in `STR_PARTS` and a ModelSlot in `model_showroom.tscn`.

## game/models/ (your own models, ModelOverride)

- `own_models.gd`: gives the person, the vehicles (`player`), the traffic (`traffic`), the kit's parts (`mesh`) and the things on the streets (through `StreetThings.own_mesh`) your model if there is one, else the placeholder. Their ids; turning parts, a borrowed rider and headlight; joining any id's model into one mesh for a MultiMesh (`mesh`), with paint, stripes and lights by material name for the traffic.
- `addons/model_override/`: Jyve's ModelOverride, an untouched copy (own repo). How to use it here: [docs/OWN_MODELS.md](docs/OWN_MODELS.md).
- `addons/land_surveys/`: at every export, has `tools/make_surveys.gd` make the first seed's land surveys and puts them in the exported game.

## game/world/ (turning the city into 3D)

- `city_world.gd` (`CityWorld`): the city as a place to be in: settings, sun and sky, streamer, origin, fly camera, rain, sound, trains, traffic, the overlay, the loading cover and teleport. What a game adds, it adds in the functions under "what a game adds". `game/city_demo.tscn` is the city by itself, with no game and no vehicles: run it with F6 and fly round.
- `loading_cover.gd`, with the turning `loading_pizza.gd`: the loading cover. `compass.gd`: the compass at the top right (N/E/S/W and a hand to world 0, 0). `teleport_popup.gd`: the teleport card (T).
- `city_web_looks.gd` (`CityWebLooks`): which of the city's shaders the web swaps for which.
- `web/*_web.gdshader`: those shaders. `building_web` (stone, metal, struts), `surface_web` (the city's plain surfaces, the far ground, flood water), `tree_web` (tree and impostor), `game/shared/effects_web.gdshader` (smoke, spray, foam, steam, fuel drops, marks, pasted posters). Desktop uses the separate ones; what both draw is in the `.gdshaderinc` next to those, so change the look there (trees: in both files).
- `city_loading.gd`: the start behind the loading cover: surveys the land for airports on a worker thread with the world held still, puts the flying craft together one a frame (`AirDraw.make_next`, `AirportDraw.make_next`), and tells the cover how far the survey, the trees, the craft and the first districts are. Saves the survey when it is done (`LandSurvey`).
- `city_streamer.gd`: streams cells in a ring round the camera on worker threads (near cells first, then ahead of the camera heading, then sides, then behind), moves far ones into a cache (out of the scene, kept for reuse; freed by distance and the `CitySettings.cache_limit_mb()` limit: fixed, or a share of the machine's RAM) and swaps them back in when wanted again. `begin_play()`: the cover has gone, so the frame rate comes first, and it goes on building at full speed while the game is paused.
- `city_pacer.gd`: holds `CitySettings.intTargetFps` (off, 30, 60): from the frame times it says how many cells may be made at once and how often finished ones are added (from NoisyTerrain); used by the streamer. Starts gently with play (`ease_in`), and does not hold back while paused (`rest`).
- `city_chunk.gd`: one cell's scene node: meshes, collision, debug borders, labels. The solid street things have a shape of their own; `clear_solid()` takes one out.
- `city_mesh_builder.gd`: mesh-array helper (polygons, prisms) used by all meshing scripts; lifts vertices onto the ground (and pads for buildings). On a map with steep streets (`bolFacets`, road limit over `FLT_STEEP`) it cuts everything along one shared grid of triangles, so nothing sinks into a hill. `instance()` hands a repeated object to the cell's `CityInstances` instead of baking it.
- `city_instances.gd`: a cell's repeated objects as one float buffer per kind (worker side). `city_instance_kinds.gd`: each kind's shared mesh, draw range and material (main side); `city_chunk.gd` makes one MultiMeshInstance3D per kind from them. Kinds: containers, highway lamps, broadleaf and pine trees, bushes, bus shelters. `OWN_IDS` lists the kinds that can be your own model.
- `trees/city_trees.gd`: trees as models up close and impostor cards far out (baked on the first start and saved in `user://`, baked again when their options or the trees change; raise `INT_BAKE_VERSION` when the baker or its shaders change; shared materials, the two MultiMeshInstance3D per tree kind per cell). `trees/tree_impostor*.gd` and shaders: the impostor baker from NoisyTerrain (`trees/impostor_mips.gdshader` makes the smaller copies seen far away, averaged as light); `trees/city_tree_*.gdshader*`: model, impostor and flat-card shaders. Options: `city_settings.gd`, "Trees".
- `city_flora.gd`: where the placeholder trees and bushes go (M4b): a mix per green area in the city, `CityForest`'s rules out past it.
- `city_fields_mesh.gd` (`CityFieldsMesh`): draws the fields: ground, hedges, fences, walls, maize, solar panels, greenhouses, power lines (`build`), the villages' lamps and name signs (`villages`), and field gates, bales, scarecrows, troughs, tractors, mailboxes (`furnish`, by `city_clutter.gd`). Trees from `tree_spots`, by `city_flora.gd`.
- `city_desert_mesh.gd` (`CityDesertMesh`): cacti, scrub, rocks, bones and tumbleweeds on a desert district's sand. Called by `street/city_clutter.gd`.
- `city_blockout.gd`: the base blockout (ground slabs, parks, debug), plus the shared mesh entry point.
- `city_plaza_mesh.gd` (`CityPlazaMesh`): plazas on a slope as level terraces with low walls, steps and ramps (`plan`, called by `city_blockout.gd`; kept in `Lot.arrTerraces`). Anything put on a plaza asks `level_at` for its height; `StreetPlot.is_free` keeps the rest off.
- `city_streets.gd`: roads, pavements, markings, signals, shore, bridges, collision triangles.
- `city_shore_ways_mesh.gd`: meshes the ramps, stairs and beaches of `city_shore_ways.gd`, and their lamps, with collision.
- `city_beach_mesh.gd`: the sand of `city_beach.gd` (surface "ground"), its collision, and the lamps along the footpath.
- `city_buildings.gd`: buildings (procedural prisms with windows), details, cables, piers, village surfaces.
- `city_kiosks.gd` (`CityKiosks`): what stands on the leftover corners where an avenue cuts a block (`LotType.KIOSK`), by size: ventilation plant, a news stand, barber or coffee shop, a row of shops, a restaurant, one police station a district. Only decides (`plan`, `CityCellData.arrKiosks`, while a district is meshed).
- `city_kiosk_mesh.gd` (`CityKioskMesh`): builds those: walls into "low", the rest into "details" (louvres, windows, awnings, signs in `SignFace` letters, roof plant). Their steam, the patrol car and the room in front are `CityClutter._kiosks`; their sounds `CitySoundSpots.gather`.
- `city_highway_mesh.gd`: meshes the highways in a district (decks, barriers, lines, lamps, pillars, ramps, interchange links) into the roads, markings, "highway" and collision surfaces.
- `city_wall_mesh.gd`: meshes the giant walls (sides, walkway, buttresses, towers, gates, extra-wide gates for highways) and the sea wall into the "highway" and collision surfaces; called by `city_highway_mesh.gd`.
- `city_wall_towers.gd` (`CityWallTowers`): the hollow towers of the walls: the one by a gate with its doorway, ramp and top (`climb`), and the open halls at corners and ends (`hall`). Called by `city_wall_mesh.gd`.
- `city_sewer_mesh.gd`: meshes the drains into the "sewer" surface (render layer 2, not lit by the Sun) and the trench entrances (walls, ramp, mouth, railings) into "low" and "details", with collision. Arched roofs that meet along diagonals where tunnels cross (`_vault`), domed chambers (`_hub`), manhole shafts (`_shaft`; the covers are `CityClutter._manholes`) and the cisterns (`_cistern`).
- `city_manholes.gd` (`CityManholes`): the manhole you stand at on foot, in the street or down in the drain, and the way through it. Asked by `CityPlayer.manhole_way`; `WalkController.climb_way` climbs. The view from inside the shaft is `CityPlayer._follow_ladder`.
- `city_cisterns.gd` (`CityCisterns`): the water in the cisterns while a flash flood is on (`NewsFlood`): the ones under the flooded district fill and later empty; `surface` for swimming, the hoverbike and the jetski. Nothing without a flood.
- `city_subway_mesh.gd`: meshes the subway into the "subway" surface (render layer 2) and collision: tunnels, platform halls, concourse hub and extra interchange rooms with their corridors, stairs (with sealed doorway portals), entrance buildings.
- `city_trains.gd`: moving subway trains near the camera (built from `CitySubway.train_at`) and riding them (R key, `FlyCamera.bolFrozen`).
- `city_people_mesh.gd`: buildings in their people's own shape (dwarves, orcs, goblins, the orc nightclub), one function a people, and the parts they are made from (tiers, wedges, fins, tusks); asked first by `CityBuildings.building`.
- `city_people_mesh_elves.gd`: the same for the elves, high elves, dark elves and the undead (called by `city_people_mesh.gd`, whose parts it uses).
- `city_people_mesh_others.gd`: the same for trolls, gnomes, mindflayers, the Dark order and the otherworlders, and the corporate tower with the dragon's door (uses the parts of both files above).
- `city_walled_mesh.gd`: the houses and gatehouse of a walled block, by people (from the parts of the three files above), and the lamps in its courtyard. Asked before `city_people_mesh.gd`; the tower inside is an ordinary building of the people's. Its gatehouse (`_gatehouse`) is also the foot of a gate tower.
- `city_crossing_mesh.gd`: the bridges and gate towers over roads, by people, from the walled block's gatehouse and arches and the people's own buildings. Called by `city_blockout.gd` after the lots.
- `city_landmark_mesh.gd`: builds the 15 landmark buildings, one function each, in a frame facing the street (M6).
- `city_landmark_area_mesh.gd`: builds the parts of the whole landmark districts (timber houses, slum towers, fairground rides, container homes, refinery plant), one function each (M6).
- `city_homes_mesh.gd`: builds the houses in yards (`game/city/city_homes.gd`): the suburb's single-storey ones with a garage, the Keys homes on stilts; yard, driveway, fence and collision too. Called by `city_blockout.gd`. Their trees are `CityFlora._yard`, the cars at home `CityClutter._drives`.
- `city_garage_mesh.gd`: builds the garages: canopy, pumps, tall sign, shop and the open repair bay. Called by `city_blockout.gd`. Water garages too, pier and all (`_build_on_water`).
- `city_graveyard_mesh.gd` (`CityGraveyardMesh`): builds a graveyard's wall, gates, tombs, chapel and mausoleum (called by `city_landmark_area_mesh.gd`), its bare trees (`trees`, by `city_flora.gd`) and its headstones, railings, lanterns and mist (`furnish`, by `city_clutter.gd`).
- `city_golf_mesh.gd` (`CityGolfMesh`): builds each district's part of a golf course: ground, ponds, paths, hedge and pavement, clubhouse with carts, driving range, flags, lit tee signs, trees; also the cars on its forecourt.
- `city_airport_mesh.gd`: builds each district's part of an airport or skyport (M6): runway, taxiways, wall and gates, terminal, hangars, control tower, landing pads, lights.
- `city_placeholders.gd`: box-built placeholder models (farm buildings, cranes, containers, the highways' service station, radio mast, observatory); village-only buildings carry ModelOverride ids.
- `city_far_ground.gd` (+ `far_ground.gdshader`, `far_ground.gdshaderinc`): the coarse ground (hills, mountains, water) past the built ring.
- `city_origin.gd`: floating origin. `city_ground.gd`: the flat ground plane. `city_night.gd`: the looks (sky, sun, haze, windows, neon) by time of night, and the dawn between them.
- `night_clock.gd`: runs the night in the world, its shifts (`shift_ended`, waiting, `next_shift()`), and says when it is over (`night_over`, for the delivery game). `night_settings.gd` (+ `night_settings.tres`): how many shifts, how long they and the dawn last, and when it is night on machine time; also read by the title.
- `city_weather.gd`: the night's weather: what falls and when, how hard it rains now, how far the puddles have grown (`rain()`, `wet()` for the game). `weather_settings.gd` (+ `weather_settings.tres`): how likely each kind is, how long and how hard it rains, the puddles.
- `city_rain.gd` (+ `rain.gdshader`): the rain round the camera, and the map of what is under cover (rays down onto the city's collision), which the road's rings read too.
- `city_sign_lights.gd`: the glow of nearby signs on the road, a few lamps handed round. `city_glows.gd`: where a cell's signs are, gathered while meshing (`CityCellData.pckGlows`).
- `materials/shared_sheet.gd` (`SharedSheet`): one material for all buildings and your own models, from the texture sheet picked in Options, the game's own (`default_sheet/`) or yours if it is installed: cuts the repeating areas into layers, joins the maps, swaps materials named "Shared Sheet", paints vehicles on it (`let_paint`, `paint`, `wear`). `sheet_layout.gd` (+ `sheet_layout.tres`), `sheet_area.gd`: what is where on the sheet, which part of a building gets it, and which areas take a vehicle's paint.
- Shaders: `building_stone.gdshader`, `building_metal.gdshader`, `building_struts.gdshader` (the buildings' three materials; textures go in `materials/building_*.tres`) sharing `building.gdshaderinc` (and `building_sheet.gdshader`, all three and your own models in one, for `materials/shared_sheet.gd`) (windows, the peoples' trim, tints and glow); `road.gdshader`, `blockout.gdshader` (its code: `blockout.gdshaderinc`), `ground_grid.gdshader`; `night_sky.gdshader` (the sky, the sun and the big moon; its face is `materials/moon.png`), used by `night_environment.tres`.

## game/world/street/ (what stands on the streets and hangs on the walls)

- `city_stains.gd` (`CityStains`): oil, tar, cracks, old skid marks, gum and burnt patches on the ground (`build`), and rows of pasted posters (`paste`).
- `street_kinds.gd`: every kind of thing: its name, how far off it is drawn, what is solid about it, what a vehicle knocks over, and its id for your own model (`street/...`). How to add one is at its top.
- `city_clutter.gd`: where things go in a district, on a worker (`build`, from `city_blockout.gd`): the kerb, gaps and alleys, walls, parked cars, roadworks, steam, benches. `ARR_SHARES`: how much of each a district style gets.
- `city_road_signs.gd`: which sign each approach to a junction gets, from what can really be driven there (`ways_on`), and signs along the road.
- `street_plot.gd`: one district while those two fill it: what must stay clear (`is_free`), and putting things down (`put`). Stored in `CityCellData.dicStreet`, by 40 m square.
- `street_things.gd`: draws the ones near the camera (one MultiMesh per kind, refilled as you move), and lets vehicles knock the loose ones over. In a mission that wrecks things it also crushes parked cars and tears off solid things (`wrecked`).
- `street_models.gd`: the placeholders. `sign_face.gd`: flat shapes, arrows and letters for signs. `steam.gdshader` (+ `steam.gdshaderinc`): the steam, and the graveyards' mist (`DIC_MIST`).
- `street_settings.gd` (+ `street_settings.tres`): how much of everything, how far it is drawn, on phones too, and the knocking over.

## game/news/ (news events)

- `city_news.gd`: the news itself: plans the night's events, announces, starts and ends them (`announced`, `started`, `ended`), and answers what they do to traffic, orders and fuel (`traffic_times`, `more_orders`, `critic`, `is_dry`...). `start_now(kind)` by hand.
- `news_settings.gd` (+ `news_settings.tres`): how many a night, and the numbers a few kinds need. The kinds are missions (`game/missions/list/`); `news_kind.gd`: their hours, words and effects.
- `news_event.gd`: one event of tonight. `news_place.gd`: finds where it is, on a worker (`find`): areas, jammed roads, bridges, checkpoints, lockdowns, a race's route.
- `news_barriers.gd`: the barriers, boards, police cars, armoured trucks and arms, and letting you through a checkpoint; the police pass and the lanyard.
- `news_blackout.gd`: takes the power from a district (`CityChunk.set_dark`; `game/world/power.gdshaderinc` in the shaders). `news_flood.gd` (drawn with `game/world/flood.gdshader`): the water over the streets, `surface()` for who is in it. `news_wind.gd`: high winds on the microlight, the rain and the sound.
- `news_dust.gd` (`NewsDust`): a dust storm in the desert: sand, wind, and how thick the fog gets (World asks). `sand_mound.gd` (`SandMound`): what moves under the sand. The desert's news is `NewsKind.bolDesert`, planned each shift by `CityNews._plan_desert`.
- `news_map_marks.gd`: draws all of it on the maps.
- In `game/ui/`: `news_banner.gd` (the banner), `news_label.gd` (the line under the clock), `phone/phone_news_app.gd` (the News app).

## game/air/ (the craft in the air)

- `sky_fleet.gd` (`SkyFleet`) and `sky_craft.gd` (`SkyCraft`): the craft there are to fly, and one of them (mesh, size, blades, lamps). Empty here, and then nothing flies; the game's is `PizzaSky`.
- `air_traffic.gd`: the hub: how many of each kind there are round you, which roof each starts from, giving out flights, waiting while you stand on a pad, jumps and origin shifts.
- `air_settings.gd` (+ `air_settings.tres`): how far out, and the kinds (`air_kind.gd`): role, how many, speed, heights, trips, waits.
- `air_plan.gd`: plans one flight on a worker: a way round the towers, rounded corners, heights, speeds, clear of the other flights; where police and security hover (`_pick_place`), a limo's escorts (`_escorts`). `air_flight.gd`: the finished flight, where a craft is at a moment. `air_craft.gd`: one craft's state.
- `sky_tops.gd`: how high things are in each 10 m square of a district, gathered at the end of `CityBlockout.build`. `sky_map.gd`: those joined into one map round you, with the pads.
- `roof_pads.gd`: which flat roofs get a landing pad, and its model; called by `_roof` in `city_buildings.gd`, kept in `CityCellData.arrRoofPads`.
- `air_draw.gd`: draws them (a MultiMesh per design), their lamps, the couriers' trails, an ambulance's opening hatch, and solid bodies for the nearest.
- `air_search.gd` (+ `searchlight.gdshader`, the beam; `searchlight_lit.gdshader`, what is in it): police and private security's searchlights: where each points, how far it gets, lighting up what is in the beam, real lights with shadows for the nearest.
- `far_look.gd`: how very large craft are seen from kilometres off, through the haze (`shdFar`, the cars' shader with `FAR_LOOK`). `air_giant.gd`: a very large craft the everyday flights keep clear of (`AirTraffic.arrGiants`).

`game/air/blimps/` (cargo blimps, docking spires, flying cranes, massive blimps):

- `blimps.gd`: the hub: the map and plans on workers, docking and undocking, the massive blimps and their hoists over a quay, drawing, solid bodies, origin shifts. `blimp.gd`: one cargo blimp's state.
- `blimp_deck.gd` (`BlimpDeck`): being on top of a massive blimp: carries you and what you ride or park along with it (`carry` on the walker, hoverbike and microlight), its door for deliveries (`doors`, `is_at_door`), its fuel pad (`pad_at`), falling off (`fell`).
- `blimp_settings.gd` (+ `blimp_settings.tres`): the numbers: how many, speeds, how long docked, how large (`fltMassive`) and how rare a massive one is.
- `blimp_plan.gd`: plans a cargo blimp's flight on a worker: mast to mast or drifting by, clear of buildings and of the strips airliners use (`is_in_strip`). `massive_plan.gd`: a massive blimp's way along the highways' curves, its height and the port it pauses over.
- `docking_spires.gd`: the masts on a few corporate towers (called by `_roof` in `city_buildings.gd`) and beside each airport's runway (`at_airport`, called by `city_airport_mesh.gd`), kept in `CityCellData.arrDocks`.
- `sky_cranes.gd`: the flying cranes: where they work (`CityCellData.pckStacks`), their round, the rope and the container. `sky_crane.gd`: one crane's state.
- `blimp_models.gd`: the meshes: cargo blimp (the kit's own), skycrane, rope, spreader, container, trolley, massive blimp.

### game/air/airports/ (planes and giant cargo ships)

- `airport_traffic.gd`: the hub, a node of its own beside `AirTraffic`: which airports near you are busy, who stands where, who comes and goes, ships passing overhead, planes that roll waiting for you.
- `airport_settings.gd` (+ `airport_settings.tres`): how many, how long they stay, speeds and heights.
- `airport_lines.gd`: once for each airport, on a worker: how high the city stands under the runway's line, so how steeply to come and go, and which way round the runway is used.
- `airport_plan.gd`: plans one move on a worker: from far off to a stand, hangar or the ship's place, or out again, or a ship on to another airport; when to start so that nobody meets. `airport_craft.gd`: one craft's state.
- `airport_draw.gd`: draws them with `FarLook` (seen for kilometres), their lamps, what is solid of them, and the loaders that carry containers between a ship and its hangar.

## game/traffic/ (the other cars, M10)

- `traffic_fleet.gd` (`TrafficFleet`): which vehicles there are to drive and park, and what each is for (`Role`). Empty here, and then the roads are too; the game's is `PizzaTraffic`.
- `street_events.gd` (`StreetEvents`): what goes on in the streets that the traffic and the trains ask about. Nothing here; the game's is `CityNews`. `street_area.gd` (`StreetArea`): one place where something is on.
- `road_state.gd` (`RoadState`): which roads are closed or jammed just now, safe to read from workers (`current()`); `CityRoute` and `TrafficGraph` ask it. `road_closure.gd` (`RoadClosure`): one closed stretch, row of barriers or checkpoint (`Kind`).
- `wreck_rules.gd` (`WreckRules`): what running into cars and street things does. They are only knocked about here; the game's is `WreckSettings`.
- `city_traffic.gd`: the traffic itself: how many cars and which bands are out by the hour, putting them on the road out of sight and taking them off, keeping count of you (`objYou`), what happens when you and one of them hit each other (`_check_hit`, `_hit`, `_nudge`, `_knock_both`; each vehicle's `nudge()` or `knock()` moves it), and the lights' clock.
- `traffic_graph.gd`: the roads near you as one-way edges with lanes and heights, and junctions, made on a worker from the loaded districts (via `CityRoute`, with the villages' lanes) and the highways. `turn()` is the way through a junction.
- `traffic_driver.gd`: what a driver decides: where to go, lanes, speed, keeping back, lights and giving way, overtaking, weaving and twitching, bus stops, waiting at a wall's gate (`_for_gate`), and keeping buses and big trucks to wide roads. `traffic_car.gd`: one car's state, and moving it, with a big truck's trailer behind (`_pull`).
- `traffic_jam.gd`: main roads that stand solid (a news event): fills them, creeps, lets the front ones go.
- Which kinds come out: `TrafficModels` (`game/models/traffic_models.gd`) `is_wanted` (the era option), `pick_common`, `pick_highway_truck` and `where_of`; highway-only ones: `bolHighwayOnly` in `traffic_car.gd`, kept there by `_choose` in `traffic_driver.gd`.
- `traffic_draw.gd`: draws them (a MultiMesh per kind, `traffic.gdshader`, `traffic_pool.gdshader`), real headlights and solid bodies for the nearest. `game/models/traffic_models.gd`: what kinds there are (`count`, `size_of`, `common_of`, `weight_of`...) and the placeholder models; the kinds from COUPE on are recipes of the vehicle kit (`recipe`).
- `traffic_settings.gd` (+ `traffic_settings.tres`): how much traffic through the night, speeds, the bands (`traffic_band.gd`).
- `traffic_lights.gd`: when each light is green, from one clock; the lamps' shader and the drivers do the same sums.

## game/decals/ (marks on the ground and posters on walls)

- `mark_tiles.gd` (`MarkTiles`): what is where on the two sheets (`marks.png`, `posters.png`, drawn by `tools/decals/make_decals.py`), and the meshes and materials. Flat pieces, not Godot's Decal nodes; why is at its top. `mark.gdshader`, `poster.gdshader` (desktop; the web uses `effects_web`), `mark.gdshaderinc` (both).
- `skid_marks.gd` (`SkidMarks`): what your tyres leave. `scorch_marks.gd` (`ScorchMarks`): what a wrecked car burns into the ground. Both belong to `GameJuice`.
- Where the city's own stains and posters go: `game/world/street/city_stains.gd`.

## game/juice/ (effects and feel)

- `game_juice.gd`: the hub. Watches the signals of the others (`VehicleWear.bumped`, `CityTraffic.you_hit`, `StreetThings.knocked_over`, `CityDelivery.delivered`) and sets off what follows; they know nothing of it.
- `juice_settings.gd` (+ `juice_settings.tres`): every number: hits, shake, widening, spray, steam, near misses, the delivery card, sounds.
- `juice_bursts.gd`: particles that go off once at a spot (`play`): sparks, bits, splash, confetti, fireworks, flash. Also makes the steam and the wheel spray (`make_steam`, `make_wheel_spray`). All made at the start, for `city_warmup.gd`.
- `ride_trail.gd`: carries the steam and the spray along with you. `view_feel.gd`: the shaking and the widening view.
- `wreck_fires.gd`: a few fires for the last cars you crushed.
- `garage_show.gd`: fuel drops from pump to tank, spanners and sparks round a repair, and its flash. `near_miss.gd`: the whoosh of a car you just miss.
- `delivery_fuss.gd`: the card on the screen when you deliver: words, coins, credits counting up.

## game/sound/ (what the city sounds like, M9)

- `city_sound.gd`: the background: rain, city hum, a loop for each kind of area, wind, water, crickets, dawn birds, drains, subway, faded into each other by where the camera is. Makes the "City" and "Rain" buses (into "Effects").
- `city_sound_spots.gd`: close up, only the nearest few: neon, steam, nightclubs, shop doors, far-off sirens. `gather()` finds a cell's places while meshing (`CityCellData.pckSounds`); the neon uses `pckGlows`.
- `sound_settings.gd` (+ `sound_settings.tres`): every sound, how loud it is, how far it carries, how many play, how often.
- `beds/`, `close/`: the placeholder sounds, made by `tools/sounds/`.

## game/shared/ (what the city and the vehicles both use)

- `rider.gd` (`Rider`): whoever is out in the city, as the city and the vehicles know them: where, on what, how fast, and what can be done to them. By itself nobody; `CityPlayer` extends it.
- `start_up.gd` (`StartUp`): runs the game's set-up before a scene of the city's or the vehicles' own.
- `view_options.gd` (`ViewOptions`): the options about the picture, steering prompts and touch; `CityOptions` and `GameSettings` add theirs.
- `city_controls.gd`: input actions. `ui.gd` (`Ui`): the shared look of the screens. `confirm_popup.gd`: "are you sure?".
- `shapes.gd` (`Shapes`), `own_meshes.gd` (`OwnMeshes`), `sheet_paint.gd` (`SheetPaint`), `board_sign.gd` (`BoardSign`): small helpers for meshes, your own models, the material sheet and lit signs.
- `car_look.gd` (`CarLook`) with `traffic.gdshader`, `traffic_pool.gdshader`: how a car is painted and lit, in the traffic and yours.
- `car_stripes.gd` (+ `car_stripes.gdshaderinc`): the factions' stripes on cars and vans: names, colours, and shapes. Who gets which by district: `PizzaTraffic.pick_stripes`.
- `sheet_vehicles.gd` (`SheetVehicles`): paints the game's own vehicles from the sheet, on the ground and in the air: the cars' shader with the sheet in it, its values, parked cars, and the ones you ride that are made of boxes.
- `copies_hider.gd` (`CopiesHider`): hides the MultiMeshes of vehicles and craft with none out, which would cost draw calls all the same (traffic, air, airports, blimps, sky cranes).
- `flyer_roles.gd` (`FlyerRoles`): what each flying craft is for (taxi, police, blimp...), where it flies, its hulls, whether it may show weapons.
- `hits/vehicle_hit.gd` (`VehicleHit`): one hit: how fast, how hard, where.
- `quality_settings.gd` with `light_quality.tres`: the lighter picture for web and phones (ring, fog, memory, lights). `ViewOptions.is_light()` says when it is used.
- `web_looks.gd` (`WebLooks`): on the web and phones only, keeps the number of shaders down: swaps ours for ones that do several jobs (`dicSwaps`; each part adds its own with `add_swaps`: `CityWebLooks` for the city, `JetskiWake` for the wake), turns particle and plain materials into the effects one, keeps one mix of lights, and leaves out the shaders Godot 4.8 prepares but never uses.
- `colour.gdshaderinc`: makes the shaders' colours come out the same in the web's renderer (Compatibility) as on desktop. Every shader of ours that sets ALBEDO or EMISSION from a linear colour goes through it.

## Everything else

- `game/title/title_scene.gd`, `game/ui/`: title, options, pause, the "too bright" screen (`ui/too_bright_screen.gd`: machine time by day); `ui/direction_arrow.gd`: a small arrow with its letters for a list, one of eight directions, turning with the view like the compass (the phone's orders). `ui/city_map_view.gd`: the minimap, the full map (M5) and the phone's map (`open_on`), with street names, pizza shops, landmarks, airports, service stations, the doors of the orders you carry and your waypoint (M6; click to set it); `ui/city_map_cell.gd`: one district drawn on it. The title also starts the land survey of the city picked in its menu (`_survey_ahead`).
- `game/ui/title_menu.gd`: the title's cards: Continue (or Play), the city played last in a few words. `ui/saves_menu.gd` (`SavesMenu`): Your saves: pick a map, see every save on it, carry on with, name or delete one. `ui/new_game_menu.gd`: New game (night shifts or exploring, weather, loops, subway, sewers). `ui/maps_menu.gd`: Change map (region and seed, your own maps, "Edit terrain live", "New map", "Edit layout"; the names come from `CityRegionPreset.STR_PRESET_NAMES` and `OwnMaps`). `ui/new_map_menu.gd` (`NewMapMenu`): the card that makes a map from scratch, or changes the layout of one; `ui/land_line_edit.gd` (`LandLineEdit`) is the line on it that you draw the land with.
- `game/ui/options_menu.gd` (`OptionsMenu`): the options card, one function for each tab (Sound, Picture, Driving, Controls, Testing). `ui/tabbed_card.gd` (`TabbedCard`): the card under it, with the tabs and Back always in view; made to be copied to other games, see `docs/OPTIONS_SCREEN.md`.
- `game/ui/dials.gd`: the dials for speed, fuel and height, and the damage plate.
- `game/ui/start_screen.gd`: the start of a shift: pick a vehicle and a loadout, configure and buy, put on trinkets, change the stripes or repaint one from a mission (shown by `ui/stripes_preview.gd`, + `stripes_preview.gdshader`); opened by `PizzaWorld` (`_open_start`, `_start_shift`), and `CityPlayer.start_shift` puts you at the pizza place.
- `game/ui/break_screen.gd`: the break between shifts. `ui/shift_label.gd`: the time and what is left of the shift, under the compass. `ui/orders_label.gd`: the orders you carry, under that.
- `game/ui/touch_controls.gd`: the stick and buttons on a touch screen, for flying, walking and each vehicle; they press the same input actions as the keys. Their names in prompts: `GameSettings.prompt_text`.
- `game/world/live_quality.gd` (`LiveQuality`): with the light picture on Automatic, holds 60 frames a second by lowering the 3D resolution, traffic, rain and small details, and raising them again; on computers with room, above the light picture. The world adds it; the values are in `light_quality.tres`.
- `game/world/load_timings.gd`: prints how long each loading step took, and on the web and phones the long frames in play, as lines starting with `[Timing]` (the browser's developer console).
- `game/world/city_warmup.gd`: on the web and phones, draws every material once behind the loading cover, so no shader is prepared in play. A material that is not in the world's nodes at the start must be added there.
- `game/settings/saved_game.gd`: the saved games, one for each city (map and seed) in `user://saves/` (written at the break, carried on from the title). `list` gives them all, `night` one, `rename` and `delete` change one; moves an older version's `user://night.cfg` in.
- `game/ui/phone/`: the phone (Tab), with the game running on behind it. `city_phone.gd`: raising it, its row of apps, the pad, the shared look. `phone_app.gd`: what an app is. `phone_orders_app.gd` (taking orders, answering a mission's job on a `phone_errand_card.gd`, the ones you carry, and the arrows with the rough way to each), `phone_map_app.gd`, `phone_vehicles_app.gd` (bringing vehicles, their fuel and damage, paying at a garage, the way to one), `phone_factions_app.gd` (the bar graph of your standing), `phone_trinkets_app.gd` (what you have earned and wear; changing it at the pizza place).
- `game/settings/game_settings.gd`: saved options (view, volumes, fly camera, time of night), on top of `ViewOptions` and `CityOptions`.
- `game/camera/fly_camera.gd`: the free-fly camera (U: underground mode, no ground floor; `CityWorld` adds a lamp below the ground).
- `tools/sounds/make_sounds.py`: makes the placeholder sounds from nothing; `stretch.gd` is its step inside JyveStretch, for the industrial, corporate and nightclub ones.
- `tools/city_map.gd`: draws a top-down PNG of any area from the same layout, no GPU (see DESIGN.md section 11); `--peoples` colours buildings by who lives there.
- `tools/make_default_sheet.gd`: draws the game's own texture sheet (`game/world/materials/default_sheet/`) from numbers.
- `tools/decals/make_decals.py`: draws the stains, skid marks and posters (`game/decals/`).
- `tools/make_surveys.gd`: makes the land surveys that go with an export, one for every map, in `.godot/surveys/`.
- `tools/check_warnings.gd`: lists every warning and error Godot has about the scripts outside `addons/`, as the editor's Debugger panel does. Run before every PR (CLAUDE.md); about 10 seconds, no window needed.
- `tools/check_layers.gd`: checks that the city and the vehicles name neither each other nor the game. Run before every PR (CLAUDE.md); a second or two, no window needed.
- `tools/check_flyers.gd`: checks the flying craft: every hull and way to fly, 60 made up for each role, the ready-made ones, and that each kit part has a cost and a place in the Models dock. No window needed.
- `tools/check_highways.gd`: builds the real districts near a spot and drives a car's shape along every highway link, ramp, frontage road and street mouth, listing anything in the way. `--routes=1`: a whole highway end to end. `--walls`: giant walls too: highways through extra-wide gates, gates, corners, the ramps up and the ride along the top. `--no-highways`, `--old-walls` (a city saved before the two were set apart). `--country=N`: country roads and farm tracks too. `--hills=height,size,grade`: on hillier ground than the map's own.
- `tools/check_country_roads.gd`: counts which villages and farms are joined by road to a service station, wall opening or the city, and the time it takes. `--walls`, `--no-highways`.

## Where to start for common jobs

- Change what is generated (streets, lots, water, bands): `city_layout.gd`, `city_cell_data.gd`, then the matching `region/` or `city_*.gd` helper.
- Change how it looks: `city_streets.gd` / `city_buildings.gd` and the shaders.
- Change a people's look or where they live: `city_people.gd` (built-in values) or `city_settings.tres`, "Peoples". What the slots do on a wall: `building.gdshaderinc` (tables from `CityChunk.set_peoples`).
- Change or add a mission, news event or phone request: the mission editor, `game/missions/editor/mission_editor.tscn`. A new setting for them: docs/MISSION_EDITOR.md, "Adding a setting".
- Change what wrecked things cost, or how heavy a car can be crushed: `game/missions/wreck_settings.tres`.
- Change how much a vehicle carries: "Carries" in the vehicle editor. Add a larger item: `game/loadout/items/`.
- Change or add an upgrade: `game/loadout/loadout_settings.tres`. A trinket: `game/trinkets/trinket_settings.tres`. How often jobs come by phone: `game/missions/mission_settings.tres`.
- Change what the coupe, wedge or vans cost: the parts' costs, in the vehicle editor. The car's price, boxes or how far bicycle orders go, or add a box: `game/loadout/loadout_settings.tres`.
- Clock faces on buildings: `_clock` in `city_people_mesh_others.gd` (rim and dial), `clock_hand` in `building.gdshaderinc` (the hands), `_update_clocks` in `world.gd` (the time).
- Change the night's length, the shifts, the dawn's or machine time's hours: `game/world/night_settings.tres`. The dawn's colours: `DIC_TIME_ARRAY` and `ARR_DAWN_KEYS` in `city_night.gd`. Which street's neon goes off when: `CityMeshBuilder.street_turn`, `neon` in `building.gdshaderinc`.
- One texture sheet for the buildings and your own models: the game's own in `game/world/materials/default_sheet/`, yours in `user_models/shared_sheet/` (never in the repo; docs/OWN_MODELS.md, "One sheet for everything"); what is where on it: `game/world/materials/sheet_layout.tres`; the option: `GameSettings.intSheet`.
- Your own building textures: load them into `game/world/materials/building_stone.tres`, `building_metal.tres`, `building_struts.tres` (or point `city_settings.tres`, "Materials", at others). Each group's tint and glow: `city_people.gd`. UV1 is in metres on every building face: `CityMeshBuilder.arrays_building()` (what the vertex data holds) and `CityMeshBuilder.Part` (what each part is made of, which picks its material).
- Add building shapes for a people: a function in `city_people_mesh.gd` (or `_elves`, `_others`) and a line in its `OWN` and `build()`. Small parts on low buildings go in `Site.objTrim`, which is not drawn from afar. How often dragon towers turn up: `city_settings.tres`, "Peoples".
- Change the walled blocks: how often, `fltWalledBlocks` in `city_settings.tres`, "Peoples"; sizes, heights and layout, `city_walled_blocks.gd`; a people's house tops, arch and gate towers, `_roof`, `_arch_line` and `_gate_tops` in `city_walled_mesh.gd`.
- Change the bridges and gate towers: how often, `fltBridgedBlocks` and `fltGateTowers` in `city_settings.tres`, "Peoples"; where, sizes and room over the road (`FLT_CLEAR`), `city_crossings.gd`; looks, `city_crossing_mesh.gd`.
- Change what deliveries pay, how long you have or how fast a pizza cools: `game/courier/delivery_settings.tres`. Spoil a pizza some other way: `CityDelivery.spoil`. How many orders are for larger goods: `fltGoods` there; the goods themselves: `game/loadout/items/`.
- Change the effects (sparks, shake, steam, spray, near misses, the delivery card): `game/juice/juice_settings.tres`; how a burst looks, `juice_bursts.gd`; how many particles on the web and phones, `fltEffects` in `light_quality.tres`. The jetski's bob and bounce: `game/player/handling/jetski.tres`.
- Change how hard crashes are, or add a Crashes option: `game/player/hits/`. How quickly the keys steer: "Steering keys" in `game/player/handling/`. Hard landings, smoke or how long a tank lasts: `game/player/wear_settings.tres`. Garage prices: `game/courier/garage_settings.tres`. What factions pay attention to: `game/courier/faction_settings.tres`. How many garages: `fltGarages` and `fltWaterGarages` in `city_settings.tres`.
- Change the gaps between buildings: `fltBuildingGap` in each `CityDistrictStyle` (built-in values in `city_district_style.gd`, or `city_settings.tres`, "Styles", after "Fill the styles with the built-in values"); how it is cut, `CityLayout._widen_gaps`.
- Change which small streets are left out beside a bigger road: `_lost_streets` in `city_layout.gd`.
- Change where roundabouts stand: `corner_junction`, `avenue_crossing` and `rings_near` (one where several would overlap) in `city_layout.gd`.
- Change how traffic takes roundabouts: `FLT_RING_...` and `_go_round` in `traffic_graph.gd` (which lane, the path), `_ring_clear` in `traffic_driver.gd` (giving way).
- Change the craft in the air (how many, how fast, how high): `game/air/air_settings.tres`. How often a roof has a pad: the chances at the top of `roof_pads.gd`. The blimps and flying cranes: `game/air/blimps/blimp_settings.tres`; how often a tower has a spire: the top of `docking_spires.gd`.
- Change the planes and cargo ships at the airports (how many, how long they stay, how fast, how high): `game/air/airports/airport_settings.tres`.
- Change the traffic: `game/traffic/traffic_settings.tres`: how many cars, how it thins out, and the "Bands" list (when, how many, how fast, how well they drive).
- Change the ways out of the water: how often, `fltShoreWays` and `fltShoreWayEvery` in `city_settings.tres`, "Shore and bridges"; sizes, slopes and where they fit, `city_shore_ways.gd`; looks, `city_shore_ways_mesh.gd`.
- Change the beaches: `fltBeachChance`, `fltBeachWidth` and `fltBeachSea` in a region preset, "Beaches"; the shape of the sand, the constants in `city_beach.gd`; its colours and lamps, `city_beach_mesh.gd`.
- Change the weather: `game/world/weather_settings.tres`. How the rain looks: the constants in `city_rain.gd`. Puddles and rings: `road.gdshader`. Mirrored streets: `CityNight.set_reflections`; how many signs glow: `ARR_LAMPS` in `city_sign_lights.gd`.
- Change the moon: `game/world/night_environment.tres`, Sky, Sky Material, Shader Parameters: size in degrees, brightness, glow, your own picture. Which times have a moon: "moon" in `DIC_TIME_ARRAY` in `city_night.gd`; where it stands: "light" there.
- Change the distance fog: `game/world/night_environment.tres`, "Fog" (where it starts and ends, how thick, its curve). How it follows the time, the rain and the height: `CityNight.set_fog`.
- Your own road material: `city_settings.tres`, "Materials", `matRoad` (UV in metres, from `CityMeshBuilder.arrays_planar_uv()`).
- Change what is solid: the "collision" builder in `city_blockout.gd`, `city_streets.gd`, `city_buildings.gd` and the other meshers. Change how something drives: its file in `game/player/handling/`, tried out in `game/player/test/vehicle_test.tscn`.
- Change the farmland: how the roads join up, the constants at the top of `city_country_roads.gd`; what grows and how often, `ARR_FARMLAND` in `city_fields.gd`; both can be turned off in `city_settings.gd` (`bolCountryRoads`, `bolFields`).
- Change the stains, skid marks, scorches and pasted posters: how many, `fltStains` and `fltPasted` in `street_settings.tres`, "Skid marks and scorches" in `juice_settings.tres`; which and how large, the top of `city_stains.gd`; how they look, `game/decals/`.
- Change what is on the streets: how much, `game/world/street/street_settings.tres`; which districts get what, `ARR_SHARES` in `city_clutter.gd`; a new kind, the top of `street_kinds.gd`.
- Change a sound, or put your own in: `game/sound/sound_settings.tres`. Where shops and steam are heard: `CitySoundSpots.gather`.
- Change the buses, big trucks and bus stops: how many (`intBuses`, `intLorries`) and how long a bus waits (`vc2StopSeconds`), `traffic_settings.tres`; how many stops and benches, `fltBusStops`, `fltBusStopEvery` and `fltBusStopBenches` in `city_settings.gd`, "Roads"; where they fit and how the shelter looks, `city_bus_stops.gd`.
- Swap in your own models, or give a new kind of thing an id: [docs/OWN_MODELS.md](docs/OWN_MODELS.md); `OwnModels` and a ModelSlot in `model_showroom.tscn`.
- Change how many news events a night has: `game/news/news_settings.tres`. The events themselves, or a new one: the mission editor. A new effect: a value in `news_kind.gd` and where it is felt, asked of `CityNews`.
- Add a screen to the phone: extend `PhoneApp` (`ui/phone/phone_app.gd`) and add it with `nodPhone.add_app` in `PizzaWorld._add_to_ui`.
- Add an option: `game_settings.gd`, its tab's function in `ui/options_menu.gd`, and where it is read (`docs/OPTIONS_SCREEN.md`).
- Place something by kind of land past the city (e.g. only in the mountains): `CityGen.terrain_at` / `cell_terrain` (`region/city_terrain_type.gd`).
- Terrain (M4a hills, M4b trees): everything asks `CityGen.ground_height`.
- Add a value to the New map card: `MapLayout.DIC_SLIDERS` (`DIC_DRAWN` if it is only for drawn land) and `overrides`. A line to begin with: `MapLayout.DIC_SHAPES`.
- Add a slider to the terrain editor: `LandValues`; the value itself lives in `city_region_preset.gd` or is read in `city_terrain_settings.gd`.
- Change the desert: homesteads and how often there is a service station, the constants at the top of `city_desert.gd`; where it begins, `fltDesertAt` in the region presets; its orders, "Desert" in `game/courier/delivery_settings.tres`; its jobs and news, the missions with "Out in the desert" ticked; its traffic, `fltDesert` in `traffic_settings.gd`.

# The city: code map

Everything in `bubble_city/`. What it asks of a game, and the other parts: `CODEMAP.md` at the top of the project.

## bubble_city/city/ (what the city is: pure data, no nodes)

- `city_gen.gd`: the one place the rest of the game asks about the city; holds the running layout, overrides, `ground_height(x, z)` (hills from `bubble_city/terrain/`, levelled for airports and shaped by golf courses; 0 on the title; `natural_height` is before levelling, for the highways and the airport search; a worker task can use its own copy of the terrain settings, `use_task_terrain()`).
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
- `city_route.gd`: the way along the streets between two spots, over the districts it is given (M6). `bolPartial`: as near to the end as they go, if they don't reach it.
- `city_long_way.gd` (`CityLongWay`): the way to and from the desert: streets to the ramps, along the highways, by the service stations and up the farm tracks. `CityWaypoint` uses it where `CityRoute` has no answer; also for the length of the desert's orders.
- `city_shore.gd`: traces a shore district's coast (used by layout).
- `city_port.gd`: piers, quays, cranes plan for the working waterfront, and the ones for water garages.
- `city_shore_ways.gd`: ways out of the water along the waterfront: boat ramps, stairs and beaches where the parapet opens, and the way from the shore onto a ferry's port, dock or small pier (`landing`) (`plan`, near the end of `make_cell`; `kept_spans` tells `CityStreets` where the parapet stays). Stored in `CityCellData.arrWaysOut`.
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

## bubble_city/terrain/ (the ground, M4a)

- `city_terrain_settings.gd`: the height function: gentle hills (faded out towards water, cut back to the road grade limit), the region's mountains, and the pits, mounds, canyons and mesas.
- `city_landform.gd` (`CityLandform`): one pit, mound, canyon or mesa put on a map, as its region preset holds it. `city_landforms.gd` (`CityLandforms`, `CityRegion.objForms`): all of a map's as changes to the ground, and the scattered canyons and mesas.
- `editor/`: the terrain editor, behind "Edit terrain live" on the map cards (`maps/`). `terrain_editor.tscn` and `.gd` (`TerrainEditor`; open it with `open_from`): the flying, "Show the city", saving, the way back. `terrain_panel.gd` (`TerrainPanel`): the column with the sliders. `shapes_panel.gd` (`ShapesPanel`): its second page, for pits, mounds, canyons and mesas. `land_marks.gd` (`LandMarks`): their names and rims over the land. `land_preview.gd` (`LandPreview`) and `land_preview.gdshader`: the bare land round the camera, with height lines and the main roads' lines, made again on a worker as a slider moves.
- `city_mountain_lakes.gd`: the occasional lakes and ponds in the mountains, each at its own height (not in `CityRegion.is_water`): where they are, their outline, and the ground dug for them. Ask `CityGen.mountain_lake_at(x, z)`.
- `city_forest.gd`: where trees may grow (M4b, used by `world/city_flora.gd` past the city): cover from moisture, height, tree line and slope, and the keep-roll limit; NoisyTerrain's rules.
- `noise_terrain_settings.gd`, `noise_terrain_cell_override.gd`: from NoisyTerrain, converted to the coding rules (`thread_copy()` is NoisyTerrain's per-thread copy).
- `own_maps.gd` (`OwnMaps`): the maps made in the terrain editor, one file each in `user://maps/`, numbered from 1001, taken to another project and back with `to_file` and `from_file`, and the one place that turns a map's number into its region preset (`preset`). `land_values.gd` (`LandValues`): the values those can change, with their sliders' ranges and words, the San Francisco starting point, and the placed pits, mounds, canyons and mesas as numbers. `map_layout.gd` (`MapLayout`): the values of a map made from scratch (what lies each way and how far off, or the lines the land is drawn with and how they run; city size, lakes, mountain height) and how they go into a region preset.
- `region_picture.gd`: the small map of a region and seed, or of a map not saved yet, made from `CityRegion` on a worker (the title's cards and the terrain editor).

## bubble_city/maps/ (picking and making a map)

- `city_start.gd` (`CityStart`, + `city_start.tscn`): the city's own start screen, which Play opens: shows the cards below, starts the city (`city_demo.tscn`) or the terrain editor, and has the land of the city picked surveyed meanwhile.
- `city_maps_menu.gd` (`CityMapsMenu`): the card to pick a map on, for any game's title: the list with pictures, city number, New map, Edit terrain live, Edit layout, Delete map, and a map saved to a file or opened from one. What a game adds: the functions under that heading. `city_start_menu.gd` (`CityStartMenu`) is the start screen's, with the time, the weather and what the city is built with.
- `city_new_map_menu.gd` (`CityNewMapMenu`): the New map card, also for Edit layout. `city_land_line.gd` (`CityLandLine`): the line to draw the land with on it.
- `city_start_options.gd` (`CityStartOptions`): keeps what was picked in `user://city_start.cfg`; only when the city runs by itself (`game/start_up` in project.godot).
- `city_visit.gd` (`CityVisit`): `CityWorld` with Esc back to the start screen, in `city_demo.tscn`.

## bubble_city/world/ (turning the city into 3D)

- `city_world.gd` (`CityWorld`): the city as a place to be in: settings, sun and sky, streamer, origin, fly camera, rain, sound, trains, traffic, the overlay, the loading cover and teleport. What a game adds, it adds in the functions under "what a game adds". `bubble_city/city_demo.tscn` is the city by itself, with no game and no vehicles: run it with F6 and fly round.
- `loading_cover.gd`, with the turning `loading_pizza.gd`: the loading cover. `compass.gd`: the compass at the top right (N/E/S/W and a hand to world 0, 0). `teleport_popup.gd`: the teleport card (T).
- `city_web_looks.gd` (`CityWebLooks`): which of the city's shaders the web swaps for which.
- `web/*_web.gdshader`: those shaders. `building_web` (stone, metal, struts), `surface_web` (the city's plain surfaces, the far ground, flood water), `tree_web` (tree and impostor), `neon_shared/effects_web.gdshader` (smoke, spray, foam, steam, fuel drops, marks, pasted posters). Desktop uses the separate ones; what both draw is in the `.gdshaderinc` next to those, so change the look there (trees: in both files).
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
- `city_homes_mesh.gd`: builds the houses in yards (`bubble_city/city/city_homes.gd`): the suburb's single-storey ones with a garage, the Keys homes on stilts; yard, driveway, fence and collision too. Called by `city_blockout.gd`. Their trees are `CityFlora._yard`, the cars at home `CityClutter._drives`.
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

## bubble_city/ferries/ (the car ferry to an island with no bridge, and the island ferry that goes round several)

- `transit_line.gd` (`TransitLine`): a timetable and nothing else: stops, the way between them (`Leg`), how many craft, how fast, how long they stay. `at(which, clock)` says where a craft is. Back and forth between two stops, or round and round past several; it knows no boats, so it can carry other craft; a way can have heights (`Leg.pckHigh`), as the sky shuttle's has. `ride_time`, `longest_wait`.
- `city_ferries.gd` (`CityFerries`, `CityLayout.objFerries`): the city's ferry routes (`arrRoutes`: `objHub`, the car ferry; `objLap`, the island ferry), each a `Route` with its timetable and its `Landing`s (port, dock, small piers), found once per city on a worker thread (`make_ready`). Where a pier fits, and the way over the water clear of land and bridges (`path`). `apply` puts the piers in their districts, `keep_lanes` keeps other piers out of the boats' way (both from `make_cell`). Which land a spot is on, and the rides between two: `land_at`, `rides`, `cells_on`, `is_dry`, `Route.way`.
- `city_ferry_lap.gd` (`CityFerryLap`): which islands the island ferry goes round, in which order, from which small pier on the mainland.
- `ferry_boats.gd` (`FerryBoats`, `CityWorld.nodFerries`): the ferries running: a clock for each route, the boats, the boards with the next departure. What a game asks it: `boat_at`, `holds`, `landing_near`, `closes_in`, `route_of`, `way_left`.
- `ferry_boat.gd` (`FerryBoat`): one boat: where it is, its ramps, horn and wash, and carrying what stands or walks on it (each vehicle's `carry`).
- `ferry_hull.gd` (`FerryHull`): the car ferry: its sizes, where its deck and roof are, its looks and solid shapes. `small_ferry.gd` (`SmallFerry`): the same of the island ferry, and its small pier with the gate no car fits through.
- `ferry_mesh.gd` (`FerryMesh`): the looks and solid shapes of port and dock, and what the piers and boats share. `ferry_horn.gd` (`FerryHorn`): the horn's sound, made in code.

## bubble_city/boats/ (boats far out on the water, only to look at)

- `boat_fleet.gd` (`BoatFleet`): the boats there are (`count`, `speed`, `mesh`, `hull`, `solid`). Empty here, and then none sail; a game fills in `objNow`.
- `boat_rounds.gd` (`BoatRounds`): which boat goes round where: at most one for each square of sea, an ellipse clear of land, bridges and ferries, always the same for a city (worked out on a worker).
- `sea_boats.gd` (`SeaBoats`, `CityWorld.nodBoats`): draws the ones near enough, with their wash and rocking, and makes the nearest solid.

## bubble_city/world/street/ (what stands on the streets and hangs on the walls)

- `street_slots.tscn`: nothing but ModelSlots, which put the street things' ids in the Models dock.
- `city_stains.gd` (`CityStains`): oil, tar, cracks, old skid marks, gum and burnt patches on the ground (`build`), and rows of pasted posters (`paste`).
- `street_kinds.gd`: every kind of thing: its name, how far off it is drawn, what is solid about it, what a vehicle knocks over, and its id for your own model (`street/...`). How to add one is at its top.
- `city_clutter.gd`: where things go in a district, on a worker (`build`, from `city_blockout.gd`): the kerb, gaps and alleys, walls, parked cars, roadworks, steam, benches. `ARR_SHARES`: how much of each a district style gets.
- `city_road_signs.gd`: which sign each approach to a junction gets, from what can really be driven there (`ways_on`), and signs along the road.
- `street_plot.gd`: one district while those two fill it: what must stay clear (`is_free`), and putting things down (`put`). Stored in `CityCellData.dicStreet`, by 40 m square.
- `street_things.gd`: draws the ones near the camera (one MultiMesh per kind, refilled as you move), and lets vehicles knock the loose ones over. In a mission that wrecks things it also crushes parked cars and tears off solid things (`wrecked`).
- `street_models.gd`: the placeholders. `sign_face.gd`: flat shapes, arrows and letters for signs. `steam.gdshader` (+ `steam.gdshaderinc`): the steam, and the graveyards' mist (`DIC_MIST`).
- `street_settings.gd` (+ `street_settings.tres`): how much of everything, how far it is drawn, on phones too, and the knocking over.

## bubble_city/air/ (the craft in the air)

- `sky_fleet.gd` (`SkyFleet`) and `sky_craft.gd` (`SkyCraft`): the craft there are to fly, and one of them (mesh, size, blades, lamps); `shuttle` is the one up to the neighbourhood in the sky. Empty here, and then nothing flies; the game's is `PizzaSky`.
- `air_traffic.gd`: the hub: how many of each kind there are round you, which roof each starts from, giving out flights, waiting while you stand on a pad, jumps and origin shifts.
- `air_settings.gd` (+ `air_settings.tres`): how far out, and the kinds (`air_kind.gd`): role, how many, speed, heights, trips, waits.
- `air_plan.gd`: plans one flight on a worker: a way round the towers, rounded corners, heights, speeds, clear of the other flights; where police and security hover (`_pick_place`), a limo's escorts (`_escorts`). `air_flight.gd`: the finished flight, where a craft is at a moment. `air_craft.gd`: one craft's state.
- `sky_tops.gd`: how high things are in each 10 m square of a district, gathered at the end of `CityBlockout.build`. `sky_map.gd`: those joined into one map round you, with the pads.
- `roof_pads.gd`: which flat roofs get a landing pad, and its model; called by `_roof` in `city_buildings.gd`, kept in `CityCellData.arrRoofPads`.
- `air_draw.gd`: draws them (a MultiMesh per design), their lamps, the couriers' trails, an ambulance's opening hatch, and solid bodies for the nearest.
- `air_search.gd` (+ `searchlight.gdshader`, the beam; `searchlight_lit.gdshader`, what is in it): police and private security's searchlights: where each points, how far it gets, lighting up what is in the beam, real lights with shadows for the nearest.
- `far_look.gd`: how very large craft are seen from kilometres off, through the haze (`shdFar`, the cars' shader with `FAR_LOOK`). `air_giant.gd`: a very large craft the everyday flights keep clear of (`AirTraffic.arrGiants`).

`bubble_city/air/blimps/` (cargo blimps, docking spires, flying cranes, massive blimps):

- `blimps.gd`: the hub: the map and plans on workers, docking and undocking, the massive blimps and their hoists over a quay, drawing, solid bodies, origin shifts, masts that stand on something else than the districts (`add_docks`). `blimp.gd`: one cargo blimp's state.
- `blimp_deck.gd` (`BlimpDeck`): being on top of a massive blimp: carries you and what you ride or park along with it (`carry` on the walker, hoverbike and microlight), its door for deliveries (`doors`, `is_at_door`), its fuel pad (`pad_at`), falling off (`fell`).
- `blimp_settings.gd` (+ `blimp_settings.tres`): the numbers: how many, speeds, how long docked, how large (`fltMassive`) and how rare a massive one is.
- `blimp_plan.gd`: plans a cargo blimp's flight on a worker: mast to mast or drifting by, clear of buildings and of the strips airliners use (`is_in_strip`). `massive_plan.gd`: a massive blimp's way along the highways' curves, its height and the port it pauses over.
- `docking_spires.gd`: the masts on a few corporate towers (called by `_roof` in `city_buildings.gd`) and beside each airport's runway (`at_airport`, called by `city_airport_mesh.gd`), kept in `CityCellData.arrDocks`.
- `sky_cranes.gd`: the flying cranes: where they work (`CityCellData.pckStacks`), their round, the rope and the container. `sky_crane.gd`: one crane's state.
- `blimp_models.gd`: the meshes: cargo blimp (the kit's own), skycrane, rope, spreader, container, trolley, massive blimp.

### bubble_city/air/town/ (the neighbourhood that hangs in the sky under its balloons, and the shuttle up to it)

- `sky_town.gd` (`SkyTown`, `CityWorld.nodTown`): the hub: waits for the place, puts it all there, what is solid, the boards with the next shuttle, falling off (`fell`; `cbFlies` says what doesn't fall). What a game asks it: `has_town`, `has_shuttle`, `is_aboard`, `boat_at`, `holds`, `stop_near`, `closes_in`, `stand_spot`, `pad_at`, `hose_at`.
- `sky_town_place.gd` (`SkyTownPlace`, `CityLayout.objSkyTown`): where it hangs, how high, at which skyport its shuttle stands and the shuttle's timetable, always the same for a city (worked out on a worker).
- `sky_town_model.gd` (`SkyTownModel`): its looks and solid shapes, and the shuttle's stand on the ground.
- `sky_shuttle.gd` (`SkyShuttle`, extends `FerryBoat`): one shuttle: a ferry with heights and turning blades. `sky_visitors.gd` (`SkyVisitors`): the craft that come in from far off, stand on its pads and leave again.

### bubble_city/air/airports/ (planes and giant cargo ships)

- `airport_traffic.gd`: the hub, a node of its own beside `AirTraffic`: which airports near you are busy, who stands where, who comes and goes, ships passing overhead, planes that roll waiting for you.
- `airport_settings.gd` (+ `airport_settings.tres`): how many, how long they stay, speeds and heights.
- `airport_lines.gd`: once for each airport, on a worker: how high the city stands under the runway's line, so how steeply to come and go, and which way round the runway is used.
- `airport_plan.gd`: plans one move on a worker: from far off to a stand, hangar or the ship's place, or out again, or a ship on to another airport; when to start so that nobody meets. `airport_craft.gd`: one craft's state.
- `airport_draw.gd`: draws them with `FarLook` (seen for kilometres), their lamps, what is solid of them, and the loaders that carry containers between a ship and its hangar.

## bubble_city/traffic/ (the other cars, M10)

- `traffic_fleet.gd` (`TrafficFleet`): which vehicles there are to drive and park, and what each is for (`Role`). Empty here, and then the roads are too; the game's is `PizzaTraffic`.
- `street_events.gd` (`StreetEvents`): what goes on in the streets that the traffic and the trains ask about. Nothing here; the game's is `CityNews`. `street_area.gd` (`StreetArea`): one place where something is on.
- `road_state.gd` (`RoadState`): which roads are closed or jammed just now, safe to read from workers (`current()`); `CityRoute` and `TrafficGraph` ask it. `road_closure.gd` (`RoadClosure`): one closed stretch, row of barriers or checkpoint (`Kind`).
- `wreck_rules.gd` (`WreckRules`): what running into cars and street things does. They are only knocked about here; the game's is `WreckSettings`.
- `city_traffic.gd`: the traffic itself: how many cars and which bands are out by the hour, putting them on the road out of sight and taking them off, keeping count of you (`objYou`), what happens when you and one of them hit each other (`_check_hit`, `_hit`, `_nudge`, `_knock_both`; each vehicle's `nudge()` or `knock()` moves it), and the lights' clock.
- `traffic_graph.gd`: the roads near you as one-way edges with lanes and heights, and junctions, made on a worker from the loaded districts (via `CityRoute`, with the villages' lanes) and the highways. `turn()` is the way through a junction.
- `traffic_driver.gd`: what a driver decides: where to go, lanes, speed, keeping back, lights and giving way, overtaking, weaving and twitching, bus stops, waiting at a wall's gate (`_for_gate`), and keeping buses and big trucks to wide roads. `traffic_car.gd`: one car's state, and moving it, with a big truck's trailer behind (`_pull`).
- `traffic_jam.gd`: main roads that stand solid (a news event): fills them, creeps, lets the front ones go.
- Which kinds come out: `TrafficModels` (`neon_vehicles/models/traffic_models.gd`) `is_wanted` (the era option), `pick_common`, `pick_highway_truck` and `where_of`; highway-only ones: `bolHighwayOnly` in `traffic_car.gd`, kept there by `_choose` in `traffic_driver.gd`.
- `traffic_draw.gd`: draws them (a MultiMesh per kind, `traffic.gdshader`, `traffic_pool.gdshader`), real headlights and solid bodies for the nearest. `neon_vehicles/models/traffic_models.gd`: what kinds there are (`count`, `size_of`, `common_of`, `weight_of`...) and the placeholder models; the kinds from COUPE on are recipes of the vehicle kit (`recipe`).
- `traffic_settings.gd` (+ `traffic_settings.tres`): how much traffic through the night, speeds, the bands (`traffic_band.gd`).
- `traffic_lights.gd`: when each light is green, from one clock; the lamps' shader and the drivers do the same sums.

## bubble_city/decals/ (marks on the ground and posters on walls)

- `mark_tiles.gd` (`MarkTiles`): what is where on the two sheets (`marks.png`, `posters.png`, drawn by `bubble_city/tools/decals/make_decals.py`), and the meshes and materials. Flat pieces, not Godot's Decal nodes; why is at its top. `mark.gdshader`, `poster.gdshader` (desktop; the web uses `effects_web`), `mark.gdshaderinc` (both).
- `skid_marks.gd` (`SkidMarks`): what your tyres leave. `scorch_marks.gd` (`ScorchMarks`): what a wrecked car burns into the ground. Both belong to `GameJuice`.
- Where the city's own stains and posters go: `bubble_city/world/street/city_stains.gd`.

## bubble_city/sound/ (what the city sounds like, M9)

- `city_sound.gd`: the background: rain, city hum, a loop for each kind of area, wind, water, crickets, dawn birds, drains, subway, faded into each other by where the camera is. Makes the "City" and "Rain" buses (into "Effects").
- `city_sound_spots.gd`: close up, only the nearest few: neon, steam, nightclubs, shop doors, far-off sirens. `gather()` finds a cell's places while meshing (`CityCellData.pckSounds`); the neon uses `pckGlows`.
- `sound_settings.gd` (+ `sound_settings.tres`): every sound, how loud it is, how far it carries, how many play, how often.
- `beds/`, `close/`: the placeholder sounds, made by `bubble_city/tools/sounds/`.

## The rest

- `city_demo.tscn`: the city alone, to fly round (`maps/city_visit.gd`); F6 goes straight to the city picked last.
- `bubble_city/world/live_quality.gd` (`LiveQuality`): with the light picture on Automatic, holds 60 frames a second by lowering the 3D resolution, traffic, rain and small details, and raising them again; on computers with room, above the light picture. The world adds it; the values are in `light_quality.tres`.
- `bubble_city/world/load_timings.gd`: prints how long each loading step took, and on the web and phones the long frames in play, as lines starting with `[Timing]` (the browser's developer console).
- `bubble_city/world/city_warmup.gd`: on the web and phones, draws every material once behind the loading cover, so no shader is prepared in play. A material that is not in the world's nodes at the start must be added there.
- `bubble_city/camera/fly_camera.gd`: the free-fly camera (U: underground mode, no ground floor; `CityWorld` adds a lamp below the ground).
- `bubble_city/tools/sounds/make_sounds.py`: makes the placeholder sounds from nothing; `stretch.gd` is its step inside JyveStretch, for the industrial, corporate and nightclub ones.
- `bubble_city/tools/city_map.gd`: draws a top-down PNG of any area from the same layout, no GPU (see bubble_city/docs/DESIGN.md section 11); `--peoples` colours buildings by who lives there.
- `bubble_city/tools/make_default_sheet.gd`: draws the game's own texture sheet (`bubble_city/world/materials/default_sheet/`) from numbers.
- `bubble_city/tools/decals/make_decals.py`: draws the stains, skid marks and posters (`bubble_city/decals/`).
- `bubble_city/tools/make_surveys.gd`: makes the land surveys that go with an export, one for every map, in `.godot/surveys/`.
- `bubble_city/tools/check_highways.gd`: builds the real districts near a spot and drives a car's shape along every highway link, ramp, frontage road and street mouth, listing anything in the way. `--routes=1`: a whole highway end to end. `--walls`: giant walls too: highways through extra-wide gates, gates, corners, the ramps up and the ride along the top. `--no-highways`, `--old-walls` (a city saved before the two were set apart). `--country=N`: country roads and farm tracks too. `--hills=height,size,grade`: on hillier ground than the map's own.
- `bubble_city/tools/check_country_roads.gd`: counts which villages and farms are joined by road to a service station, wall opening or the city, and the time it takes. `--walls`, `--no-highways`.

## Where to start for common jobs

- Change what is generated (streets, lots, water, bands): `city_layout.gd`, `city_cell_data.gd`, then the matching `region/` or `city_*.gd` helper.
- Change how it looks: `city_streets.gd` / `city_buildings.gd` and the shaders.
- Change a people's look or where they live: `city_people.gd` (built-in values) or `city_settings.tres`, "Peoples". What the slots do on a wall: `building.gdshaderinc` (tables from `CityChunk.set_peoples`).
- Clock faces on buildings: `_clock` in `city_people_mesh_others.gd` (rim and dial), `clock_hand` in `building.gdshaderinc` (the hands), `_update_clocks` in `world.gd` (the time).
- Change the night's length, the shifts, the dawn's or machine time's hours: `bubble_city/world/night_settings.tres`. The dawn's colours: `DIC_TIME_ARRAY` and `ARR_DAWN_KEYS` in `city_night.gd`. Which street's neon goes off when: `CityMeshBuilder.street_turn`, `neon` in `building.gdshaderinc`.
- One texture sheet for the buildings and your own models: the game's own in `bubble_city/world/materials/default_sheet/`, yours in `user_models/shared_sheet/` (never in the repo; neon_shared/docs/OWN_MODELS.md, "One sheet for everything"); what is where on it: `bubble_city/world/materials/sheet_layout.tres`; the option: `GameSettings.intSheet`.
- Your own building textures: load them into `bubble_city/world/materials/building_stone.tres`, `building_metal.tres`, `building_struts.tres` (or point `city_settings.tres`, "Materials", at others). Each group's tint and glow: `city_people.gd`. UV1 is in metres on every building face: `CityMeshBuilder.arrays_building()` (what the vertex data holds) and `CityMeshBuilder.Part` (what each part is made of, which picks its material).
- Add building shapes for a people: a function in `city_people_mesh.gd` (or `_elves`, `_others`) and a line in its `OWN` and `build()`. Small parts on low buildings go in `Site.objTrim`, which is not drawn from afar. How often dragon towers turn up: `city_settings.tres`, "Peoples".
- Change the walled blocks: how often, `fltWalledBlocks` in `city_settings.tres`, "Peoples"; sizes, heights and layout, `city_walled_blocks.gd`; a people's house tops, arch and gate towers, `_roof`, `_arch_line` and `_gate_tops` in `city_walled_mesh.gd`.
- Change the bridges and gate towers: how often, `fltBridgedBlocks` and `fltGateTowers` in `city_settings.tres`, "Peoples"; where, sizes and room over the road (`FLT_CLEAR`), `city_crossings.gd`; looks, `city_crossing_mesh.gd`.
- Change the gaps between buildings: `fltBuildingGap` in each `CityDistrictStyle` (built-in values in `city_district_style.gd`, or `city_settings.tres`, "Styles", after "Fill the styles with the built-in values"); how it is cut, `CityLayout._widen_gaps`.
- Change which small streets are left out beside a bigger road: `_lost_streets` in `city_layout.gd`.
- Change where roundabouts stand: `corner_junction`, `avenue_crossing` and `rings_near` (one where several would overlap) in `city_layout.gd`.
- Change how traffic takes roundabouts: `FLT_RING_...` and `_go_round` in `traffic_graph.gd` (which lane, the path), `_ring_clear` in `traffic_driver.gd` (giving way).
- Change the craft in the air (how many, how fast, how high): `bubble_city/air/air_settings.tres`. How often a roof has a pad: the chances at the top of `roof_pads.gd`. The blimps and flying cranes: `bubble_city/air/blimps/blimp_settings.tres`; how often a tower has a spire: the top of `docking_spires.gd`.
- Change the planes and cargo ships at the airports (how many, how long they stay, how fast, how high): `bubble_city/air/airports/airport_settings.tres`.
- Change the traffic: `bubble_city/traffic/traffic_settings.tres`: how many cars, how many out in the desert (`fltDesert`), how it thins out, and the "Bands" list (when, how many, how fast, how well they drive).
- Change the ways out of the water: how often, `fltShoreWays` and `fltShoreWayEvery` in `city_settings.tres`, "Shore and bridges"; sizes, slopes and where they fit, `city_shore_ways.gd`; looks, `city_shore_ways_mesh.gd`.
- Change the ferries: which islands, how far, sizes of the piers, the constants in `city_ferries.gd` (the island ferry's round: `city_ferry_lap.gd`); speed, `fltSpeed` in `transit_line.gd`; how long a boat stays, `FLT_STAY` and `FLT_STAY_SMALL` in `ferry_boats.gd`; ramp and horn times, `ferry_boat.gd`; looks, `ferry_hull.gd`, `small_ferry.gd` and `ferry_mesh.gd`.
- Change the neighbourhood in the sky: how far from the skyport, how high and how fast the shuttle, the constants in `sky_town_place.gd`; what stands on it, `sky_town_model.gd`; how busy its pads are, `VC2_STAY` and `VC2_EMPTY` in `sky_visitors.gd`; how often a blimp picks its masts, `FLT_HIGH_SHARE` in `blimp_plan.gd`.
- Change the boats far out: how many and how far from land, the constants in `boat_rounds.gd`; how far they are seen, `FLT_SEEN` in `sea_boats.gd`.
- Change the beaches: `fltBeachChance`, `fltBeachWidth` and `fltBeachSea` in a region preset, "Beaches"; the shape of the sand, the constants in `city_beach.gd`; its colours and lamps, `city_beach_mesh.gd`.
- Change the weather: `bubble_city/world/weather_settings.tres`. How the rain looks: the constants in `city_rain.gd`. Puddles and rings: `road.gdshader`. Mirrored streets: `CityNight.set_reflections`; how many signs glow: `ARR_LAMPS` in `city_sign_lights.gd`.
- Change the moon: `bubble_city/world/night_environment.tres`, Sky, Sky Material, Shader Parameters: size in degrees, brightness, glow, your own picture. Which times have a moon: "moon" in `DIC_TIME_ARRAY` in `city_night.gd`; where it stands: "light" there.
- Change the distance fog: `bubble_city/world/night_environment.tres`, "Fog" (where it starts and ends, how thick, its curve). How it follows the time, the rain and the height: `CityNight.set_fog`.
- Your own road material: `city_settings.tres`, "Materials", `matRoad` (UV in metres, from `CityMeshBuilder.arrays_planar_uv()`).
- Change what is solid: the "collision" builder in `city_blockout.gd`, `city_streets.gd`, `city_buildings.gd` and the other meshers. Change how something drives: its file in `neon_vehicles/player/handling/`, tried out in `neon_vehicles/player/test/vehicle_test.tscn`.
- Change the farmland: how the roads join up, the constants at the top of `city_country_roads.gd`; what grows and how often, `ARR_FARMLAND` in `city_fields.gd`; both can be turned off in `city_settings.gd` (`bolCountryRoads`, `bolFields`).
- Change what is on the streets: how much, `bubble_city/world/street/street_settings.tres`; which districts get what, `ARR_SHARES` in `city_clutter.gd`; a new kind, the top of `street_kinds.gd`.
- Change a sound, or put your own in: `bubble_city/sound/sound_settings.tres`. Where shops and steam are heard: `CitySoundSpots.gather`.
- Change the buses, big trucks and bus stops: how many (`intBuses`, `intLorries`) and how long a bus waits (`vc2StopSeconds`), `traffic_settings.tres`; how many stops and benches, `fltBusStops`, `fltBusStopEvery` and `fltBusStopBenches` in `city_settings.gd`, "Roads"; where they fit and how the shelter looks, `city_bus_stops.gd`.
- Place something by kind of land past the city (e.g. only in the mountains): `CityGen.terrain_at` / `cell_terrain` (`region/city_terrain_type.gd`).
- Terrain (M4a hills, M4b trees): everything asks `CityGen.ground_height`.
- Add a value to the New map card: `MapLayout.DIC_SLIDERS` (`DIC_DRAWN` if it is only for drawn land) and `overrides`. A line to begin with: `MapLayout.DIC_SHAPES`.
- Add a slider to the terrain editor: `LandValues`; the value itself lives in `city_region_preset.gd` or is read in `city_terrain_settings.gd`.

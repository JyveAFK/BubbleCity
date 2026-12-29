# BubbleCity handover

Last updated 2026-12-28. For anyone (or any Claude session) picking the project up cold.
The design lives in [docs/DESIGN.md](docs/DESIGN.md); this file is the short version of where things stand.

## 1. Project summary

BubbleCity is the city generator for a night-shift pizza courier game, built in Godot 4.8 with GDScript.
The city is endless, generated per cell on demand, with a floating origin so it stays exact however far you go.
It is made for desktop first; web and phones get a lighter picture and touch controls. Dawn ends a session. This project covers city generation only; the courier game hooks in at M11.

Style is cyberpunk, Shadowrun-like: sci-fi with a hint of fantasy. It is night most of the time and the roads are always wet.

## 2. Repos

| Repo | Role |
| --- | --- |
| [BubbleCity](https://github.com/JyveAFK/BubbleCity) | The main repo: this project. |
| [SolarPunkGlider](https://github.com/JyveAFK/SolarPunkGlider) | Reference for the title and options screens, and the source of the placeholder buildings. Placeholders are for **villages only**; city buildings stay procedural blockout prisms. |
| [VehicleControllers](https://github.com/JyveAFK/VehicleControllers) | Vehicle controllers (bicycle, hoverbike) and the source of the code-style type prefixes. Its rolling-ball `CarController` is copied into `game/player/` (M5). |
| [NoisyTerrain](https://github.com/JyveAFK/NoisyTerrain) | Gentle hills and placeholder trees, arriving in M4. |
| [ModelOverride](https://github.com/JyveAFK/ModelOverride) | Jyve's tool for swapping placeholders for their own models. An untouched copy is in `addons/model_override/`, used for the person, vehicles, traffic and the things on the streets (docs/OWN_MODELS.md). Village placeholders carry ids such as `village/cottage`, not hooked up yet. |

## 3. Working rules

- **Never run a build** (this includes headless or editor checks) unless Jyve explicitly OKs it. Code is written unrun; the first open in Godot is its first test. `gdparse` (gdtoolkit, from pip) is allowed for syntax checks.
- All work goes up as a PR to BubbleCity. Jyve approves before anything merges to main. Never merge directly.
- Code style: datatype prefixes from VehicleControllers (`flt`, `bol`, `int`, `vc3`...) plus explicit types, e.g. `var intHealth: int = 100`. Never use `:=` or inferred declarations. SolarPunkGlider and NoisyTerrain use `:=`, so convert when copying.
- Districts are never hand-built. Override only by values (block size, height, type) in the inspector or scripts, plus a height texture that raises building heights.
- Build the city flat first. Terrain is M4, after streets and buildings are settled; code asks one `ground_height(x, z)` which is 0 for now.

## 4. Done

| PR | What |
| --- | --- |
| 1 to 6 | Design doc: procedural city, subway loops and trains, flat-first then NoisyTerrain hills, infinite city, water, coasts and region bands. |
| 7 | **M0**: project skeleton, title, options, pause, loading cover, fly camera, city settings, time of night picker. |
| 8 | **M1**: infinite streamed city with floating origin (flat blockout), launch-time seed, clock time, scene-edited sun. |
| 9 | **M2**: roads in 3D (road sheet, kerbs, markings, signals, roundabouts, collision), shorelines, bridges and floating bridges. |
| 10 | M2 fixes from the first run: merging roads, doubled markings, signals in the road, left-hand driving option. |
| 11 | Water edge: park band and dead ends instead of coast roads; midday option. |
| 12 | Daytime turns off window glow. |
| 13 | Smooth shoreline: park band from the coast line, grass shore districts, car parks. |
| 14 | Road puddles: on/off option, none on grass. |
| 15 | Fixed window z-fighting (per-lot inset), floating slabs, and edgeless land (seawall on no-city coastal districts). |
| 16 | **M3**: shader windows, door and roof details, cables over streets, piers, cranes and ferry terminals, villages and farms. |
| 17 | M3 fixes from the first run: window speckle, piers meeting the land, bridge stubs to islets. |

Note: the window flicker fix (PR 15) is confirmed by Jyve (2026-12-20). The rest of M3 and its fixes still need a confirmed test run.

## 5. Outstanding

Known open items:

- Country roads from the city's arterials to the villages.
- Straight mooring quays / optional sea-wall sections along shores.
- Window flicker: fixed by PR 15 (per-lot inset), confirmed by Jyve 2026-12-20. The exact overlap source was never found, so if it returns, look there first.

**Seed 11440 shore bugs** (Jyve, 2026-12-20): fixed in the PR that touches `city_streets.gd`, awaiting Jyve's check in game. Note: today's seed 11440 city has no water in the Endless preset, so these were reproduced with the Seattle preset (cloud Godot 4.8).

1. Green patches in the road: a shore district only paved its own half of a border road the neighbour draws, so grass showed. Now it also paves the virtual border roads. The grass also sits 8 cm under the paving.
2. Sea wall top z-fighting: the wall face shared a plane with the park slab's side. The face now stands 3 cm out. Not seen directly in the cloud render, so check it in game.
3. Footpath gaps: strips left wedge gaps where the shoreline turns. Wedges are filled.

**Highways and walls** (Jyve 2026-12-22): PRs 31 to 33 made the loops; round 4 rebuilt them so a car can drive all of it (`city_highways.gd`, `city_highway_streets.gd`, `city_highway_mesh.gd`, title "Big loops"). `tools/check_highways.gd` drives a car's shape along them: run it after any change to highways or streets (ask before running Godot). Islands a highway crosses get their own on/off ramps, and `bolRamps` in the city settings turns all ramps off (Jyve 2026-12-22). In the mountains they climb up to 12% (`fltMountainGrade`) and go round the sides, with no cuttings or tunnels (Jyve 2026-12-23); awaiting Jyve's in-game check.

**Giant walls** (Jyve's go 2026-12-23): title "Big loops" Walls. Walls along the loops, gates lined up with arterials, drains underneath, downtown highways ending at a gate, and `bolSeaWall` in the city settings for a wall along the coast (`city_wall_mesh.gd`, `city_sea_wall.gd`; docs/DESIGN.md "Giant walls, gates and the sea wall"). Tested in Godot in the cloud; awaiting Jyve's in-game check.

## 6. Next

M4 is split in two PRs (Jyve, 2026-12-21) so the ground can be checked before anything is planted on it:
- **M4a hills**: NoisyTerrain hills, region bands as playable ground, buildings and roads on slopes.
  Ground height and city meshes following it (PR 24 to 26). Second part (2026-12-23): the hills are cut back to `fltRoadGradeMax` (8%, so no road cuttings are needed; mountains are not limited), buildings on sloping lots step up in terraces with retaining walls, and `world/city_far_ground.gd` draws the ground past the built ring (its own coarse mesh, not the `NoiseTerrain` node, so there is still one floating origin). Still to do: terraced courtyards and plazas, per-district `ground_scale`, map tool height shading, and the playable NoisyTerrain land past the city (trees and edits).
- **M4b flora** (built 2026-12-23): placeholder trees and bushes (`world/city_flora.gd`) as per-cell MultiMesh kinds. City green areas mix full, edges only, one or two, or none; past the city `CityForest`'s rules apply. No collision.
- **Mountain lakes** (2026-12-23, tested in Godot in the cloud): occasional lakes and ponds in the mountains (`terrain/city_mountain_lakes.gd`; `fltMountainLakeChance` and `fltMountainLakeSize` in the region preset). Highways do not avoid or bridge them yet.
- **Tree impostors** (2026-12-23, not run in Godot; Jyve tests): trees are models to 200 m, then NoisyTerrain-style impostors (`world/trees/`). Options in City Settings, "Trees". Fixed 2026-12-29, as in NoisyTerrain: dark rims far away, normals read wrongly on the web, and light from the wrong side for turned trees. Bushes stay models. Models stop casting shadows where cards take over (200-260 m; the Sun's shadows reach 400 m).
Order of work changed (Jyve, 2026-12-22): **M7 sewers and M8 subway come next** (underground, little overlap with the highway work; explored with the fly camera, U goes below ground), then the rest of M4 (hills items and M4b trees), then M5 getting around (rolling ball car, bicycle, hoverbike, walking), M6 POIs and addresses, M9 atmosphere, M10 traffic and damage, M11 hand-off to the game. Milestone numbers are unchanged.
- **M8 subway** first pass written and cloud-tested (PR below once merged): stations, loop lines, interchanges, tunnels, halls, concourse, entrances; part 2 (platform stairs, walkable entrances, trains, riding with R) in the next PR. See DESIGN.md "M8 subway (as built)".
- **M7 sewers** first pass written (PR below once merged): tunnels under every road, trench entrances in low lots. See DESIGN.md "M7 sewers (as built)".
- **M5 getting around** written 2026-12-24 (PR 68; first run in Godot the same day, when a camera loop at floating-origin shifts was fixed): walking, bicycle, hoverbike, car, chase camera, minimap and full map (`game/player/`, `game/ui/city_map_view.gd`). See DESIGN.md "M5 getting around (as built)".
- **M6 POIs** started 2026-12-24 (Jyve's go), one PR per part. Addresses, pizza shops, street names on the map and a test delivery are written (not run in Godot when written). Single landmark buildings (15 kinds, about one district in six) are written too, and so are airports and skyports with a debug "Find nearest" on the teleport card, all not run. Service stations beside the highways and single-lane mountain roads are written as well, not run. Whole landmark districts (crooked timber lanes, walled slum, night fairground, shanty town, refinery) are the last part, written, not run. See DESIGN.md "M6 points of interest (as built)".
- **Peoples, part 1: who lives where** (Jyve's go 2026-12-25, tested in Godot in the cloud): twelve fantasy peoples in communities of a few blocks, about 1 building in 4, as colours, metal, trim and lights on the buildings the city already has (`city_people.gd`, `city_communities.gd`). See DESIGN.md "Peoples (as built, part 1)". Part 2a (go 2026-12-25, tested in the cloud): dwarf, orc and goblin building shapes, the orc nightclub, UV1 in metres on every building and three materials by type (stone, metal, struts) for Jyve's textures, with each group's tint and glow passed in (`game/world/materials/`, `building.gdshaderinc`, `city_people_mesh.gd`, `CityMeshBuilder.arrays_building`; DESIGN.md "part 2a"). Part 2b (go 2026-12-25, tested in the cloud): elf, high elf, dark elf and undead shapes (`city_people_mesh_elves.gd`; DESIGN.md "part 2b"). Part 2c (go 2026-12-25, tested in the cloud): troll, gnome, mindflayer, Dark order and otherworlder shapes, the rare corporate tower with a dragon's door, and lighter buildings from afar (`city_people_mesh_others.gd`; DESIGN.md "part 2c"). Part 3, walled blocks only (go 2026-12-25, tested in the cloud): a rare block of one people's interlocked houses round a courtyard, with a gatehouse to drive through and their tower inside (`city_walled_blocks.gd`, `city_walled_mesh.gd`; DESIGN.md "part 3"). Part 3b, bridges between blocks and gate towers over roads (go 2026-12-26, tested in the cloud): `city_crossings.gd`, `city_crossing_mesh.gd`; DESIGN.md "part 3b". Night and dawn (go 2026-12-26, tested in the cloud): a full night ending at sunrise (three 20-minute shifts since 2026-12-27), frozen times, machine time (`night_clock.gd`, `night_settings.tres`; DESIGN.md "Night and dawn (as built)"). Rain and sound came after (below).
- **Rain, wet roads, reflections** (Jyve's go 2026-12-26, tested in Godot in the cloud): `city_weather.gd`, `city_rain.gd`, `city_sign_lights.gd`, values in `weather_settings.tres`; DESIGN.md "Rain, wet roads and reflections (as built)". Frame rate on a real graphics card not measured yet.
- **Ways out of the water** (Jyve's go 2026-12-27, tested in Godot in the cloud): boat ramps, stairs and beaches along the waterfront, a 30% chance every 100 m (`city_shore_ways.gd`, `city_shore_ways_mesh.gd`); DESIGN.md "M5 getting around", "Ways out along the waterfront". The giant sea wall stays a barrier.
- **Distance fog** (Jyve's go 2026-12-26, tested in Godot in the cloud): the far city fades into the horizon's colour from 800 m to 2 km; values in `night_environment.tres`, "Fog"; DESIGN.md "Distance fog (as built)". Frame rate on a real graphics card not measured yet.
- **Sound** (Jyve's go 2026-12-27, tested in Godot in the cloud, but not listened to: Claude can only measure sounds): `game/sound/`,
  placeholders made by `tools/sounds/make_sounds.py`, swapped and set in `sound_settings.tres`; DESIGN.md "Sound (as built)". No music.
- **Jetski and swimming** (Jyve's go 2026-12-27, tested in Godot in the cloud): `jetski_controller.gd`, `jetski_wake.gd`, swimming in `walk_controller.gd`; DESIGN.md "M5 getting around", "Water". No ladders: the parapet and the giant sea wall are barriers, but see the ways out below.
- **Microlight** (Jyve's go 2026-12-27, tested in Godot in the cloud): `microlight_controller.gd`, called with the phone; DESIGN.md "M5 getting around", "Microlight". Frame rate and a real gamepad not tested.
- **Phone and camera lock** (Jyve's go 2026-12-27, tested in Godot in the cloud): Tab holds up a phone (`game/ui/phone/`) with the map and calling vehicles; V now locks the view while driving; DESIGN.md "Phone, waypoint and view lock (as built)".
- **Traffic and night shifts** (M10 part 1, Jyve's go 2026-12-27, tested in Godot in the cloud): `game/traffic/`, `city_home.gd`, `break_screen.gd`, `saved_game.gd`; values in `traffic_settings.tres` and `night_settings.tres`; DESIGN.md "Shifts and the pizza place (as built)" and "Traffic (as built, part 1)". News events and jammed roads came later, see below.
- **Deliveries, first version** (Jyve's go 2026-12-27, tested in Godot in the cloud): orders taken at the pizza place with the phone, up to three at once, time limits, cooling pizzas, tips, credits saved at the break; `city_delivery.gd`, values in `delivery_settings.tres`; DESIGN.md "Deliveries (as built, first version)". Credits are spent at garages.
- **Traffic hits, kerbs, sidewalks** (Jyve's go 2026-12-27, tested in Godot in the cloud): a hit spins your vehicle and the car, which stops (no damage); the car no longer leaps off kerbs; on foot you no longer stop at them; sidewalks 4.2 m (`fltPavementWidth`), so about 7% less building land; steps into the water no longer flicker. DESIGN.md "Kerbs" and "Hits". The kerb fix is not in VehicleControllers yet.
- **Loading screen** (Jyve's go 2026-12-27, tested in Godot in the cloud): `game/world/city_loading.gd` shows how far the land survey, the trees and the first districts are, with a turning pizza. The freeze at the start was the airport search running on the main thread; it now runs on a worker first. Baked trees are saved in `user://baked_tree_*.res`. Flying or jumping far into a new area can still do that search on the main thread. The search itself is now mostly out of the way, see the next line.
- **Shorter land survey** (Jyve's go 2026-12-28, tested in Godot in the cloud, web build included): the airport search is up to 6 times faster, with every airport where it was, its result is saved for each seed and map, the title starts it early, and every export brings the finished ones for seed 1 (`addons/land_surveys`, on in project.godot); DESIGN.md "Land survey". Also fixed: some walled seeds (8 on the inland map, 42 on the sea with lakes) made the search ask for itself without end. Exports made after a change to the city's scripts or settings take up to half a minute longer.
- **Hoverbike: falls, thrust and walls** (Jyve's go 2026-12-27, tested in Godot in the cloud): nothing falls through the world, Space follows `fltAllowThrust` (-1 nothing, 0 jump, above 0 seconds of thrust; 100 for now), and a wall takes its speed; DESIGN.md "M5 getting around". Only here, not in VehicleControllers. The car and bicycle no longer climb walls and the jetski loses its speed at them: in both repos.
- **Vehicle handling files and test scene** (Jyve's go 2026-12-27, tested in Godot in the cloud): `game/player/handling/*.tres`, tried out in `game/player/test/vehicle_test.tscn` (F6); DESIGN.md "Setting up the handling".
- **Web, phones and touch** (Jyve's go 2026-12-27, tested in Godot and in a web build in the cloud, not on a real phone): a light quality setting that comes on by itself there (`game/settings/light_quality.tres`), the desktop's colours in the web's renderer (`colour.gdshaderinc`), touch controls (`game/ui/touch_controls.gd`), and a picture that adjusts itself to hold 60 frames a second (`LiveQuality`, 2026-12-28; not tried on a real phone or graphics card); DESIGN.md "Web, phones and touch (as built)". A web export must keep Thread Support on.
- **Crashes, garages, factions, fuel and dials** (Jyve's go 2026-12-27, tested in Godot in the cloud): `vehicle_wear.gd`, `city_garages.gd`, `garage_service.gd`, `city_factions.gd`, `ui/dials.gd`, the phone's Factions app; water garages for the jetski on piers (`city_port.gd`); two options, "Spoil the pizzas" and "Damage the vehicle"; DESIGN.md "Crashes, garages and factions (as built)". Not tested: real frame rate, gamepad, a whole shift by hand, so prices and tank sizes are guesses.
- **Fewer shaders on the web** (Jyve's go 2026-12-28, tested in a web build in the cloud, without a graphics card): shared shaders, one mix of lights, and Godot's unused ones skipped (`game/web/`), web and phones only; DESIGN.md "No stutter on the web", "Few shaders". The skipping is made for Godot 4.8: take it out with 4.9. Not tested: a real graphics card or phone.
- **Web stutter** (Jyve's go 2026-12-27, tested in a web build in the cloud, without a graphics card): shaders and close-up sounds are got ready behind the loading cover (`city_warmup.gd`, `CitySound.prepare_next`), the world is loaded in pieces behind the title, and on the web and phones the cover waits for 1.5 s of steady frames; DESIGN.md "No stutter on the web". How long each step takes is printed as `[Timing]` lines (`game/world/load_timings.gd`), in a browser to the developer console.
- **Roundabout lanes and gaps between buildings** (Jyve's go 2026-12-27, tested in Godot in the cloud): traffic keeps to the ring's two lanes; `fltBuildingGap` for each district style, 3 m (1.3 m in the Eixample and gothic quarter); DESIGN.md "Traffic (as built, part 1)" and 3.4.
- **Doubled roundabouts** (Jyve's go 2026-12-27, tested in Godot in the cloud): districts agree on one where two or three lay over each other (`CityLayout.rings_near`); DESIGN.md "Traffic (as built, part 1)".
- **Your own models** (Jyve's go 2026-12-27, tested in Godot in the cloud with stand-in models): ModelOverride for the person, the five vehicles and the traffic; `game/models/`, docs/OWN_MODELS.md. No go yet for trees, containers, lamps, village and city buildings.
- **Buses, big trucks and bus stops** (Jyve's go 2026-12-27, tested in Godot in the cloud): lit shelters along the main roads (`city_bus_stops.gd`), buses that pull in, big trucks with trailers on wide roads and highways; all four can be your own models. DESIGN.md "Traffic (as built, part 1)".
- **Street clutter, benches and road signs** (Jyve's go 2026-12-27, tested in Godot in the cloud): `game/world/street/`, values in `street_settings.tres`; 44 kinds, each swappable (docs/OWN_MODELS.md, "The streets"); DESIGN.md "Things on the streets (as built)". Not tested: real frame rate, a web build with them in.
- **Effects and feel** (Jyve's go 2026-12-28, tested in Godot in the cloud): `game/juice/`, values in `juice_settings.tres`: hits, screen shake (an option), jetski bob, garages, deliveries, pizza steam, wheel spray, widening view, near misses; DESIGN.md "Effects and feel (as built)". Not tested: a real browser or phone, real frame rate, a gamepad, how the two new sounds sound.
- **News events, part 3** (same go, tested in Godot in the cloud): blackout, flash flood, high winds. DESIGN.md "News events (as built, part 3)". Not tested: real frame rate, gamepad, a web build in a browser, flying through the wind by hand.
- **News events, part 2** (same go, tested in Godot in the cloud): police checkpoints, subway strike, illegal street race, faction festival, turf dispute, megacorp lockdown. DESIGN.md "News events (as built, part 2)". Not tested: real frame rate, gamepad, a web build, a whole shift by hand.
- **News events, part 1** (Jyve's go 2026-12-27, tested in Godot in the cloud): one or two a night, with a banner, a News app on the phone and marks on the maps: late match, jammed main roads, closed bridge, fuel shortage, rival chain closed, food critic. `game/news/`, `traffic_jam.gd`; every number in `news_settings.tres`; DESIGN.md "News events (as built, part 1)". Parts 2 and 3 are their own entries. Not tested: real frame rate, gamepad, a web build, a whole shift by hand.
- **Miami map, part 1** (Jyve's go 2026-12-28 for part 1 only, tested in Godot in the cloud): region "Miami" (`region/presets/miami.tres`): coast, bay, long beach island (dwarf art deco), port, keys and the bridges between them. Made with placed areas and roads (docs/DESIGN.md "Placed areas and roads"). The big highways keep to the mainland, behind downtown (`pckHighwayKeepOut`, Jyve 2026-12-28).
- **Miami map, part 2: the homes** (Jyve's go 2026-12-28, tested in Godot in the cloud): two district styles, Suburb and Keys homes (`city_homes.gd`, `city_homes_mesh.gd`; docs/DESIGN.md "Homes"), placed on the Miami map by its areas. Not tested: real fps, driving by hand, web and phone.
- **Miami map, part 3: airport, warehouses, highways** (Jyve's go 2026-12-28, tested in Godot in the cloud): one airport in the middle of the mainland city, warehouse districts round it, and 6 km highway loops on the mainland, all by preset values (docs/DESIGN.md "Placed areas and roads"). Also keeps airports and skyports off placed roads. Known: about 1 in 1,200 test drives clips something on a street corner by a frontage road, as on the other maps. Not tested: real fps, driving by hand, web and phone.
- **Start of a shift: vehicles, loadouts, boxes** (Jyve's go 2026-12-28 for stage 1 only, tested in Godot in the cloud): `game/loadout/`, `ui/start_screen.gd`; you start on the bicycle with nearby orders, buy the car and better boxes; an option lends you all vehicles; DESIGN.md "The start of a shift". Stages 2 to 5 (faction upgrades and trinkets, missions for vehicles, new vehicles, rare ones) have no go. Not tested: a whole shift by hand (so prices are guesses), a gamepad, a phone or browser.
- **Direction arrows on orders** (Jyve's go 2026-12-28, tested in Godot in the cloud): `ui/direction_arrow.gd` in the phone's Orders app; DESIGN.md "Deliveries (as built, first version)". Not tested: a web build, a real gamepad.
- **Steering and forgiving hits** (Jyve's go 2026-12-28, tested in Godot in the cloud): a tap on a key steers a little, holding builds up; two graphs, angle and speed, decide how hard a hit is; options "Steering (keys)" and "Crashes". `game/player/steer_ramp.gd`, `game/player/hits/`; DESIGN.md "How hard a hit is", "Steering keys". Only here, not in VehicleControllers. Not tested: a real gamepad, a phone or browser, real frame rate, a whole shift by hand.
- **Striped cars and vans, and the vehicle kit** (Jyve's go 2026-12-28, tested in Godot in the cloud): seven new kinds in the traffic with faction stripes, four of them to buy; put together from recipes and shared parts in `game/kit/`, each part swappable (docs/OWN_MODELS.md "The vehicle kit"); DESIGN.md "Striped cars and vans, and the vehicle kit (as built)". Not tested: a web build, real fps, a gamepad, a real Blender export, a whole shift by hand (prices are guesses).
- **Vehicle editor** (Jyve's go 2026-12-28, tested in Godot in the cloud): `game/kit/editor/vehicle_editor.tscn`, F6, not reached from the game; puts vehicles together from the kit's parts, with costs per part, colours and a controller (car, hoverbike, jetski, microlight, bicycle, motorbike); docs/VEHICLE_EDITOR.md. The shop asks what the parts cost for the coupe, wedge and vans (Jyve, 2026-12-29). The motorbike isn't for sale or in the traffic. Not tested: saving on Windows, real fps, a gamepad, a real web build, a real Blender export.
- **Golf courses** (Jyve's go 2026-12-29, tested in Godot in the cloud): a rare park over two or three districts with nine holes, ponds, cart paths, a driving range and a clubhouse that orders pizza (`city_golf.gd`, `city_golf_mesh.gd`); DESIGN.md "Golf courses". Not tested: real frame rate, gamepad, web and phones.
- **Title options**: "Subway" and "Sewers" are both off by default (Jyve, 2026-12-24); turn them on there to work on either.
Ferries are a noted later feature. The milestone table is in DESIGN.md section 11.

## 7. Where to look

- [docs/DESIGN.md](docs/DESIGN.md): the full design. Section 11 milestones, section 3.7 region and water, and the "as built" notes for M1, M2 and M3 at the end.
- `game/city/`: layout and data (`city_layout.gd`, `city_gen.gd`, `city_shore.gd`, `city_port.gd`, `city_villages.gd`, `city_settings.gd`, `overrides/`, `region/`).
- `game/world/`: meshing and streaming (`city_streamer.gd`, `city_chunk.gd`, `city_streets.gd`, `city_buildings.gd`, `city_blockout.gd`, `city_placeholders.gd`, `city_mesh_builder.gd`, `city_origin.gd`, `city_night.gd`, and the shaders).
- `game/settings/`, `game/ui/`, `game/title/`: options, menus and the title.
- `tools/city_map.gd`: draws any area to a PNG with ids, water, bands, piers and villages, to tune layout without playing.

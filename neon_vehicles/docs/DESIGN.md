# The vehicles: design

How the vehicles work and what was decided about them. Moved out of BubbleCity's design on 2027-01-01, so "here" in the older parts is BubbleCity. What the city does is in its own
`bubble_city/docs/DESIGN.md`.

## M5 getting around (as built, first pass)

Written in `neon_vehicles/player/` and `game/ui/city_map_view.gd`. Not yet run in Godot when written.

- **Flying stays the start.** The world opens with the fly camera as before; F goes down to the nearest road
  (or, below the ground, to the floor under the camera) on foot, with no vehicle there until the phone
  brings one (Jyve, 2026-12-27). Over a highway's deck, ramp or link it goes down onto that instead, in a lane, facing the way it runs
  (`CityHighways.road_below`); Backspace on a highway does the same. With no road near (the mountains) it is the
  last safe spot if that is close by, or else the ground right there. F again flies off. The fly camera is also the chase camera, so streaming, the floating origin, trains
  and the compass follow it without knowing about the player.
- **Car**: VehicleControllers' `CarController`. **Bicycle**: the same class with a 0.45 m ball, about
  29 km/h (43 sprinting) and a deep lean. **Hoverbike**: VehicleControllers' script in the coding rules, with a
  spring that follows slopes (so it can float at 1.1 m and fit the drains), water as a surface, brakes, and
  the bank on the model only. Space is set by `fltAllowThrust` in `handling/hoverbike.tres` (Jyve 2026-12-27): -1
  nothing, 0 a jump, above 0 the seconds the thruster can be held (100 for now, to reach the skyscraper roofs),
  full again in 3 seconds (`fltThrustRefill`), but only once landed on a street, a roof or water, so nobody flies for good. Walls: see "Hitting walls". **Walking**: a capsule with step-up for kerbs.
- **Solid city**: buildings, container stacks, cranes, village buildings, trench railings and the ground of
  districts with no city are now in the collision (trees are not). The flat plane at height 0 is no longer
  solid in the world, as it would have cut through the drains. The physics engine is Jolt, as in VehicleControllers.
- **No cars in the drains**: three posts across each trench's ramp (2.25 m gaps; the car's ball is 3 m) and
  solid railings. A car that gets below the ground anyway is put back on the road.
- **Water** (swimming and the jetski, Jyve 2026-12-27; tested in Godot in the cloud): the hoverbike crosses it.
  The car and bicycle sink for a moment and are put back on the nearest road. On foot you swim (Shift: faster),
  mountain lakes included. F over open water starts you swimming, with no jetski waiting (Jyve); the phone brings the jetski to
  a swimmer, E gets on and off. Backspace with no road near leaves you swimming there.
- **Out of the water**: walk up a beach, or swim against an edge up to 1.95 m over the water
  (`WalkController.fltClimbReach`): piers, quays, low country banks, and where the parapet opens for a bridge.
  The city's parapet (2.6 m over the water) and the giant sea wall are barriers, with no ladders (Jyve).
- **Hitting walls** (Jyve 2026-12-27; tested in Godot in the cloud): every vehicle can back off a wall at once. How
  much speed a hit costs: "How hard a hit is". The car and bicycle's ball would also grip the wall with its spin and roll
  up it: `CarController._stop_wall_climb`.
- **How hard a hit is** (Jyve 2026-12-28; tested in Godot in the cloud; `neon_vehicles/player/hits/`): a `HitFeel` file holds two graphs,
  multiplied: the angle to the wall (0 sliding along it, 90 straight into it) and the speed. The result, the hardness from
  0 to 1, sets the damage, what the pizzas lose, how long the engine is out and how much the view shakes. The speed lost
  follows the angle graph. Under 30 degrees you slide on with nearly all of it and the nose swings along the wall
  (`fltSwing`), unless you steer into it; only near head-on stops you. `WallTouch` makes one long scrape one hit.
- **Crashes option** (same go): Forgiving (the default), Normal or Tough, one file each (`forgiving.tres`, `normal.tres`,
  `tough.tres`). To add one, duplicate a file, name it and add it to `hit_feels.tres`; the options card lists it by itself.
  Forgiving starts to do damage at about 45 km/h and stalls the engine for half a second at most.
- **Steering keys** (Jyve 2026-12-28; tested in Godot in the cloud; `SteerRamp`): a tap steers a little, holding builds up to the full
  turn, letting go straightens quickly. Per vehicle, in "Steering keys" of its handling file: `fltSteerTap` (what a tap gives,
  0.2 of a full turn), `fltSteerBuild` (0.5 s to the full turn), `fltSteerBack` (0.08 s back). Sticks, pad and touch, steer
  directly. The option "Steering (keys)", Gentle, Normal or Quick, scales the first two (`VehicleOptions.steer_tap`, `steer_time`).
- **Kerbs** (Jyve 2026-12-27; tested in Godot in the cloud): to the car's ball a kerb's edge is a steep little ramp, which
  threw it up to 3.6 m high at 100 km/h. `CarController._stop_kerb_hop` lets it rise only to the kerb's top (steps up to
  `fltKerbHeight`, 0.35 m). Ramps still throw it. On foot, `WalkController._step_up` carries you over a kerb or stairs
  without losing speed, and the model and camera ease over the edge.
- **Not through the world** (Jyve 2026-12-27; tested in Godot in the cloud): open water has no solid bed, so a
  falling hoverbike is stopped at the surface however fast it comes down. Anyone below the ground or the
  water with nothing solid under them is put back within about a quarter of a second (`CityPlayer._catch_fall`): the
  hoverbike up onto the water if that is above it, otherwise onto the nearest road.
- **Ways out along the waterfront** (`CityShoreWays`, Jyve 2026-12-27; tested in Godot in the cloud): each 100 m of
  a built district's shoreline (`fltShoreWayEvery`) has a 30% chance (`fltShoreWays`) of an opening in the parapet:
  a boat ramp, stairs into the water or a sloped beach, each rolled equally. A boat ramp needs clear ground behind it to a
  road or car park, and is paved up to it; where the rolled kind doesn't fit the others are tried. That comes to
  about one every 330 m. They keep clear of bridges, piers, highways and stair holes, have a lamp each side, and
  show on the maps. The jetski runs up them and can back off; a car can drive down a ramp and up again.
  Where the giant sea wall stands there are none on the sea; lakes keep theirs.
- **Jetski**: about 94 km/h, 136 with Shift. Only on water; it grounds on a beach and can back off. The wake is
  a mesh made from where it went, moved with the floating origin.
- **Microlight** (Jyve 2026-12-27; tested in Godot in the cloud): VehicleControllers' microlight, flying by the same
  numbers except the engine's climb (6 m/s instead of 2.5, so it clears the towers: about 4.5 m/s net). Shift runs the engine and
  takes off in about 13 m; S nose up (brakes on the ground, then backs up), W nose down, A / D bank. 5 minutes of
  fuel, refilled in 10 seconds standing on the ground. The phone brings it to a spot with room for its 10 m wings and
  30 m of clear way ahead: by you, or on the nearest road. It lands on streets and roofs, turns away along walls it
  runs into, and in the water it is lost and put back on the nearest road. No damage yet (M10), no wind or thermals.
- **Setting up the handling** (Jyve 2026-12-27; tested in Godot in the cloud): each vehicle has a file in
  `neon_vehicles/player/handling/`, read by the game and by `neon_vehicles/player/test/vehicle_test.tscn`. Open that scene, click
  its top node, run it with F6, change a value and save: the running scene reads the file again at once. The same goes for
  the crash files. Top right it shows the last hit: angle, speed before and after, hardness and what it did. Keys 6 and 7
  go through the Crashes and Steering options there.
- **Streaming**: a body is held still, keeping its speed, while the district under it has no collision yet.
- **Subway**: R boards on foot or with the bicycle or hoverbike.
- **Maps**: a minimap (bottom right, turns with the camera; the phone hides it) and a full map (M; drag, wheel, pad)
  from the same layouts as the city. Stations are white, drain entrances orange, your vehicles blue. The full
  map lays out districts past the built ring on worker threads.
- **Not yet**: street names and addresses on the map (M6), sounds for the vehicles, collision for trees,
  traffic and damage (M10).

## Striped cars and vans, and the vehicle kit (as built)

Jyve's go 2026-12-28 ("both parts please", then "yes please, lets start building" for the kit); tested in Godot in the cloud. From Jyve's pictures,
without real names or logos.

- **In the traffic**: an eighties coupe with scoops, a lifted 4WD van, a low fastback, a boxy two-door, a wagon and a big van with portholes, and a
  wedge of a race car (rare, and among the street racers), in white, black or olive.
- **Stripes** (`CarStripes`, `car_stripes.gdshaderinc`): every faction has its own shape as well as its own colours, so they can be told apart
  without the colours: humans, lines that kick up at the back; Shorts, three slanted blocks; elves, a sweeping curve; greenskins, a zigzag; undead,
  chequers; the others, rings. Besides those, three thin classic lines, or none. In the traffic, most wear those of the faction whose district they come out in.
- **Yours to buy** at the start of a shift, with the stripes picked there for free (only looks: factions don't mind yet). All but the car cost what their parts do (`kit_costs.tres`), at first:

| | Credits | Top speed, with boost | Room, units | |
| --- | --- | --- | --- | --- |
| Car | 600 | 101 km/h, 151 | 20 | |
| Coupe | 1400 | 122 km/h, 184 | 14 | a quicker car |
| Wedge | 3500 | 151 km/h, 227 | 8 | the fastest |
| Big van | 1600 | 90 km/h, 126 | 60 | the slowest |
| 4WD van | 1800 | 97 km/h, 136 | 45 | grips hills, climbs kerbs, over twice as fast through floods |

  You can't move to a vehicle without room for what you carry. The 4WD van is the off-road truck of the vehicle plan: bought, or earned from the Greenskins (see "The truck and the hearse").
- **The kit** (`neon_vehicles/kit/`): a vehicle is a recipe (`recipes/*.tres`): a body, wheels, and parts on the body's named mounts (Engine, Roof, Wing,
  Mirror...). Change one in the Inspector, or duplicate it for a new kind of car and add it to "More vehicles" in `traffic_settings.tres`. Any part can
  be your own model, and so can new ones: neon_shared/docs/OWN_MODELS.md. All of a recipe is joined into one mesh while loading, so each kind is
  still drawn in one go. Up to four axles, or two wheels in line; the back wheels can differ from the front ones.
- **Turning wheels** (Jyve, 2026-12-30): in the traffic `traffic.gdshader` turns the kit's wheels by how far each vehicle has gone (`TrafficCar.fltWheelTurn`), still
  in one go for each kind. The older box-shaped traffic (saloon, bus, lorry...) has plain black wheels with nothing to see turning, so those stay still. Traffic's and your
  own wheels turn at most 0.04 of a turn a frame (`CarController.FLT_WHEEL_STEP`): at speed, spokes would otherwise seem to stand still or go backwards, as in films.

## The cyberpunk vehicles and the era option (as built)

Jyve's go 2026-12-29 ("add the editor first, so can create the 30 cyberpunk vehicles, and add the era options"); tested in Godot in the cloud. From Jyve's 30
pictures, without real names or logos. All 30 are recipes of the kit, with 20 new parts (three of them wheels) besides their bodies, and open in the vehicle editor.

- **Every kind has an era**: old (the seven striped ones), contemporary (saloon, van, bus and the like) or futuristic (these 30). The option
  **Road vehicles** picks: Mixed (the usual), Old, Contemporary or Futuristic. It changes the traffic at once as cars come and go, never what
  you own or can buy. Buses run in every era. If a band's own vehicles (racers, say) have none of the era, it takes the era's ordinary ones. Police
  always have a car to chase in: the interceptor in Futuristic, either in Mixed.
- **City traffic** (any road): wide sports car, crew pickup, off-road coupe, tiny jet car, long hood car, stretched van.
- **Highways only** (Jyve, 2026-12-29: the larger trucks are too big for the streets): the hauler and the tanker. They keep off exits, and fade out where
  the loaded highway ends. In Mixed they are half of the highway's big trucks, in Futuristic all.
- **Outside the city only**: long buggy, small truck, six wheel van, giant camper, rover buggy, open buggy, salt racer, armoured coupe, raised camper, desert
  hauler. They drive on the highways there and on the villages' 6.5 m lanes, which had no traffic before.
- **Only with a band**: engine racer and dragster (street racers), interceptor (police).
- **Police checkpoints and lockdowns** (News): an armoured truck instead of the police car, and an armoured carrier behind a lockdown's row. Always in
  Futuristic, at about half in Mixed, never otherwise.
- **Yours to buy**, 15 of them (`PlayerVehicles`). Prices are what their parts cost; all the numbers are first guesses:

| | Credits | Top speed, with boost | Room, units | |
| --- | --- | --- | --- | --- |
| Long buggy | 2800 | 122 km/h, 165 | 12 | desert buggy, grips and climbs kerbs, fast through floods |
| Small truck | 1500 | 86 km/h, 121 | 40 | tough, kerbs and floods |
| Six wheel van | 2400 | 94 km/h, 122 | 70 | goes nearly anywhere |
| Giant camper | 3600 | 83 km/h, 112 | 80 | highest kerbs |
| Hauler | 9000 | 79 km/h, 99 | 150 | nine metres long; see "The nine metre trucks" |
| Tanker | 8500 | 83 km/h, 99 | 150 | the same, heavier, with the biggest tank |
| Tiny jet car | 1700 | 90 km/h, 198 | 8 | the boost more than doubles its speed, and empties the tank soonest |
| Stretched van | 2200 | 119 km/h, 166 | 50 | low and fast |
| Scrambler | 1100 | 119 km/h, 166 | 5 | kerbs and bad roads |
| Fat tyre bike | 1400 | 126 km/h, 176 | 8 | grips best of the motorbikes |
| Big wheel bike | 2600 | 144 km/h, 202 | 7 | slow to turn |
| Sleek bike | 3200 | 151 km/h, 219 | 5 | turns sharply |
| Light bike | 4500 | 166 km/h, 248 | 4 | the fastest motorbike |
| Jet bike | 3800 | 173 km/h, 294 | 5 | hovers, over water too |
| Jet pod | 5200 | 194 km/h, 311 | 4 | the same, faster and slower to turn |

  Motorbikes drive on the bicycle's controller, the jets on the hoverbike's. Motorbikes and jets may go down into the sewers, but none of the 15 onto the train.
  Each wears its own paint, so no faction stripes. The start screen shows them from the side. The phone lists only those you have. A vehicle's body is
  made the first time you want it, which keeps loading short; the traffic's 23 new shapes add about half a second to loading (in the cloud).
- **The nine metre trucks** (Jyve, 2026-12-29: "Yes, put them on sale"; the numbers are Claude's picks): the hauler and the tanker, the only ones with 150 units of room. In the traffic they still keep to
  the highways; you may take yours anywhere. They turn in about 10 m, so go wide round a street corner. The others roll on a ball in their middle and only that meets walls, which would leave up to 3 m of these
  in a building: their nose, tail and sides feel for walls and cars too (`CarController.fltHalfLength`, `_feel_ends`; on for any vehicle longer than 8 m, `PlayerVehicles.FLT_LONG`). They stand further out at the pizza place, along the kerb, as the
  awning is lower than their roofs (`CityHome.FLT_BAY_LONG`), and are longer than the bay's marking. A vehicle called while a truck is in the way comes further off.
- **Two-tone paint**: a recipe has a second colour, for the parts of a body made for it.

## The vehicle editor (as built)

Jyve's go 2026-12-28; tested in Godot in the cloud. How to use it: [VEHICLE_EDITOR.md](VEHICLE_EDITOR.md).

- **A scene of its own** (`neon_vehicles/kit/editor/vehicle_editor.tscn`, F6), not reached from the game. It writes recipes into the project
  (`own_vehicles/`), so it only saves when run from Godot.
- **Controllers**: a recipe says what drives it: car, hoverbike, jetski, microlight, bicycle, or motorbike (the bicycle's controller with
  `motorbike.tres`: 130 km/h, 181 with boost). The kit got a body and parts for each. The game's own bikes, jetski and microlight are still
  `PlayerModels`' placeholders.
- **Costs** (`kit_costs.tres`): one per part, and a vehicle's is their total. The first numbers are placeholders, set so the coupe, wedge and vans come to
  the shop prices there were. Since then the shop asks those totals for these four (Jyve, 2026-12-29): -2 in `pckPrices`, `loadout_settings.tres`.
- **Colours** are part of the mesh, so a vehicle of its own colour is still one draw in the traffic.
- **In the shop** (Jyve's go 2026-12-29): one ticked "In the shop" (`VehicleRecipe.bolForSale`) is for sale at the start of a shift for what its parts cost, and is
  then a vehicle like the game's own. Not those driven as a jetski or a microlight, which are single bodies made for the game's own.
  `PlayerVehicles.load_own` finds them when the world starts and numbers them after `Rides.Mode`'s own, so every loop over vehicles goes through
  `Rides.vehicles()`. Those numbers move as you make more, so a saved game also keeps their files, and `CourierKit._renumbered` and
  `VehicleWear.restore` go by those. One that was bought stays yours when it is no longer for sale, and is remembered while its file is gone.
- **Not yet**: motorbikes in the traffic, picking the stripes of your own vehicles in the shop.

## Flying craft (as built)

Jyve's go 2026-12-30 ("start round 1"); tested in Godot in the cloud. The parts, the editor and the game's own combinations; what flies over the city is
in "Everyday craft in the air (as built)" below. Look: cyberpunk and Shadowrun, from
Jyve's 20 pictures, without real names or logos. How to use it: [VEHICLE_EDITOR.md](VEHICLE_EDITOR.md) "Flying craft".

- **Made from the vehicle kit**: 20 hulls (`KitFlyer`) and 39 parts (`KitFlyerParts`), all swappable. A recipe driven as `FLYING` has a **role** (`FlyerRoles`), which says where it flies,
  which hulls it may have and whether it may show weapons (police and private security only; the rest have empty mounting points).
- **The game's own** (`FlyerMaker.make(role, number)`): a hull for the role, one of that hull's ways to fly, then the rest from what fits, and colours. The same number always gives the same craft, so the
  traffic only needs to keep a number. It takes about 10 ms, 25 ms for a cargo ship.
- **Safe** (`FlyerCheck`), measured on the real parts, so your own models count too: something lifts it, the same on both sides and near the middle (a plane has wings, a blimp gas); turning blades hit nothing; no two
  large parts share a place; nothing hangs under the landing gear. One that fails is made again, and the plainest of each hull always passes.
- **Skids, not wheels** (Jyve, 2026-12-30): everything the game makes up lands on skids, but for planes (they need wheels for a runway), skycranes (their long legs stand clear of the container), cargo ships (feet) and blimps. The ready-made ones too. Wheels and feet are still parts in the editor.
- **29 ready-made ones** in `neon_vehicles/kit/recipes/`. Costs of parts are guesses.
- **Heights** (Jyve): personal craft and taxis between the towers, larger ones just above the roofs, couriers higher, cargo ships highest.
- **Not yet**: flying one yourself.

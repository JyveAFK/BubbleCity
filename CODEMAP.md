# BubbleCity code map

Where things are, so you can open two or three scripts instead of searching. **The city's scripts are in [bubble_city/CODEMAP.md](bubble_city/CODEMAP.md)**, the shared ones in
[neon_shared/CODEMAP.md](neon_shared/CODEMAP.md). Status, repos and rules are in [handover.md](handover.md); the design is in [bubble_city/docs/DESIGN.md](bubble_city/docs/DESIGN.md).
**Keep the city's map current:** a PR that adds, moves, renames or repurposes a script updates it.

## The flow

Play starts `bubble_city/maps/city_start.tscn` (`CityStart`): pick, make or change a map. From there `bubble_city/city_demo.tscn` (`CityVisit`, a `CityWorld`): the city alone, to fly
round, and Esc back. A game has its own title, which can use the same map cards, and its world extends `CityWorld` instead.
The world sets up `CityGen` with a `CityLayout`, then `CityStreamer` asks for each district cell near the camera.
On a worker thread: `CityLayout.make_cell` makes a `CityCellData` (plain data), then `CityBlockout`, `CityStreets` and `CityBuildings` fill `CityMeshBuilder` arrays from it.
On the main thread: `CityChunk` turns those arrays into meshes (and collision when the camera is near) and the streamer adds it to the scene.
`CityOrigin` shifts everything when the camera strays far (floating origin).

## Four parts that stay apart

Jyve, 2027-01-01: the city, the vehicles and each game are projects of their own. **The city and the vehicles never name each other or a game; the game names both and joins them up.** Each part has one folder, at the same path in every project that has it, and `neon_shared/tools/check_layers.gd` checks who names whom:

| Folder | Its own repository | May name |
| --- | --- | --- |
| `bubble_city/`, `addons/land_surveys/` | this one | itself and shared |
| `neon_shared/`, `addons/model_override/` | [NeonShared](https://github.com/JyveAFK/NeonShared); a fixed copy here | only itself |
| `neon_vehicles/` (not here) | [NeonVehicles](https://github.com/JyveAFK/NeonVehicles) | itself and shared |
| `game/` (not here) | each game's own | everything |

**Change a fixed copy in its own repository, never here.** `parts.cfg` says which version it is; `neon_shared/tools/parts.gd` checks that nobody changed it, and brings in a newer one (how: the top of that script).

What the city needs from a game it asks for through something of its own, which does nothing until the game fills it in:

- `TrafficFleet.objNow` (which vehicles drive and park), `SkyFleet.objNow` (which craft fly) and `BoatFleet.objNow` (which boats sail far out). With none, as here, the roads, the sky and the open water are empty. The ferries are the city's own. The shuttle up to the neighbourhood in the sky looks as `SkyFleet.shuttle` says; without one there is no shuttle.
- `StreetEvents` (news on the streets), `Rider` (whoever is out in the city) and `CityWorld` (the world): a game extends them.
- `CityOptions` holds the options the city reads; a game extends it, and saves them. `StartUp` runs the script named in the project settings as `game/start_up`, if there is one; here that is `bubble_city/maps/city_start_options.gd`.
- `CityMapsMenu` (Change map) asks about saved games through functions a game fills in (`_games_on`, `_note_on`).

# BubbleCity

A procedurally generated, endless cyberpunk city for games to build on, in Godot 4.8 with GDScript. The design is in
[bubble_city/docs/DESIGN.md](bubble_city/docs/DESIGN.md).

The pizza game that grew up here is a project of its own since 2027-01-01, and so are the vehicles: [NeonVehicles](https://github.com/JyveAFK/NeonVehicles).

## Trying it

Press Play for the start screen (`bubble_city/maps/city_start.tscn`): pick Seattle, Miami or another map, the city number (seed), the time and the weather, and whether the
city has highways, giant walls, a subway and sewers, then fly there. Esc comes back. **New map** makes one from scratch and **Edit terrain live** changes the land of any map;
both are kept as maps of your own. **Save to a file** and **Open a map file** take one of those to another project, as each project keeps its own maps.
There are no cars or flying craft, as those come from the game that uses the city.

You fly over an endless city blockout: ground coloured by band (city, farmland, plains,
desert, mountains) with water a little lower, road ribbons by class (arterials orange,
diagonal avenues magenta, streets blue-grey, alleys brown), roundabout discs, amber posts at
traffic lights, block slabs tinted by district style, and one box per lot, its height from
the district's height profile (lit window bands at night). Cells are made on worker threads
round you, nearest first, and the floating origin keeps everything exact however far out
you go.

| Control | Keyboard / mouse | Pad |
| --- | --- | --- |
| Fly forward / back / sideways | W A S D, arrow keys | left stick |
| Up / down | E or Space / Q or C | RB / LB |
| Fast (x5) | hold Shift | A |
| Slower / faster (walking pace to ~1 km/s) | mouse wheel | |
| Look around | hold right mouse | |
| District borders and cell ids | B | |
| Teleport to coordinates (`x, z` in metres, `1000km, 0`, or `cell 12, -3`) | T | |
| Jump 10 / 100 / 1000 km ahead | 1 / 2 / 3 | |
| Show / hide the debug overlay (hidden at the start; it lists these keys too) | F3 | |
| Back to the start screen | Esc | Start |

The overlay shows the seed, time and region, the true world position (64-bit, exact a
thousand kilometres out), the district id, style and density under you, land or water and
band, cells built and being made, the ring size, and the floating origin's shifts.

The compass at the top right turns with the camera: the top is the way you face, N is pink, and
the blue hand points to world 0, 0 with the distance under the dial.

**Editing the look:** the `Sun` and `WorldEnvironment` are nodes in
`bubble_city/city_demo.tscn`, using `bubble_city/world/night_environment.tres`. The time of night only sets
the sky, fog and ambient colours and the Sun's angle, colour and energy; everything else is
as edited. Untick `bolTimeSetsLook` on the top node to leave them exactly as
edited.

**Map tool:** `godot --headless -s bubble_city/tools/city_map.gd -- --area=0,0,4000 --preset=2` draws the
area to `user://city_map.png` from the same layout (see the script's header for options).

## Layout

| Path | What |
| --- | --- |
| `bubble_city/maps/` | The start screen, and the cards to pick, make, save and open a map |
| `bubble_city/city_demo.tscn`, `bubble_city/world/city_world.gd` | `CityWorld`: the city by itself: Sun, WorldEnvironment; fly camera, floating origin, city streamer, overlay, teleport, loading cover |
| `bubble_city/world/night_environment.tres` | The night environment (edit it here) |
| `bubble_city/world/city_night.gd` | `CityNight`: times of night and the clock's day (colours and light angle) |
| `bubble_city/world/city_origin.gd` | `CityOrigin`: the floating origin (whole metres, shifts in 400 m steps, `origin_shifted`) |
| `bubble_city/world/city_streamer.gd` | `CityStreamer`: cells in a ring round the camera, made on worker threads |
| `bubble_city/world/city_blockout.gd`, `city_chunk.gd`, `blockout.gdshader` | The M1 blockout: mesh arrays per cell, the chunk node, the material |
| `bubble_city/world/city_ground.gd`, `ground_grid.gdshader` | `CityGround`: the endless grid plane (title ground; the world's horizon) |
| `bubble_city/camera/fly_camera.gd` | `FlyCamera`: the free-fly camera |
| `bubble_city/city/city_settings.gd`, `.tres` | `CitySettings`: seeds, cells, roads, styles, region, overrides, streaming |
| `bubble_city/city/city_layout.gd` | `CityLayout`: one district cell's layout on demand (Voronoi, roads, junctions, blocks, lots, addresses) |
| `bubble_city/city/city_cell_data.gd` | `CityCellData`: the layout data (roads, junctions, blocks, lots) |
| `bubble_city/city/city_district_style.gd` | `CityDistrictStyle`: one style's grid, lots and height profile |
| `bubble_city/city/city_geom.gd`, `city_names.gd` | Convex polygon helpers; made-up street names |
| `bubble_city/city/region/` | `CityRegion` (land, water, bands, density), `CityRegionPreset`, `CityRegionEdge`, presets |
| `bubble_city/city/overrides/` | `CityCellOverride`, `CityBlockOverride`, `CityWaterOverride`, `CityOverrideProvider` |
| `bubble_city/city/city_gen.gd` | `CityGen`: the one place the game asks about the city (ground height, overrides from scripts) |
| `neon_shared/` | A fixed copy of [NeonShared](https://github.com/JyveAFK/NeonShared): what the city and the vehicles both use: `Rider`, `ViewOptions`, `CityControls` (input actions), `Ui` helpers, `ConfirmPopup` |
| `bubble_city/tools/city_map.gd` | The PNG map tool |

## Using it in a game

Copy `bubble_city/`, `addons/land_surveys/` and [NeonShared](https://github.com/JyveAFK/NeonShared)'s two folders to the same paths in the game, and list them in its `parts.cfg` (NeonShared says how).
The game's world extends `CityWorld`; what else it can fill in is in [CODEMAP.md](CODEMAP.md), "Four parts that stay apart".

## Coding rules

VehicleControllers' type prefixes (`flt`, `int`, `bol`, `str`, `vc2`, `vc3`, `nod`, `dic`,
`arr`, `col`, `res`, `mat`, `msh`, `ev`, `cb`, `obj`...) and an explicit type on every
declaration, e.g. `var intHealth: int = 100`. Never `:=`. Code copied from SolarPunkGlider is
converted as it comes in.

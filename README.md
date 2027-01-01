# BubbleCity

A procedurally generated, endless cyberpunk city for a night-shift pizza courier game, built
in Godot 4.8 with GDScript. This project covers the city generation only. The design is in
[bubble_city/docs/DESIGN.md](bubble_city/docs/DESIGN.md).

## Status

**M1, infinite explorable city (flat blockout)** (this branch), on top of M0 (title,
options, pause, loading cover, fly camera, city settings).

Press Play. The title comes up over the empty ground. **Continue** carries on your saved game; **Your saves** has all of them, map by map. **New game**
asks for night shifts or exploring (at a time of night you pick, or following the machine's clock), the weather and
the map; **Change map** has the regions with a picture of each and the city number (the seed). The seed starts at 1 and
stays as you last set it, from launch to launch; **Previous** brings back the one before the last change, **Random** rolls one.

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
| Slower / faster (walking pace to ~1 km/s, kept between sessions) | mouse wheel | |
| Look around | hold right mouse | |
| District borders and cell ids | B | |
| Teleport to coordinates (`x, z` in metres, `1000km, 0`, or `cell 12, -3`) | T | |
| Jump 10 / 100 / 1000 km ahead | 1 / 2 / 3 | |
| Show / hide the debug overlay (hidden at the start; it lists these keys too) | F3 | |
| Menu (pause: resume, options, back to the start, back to title) | Esc | Start |

Getting around (M5):

| Control | Keyboard / mouse | Pad |
| --- | --- | --- |
| Down to the street (over water: into it, swimming) / fly again | F | D-pad down |
| Get on / off a vehicle | E | Y |
| Walk or swim, or throttle, brake and steer | W A S D, arrow keys | left stick (triggers drive too) |
| Run, sprint, boost | Shift | RB |
| Jump, hoverbike thruster (hold) | Space | A |
| Hoverbike slide | Ctrl | B |
| Microlight: engine and take-off / nose up, brake / nose down / turn | Shift / S / W / A D | RB / left stick |
| Look round | mouse | right stick |
| Board / leave a subway train | R | X |
| Phone: map, calling your vehicles, minimap on or off | Tab | D-pad up |
| The gadget fitted to your vehicle, if it has a key (night sight, side step) | X | D-pad right |
| Lock the view while driving | V | R3 |
| Back on the nearest road, if stuck | Backspace | |
| Full map | M | Back |

Every key can be changed in Options.

The overlay shows the seed, time and region, the true world position (64-bit, exact a
thousand kilometres out), the district id, style and density under you, land or water and
band, cells built and being made, the ring size, and the floating origin's shifts.

The compass at the top right turns with the camera: the top is the way you face, N is pink, and
the blue hand points to world 0, 0 with the distance under the dial.

**Editing the look:** the `Sun` and `WorldEnvironment` are nodes in `game/world.tscn` (and
`game/title.tscn`), sharing `bubble_city/world/night_environment.tres`. The time of night only sets
the sky, fog and ambient colours and the Sun's angle, colour and energy; everything else is
as edited. Untick `bolTimeSetsLook` on the World (or Title) node to leave them exactly as
edited.

**Map tool:** `godot --headless -s bubble_city/tools/city_map.gd -- --area=0,0,4000 --preset=2` draws the
area to `user://city_map.png` from the same layout (see the script's header for options).

## Layout

| Path | What |
| --- | --- |
| `game/title.tscn`, `game/title/title_scene.gd` | Title scene: Sun, WorldEnvironment, camera circling, `TitleMenu` |
| `game/world.tscn`, `game/courier/pizza_world.gd` | The pizza game's world: the city's (below) with you, the deliveries and the rest |
| `bubble_city/city_demo.tscn`, `bubble_city/world/city_world.gd` | `CityWorld`: the city by itself: Sun, WorldEnvironment; fly camera, floating origin, city streamer, overlay, teleport, loading cover |
| `bubble_city/world/night_environment.tres` | The night environment both scenes use (edit it here) |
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
| `neon_vehicles/` | The vehicles: a fixed copy of [NeonVehicles](https://github.com/JyveAFK/NeonVehicles) (`parts.cfg`) |
| `neon_shared/` | A fixed copy of [NeonShared](https://github.com/JyveAFK/NeonShared): what the city and the vehicles both use: `Rider`, `ViewOptions`, `CityControls` (input actions), `Ui` helpers, `ConfirmPopup` |
| `game/settings/` | `GameSettings` (saved options, seed, time, region) |
| `game/ui/` | `TitleMenu`, `NewGameMenu`, `MapsMenu`, `TabbedCard`, `OptionsMenu`, `PauseMenu` |
| `bubble_city/tools/city_map.gd` | The PNG map tool |

## Coding rules

VehicleControllers' type prefixes (`flt`, `int`, `bol`, `str`, `vc2`, `vc3`, `nod`, `dic`,
`arr`, `col`, `res`, `mat`, `msh`, `ev`, `cb`, `obj`...) and an explicit type on every
declaration, e.g. `var intHealth: int = 100`. Never `:=`. Code copied from SolarPunkGlider is
converted as it comes in.

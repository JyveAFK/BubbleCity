# BubbleCity

A procedurally generated, endless cyberpunk city for a night-shift pizza courier game, built
in Godot 4.8 with GDScript. This project covers the city generation only. The design is in
[docs/DESIGN.md](docs/DESIGN.md).

## Status

**M0, project skeleton** (this branch): title screen, options, pause menu and loading cover
adapted from [SolarPunkGlider](https://github.com/JyveAFK/SolarPunkGlider) (desktop only),
an empty, endless flat ground at night with a free-fly camera, and the city settings resource
with the master seed.

Press Play. The title screen comes up with the camera drifting over the empty ground: pick a
city seed and a time of night (dusk, midnight or just before dawn; the view eases to it), then
Start. The loading cover comes up, then you fly over flat gridded ground that goes on forever.

| Control | Keyboard / mouse | Pad |
| --- | --- | --- |
| Fly forward / back / sideways | W A S D, arrow keys | left stick |
| Up / down | E or Space / Q or C | RB / LB |
| Fast (x5) | hold Shift | A |
| Slower / faster (walking pace to ~1 km/s, kept between sessions) | mouse wheel | |
| Look around | hold right mouse, or Tab to capture the mouse | |
| Menu (pause: resume, options, back to the start, back to title) | Esc | Start |

Every key can be changed in Options.

## Layout

| Path | What |
| --- | --- |
| `game/title.tscn`, `game/title/title_scene.gd` | Title scene: night view, camera circling, `TitleMenu` |
| `game/world.tscn`, `game/world/world.gd` | World scene root: ground, fly camera, HUD line, pause, loading cover |
| `game/world/city_night.gd` | `CityNight`: the times of night (sky, fog, moon), shared by title and world |
| `game/world/city_ground.gd`, `ground_grid.gdshader` | `CityGround`: the M0 flat ground that follows the camera (M1 replaces it) |
| `game/camera/fly_camera.gd` | `FlyCamera`: the free-fly camera |
| `game/city/city_settings.gd`, `.tres` | `CitySettings`: master seed and stable sub-seeds (system, cell, block) |
| `game/city/city_gen.gd` | `CityGen`: the one place the game asks about the city; `ground_height()` is 0 until M4 |
| `game/settings/game_settings.gd` | `GameSettings`: saved options (`user://settings.cfg`), seed and time of night |
| `game/settings/city_controls.gd` | `CityControls`: default input actions |
| `game/ui/` | `Ui` look helpers, `TitleMenu`, `OptionsMenu`, `PauseMenu`, `ConfirmPopup`, `LoadingCover` |

## Coding rules

VehicleControllers' type prefixes (`flt`, `int`, `bol`, `str`, `vc2`, `vc3`, `nod`, `dic`,
`arr`, `col`, `res`, `mat`, `msh`, `ev`, `cb`, `obj`...) and an explicit type on every
declaration, e.g. `var intHealth: int = 100`. Never `:=`. Code copied from SolarPunkGlider is
converted as it comes in.

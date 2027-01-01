# BubbleCity code map

A one-page guide to where things are, so you can open two or three scripts instead of searching.
The scripts of each part are in that part's own code map; the rest of this page is the pizza game's.
Status, repos and rules are in [handover.md](handover.md); the design is in [bubble_city/docs/DESIGN.md](bubble_city/docs/DESIGN.md).
**Keep this file current:** a PR that adds, moves, renames or repurposes a script updates it.

## The flow

Title (`game/title/title_scene.gd`) saves the choices, then loads `game/world.tscn` (`game/courier/pizza_world.gd`).
The world sets up `CityGen` with a `CityLayout`, then `CityStreamer` asks for each district cell near the camera.
On a worker thread: `CityLayout.make_cell` makes a `CityCellData` (plain data), then `CityBlockout`, `CityStreets` and `CityBuildings` fill `CityMeshBuilder` arrays from it.
On the main thread: `CityChunk` turns those arrays into meshes (and collision when the camera is near) and the streamer adds it to the scene.
`CityOrigin` shifts everything when the camera strays far (floating origin).
`PizzaWorld` extends the city's world (`bubble_city/world/city_world.gd`) with everything of the game.
`CityPlayer` (F) puts you on the street and carries the same camera behind you, so everything above keeps following the camera.

## Four parts that stay apart

Jyve, 2027-01-01: the city, the vehicles and the pizza game are projects of their own. **The city and the vehicles never name each other or the game; the game names both and joins them up.** Each part has one folder at the top of the project, and `neon_shared/tools/check_layers.gd` checks who names whom:

| Folder | Its code map | Its own repository | May name |
| --- | --- | --- | --- |
| `bubble_city/`, `addons/land_surveys/` | [bubble_city/CODEMAP.md](bubble_city/CODEMAP.md) | this one | itself and shared |
| `neon_vehicles/` | [neon_vehicles/CODEMAP.md](neon_vehicles/CODEMAP.md) | [NeonVehicles](https://github.com/JyveAFK/NeonVehicles) | itself and shared |
| `neon_shared/`, `addons/model_override/` | [neon_shared/CODEMAP.md](neon_shared/CODEMAP.md) | [NeonShared](https://github.com/JyveAFK/NeonShared) | only itself |
| `game/` | below | NeonPizza (private); here only until Jyve has checked it there | everything |

**`neon_vehicles/` and `neon_shared/` are fixed copies here.** `parts.cfg` says which version each is. Change them in their own repository, never here; `neon_shared/tools/parts.gd` checks that nobody did, and brings in a newer version (how: the top of that script).

What the city or the vehicles need from a game they ask for through something of their own, which does nothing until the game fills it in:

- `TrafficFleet.objNow` (which vehicles drive and park), `SkyFleet.objNow` (which craft fly), `WreckRules.resNow` (what wrecking does), `VehicleEditor.cbIsSold`: filled in by `GameLinks.join()` (`game/fleet/`), first thing in `GameSettings.setup()`.
- `StreetEvents` (news on the streets), `Rider` (you), `CityWorld` (the world): the game extends them as `CityNews`, `CityPlayer`, `PizzaWorld`.
- `CityOptions` and `VehicleOptions` hold the options each reads; `GameSettings` saves them all. `StartUp` runs the script named in the project settings as `game/start_up`, so a scene of the city's or the vehicles' own gets the options too.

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

- `model_showroom.tscn` (+ `model_showroom.gd`): look over all of them without the city (F6). The ids in the Models dock come from `neon_vehicles/models/vehicle_slots.tscn` and `bubble_city/world/street/street_slots.tscn`.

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

## game/news/ (news events)

- `city_news.gd`: the news itself: plans the night's events, announces, starts and ends them (`announced`, `started`, `ended`), and answers what they do to traffic, orders and fuel (`traffic_times`, `more_orders`, `critic`, `is_dry`...). `start_now(kind)` by hand.
- `news_settings.gd` (+ `news_settings.tres`): how many a night, and the numbers a few kinds need. The kinds are missions (`game/missions/list/`); `news_kind.gd`: their hours, words and effects.
- `news_event.gd`: one event of tonight. `news_place.gd`: finds where it is, on a worker (`find`): areas, jammed roads, bridges, checkpoints, lockdowns, a race's route.
- `news_barriers.gd`: the barriers, boards, police cars, armoured trucks and arms, and letting you through a checkpoint; the police pass and the lanyard.
- `news_blackout.gd`: takes the power from a district (`CityChunk.set_dark`; `bubble_city/world/power.gdshaderinc` in the shaders). `news_flood.gd` (drawn with `bubble_city/world/flood.gdshader`): the water over the streets, `surface()` for who is in it. `news_wind.gd`: high winds on the microlight, the rain and the sound.
- `news_dust.gd` (`NewsDust`): a dust storm in the desert: sand, wind, and how thick the fog gets (World asks). `sand_mound.gd` (`SandMound`): what moves under the sand. The desert's news is `NewsKind.bolDesert`, planned each shift by `CityNews._plan_desert`.
- `news_map_marks.gd`: draws all of it on the maps.
- In `game/ui/`: `news_banner.gd` (the banner), `news_label.gd` (the line under the clock), `phone/phone_news_app.gd` (the News app).

## game/juice/ (effects and feel)

- `game_juice.gd`: the hub. Watches the signals of the others (`VehicleWear.bumped`, `CityTraffic.you_hit`, `StreetThings.knocked_over`, `CityDelivery.delivered`) and sets off what follows; they know nothing of it.
- `juice_settings.gd` (+ `juice_settings.tres`): every number: hits, shake, widening, spray, steam, near misses, the delivery card, sounds.
- `juice_bursts.gd`: particles that go off once at a spot (`play`): sparks, bits, splash, confetti, fireworks, flash. Also makes the steam and the wheel spray (`make_steam`, `make_wheel_spray`). All made at the start, for `city_warmup.gd`.
- `ride_trail.gd`: carries the steam and the spray along with you. `view_feel.gd`: the shaking and the widening view.
- `wreck_fires.gd`: a few fires for the last cars you crushed.
- `garage_show.gd`: fuel drops from pump to tank, spanners and sparks round a repair, and its flash. `near_miss.gd`: the whoosh of a car you just miss.
- `delivery_fuss.gd`: the card on the screen when you deliver: words, coins, credits counting up.

## The rest of the game

- `game/title/title_scene.gd`, `game/ui/`: title, options, pause, the "too bright" screen (`ui/too_bright_screen.gd`: machine time by day); `ui/direction_arrow.gd`: a small arrow with its letters for a list, one of eight directions, turning with the view like the compass (the phone's orders). `ui/city_map_view.gd`: the minimap, the full map (M5) and the phone's map (`open_on`), with street names, pizza shops, landmarks, airports, service stations, the doors of the orders you carry and your waypoint (M6; click to set it); `ui/city_map_cell.gd`: one district drawn on it. The title also starts the land survey of the city picked in its menu (`_survey_ahead`).
- `game/ui/title_menu.gd`: the title's cards: Continue (or Play), the city played last in a few words. `ui/saves_menu.gd` (`SavesMenu`): Your saves: pick a map, see every save on it, carry on with, name or delete one. `ui/new_game_menu.gd`: New game (night shifts or exploring, weather, loops, subway, sewers). `ui/maps_menu.gd`: Change map (region and seed, your own maps, "Edit terrain live", "New map", "Edit layout"; the names come from `CityRegionPreset.STR_PRESET_NAMES` and `OwnMaps`). `ui/new_map_menu.gd` (`NewMapMenu`): the card that makes a map from scratch, or changes the layout of one; `ui/land_line_edit.gd` (`LandLineEdit`) is the line on it that you draw the land with.
- `game/ui/options_menu.gd` (`OptionsMenu`): the options card, one function for each tab (Sound, Picture, Driving, Controls, Testing). `ui/tabbed_card.gd` (`TabbedCard`): the card under it, with the tabs and Back always in view; made to be copied to other games, see `docs/OPTIONS_SCREEN.md`.
- `game/ui/dials.gd`: the dials for speed, fuel and height, and the damage plate.
- `game/ui/start_screen.gd`: the start of a shift: pick a vehicle and a loadout, configure and buy, put on trinkets, change the stripes or repaint one from a mission (shown by `ui/stripes_preview.gd`, + `stripes_preview.gdshader`); opened by `PizzaWorld` (`_open_start`, `_start_shift`), and `CityPlayer.start_shift` puts you at the pizza place.
- `game/ui/break_screen.gd`: the break between shifts. `ui/shift_label.gd`: the time and what is left of the shift, under the compass. `ui/orders_label.gd`: the orders you carry, under that.
- `game/ui/touch_controls.gd`: the stick and buttons on a touch screen, for flying, walking and each vehicle; they press the same input actions as the keys. Their names in prompts: `GameSettings.prompt_text`.
- `game/settings/saved_game.gd`: the saved games, one for each city (map and seed) in `user://saves/` (written at the break, carried on from the title). `list` gives them all, `night` one, `rename` and `delete` change one; moves an older version's `user://night.cfg` in.
- `game/ui/phone/`: the phone (Tab), with the game running on behind it. `city_phone.gd`: raising it, its row of apps, the pad, the shared look. `phone_app.gd`: what an app is. `phone_orders_app.gd` (taking orders, answering a mission's job on a `phone_errand_card.gd`, the ones you carry, and the arrows with the rough way to each), `phone_map_app.gd`, `phone_vehicles_app.gd` (bringing vehicles, their fuel and damage, paying at a garage, the way to one), `phone_factions_app.gd` (the bar graph of your standing), `phone_trinkets_app.gd` (what you have earned and wear; changing it at the pizza place).
- `game/settings/game_settings.gd`: saved options (view, volumes, fly camera, time of night), on top of `ViewOptions` and `CityOptions`.

## Where to start for common jobs

- Change or add a mission, news event or phone request: the mission editor, `game/missions/editor/mission_editor.tscn`. A new setting for them: docs/MISSION_EDITOR.md, "Adding a setting".
- Change what wrecked things cost, or how heavy a car can be crushed: `game/missions/wreck_settings.tres`.
- Change how much a vehicle carries: "Carries" in the vehicle editor. Add a larger item: `game/loadout/items/`.
- Change or add an upgrade: `game/loadout/loadout_settings.tres`. A trinket: `game/trinkets/trinket_settings.tres`. How often jobs come by phone: `game/missions/mission_settings.tres`.
- Change what the coupe, wedge or vans cost: the parts' costs, in the vehicle editor. The car's price, boxes or how far bicycle orders go, or add a box: `game/loadout/loadout_settings.tres`.
- Change what deliveries pay, how long you have or how fast a pizza cools: `game/courier/delivery_settings.tres`. Spoil a pizza some other way: `CityDelivery.spoil`. How many orders are for larger goods: `fltGoods` there; the goods themselves: `game/loadout/items/`.
- Change the effects (sparks, shake, steam, spray, near misses, the delivery card): `game/juice/juice_settings.tres`; how a burst looks, `juice_bursts.gd`; how many particles on the web and phones, `fltEffects` in `light_quality.tres`. The jetski's bob and bounce: `neon_vehicles/player/handling/jetski.tres`.
- Change how hard crashes are, or add a Crashes option: `neon_vehicles/player/hits/`. How quickly the keys steer: "Steering keys" in `neon_vehicles/player/handling/`. Hard landings, smoke or how long a tank lasts: `neon_vehicles/player/wear_settings.tres`. Garage prices: `game/courier/garage_settings.tres`. What factions pay attention to: `game/courier/faction_settings.tres`. How many garages: `fltGarages` and `fltWaterGarages` in `city_settings.tres`.
- Change the stains, skid marks, scorches and pasted posters: how many, `fltStains` and `fltPasted` in `street_settings.tres`, "Skid marks and scorches" in `juice_settings.tres`; which and how large, the top of `city_stains.gd`; how they look, `bubble_city/decals/`.
- Swap in your own models, or give a new kind of thing an id: [neon_shared/docs/OWN_MODELS.md](neon_shared/docs/OWN_MODELS.md); `OwnModels` and a ModelSlot in `vehicle_slots.tscn` or `street_slots.tscn`.
- Change how many news events a night has: `game/news/news_settings.tres`. The events themselves, or a new one: the mission editor. A new effect: a value in `news_kind.gd` and where it is felt, asked of `CityNews`.
- Add a screen to the phone: extend `PhoneApp` (`ui/phone/phone_app.gd`) and add it with `nodPhone.add_app` in `PizzaWorld._add_to_ui`.
- Add an option: `game_settings.gd`, its tab's function in `ui/options_menu.gd`, and where it is read (`docs/OPTIONS_SCREEN.md`).
- Change the desert: homesteads and how often there is a service station, the constants at the top of `city_desert.gd`; where it begins, `fltDesertAt` in the region presets; its orders, "Desert" in `game/courier/delivery_settings.tres`; its jobs and news, the missions with "Out in the desert" ticked; its traffic, `fltDesert` in `traffic_settings.gd`.

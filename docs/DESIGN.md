# The pizza game: design

How the game on top of the city works and what was decided about it. The city's own design is in [bubble_city/docs/DESIGN.md](../bubble_city/docs/DESIGN.md), the vehicles' in
[neon_vehicles/docs/DESIGN.md](../neon_vehicles/docs/DESIGN.md).

## Phone, waypoint and view lock (as built)

Jyve, 2026-12-27; tested in Godot in the cloud. In `game/ui/phone/`, `city_waypoint.gd` and `city_player.gd`.

- **Phone**: Tab (D-pad up) holds it up on the right; Tab or Esc puts it away. The game runs on and the keys still
  drive; only the mouse is the phone's. Flying, you look round with the right mouse button. Each screen is a `PhoneApp`.
- **Orders app**: see "Deliveries (as built, first version)".
- **Map app**: the city's own map, with you kept in the middle until you drag it. Click a delivery's number or
  any spot to set the waypoint; click its pin to clear it. The full map (M) takes clicks too. There is no route
  to a waypoint over 4 km off until you get nearer, only its pin. The button at the top shows or hides the
  minimap, and is remembered.
- **Factions app**, and paying at a garage in the Vehicles app: see "Crashes, garages and factions (as built)".
- **Vehicles app**: a button each, greyed out with the reason if one can't come ("Needs water", "Slow down
  first", "No room here"). This is the only way they come. One stays where you leave it;
  a teleport puts away all but the one you are on.
- **Pad**: the D-pad steps through the phone's buttons, X presses, Start puts it away. It can't click a spot on
  the map; "Next delivery" steps through the deliveries instead.
- **View**: in a vehicle, what you look round turns with the vehicle, holds for 1.5 seconds and drifts back over
  about 4 (`FLT_LOOK_HOLD`, `FLT_DRIFT`, `FLT_DRIFT_MAX` in `city_player.gd`). V (R3) locks it where it is; you can
  still move it with the mouse. V again, or getting off, lets it go.

## The title screen (as built)

Jyve's go 2026-12-29, after NoisyRacer's: carrying on takes one press, and the settings only show for a new game.

- **With a saved game** Continue is the big button and has the focus, under the night, shift, map, credits and vehicle it
  carries on with. It leads to the start-of-shift screen, as after a break (Jyve's choice, rather than straight out).
- **Without one** it is Play, with the map and kind of game as last set, which the line under it names.
- **New game** (`NewGameMenu`): the map, Night shifts or Explore, the weather, and behind "More" the big loops, subway and
  sewers. Night shifts is the full night; Explore is every other time of night, asked for only then, as only the full night
  has shifts and is saved. If the picked city has a saved game it says that a new one replaces it at the first break.
- **A save for each city** (Jyve's go 2026-12-29). A city is a map and its city number, and has one saved game with its own
  nights, credits, vehicles and standing; the loops, subway, sewers and weather are kept in it, not part of which city it is.
  Continue carries on in the city saved last; "Your saves" (`SavesMenu`) has all of them. Change map says whether the city looked at has one. They are `user://saves/<map>_<number>.cfg`; the one saved game
  of older versions (`user://night.cfg`) becomes its city's by itself, and stays as `night.cfg.bak`.
- **Your saves** (`SavesMenu`, Jyve's go 2026-12-30): the maps on the left with how many saves each has; the picked map's
  saves on the right, the one played last first, with the next shift, credits, vehicles and when it was saved. Each can be
  carried on with, named or deleted. It opens on the map played last, and looking round changes nothing. A name is up to 32
  letters, kept in the save (`meta/name`), and belongs to the city: it stays through later breaks, and through a new game
  that replaces the save; an empty one gives the city number back. Deleting asks first, with "Keep it" ready, and is for good.
- **Change map** (`MapsMenu`): the regions, each with a picture, and the city number (the seed). Only "Use this map" changes
  anything, so looking round never sets off the land survey.
- **The pictures** (`RegionPicture`) are worked out from the region and seed on a worker, 26 km across: city by density, water
  and the bands. Streets, highways and airports are not on them.

## Shifts and the pizza place (as built)

Jyve's go 2026-12-27. Only on a full night: machine time can't wait, and the frozen times never move.

- **A shift** is 20 minutes, three game hours (9 pm to midnight, to 3 am, to 6 am). The time and what is left are under the
  compass. Three minutes before the end you are told.
- **When it runs out** the clock waits (`NightClock.bolWaiting`) and `CityDelivery` finds no new orders. You can finish
  what you have and stay out as long as you like; traffic, rain and light stay as they are.
- **The pizza place** (`CityHome`) is the pizza shop nearest the start, with a placeholder sign, awning and bay. The maps show
  it as a house with an H, "Home (pizza place)"; the phone's map has a Home button. After a shift, with no waypoint
  set, the way there is set for you.
- **The break** (`BreakScreen`): stop within 14 m of the door. The game pauses and saves (`SavedGame`, one for
  each city). Then get ready for the next shift (`StartScreen`, see "The start of a shift"), or stay out, or back to the title, where Continue carries on from there. After the
  third shift comes the next night, with its own weather and bands.
- **Not saved**: where your vehicles are.

## Deliveries (as built, first version)

Jyve's go 2026-12-27; tested in Godot in the cloud. `city_delivery.gd`, `delivery_order.gd`; all the numbers are in
`game/courier/delivery_settings.tres`.

- **Picking up**: within 14 m of the pizza place's door the phone opens at its Orders app. Four to eight orders wait there (as many as you have room for, `intMostOffers` at most; more come in as you take them), each
  with its address, distance by road, pay and time. You can carry as many as your vehicle has room for ("Room in units"). Away from it you can't take any. One nobody
  takes is swapped after 4 minutes, while you are out. Only addresses with a way there by road are used, 250 m to
  1.5 km off in a straight line, or 700 m on a bicycle shift.
- **Which go together** (Jyve, 2026-12-28; `DirectionArrow`): beside each order's button is an arrow with its letters (N, NE, E and so on), the
  rough way there from the pizza place in eight directions, so orders the same way have the same arrow. It turns with the view like the
  compass: up is straight ahead of the camera. Orders you carry have one too, but only while you are at the pizza place. What the
  news says about an order has a line of its own.
- **Time**: 90 seconds plus the road at 6 m/s, from the moment you take it, so three at once run side by side. You are
  told with a minute left and when it is late. Time left and pizza are on the screen while you drive.
- **Delivering**: within 9 m of the door, on foot or in a vehicle slower than 4 m/s. Then the way is set to the order with
  the least time left, or home, unless you set a waypoint of your own.
- **Pay**: 10 credits plus 1.5 for every 100 m by road. In time there is a tip on top: half the pay for a pizza at 100%, less
  as it cools. Late there is no tip and 70% of the pay, falling to 30% at twice the time. It never falls further.
- **Pizza**: cooling takes 8% a minute, down to 10%; a crash takes more, down to nothing. It only changes the tip.
- **Shift over**: nothing new to take, but what you carry still counts, and its time still runs. At the break it stands still.
- **Credits** and the orders you carry are saved at the break, so only on a full night. The break shows what the shift earned.
  Garages take them: see the next part.
- With `bolDebugTools` ticked on the World node, G hands you an order near you.

## The start of a shift: vehicles, loadouts, boxes (as built)

Jyve's go 2026-12-28 for stage 1 of the vehicle plan; tested in Godot in the cloud. `game/loadout/`, `game/ui/start_screen.gd`; the prices, boxes
and the bicycle's range are in `game/loadout/loadout_settings.tres`.

- **When**: a full night opens at the start-of-shift screen once the city has loaded (a new game and Continue), and again after each break. The game is
  paused. Last time's vehicle and loadout are picked already, so one press starts.
- **The screen** (`StartScreen`): pick a vehicle, then one of its three loadouts. "Configure" changes the loadout's box, and buys one you don't have.
  A star (`*`) marks what is picked. A loadout is a box, an engine part and a gadget; see the next part for the last two and for "Trinkets".
- **Starting**: you stand in the pizza place's bay on your vehicle, near enough to take orders at once. The microlight waits on the road, for its wings; with the
  jetski you start on foot. A vehicle you came back on but didn't pick is put away; the phone brings it.
- **What is yours** (`CourierKit`): the bicycle, from the start. The car costs 600 credits. The hoverbike, jetski and microlight are not for sale: missions
  earn them ("Vehicle missions"), or the option below lends them. The phone greys out what isn't yours. Any vehicle you own can still be called in the middle of a shift.
- **Room in units** (Jyve, 2026-12-29: a bike 4, a truck 150, a pizza 1, "but options later to carry larger things"): every vehicle carries so many units, "Carries" in the
  vehicle editor (`VehicleRecipe.intCarries`; 0 is the usual for what drives it, `INT_USUAL_ROOM`). The bicycle, hoverbike, jetski and microlight take theirs from
  their recipes in the kit too, the car from `intCarCarries` in `loadout_settings.tres`. What there is to carry is a `CargoItem`, a file each in `game/loadout/items/`,
  with the units one takes; so far only the pizza. The phone and the list of orders show the units used, "3 / 4 units". That list has eight orders at most, those with the least time left, and
  counts the rest. Larger goods and bulk orders: the next part.
- **Boxes**: standard, free; big, a quarter more room than the vehicle has (`PizzaBox.fltRoom`; bicycle 4 to 5), 150 credits; insulated, no more room but pizzas cool half as fast, 250 credits. Bought once, a box can go
  in any loadout of any vehicle. The box picked at the start stays with you all shift, whatever you ride. The placeholders show it: a big box is
  taller, an insulated one has bands (not on the car). Carrying more than there is room for with another box, you keep them, but take no more until there is room.
- **Nearby deliveries**: a shift begun on the bicycle gets orders up to 700 m off in a straight line, any other up to 1.5 km. The food critic's order keeps its own limit.
- **"All vehicles, boxes and trinkets (for testing)"** on the options card lends you everything at once, also in the middle of a shift, and changes nothing you own.
- **Nights without shifts** (frozen times, machine time) have no start screen and nothing to earn: every vehicle can be called, as before, with the standard box.
- **Saved**: vehicles, boxes, loadouts and what was picked, at the break, at every purchase and as a shift starts. A new game writes nothing until its first
  break. An older save starts with the bicycle and keeps its credits.

## Larger goods and bulk orders (as built)

Jyve's go 2026-12-29 ("1 and 3 please"); tested in Godot in the cloud. Every number is Claude's pick. A file each in `game/loadout/items/` (`CargoItem`), picked up at the pizza place:

| Goods | Units each | In one order | Credits each, on top of the way | |
|---|---|---|---|---|
| Party pizza | 3 | 1 | 8 | cools |
| Catering trays | 2 | 5 to 30 | 4 | cool |
| Wedding cake | 12 | 1 | 90 | fragile; half as much time again |
| Drinks crates | 10 | 1 to 15 | 18 | a crash takes half as much off them |

- **How often**: 4 orders in 10 (`fltGoods` in `delivery_settings.tres`) are for one of these, if the vehicle you ride has room for it; otherwise for a pizza. An order is never larger than all the room
  you have, so a van gets the big ones and a bicycle only a party pizza now and then. When a shift begins with another room than the waiting orders were made for, new ones come in.
- **Fragile**: the wedding cake follows Jyve's words for the mission ("the slightest nudge and you get nothing"): 20 times the damage, and light touches count, from about 7 km/h into something. Under 90% whole
  the order is lost and you are told so. With "Crashes spoil pizzas" off, nothing happens to it.
- **On the phone** an order says what it is, the units, and if it is fragile; one that doesn't fit says how much room is left. The start of a shift says which goods each vehicle gets orders for.
- **In missions**: "Fill in from" in the mission editor sets what you carry from any of the goods, and "For each place" makes it a bulk job. New: Office catering (5 trays to each of 3 offices) and Crates for
  the bars (4 crates to one district). The wedding cake is switched on, with 12 units. A job is only offered while you ride, or are lent, something with room for it.
- **Not built**: the goods aren't seen on the vehicle. The two trucks with 150 units have been for sale since ("The nine metre trucks"): a full order of 15 crates fits only them.

## Faction upgrades and trinkets (as built)

Jyve's go 2026-12-29 for stage 2 of the vehicle plan; tested in Godot in the cloud. `game/loadout/` (upgrades), `game/trinkets/`. Every price and number is in
`game/loadout/loadout_settings.tres` and `game/trinkets/trinket_settings.tres`, and all of them are Claude's picks.

- **Standing**: a delivery with at least half its time left is a fast one, +3 instead of +2 (`faction_settings.tres`). At Trusted (30 of 50) a faction's
  upgrades go on sale, for good: they stay so if it likes you less later.
- **Upgrades** are bought once and fitted at the start of a shift, in any loadout of a vehicle they fit. One engine part and one gadget each:

| Whose | Upgrade | Place | What it does | Credits |
|---|---|---|---|---|
| Gnomes | Turbo | engine | boost 25% faster | 500 |
| High elves | Fuel saver | engine | a tank lasts twice as long | 350 |
| Goblins | Burn-anything tank | engine | half-price fuel, even from dry pumps | 300 |
| Trolls | Off-road grip | engine | more grip, higher kerbs, faster through a flood | 450 |
| Elves | Trim | engine | the microlight sinks and stalls later, and wind moves it less | 400 |
| Dwarves | Reinforced frame | gadget | crashes do half the damage | 400 |
| Orcs | Ram bar | gadget | hits with other cars do a quarter of the harm | 400 |
| Dark elves | Night sight | gadget, key | the city glows in ultraviolet | 350 |
| Humans | Police pass | gadget | checkpoints lift their arm as you come | 350 |
| Mindflayers | Foresight | gadget | the waiting orders on your phone, from anywhere | 300 |
| Otherworlders | Side step | gadget, key | 250 m along your way at once, once a shift | 600 |
| Undead | Everwarm box | box | pizzas hardly cool | 450 |

  The gadget key is X, right on the D-pad, or "Gadget" on a touch screen. The Dark order has nothing to offer yet.
- **Trinkets** (`CourierTrinkets`) are yours, not the vehicle's: at most two at a time, each with something for and something against, and one suit at a time.
  Change them on the start-of-shift screen, or with the phone's Trinkets app at the pizza place, where the shift's clock runs on. Away from there the app
  only shows them.

| Trinket | For | Against |
|---|---|---|
| Day of the Dead mask | Undead +2 standing a delivery | Humans 2 less |
| "I support police" flag | checkpoints three times as fast | Greenskins tip half |
| Dwarven beer badge | Shorts +2 | Others 2 less |
| Elven silver leaf | Elves tip 60% more for a pizza of 85% or better | nothing for one under 60% |
| Corporate lanyard | lockdown barriers open for your car, and routes go through | 1 less a delivery outside the corporate core |
| Rival chain's cap | 2 more orders wait | everything pays 10% less |
| Goblin goggles | Greenskins +2 | Elves 2 less |
| Odd glowing eye | Others +2 | Shorts 2 less |
| Nice suit, one for each faction | tips in the corporate core 75% higher | a crash or a minute of hard rain ruins it for the shift |

- **Shown** (`TrinketLooks`) on the placeholder person and riders; a car flies the flag from its roof. Each faction's suit has a pattern of its own (pinstripes, slanted
  bars, long curves, zigzags, checks, rings) as well as its colours. Your own models don't show them.
- **Odd requests** (missions that come by phone, `MissionRunner`) earn them: however the factions feel, now and then somebody asks for something on the phone's Orders app. Say yes, fetch the parcel at
  their door, and bring it to another in time and at least 60% whole. It takes no room from pizzas. Refused or failed, that trinket can come round again. A suit's
  comes only from a corporate door of a faction that likes you.

## Vehicle missions (as built)

Jyve's go 2026-12-29 for stage 3 of the vehicle plan; tested in Godot in the cloud. All the numbers and words are
Claude's picks. They are now three of the missions in `game/missions/list/`, to change in the mission editor (below).

| Vehicle | Who asks | With this news | Where the pizzas go | In time |
|---|---|---|---|---|
| Jetski | Elves | flash flood | doors in the flooded streets | 3 of 4 |
| Microlight | Humans | riot (new) | over the roofs of the towers in the corporate core | 3 of 4 |
| Hoverbike | Shorts | jammed main roads, lockdown or riot | crews down in the storm drains | 3 of 4 |

- **Asked**: once the faction likes you (10 of 50) and such news is on, the mission is on the phone's Orders app until the news is over. A shift in which you could have a mission,
  but with no news for it, gets some 60% of the time (`fltNewsChance`). The option that lends you everything turns the missions off: there is nothing left to earn.
- **Doing it**: fetch the pizzas at your pizza place (5 minutes; they take no room in your box), and the vehicle is lent to you, full and mended: bring it with the phone. The time is for the
  whole round. Only what you bring on that vehicle counts. The news stays on until you are done.
- **The stops**: the beam of light stands at the nearest one. A roof counts from 12 m under to 55 m over its top, within 38 m, so you can drop it in passing; towers are at most 180 m tall. In the drains
  the beam first shows a way down, then the spots in the tunnels; ride past within 6 m.
- **Without drains** (the title's "Sewers" is off by default) the hoverbike's stops are ordinary doors among the jammed or shut streets.
- **Earned**: three or more in time and it is yours for good, in the colours and pattern of whoever gave it (`PlayerModels.fit_livery`, the suits' cloth; placeholders only). Each pizza pays, and counts as a fast
  delivery to those people. Too few, and it goes back once you get off it; the next such news brings another try. A mission not done when the next shift begins is over.
- **Riot** (`NewsKind` "riot"): like the lockdown, every street into a corporate district is shut to cars, with burning drums beside the barriers and no triple pay. No rioters yet.

## The truck and the hearse (as built)

Jyve's go 2026-12-29 for stage 4 of the vehicle plan; tested in Godot in the cloud. The numbers and words are Claude's picks. Two more missions in
`game/missions/list/` (`truck_village.tres`, `hearse_wake.tres`), but these come by phone, news or not, once the faction likes you (10 of 50).

| Vehicle | Who asks | When | Where the pizzas go | In time | Pays |
|---|---|---|---|---|---|
| 4WD van | Greenskins | 9 pm to 4 am | cottages and farmhouses of a village out past the city | 3 of 4 | 90 each |
| Hearse | Undead | 9 pm to 5 am | doors in a Gothic quarter, at least 60% whole; hits harm it twice as much as a pizza | 3 of 4 | 60 each |

- **The village** (`Mission.Where.VILLAGE`) is one of the two nearest within 12 km of your pizza place (`fltVillageFar`). The Lake, Sea with lakes, Inland and Miami maps have some at about 7 to 12 km. Endless has none and
  Seattle's are about 17 km off: there it goes to doors 2 to 3.5 km away that are close together, Greenskins' first. The time is worked out at 22 m/s over 1.4 times the straight line, plus 90 s and
  25 s a stop: about 11 minutes for 8 km.
- **Asked** only if there is time for all of it in this shift, as what is lent goes back when the shift ends.
- **The 4WD van** is still for sale at 1800 credits, and the mission brings it for nothing. If you bought it, the mission still comes, once, and puts it in the Greenskins' stripes. To have it only from the mission, set its price
  to -1 in `loadout_settings.tres`.
- **The hearse** can't be bought. Black, with the Undead's chequers and a warm glow under the back windows. It has 55 units of room and is a warm box all by itself: pizzas cool at 15% of the usual speed in it (`VehicleRecipe.fltCooling`), times what your
  box does. 101 km/h, 141 with boost. It is not in the traffic.
- **Lent, not earned**: a vehicle that goes back is in nobody's colours again, also in a saved game (`CourierKit.unpaint`).

## Whole-shift missions, rare vehicles and repainting (as built)

Jyve's go 2026-12-29 for stage 5 of the vehicle plan, the last; tested in Godot in the cloud. The stories, vehicles, numbers and words are Claude's picks.

| Whole shift | Who asks | The four jobs, and what is lent for each | The rare vehicle | Top speed, with boost | Room, units |
|---|---|---|---|---|---|
| The merger | Humans | trays to offices (big van), contracts (coupe), pizza on roofs (microlight), sealed envelopes (interceptor) | Interceptor | 158 km/h, 238 | 10 |
| The long dig | Shorts | crates (small truck), crews in the drains, or at doors with the sewers off (hoverbike), a glass valve (car), hot rivets (dragster) | Dragster | 130 km/h, 246 | 6 |
| The midsummer feast | Elves | flowers (stretched van), lanterns on roofs (microlight), letters (jet bike), gifts (salt racer) | Salt racer | 148 km/h, 221 | 8 |
| The big fight | Greenskins | a stack of pizzas further off (4WD van), 12 things knocked about (six wheel van), a belt (scrambler), pizza (engine racer) | Engine racer | 137 km/h, 219 | 8 |
| The long procession | Undead | trays in a Gothic quarter (hearse), an urn (hearse), candles (big wheel bike), keys (armoured coupe) | Armoured coupe | 130 km/h, 188 | 18 |
| The stars are right | Others | the drains (hoverbike), mirrors on roofs (microlight), a humming box (tiny jet car), stones (rover buggy) | Rover buggy | 119 km/h, 178 | 14 |

- **When**: once a faction trusts you (30 of 50), half the shifts begin with one of them phoning (`fltWholeShift` in `mission_settings.tres`). You have two and a half minutes to answer. Nobody else asks you for
  anything until it is over, but ordinary orders go on.
- **One clock**: all four jobs have until the end of the shift, and every stop counts. All of them are found before you are asked, and it is only offered if about 1.1 times the time they take fits: they come to 11 to 16
  minutes of the 20. What breaks is fetched again, which costs time but not the mission.
- **The reward**: each stop pays, and the end brings 600 credits and 8 standing, and a chance of the vehicle, in the faction's colours: 40% the first time, 70% the second, always the third (`fltKeepChance`, `Mission.FLT_LUCK`).
  Once you have it that mission doesn't come again. If the shift ends first you keep what the stops paid, and they ask again another time.
- **The six rare ones** were in the traffic already and can't be bought. The first look is the faction's paint and stripes on the kit's body (`PlayerModels.painted`).
- **Repainting** is free, at the start of a shift, for any vehicle a mission brought you: once whoever gave it **and** their rival have both trusted you, it can wear the colours of any faction that has trusted you.
  Trust counts for good, even if standing drops later. The 4WD van and the others with stripes to pick keep that button instead, free from the start.
- **In the mission editor** a whole shift is a mission too, and its jobs are missions that come only as part of one: docs/MISSION_EDITOR.md.

## The mausoleum (as built)

Jyve's go 2026-12-29; tested in Godot in the cloud. The story, numbers and words are Claude's picks. `game/missions/list/deathday.tres`, **the Countess's deathday**:

- **When**: by phone, 10 pm to 5 am, once the Undead trust you (30 of 50), a third as often as the hearse's wake. It can come again.
- **What**: four pizzas from your pizza place to the nearest graveyard that has a mausoleum. Her three guests in the tombs eat first, then the Countess in the mausoleum. At the mausoleum too early, you are
  told that it comes last. All four have to get there, at least 60% whole.
- **The way in**: cars don't fit through the gates, so the Undead lend a hoverbike. It is not an earned one, and anything else counts too: a bicycle, or leaving the car outside and walking.
- **Time**: 12 m/s over 1.4 times the straight line, plus 90 s and 25 s a stop: about 7 minutes for 2 km. Graveyards were 0.1 to 4.3 km from 16 spots tried on each map. With none within 6 km
  (`fltGraveyardFar`) it doesn't come.
- **Pays** 50 each, 300 at the end and 6 more standing with the Undead.
- **In the mission editor**: "Take it to" has "Tombs in a graveyard, its mausoleum last"; with one place it is only the mausoleum.

## The mission editor (as built)

Jyve's go 2026-12-29; tested in Godot in the cloud. How to use it: [MISSION_EDITOR.md](MISSION_EDITOR.md).

- **One thing, a mission** (`Mission`): news, a job, or both, one file each in `game/missions/list/`. It has what a news event had (`NewsKind`) and a job on top. The 16 news events, three
  vehicle missions and nine odd requests were moved over with their numbers and words as they were.
- **Three ways to come**: as one of the night's news; with other news (a shift in which you could have such a job, but with no news for it, gets some 60% of the time); or by phone, now and then through the
  shift. One job of the first two kinds and one by phone can be under way at once (`MissionRunner`, two of them).
- **Any mix of effects** in one mission, where the city has a place for it; the editor says which can't go together. A phone job that changes the city only comes when nothing is in the news.
- **Damage**: three modifiers, felt while the job is under way. What you carry: above 1 light touches hurt it too. Your vehicle. And what you cause: how hard cars and street things are knocked about (at most 3
  times the usual) and how long the cars stand. What can be wrecked, and by what: "The tank and the damage bill".
- **Knocking things about** is a job of its own kind: so many cars and street things in one area, in a time.
- **Lent vehicles** can be any land or hover vehicle of the kit or the vehicle editor (`Rides.Mode.LENT`, measured from its recipe). They are never yours to keep that way, but the shop can sell them (below).
- **Try it** (`MissionTry`) starts the world with the mission under way and saves nothing.

## The tank and the damage bill (as built)

Jyve's go 2026-12-29 (the idea: "'modifier to caused damage' as driving around in a tank in a certain area might be the mission"); tested in Godot in the cloud. The numbers are
Claude's picks.

- **"Borrow a tank"** (`game/missions/list/tank_rampage.tres`): the Greenskins phone once they like you, between 10 pm and 4:30 am. You are lent a tank and have six minutes to do 12,000
  credits of damage in one part of the city, 300 to 900 m from your pizza place. It pays 400 credits and 5 standing, and the tank goes back.
- **A new kind of job**, `Mission.Job.WRECK`: a damage bill. Every wrecked thing adds its price: a saloon about 400, a van 600, a phone booth 250, a bin 15
  (`game/missions/wreck_settings.tres`; cars go by their weight). A dent in something too big to crush is 50, leaning on it nothing, and nothing counts twice.
- **You flatten things** (`Mission.bolWrecks`, on by itself for a damage bill) can be ticked for any job. Cars up to 4000 kg, parked or driving, are crushed and lie there dark, some of them burning; those that were
  driving are towed away after 30 seconds. Booths, hydrants, benches and the like are torn off and fly, and are not in the way any more. Each car takes 12% of your speed. Buses and big trucks still stop you.
  Buildings can't be damaged. A crushed district is whole again once you have been far away.
- **The tank** is a recipe of the vehicle kit (body `tank`): 54 km/h, 68 with boost, turns nearly on the spot, and takes a tenth of the usual damage in this mission. The gun is only for show. It is not for sale and never in
  the traffic.
- **Solid street things** have a collision shape of their own for each district, apart from its buildings', so that one box can be taken out (`CityChunk.clear_solid`).

## Crashes, garages and factions (as built)

Jyve's go 2026-12-27; tested in Godot in the cloud. Numbers in `wear_settings.tres` (`neon_vehicles/player/`), `garage_settings.tres`
and `faction_settings.tres` (`bubble_city/world/`).

- **A crash** (`VehicleWear`) is a hit on a wall, a car or a parked vehicle that is hard enough ("How hard a hit is"; `HitFeel.FLT_CRASH`).
  On Forgiving the hardest does 40% damage, takes 35% off every pizza you carry and stops the engine for half a second; Normal
  stops it for up to 2.5 seconds, Tough does 60%, 50% and up to 3 seconds. Landing at more than 9 m/s is a crash too
  ("Landings" in `wear_settings.tres`). Kerbs, bumps and hard braking are not.
- **Damage** adds up to 100% and takes top speed away evenly, down to 40% (65% for the microlight, so it still flies). It never stops you.
- **Smoke** comes from the engine after a crash that leaves it with more than 50% damage (`fltSmokeFrom`; Jyve, 2026-12-28). It thins out
  and is gone after 3 minutes, or as soon as repairs bring the damage down to 50%.
- **Options card, "Driving"**: how hard crashes are ("Crashes option"), "Spoil the pizzas" and "Damage the vehicle", each on or off. With damage off there is no stall,
  no smoke, and old damage doesn't slow you.
- **Fuel**: full throttle empties a car in 12 minutes, the hoverbike and jetski in 10; a boost burns double. The
  microlight keeps its own tank. The bicycle needs none. At 20% the gauge says LOW. Empty, all but the microlight crawl on at 30%; the microlight has to
  glide down.
- **Garages** (`CityGarages`): a forecourt with pumps under a canopy on the street, and behind it a shop and an open repair bay. In a quarter of
  the city's districts (`fltGarages`) and in every one with a pizza shop where one fits, with the shop near it, so there is nearly always one by your
  pizza place. The maps show a round badge with a G. The models are placeholders made in code (`city_garage_mesh.gd`).
- **Water garages** (Jyve, 2026-12-27) are for the jetski: the ferry terminal's hall made over, at the end of a pier. Pumps along both sides of the
  pier, under canopies, and a dock in the pier's end that you ride into for repairs. In two shore districts out of five (`fltWaterGarages`)
  where one fits with open water round it, so about one in three; `CityPort` puts it between the other piers, or in place of a plain one. The maps show a W.
- **Landing pads** (Jyve, 2026-12-31: "if a flying vehicle lands on it, it should be able to be used to repair/refuel"): the three pads of a skyport, two new ones before each airport's control tower, and the one on
  top of a massive blimp. Any pad, once you have stopped on it, gives fuel and repairs in the one spot, for the hoverbike, jet bikes and microlight only, from the same phone screen at the same prices. The humans run them,
  and a fuel shortage doesn't touch them. A post with a hose and a FUEL + REPAIRS sign stands beside each. The maps show an S. On something that flies, the phone's nearest garage may be a pad.
- **Using one**: stop at the pumps for fuel, in the bay (or the dock) for repairs. It looks after the vehicle you are on; on foot, the nearest one you
  left standing there. The phone opens at Vehicles, where you pay. Credits go as it fills, so you can drive off halfway or run out of credits and
  keep what you paid for. A full tank is 15 credits and 10 seconds, a repair from 100% damage 60 credits and 24 seconds; the bicycle a quarter.
  The service stations by the highways have a workshop beside the pumps for repairs (Jyve, 2027-01-01).
- **Factions** (`CityFactions`): Humans; Shorts (dwarves, gnomes); Elves (elves, high elves, dark elves); Greenskins (orcs, goblins, trolls);
  Undead (undead, Dark order); Others (mindflayers, otherworlders). Rivals: Humans and Undead, Shorts and Others, Elves and Greenskins. A
  delivery is +2 with whoever lives there and -1 with their rival, from -50 to 50. Buildings keep their own people, so the factions can be
  split later. The Factions app shows a bar each, solid to the right, striped to the left, with the word and the number.
- **What standing does**: a garage belongs to whoever lives in its block. Hated it is 60% dearer and 75% slower, trusted at 50 it is 40% cheaper
  and twice as quick, evenly between. The phone gives the nearest garage and the cheapest one: water garages when you are on the jetski or swimming, the others otherwise.
- **Dials** (`Dials`), bottom centre: speed for the bicycle; speed and fuel for the car and jetski; height as well for the hoverbike and
  microlight. The height dial's long hand is metres to 100, the short one hundreds.
- **Saved** at the break: standing, damage and fuel. Not the smoke.
- **Known**: driving into your own parked vehicle is a crash too.

## News events (as built, part 1)

Jyve's go 2026-12-27; tested in Godot in the cloud. `game/news/`; each kind, with a switch, is a mission in
`game/missions/list/` (mission editor), and the rest of the numbers are in `game/news/news_settings.tres`. Parts 2 and 3 are below.

- **How many**: one or two a night at random (`intLeast`, `intMost`), planned from the night's own seed when the clock starts, never two at once.
  Each kind has its hours, how long it lasts, how far from the pizza place it may be and how often it comes up.
- **You hear about it** about ten game minutes before it starts (a minute or so of real time): a banner at the top with a chime, for six
  seconds; the game runs on. A line under the shift's clock then says what and how far, until it is over.
- **News app** on the phone, its button counting them: a card each with HAPPENING SOON or ON NOW, the times, what it does, what it means for
  you ("1 of your 3 orders is in this area"), and "Show on map".
- **On the maps**: an area has a dashed outline and, once it is on, stripes; jammed roads have bars across; a closed road has an X; a garage without
  fuel has a bar through its badge. Each has its name in words, so nothing hangs on colour.
- **Late match**: half as much traffic again and ten more buses in that part of town, and three more orders than usual, most of them from there and
  with a tip 1.6 times as big.
- **Main roads jammed** (`TrafficJam`): cars bumper to bumper on the main roads of a few districts, three or so abreast each way (`fltJamWide`), with
  1.2 m or more between the rows for a bike. Up to 220 near you (`intJamCars`), put there out of sight. The front one of a row gets away now and then, and the
  rest creep up. Other traffic mostly stays out; the way on the map goes round when you are in the car, and through on anything narrower.
- **Bridge closed**: barriers and a board at both ends, solid, and traffic and the way on the map go round. Only a bridge with
  a way round by road is taken. Few pizza places have one near, so otherwise 40 m of a main road are shut by a burst water main.
- **Fuel shortage**: 2.5 times the price, and four garages in ten are dry. The nearest one that isn't is in the News app.
- **Rival closed**: for a whole shift three more orders wait, and new orders pay a fifth more.
- **Food critic**: one of the waiting orders is marked, at most 900 m away. In time and with the pizza at 85% or better it pays six times its price on top;
  otherwise it is an ordinary order. Its marks and those of the others are saved with the orders.
- With `bolDebugTools` ticked on the World node, the News app has a button to start each kind, and one to end them all.
- A saved game carries on with the same events, less those already over.

## News events (as built, part 2)

- **Police checkpoints**: no warning, only a banner as they go up. Up to four on the main roads in and round a district (`intChecks`), each with an arm for
  either way, a board and a police car. Every car stops at the arm for nine seconds (`fltCheckSeconds`) and queues build up behind it. You do the
  same in the car or the microlight: stop at the arm, wait, and it goes up. Anything narrower fits through the 1.7 m gap at the kerb. The way on the map does not go
  round them. They stand in the longest stretch between two junctions, so they never block one.
- **Subway strike**: no trains run; one you are on ends at its next station. Traffic is a third heavier everywhere and seven more buses run. With the
  subway off on the title (as it is to begin with) only the roads feel it.
- **Illegal street race**: a round of 1.3 to 5 km on the streets near the pizza place, drawn on the maps as a line with arrowheads. Seven racers lap it, by
  the traffic's own rules for street racers (fast, and they run some lights). They keep to the route, other traffic does not.
- **Festival**: in a district and those round it, named for the faction with most buildings there. Busier streets, two more orders than usual,
  double tips, and a delivery there counts double with that faction. Humans hold one only where hardly anyone else lives.
- **Turf dispute**: a rival pair, for the whole shift. Delivering to one costs four times the usual standing with the other. The News app says which.
- **Megacorp lockdown**: in a corporate core district. A row of barriers across every street into it, with a gap at the kerb: no car gets in, a bike does,
  and the way on the map knows the difference. Two more orders than usual, most of them from there, at three times the price.
- `RoadClosure.Kind` tells the three sorts of closed road apart: SHUT (nobody passes), ROW (no cars), CHECK (wait, then pass).

## News events (as built, part 3)

- **Blackout** (`NewsBlackout`): no warning. The windows, signs, neon and traffic lights of one district go out with a stutter, and come back the same
  way. The shaders test each vertex against the district's edges (`power.gdshaderinc`), so nothing is built again and it costs nothing when there is none.
  (Values per object would have been simpler, but the web build only has room for a few hundred.) Dead traffic lights
  are all-way stops to the traffic. Vehicles and all that is underground keep their lights. A material of your own on the buildings stays lit unless its shader includes the file.
- **Flash flood** (`NewsFlood`): no warning, and it brings a downpour unless the title fixed the weather. Up to half a metre of water over the streets of
  a district by the shore, or of any near one if there is no shore within 1.5 km (then the drains get the blame). It rises and runs off over 25 seconds
  and is shallower towards the edge. The traffic does 3.5 m/s in it, your car 5, the bicycle 4, and on foot you wade. The hoverbike glides
  over it at its usual speed. The jetski can be called on foot in it and rides the streets.
- **High winds** (`NewsWind`): about ten game minutes' notice, all over the city. A 9 m/s wind from one side, with gusts up to half as hard again: it carries
  the microlight off its course, tips its wing and throws it up and down. Low between the houses there is about a third of it. The rain slants
  and the wind is heard on the streets. Nothing on the ground is moved.

## The desert (as built)

Jyve's go 2027-01-01 for stage one: driving out there, homesteads, traffic, service stations, news, and a parlor to work from. No enemies yet.

- **Where**: the desert begins at `fltDesertAt` of a region preset. Inland had one to the south from 15 km. Added: Seattle to the north from 20 km, Lake and islands to the
  south from 15.5 km, Sea with lakes to the east from 14 km, Miami to the west from 13 km. Endless has none, so there is no desert shift there.
- **What is there** (`CityDesert`, `CityDesertMesh`): homesteads (house, shed, wind pump, water tank) at the end of dirt tracks, all within 1.8 km of a service
  station; cacti, scrub, rocks, bones and tumbleweeds; twice as many service stations; 3.5 times the traffic a highway would otherwise have at that hour,
  so that there is somebody to overtake; dust behind your wheels on the sand.
- **Service stations** everywhere, not only here, have a workshop: stop in it for repairs, at the garages' prices.
- **Where you start** (`ShiftBases`, the top row of the start screen): City Pizzas or Desert Pizzas. The desert pizza parlor is the diner of the desert service station nearest the
  middle of the map. It opens with one far delivery, "A pizza for the far end of the desert", which somebody phones about once you own a car. It is 15 to 22 km as the crow
  flies and about 25 to 33 km by road: 15 to 20 minutes flat out in the car, with no pizza to get cold and about twice that to do it in. It can run past the
  end of a shift: the clock waits. A break taken at the parlor means the next shift starts there. Sky Pizzas has a place in the enum and is not shown.
- **Orders from there** (`DeliverySettings`, "Desert"): homesteads within 1.9 km and truck stops within 9 km. By bicycle only homesteads; no jetski.
  Jobs and news of the city stay away from a desert shift, and the other way round (`NewsKind.bolDesert`). One job of its own: pump parts for three homesteads.
- **The way there** (`CityLongWay`): the map draws it along the highways and tracks, whatever the distance.
- **News** (2 or 3 a shift while you are out there): a *dust storm* (you see about an eighth as far, half the traffic, not when it rains), a *raider warning* (only a warning: a
  third of the traffic, orders pay half as much again) and *things under the sand* (a long mound runs past you with a rumble and a tremor; it never touches anything).
- **Saved cities**: on the four maps that got a desert, what was plains beyond that distance is desert now. Checked with seed 7: the districts nearer in and the airports are where they were.
- **Later** (no go yet): raiders, one gang for each faction; rams, armour, salvage; weapons; Sky Pizzas; creatures that mind you.

## Effects and feel (as built)

Jyve's go 2026-12-28; tested in Godot in the cloud. `game/juice/`, numbers in `juice_settings.tres`. The effects only watch the
rest of the game, through its signals.

- **Hits**: sparks and broken bits where you touch, more the harder it was; on the jetski a splash too. From
  where a crash starts the view shakes, by how hard it was, for up to 0.7 s, 2.2 degrees at most. "Screen shake" in the options: Off, Gentle
  or Normal. Off stops only the shaking. Things knocked over throw a few bits.
- **Jetski**: bobs about 0.1 m up and down when still and skips over the water at speed (`fltBob`, `fltBounce` in its handling).
- **Garages**: glowing drops run from the nearest pump into the tank and stop when it is full. Spanners and sparks go round a
  vehicle being repaired, with a flash when it is done.
- **A delivery**: a card says how it went (PIPING HOT!, JUST IN TIME!, DELIVERED! or DELIVERED LATE), coins fly up from the door
  and the credits count up as they land; a small burst of confetti and one firework, three if the pizza is still at 80% or more. Kept simple (Jyve, 2026-12-28). Late gets the card
  and a lower sound, no fireworks.
- **Pizza steam**: rises off the pizzas you carry. How hot they are (on average) shows in how high and thick the steam is, never in its colour.
  It comes from the part of a model named `Delivery`.
- **Riding**: wheels throw up spray on wet roads (car and bicycle, not under cover); the view widens by up to 11 degrees between 7 and
  42 m/s; a car passed within 1.3 m at 10 m/s or more whooshes, unless you hit it.
- **Web and phones**: 40% of the particles (`QualitySettings.fltEffects`). Everything is made when the world starts, so `CityWarmup`
  gets it ready behind the loading cover. All the bursts, the steam and the spray share three materials (two shaders). Don't make particles or materials in play.

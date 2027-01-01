# The vehicle editor

Puts vehicles together from the parts of the vehicle kit and your own, and saves them to use later. Open
`neon_vehicles/kit/editor/vehicle_editor.tscn` in Godot and press **F6**. Nothing in the game leads to it, but the
shop can sell what you make ("In the shop").

## Making a vehicle

1. **New** and pick what drives it, or **Open** one there is.
2. Click parts on the left. A body or a set of wheels takes the place of the one there is; anything else goes on its usual mount, or on top if the
   body has none for it.
3. Click a part on the vehicle (or in the list on the right) to choose it. Drag it, or drag one of its arrows, marked right, up and back. A part
   on both sides moves on both. The **Part** tab has the same in numbers, with turning, size, colour, and which mount it is on.
4. Give it a name in the **Vehicle** tab and press **Save**.

Drag the background to look round, use the wheel to come closer, and the buttons at the bottom to see it from the side, front, back or top. Seen from the
side a part moves back and up, from above right and back.

| Keys | |
| --- | --- |
| Ctrl+Z, Ctrl+Y | undo, redo |
| Ctrl+D | another of the chosen part |
| Delete | remove it |
| Ctrl+S | save |

**Save** writes `own_vehicles/<name>.tres`. With a new name it makes a new file and keeps the old one. **Save a copy** adds a number to the name.
Saving one of the game's own (the coupe, say) asks first, as it changes it in the traffic and the shop. To delete one of yours, delete its file in Godot.

## What drives it

**Driven as** picks the controller: car, hoverbike, jetski, microlight, bicycle or motorbike. (Flying craft: see below.) **Drives like** picks another handling file for the same
controller, such as `wedge.tres` for a car. The motorbike is the bicycle's controller with its own, `neon_vehicles/player/handling/motorbike.tres`.

Any body goes with any controller, so a coupe without wheels driven as a hoverbike is a flying car. Raise or lower it with **Raised by**.

**Drive** takes it to the test track as it is, saved or not. **Esc** there comes back.

**In the city's traffic** adds a saved car to the ordinary traffic, as often as **How common** says. Only cars: the rest have nobody to drive them there.
**Looks** is old, contemporary or futuristic, for the option "Road vehicles". **Drives** is any road, highways only, or outside the city only.

## Flying craft

**New**, then **Flying craft**. The flying parts come first in the list on the left. You can't fly or buy them, so there is no Drive or shop for them. The
craft over the city are the game's own combinations, not the ones you save here.

- **Role**, in the **Vehicle** tab, is what it is for: taxi, rocket courier, personal, larger craft, police, private security, ambulance, corporate limo, skimmer, passenger plane, cargo plane, cargo ship,
  cargo blimp or skycrane. Under it is where that role flies. Only police and private security may show weapons; the others have empty mounting points (`hardpoint`).
- **Make one up** puts together another one for that role, as the game does. Every press is a new one; **Undo** brings back the last. Change it as you like, and save it.
- **Safe to fly**, under the name, or **NOT SAFE TO FLY** and why: nothing keeps it up, it would tip or roll over, blades would hit something, two parts are in the same place, something hangs lower than its
  landing gear, or it has weapons it shouldn't. It only tells you: you can save it anyway.
- Arms go on first (`Arm`, or `Arm Front` and `Arm Back` for four), then a fan or thruster on their ends (`Tip`). `Thrust` is against the hull, `Main` at the back, `Lift` under it.
- Landing gear reaches the ground by itself: its mount stretches it. Most craft come with skids (`Skid`). For wheels, take the skid off and add `gear_leg` at `Gear Front` and `Gear Back`; `gear_foot` is a leg with a flat foot.
- There are 29 ready-made ones under **Open**.

The game's own choices, colours and which part goes on which hull are in `neon_vehicles/kit/flyer_maker.gd`, the roles in `neon_shared/flyer_roles.gd`. After changing those, run
`godot --headless --path . -s neon_vehicles/tools/check_flyers.gd`: it says if anything it makes isn't safe.

## In the shop

Tick **In the shop** in the **Vehicle** tab and save, and from the next start of the game it is for sale at the start of a shift, right after the bicycle in the list. The tick
says its price, which is what its parts cost. **Shop says** is the line under its name there; left empty it is "Your own design."

- Bought, it is like any other vehicle: loadouts, upgrades, fuel, damage, garages, the phone. It carries, cools and drives as you set it here, and changes when you save it again.
- Untick it and nobody can buy it any more; whoever has it keeps it. Delete its file and it is gone from the game, but a saved game remembers you bought it: put the file back and it is yours again.
- A new name is a new vehicle, to be bought again.
- Cars, hoverbikes, bicycles and motorbikes only: the game has just its own jetski and microlight. To sell one of the game's own that isn't in the shop, save a copy.
- The option "All vehicles, boxes and trinkets" lends you these too, to try them without paying.
- A stripe pattern shows if you fixed one under **Colours**. It can't be changed in the shop.

## What it carries

**Carries**, in the **Vehicle** tab, is how much room it has, in units. A pizza is 1 unit. The big box adds a quarter to it, the others nothing. A vehicle nobody has given a number
has the usual for what drives it: car 20, hoverbike, jetski and motorbike 6, bicycle and microlight 4.

**Pizzas cool**, under it, is how fast they do in this vehicle: 1 as usual, 0.15 in the hearse, which is one big warm box. It counts on top of the pizza box you have.

For the game's own vehicles it counts in the game from the next start: open `bicycle`, `hoverbike`, `jetski`, `microlight`, `hearse` or any of the cars, vans and bikes to buy, change it and save. Only the car
isn't made from parts: its number is "Car Carries" in `game/loadout/loadout_settings.tres`.

## Costs

Every part has one cost in credits, wherever it is used, so changing it changes every vehicle that has it. Change it in the **Part** tab, or all of them in
**Costs**, which also adds up every saved vehicle. They are saved at once, in `neon_vehicles/kit/kit_costs.tres`. A part on both sides counts twice, and four wheels
four times. A part of yours says "no cost yet" until you give it one.

**The shop follows them**: at the start of a shift the coupe, wedge, big van, 4WD van and the 15 cyberpunk vehicles cost what their parts add up to, so changing a part's cost, or
putting another part on one of them, changes its price. **Costs** says which ones those are. To give one a fixed price instead, type it over its -2 in
"Prices" in `game/loadout/loadout_settings.tres`. The car isn't made from parts, so its 600 stays there.

## Colours

Paint, a second colour (only some bodies show it), trim, headlights and rims for the whole vehicle, and a colour for any one part, each picked by name or from the picker and shown in words and as a
number. "As it comes" leaves it alone. A stripe pattern can be fixed too, or left to the traffic.

## Your own parts

Files in `user_models/scenes/kit/` show up by themselves the next time the editor runs, sorted by how their names start: `body_`, `wheel_`, `engine_`,
`lamp_`, `rack_`, `wing_`, `bumper_`, `seat_`, `fan_`, `thruster_`, `arm_`, `tailfin_` and so on. How to make them: [OWN_MODELS.md](../../neon_shared/docs/OWN_MODELS.md).

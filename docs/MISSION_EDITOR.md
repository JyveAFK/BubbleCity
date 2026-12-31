# The mission editor

Makes and changes the missions: the news, the jobs that come with it, and the jobs by phone. Open
`game/missions/editor/mission_editor.tscn` in Godot and press **F6**. Nothing in the game leads to it.

All of the game's missions are in it already: 16 kinds of news, the jobs for the jetski, microlight and hoverbike, six that take a whole shift, and the nine odd requests that bring
trinkets. **Office catering**, **Crates for the bars** and **Wedding cake** need a vehicle with room. **Borrow a tank** is a damage bill with a tank to do it in. **Make some noise** is an example of what the damage settings can do; it is switched off until you turn it on.

## Making a mission

1. Click one on the left to open it, or press **New** and pick what it is. A new one works as it is, so change what you like.
2. Go through the tabs. Only the lines that mean something for this mission are shown.
3. Look on the right: what it comes to in plain words, what won't work and why, and how it looks on the phone.
4. Press **Try it**. Press **Save** when you like it, and tick **In the game** (tab When) for it to come by itself.

| Keys | |
| --- | --- |
| Ctrl+Z, Ctrl+Y | undo, redo |
| Ctrl+S | save |

**Save** writes `game/missions/list/<name>.tres`, one file for each mission. Giving it another name later keeps the file. **Save a copy** makes another one with a
number after its name. To delete one, delete its file in Godot, or just untick **In the game**.

## The tabs

- **When**: whether it comes by itself as news, together with other news, by phone, or for a whole shift; how often; between which hours; in which weather; how big the area is, what kind of
  district and how far off; and whose it is. **Faction neutral** is a faction too: then anybody may ask.
- **The city**: everything the news can change, in any mix: traffic, jams, closed bridges, checkpoints, shut streets, a race, a strike, a blackout, a flood, wind, what orders
  pay, standing, a quarrel, a festival, fuel.
- **The job**: nothing, taking things somewhere, knocking so many things about, or a damage bill (**Damage to do**, in credits). What you carry, how many and how many units of room each takes (a pizza is 1, a bicycle holds 4); from where to where (**a village out past the city** has its own **Village up to**, how far off it may be; with none that near it goes to doors as far off as **They are** says; **tombs in a graveyard, its mausoleum last** has **Graveyard up to**, and with one place it is only the mausoleum; **the guards of a gate in a giant wall** has **Gate up to**: the one at the door, then those along the top, and it only comes up in a city with giant walls; **the door on top of a massive blimp** has **Blimp up to**: it only comes up while one is that near your pizza place, and you need something that flies, yours or lent); the time; a vehicle that is lent to
  you; and the damage.
- **Reward**: credits, standing, a trinket, a vehicle to keep, and how likely you are to get it. Each time you don't, it is 0.3 likelier the next time.
- **Words**: the headline and what they say on the phone. `{place}` is filled in with the district and `{who}` with whoever asks.

**What you carry**: **Fill in from** sets it from one of the goods in `game/loadout/items/`, or write your own. **Places** is how many it goes to, and **For each place** how many
each gets: more than one is a bulk job. A job is only offered while you ride something with room for all of it, or it lends you that.

For a job that comes with other news or by phone, what **The city** changes begins when you say yes and ends with the job.

## A whole shift

1. Make each of its jobs: **New**, **A job that is part of a whole shift**. It is a job like any other, but its time goes by the shift's clock, and it never comes by itself. **Try it** works on one alone.
2. Then the mission itself: **New**, **A whole shift**. On the tab **The job** pick the jobs, in order, up to six. A new line comes as you fill the last; **None** takes one out.
3. On **Reward** set what all of it brings. What each job pays is set in that job.

It is only offered if all of its jobs fit in the shift: about 15 minutes of work. If **Try it** says there is no place for it, make the way shorter or take out a stop. Lend a vehicle in every job, or it can't be done
from the bicycle.

## Damage

- **To what you carry**: 0 is a parcel nothing hurts, 1 is as a pizza (only real crashes count), and above 1 even a light touch counts, from about 7 km/h into something. At 20 one touch is the end of a
  wedding cake. **No good under** is how whole it still has to be.
- **To your vehicle**: 0 is a vehicle that can't be hurt, 2 one that breaks twice as fast.
- **That you cause**: how hard the cars and the things on the street are knocked about, up to 3 times, and how long the cars stand afterwards. Buildings can't be damaged.
- **You flatten things**: cars are crushed and what stands on the pavement is torn off; only buses and big trucks still stop you. A damage bill always has it. It goes for whatever you ride, so lend
  something heavy. What each thing costs: `game/missions/wreck_settings.tres`.

## Vehicles to lend

The game's own, those in the vehicle kit that you can't buy (the armoured carrier or the tank, say), and those you made in the vehicle editor. Of what swims or flies only the game's
own jetski and microlight can be lent. One from the vehicle editor can be lent but not be a reward to keep.

## Try it

Starts the game at an hour the mission can come, in weather that suits it, with the mission under way: the first thing they ask is accepted for you after a moment. Every vehicle is there, nothing else
is in the news, and nothing is saved, so your saved game stays as it was. It uses the city from the title screen. **Esc** has **Start the mission again**, somewhere else, and **Back to
the mission editor**, where everything is as you left it, saved or not.

## Adding a setting (for whoever writes the code)

1. An `@export` in `game/missions/mission.gd` (the job) or `game/news/news_kind.gd` (the city). It shows in the editor at once, under its name in the code.
2. A line for it in `MissionFields.ARR_ROWS` (`game/missions/editor/mission_fields.gd`): the tab, its name, a word of help, its range, and when it is shown.
3. What it does: in `MissionRunner` for the job, or asked of `CityNews` for the city.
4. If it can't go with something, a line in `MissionChecks`; that is also what **Try it** warns about.

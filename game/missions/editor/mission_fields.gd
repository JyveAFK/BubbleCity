class_name MissionFields
extends RefCounted
## What the mission editor shows: a line for each setting of a Mission, in the order they are on the screen. To put a new setting in the
## editor add an @export to Mission (or NewsKind) and a line here; without a line it still shows, under its name in the code, at the
## end of the tab "The job".
##
## A line: "tab", "key" (the setting), "name", "kind", and as needed "help", "if" (is_shown), and for numbers "from", "to", "by" and
## "unit"; for PICK "names" and the value of the first of them, "first" (0 unless it says otherwise).

## HEAD is only a heading, and has no key. RANGE is a Vector2: at least and at most. NEWS picks missions with news, VEHICLE a vehicle (with
## "yours": also those from the vehicle editor), TRINKET a trinket. LONG is a text of a few lines. GOODS has no key: it fills in the settings
## of what you carry from one of the goods (CargoItem). PARTS picks the missions a whole shift is made of, in order.
enum Kind { HEAD, TICK, PICK, NUMBER, RANGE, HOUR, TEXT, LONG, NEWS, VEHICLE, TRINKET, GOODS, PARTS }

const STR_TABS: Array[String] = ["When", "The city", "The job", "Reward", "Words"]
const STR_COMES: Array[String] = ["By itself, as one of the night's news", "When other news is on", "By phone: somebody rings", "As a shift begins, for all of it", "Only as part of a whole shift"]
const STR_REACHES: Array[String] = ["The whole city", "One district", "A district and those next to it", "Two districts out", "Three districts out"]

const ARR_ROWS: Array[Dictionary] = [
	{"tab": 0, "kind": Kind.TICK, "key": "bolOn", "name": "In the game", "help": "Off: it never comes, but you can still try it."},
	{"tab": 0, "kind": Kind.PICK, "key": "intComes", "name": "How it comes", "names": STR_COMES},
	{"tab": 0, "kind": Kind.NEWS, "key": "arrNews", "name": "Which news", "if": "with news", "help": "Any of the ticked ones will do."},
	{"tab": 0, "kind": Kind.NUMBER, "key": "fltWeight", "name": "How often", "from": 0.0, "to": 10.0, "by": 0.1, "unit": "times as often as others", "help": "0: never."},
	{"tab": 0, "kind": Kind.TICK, "key": "bolDesert", "name": "Out in the desert", "help": "Only on shifts from the desert pizza parlor, and its news for anyone out there. Otherwise only in the city."},
	{"tab": 0, "kind": Kind.HOUR, "key": "fltHourFrom", "name": "Starts from", "help": "A night runs from 9 pm to 6 am. An hour of it is about 7 minutes of play."},
	{"tab": 0, "kind": Kind.HOUR, "key": "fltHourTo", "name": "Starts until"},
	{"tab": 0, "kind": Kind.TICK, "key": "bolWholeShift", "name": "Lasts a whole shift", "if": "news"},
	{"tab": 0, "kind": Kind.RANGE, "key": "vc2LastsMinutes", "name": "Lasts", "from": 5.0, "to": 540.0, "by": 5.0, "unit": "min", "if": "news, not a shift",
		"help": "At least and at most, on the game's clock: 9 of these are a minute of play. With a job it lasts until that is over."},
	{"tab": 0, "kind": Kind.NUMBER, "key": "fltNoticeMinutes", "name": "Announced before", "from": 0.0, "to": 60.0, "by": 1.0, "unit": "min on the game's clock", "if": "news"},
	{"tab": 0, "kind": Kind.PICK, "key": "intWeather", "name": "Weather", "names": ["Any", "Only when it is dry", "Only in the rain"]},
	{"tab": 0, "kind": Kind.HEAD, "name": "Where"},
	{"tab": 0, "kind": Kind.PICK, "key": "intReach", "name": "Size of the area", "names": STR_REACHES, "first": -1},
	{"tab": 0, "kind": Kind.PICK, "key": "intArea", "name": "Kind of district", "names": [], "first": -1, "if": "area"},
	{"tab": 0, "kind": Kind.RANGE, "key": "vc2Far", "name": "How far away", "from": 0.0, "to": 5000.0, "by": 50.0, "unit": "m", "if": "area", "help": "From your pizza place, at least and at most."},
	{"tab": 0, "kind": Kind.HEAD, "name": "Whose it is"},
	{"tab": 0, "kind": Kind.PICK, "key": "intFaction", "name": "Faction", "names": [], "first": -1, "help": "Faction neutral: anybody may ask, whatever they think of you."},
	{"tab": 0, "kind": Kind.PICK, "key": "intNeeds", "name": "They have to", "names": ["Nothing: anyone will do", "Like you", "Trust you"], "if": "asks"},

	{"tab": 1, "kind": Kind.HEAD, "name": "Pick any mix. What stays as it is changes nothing."},
	{"tab": 1, "kind": Kind.HEAD, "name": "Traffic"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltTraffic", "name": "Traffic", "from": 0.0, "to": 4.0, "by": 0.05, "unit": "times the usual"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "intBuses", "name": "More buses", "from": 0.0, "to": 20.0, "by": 1.0, "unit": "buses"},
	{"tab": 1, "kind": Kind.TICK, "key": "bolJam", "name": "Main roads jammed", "help": "Nothing on four wheels gets through."},
	{"tab": 1, "kind": Kind.TICK, "key": "bolCloses", "name": "A bridge is closed", "help": "Or a piece of main road, where there is no bridge."},
	{"tab": 1, "kind": Kind.TICK, "key": "bolChecks", "name": "Police checkpoints"},
	{"tab": 1, "kind": Kind.TICK, "key": "bolLockdown", "name": "Every street shut", "help": "With a gap a bike fits through. Only in the corporate core."},
	{"tab": 1, "kind": Kind.TEXT, "key": "strSign", "name": "Its signs say", "if": "lockdown"},
	{"tab": 1, "kind": Kind.TICK, "key": "bolFires", "name": "Fires beside them", "if": "lockdown"},
	{"tab": 1, "kind": Kind.TICK, "key": "bolRace", "name": "A street race"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "intRacers", "name": "Racers near you", "from": 0.0, "to": 20.0, "by": 1.0, "unit": "at once", "if": "race"},
	{"tab": 1, "kind": Kind.TICK, "key": "bolStrike", "name": "No subway trains"},
	{"tab": 1, "kind": Kind.HEAD, "name": "The district itself"},
	{"tab": 1, "kind": Kind.TICK, "key": "bolBlackout", "name": "The lights go out"},
	{"tab": 1, "kind": Kind.TICK, "key": "bolFlood", "name": "The streets flood"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltWind", "name": "Wind high up", "from": 0.0, "to": 20.0, "by": 0.5, "unit": "m/s, all over the city"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltStorm", "name": "Dust storm", "from": 0.0, "to": 1.0, "by": 0.05, "unit": "(0 is none, 1 is the thickest)", "help": "Only out in the desert."},
	{"tab": 1, "kind": Kind.TICK, "key": "bolSandThings", "name": "Something under the sand", "help": "Mounds that run through the desert's sand now and then. They touch nothing."},
	{"tab": 1, "kind": Kind.HEAD, "name": "Your ordinary orders"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltPay", "name": "Orders there pay", "from": 0.0, "to": 5.0, "by": 0.05, "unit": "times the usual"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltTip", "name": "And tip", "from": 0.0, "to": 5.0, "by": 0.05, "unit": "times the usual"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "intOrders", "name": "More orders", "from": 0.0, "to": 6.0, "by": 1.0, "unit": "waiting at once"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltShare", "name": "From there", "from": 0.0, "to": 1.0, "by": 0.05, "unit": "of new orders (0.5 is half)"},
	{"tab": 1, "kind": Kind.TICK, "key": "bolCritic", "name": "The food critic orders"},
	{"tab": 1, "kind": Kind.HEAD, "name": "Factions"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltStanding", "name": "Standing there", "from": 0.0, "to": 5.0, "by": 0.5, "unit": "times the usual"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltDispute", "name": "Two rivals at odds", "from": 0.0, "to": 10.0, "by": 0.5, "unit": "times as much lost", "help": "What a delivery to one costs you with the other. 0: no quarrel."},
	{"tab": 1, "kind": Kind.TICK, "key": "bolFestival", "name": "A festival", "help": "Of whoever most of the people there are."},
	{"tab": 1, "kind": Kind.HEAD, "name": "Fuel"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltFuel", "name": "Fuel costs", "from": 0.0, "to": 10.0, "by": 0.1, "unit": "times the usual"},
	{"tab": 1, "kind": Kind.NUMBER, "key": "fltDry", "name": "Pumps run dry", "from": 0.0, "to": 1.0, "by": 0.05, "unit": "of them (0.5 is half)"},

	{"tab": 2, "kind": Kind.PARTS, "key": "arrParts", "name": "Its jobs, in order", "if": "whole",
		"help": "Missions that come \"Only as part of a whole shift\". There is time for them until the shift ends, about 15 minutes of work in all."},
	{"tab": 2, "kind": Kind.PICK, "key": "intJob", "name": "The job", "names": ["None: only news", "Take things somewhere", "Knock things about", "Wreck things: a damage bill"]},
	{"tab": 2, "kind": Kind.NUMBER, "key": "intKnocks", "name": "How many", "from": 1.0, "to": 500.0, "by": 1.0, "unit": "cars and street things", "if": "knock", "help": "Only those in the area count."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "intBill", "name": "Damage to do", "from": 100.0, "to": 100000.0, "by": 100.0, "unit": "credits", "if": "wreck",
		"help": "Only what is wrecked in the area counts. A car is about 400, a van 600, a phone booth 250, a bin 15 (game/missions/wreck_settings.tres)."},
	{"tab": 2, "kind": Kind.HEAD, "name": "What you carry", "if": "deliver"},
	{"tab": 2, "kind": Kind.GOODS, "name": "Fill in from", "if": "deliver", "help": "Sets the names, the room each takes and the damage below. Change them afterwards as you like."},
	{"tab": 2, "kind": Kind.TEXT, "key": "strOne", "name": "One is called", "if": "deliver"},
	{"tab": 2, "kind": Kind.TEXT, "key": "strMany", "name": "More are called", "if": "deliver"},
	{"tab": 2, "kind": Kind.NUMBER, "key": "intStops", "name": "Places", "from": 1.0, "to": 12.0, "by": 1.0, "unit": "to take it to", "if": "deliver"},
	{"tab": 2, "kind": Kind.NUMBER, "key": "intAtEach", "name": "For each place", "from": 1.0, "to": 200.0, "by": 1.0, "unit": "of them", "if": "deliver", "help": "More than one for a bulk order. The room it all takes is places x this x the room each takes."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "intEnough", "name": "Needed", "from": 1.0, "to": 12.0, "by": 1.0, "unit": "places in time to earn it", "if": "deliver"},
	{"tab": 2, "kind": Kind.NUMBER, "key": "intUnits", "name": "Room each takes", "from": 0.0, "to": 1000.0, "by": 1.0, "unit": "units", "if": "deliver", "help": "A pizza is 1, a bicycle holds 4. 0: none, your orders stay as they are."},
	{"tab": 2, "kind": Kind.HEAD, "name": "From where to where", "if": "job"},
	{"tab": 2, "kind": Kind.PICK, "key": "intPickup", "name": "Start at", "names": ["Your pizza place", "The door of whoever asks", "Where you are"], "if": "job"},
	{"tab": 2, "kind": Kind.TICK, "key": "bolCorporate", "name": "Only a corporate door", "if": "their door"},
	{"tab": 2, "kind": Kind.RANGE, "key": "vc2FromFar", "name": "That door is", "from": 0.0, "to": 5000.0, "by": 10.0, "unit": "m", "if": "their door", "help": "From you, at least and at most, in a straight line."},
	{"tab": 2, "kind": Kind.PICK, "key": "intWhere", "name": "Take it to", "names": ["Doors in the area", "Roofs in the area", "The storm drains under it", "Doors that far from the start", "A village out past the city", "Tombs in a graveyard, its mausoleum last", "Guards at a gate in the giant walls, and along the top", "The door on top of a massive blimp", "The desert pizza parlor", "Homesteads in the desert"], "if": "deliver", "help": "With one place, a graveyard is only the mausoleum."},
	{"tab": 2, "kind": Kind.RANGE, "key": "vc2ToFar", "name": "They are", "from": 0.0, "to": 5000.0, "by": 10.0, "unit": "m", "if": "near", "help": "From the start, at least and at most, in a straight line. For a village: where there is none near enough."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltVillageFar", "name": "Village up to", "from": 1000.0, "to": 30000.0, "by": 500.0, "unit": "m away", "if": "village", "help": "Endless has no villages, and Seattle's nearest are about 17 km out."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltGraveyardFar", "name": "Graveyard up to", "from": 500.0, "to": 30000.0, "by": 500.0, "unit": "m away", "if": "graveyard", "help": "They are rare: only in gothic districts and where the Undead live."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltGateFar", "name": "Gate up to", "from": 500.0, "to": 30000.0, "by": 500.0, "unit": "m away", "if": "guards", "help": "Only in a city with giant walls. The first is at the door, the others (up to 4) along the top."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltBlimpFar", "name": "Blimp up to", "from": 500.0, "to": 10000.0, "by": 250.0, "unit": "m away", "if": "blimp", "help": "From your pizza place. It flies on slowly, about 800 m up."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltTallest", "name": "Roofs up to", "from": 20.0, "to": 400.0, "by": 5.0, "unit": "m high", "if": "roofs"},
	{"tab": 2, "kind": Kind.HEAD, "name": "Time", "if": "job"},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltMinutes", "name": "Time for it", "from": 0.0, "to": 20.0, "by": 0.5, "unit": "minutes", "if": "job", "help": "0: worked out from how far it is, by the next three."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltPace", "name": "Pace", "from": 1.0, "to": 40.0, "by": 0.1, "unit": "m/s along the way", "if": "worked out", "help": "Slower is easier. A bicycle does about 8, a car in town 15."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltEach", "name": "And for each", "from": 0.0, "to": 120.0, "by": 1.0, "unit": "seconds more", "if": "worked out"},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltExtra", "name": "And once", "from": 0.0, "to": 600.0, "by": 1.0, "unit": "seconds more", "if": "worked out"},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltFetchMinutes", "name": "Time to fetch it", "from": 0.0, "to": 20.0, "by": 0.5, "unit": "minutes", "if": "fetch", "help": "0: worked out from how far it is."},
	{"tab": 2, "kind": Kind.HEAD, "name": "Vehicle", "if": "job"},
	{"tab": 2, "kind": Kind.VEHICLE, "key": "intLend", "name": "Lent to you", "yours": true, "if": "job", "help": "Those from the vehicle editor are in the list too, once saved."},
	{"tab": 2, "kind": Kind.TICK, "key": "bolOnIt", "name": "Only counts on it", "if": "lends"},
	{"tab": 2, "kind": Kind.HEAD, "name": "Damage", "if": "job"},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltCargoDamage", "name": "To what you carry", "from": 0.0, "to": 50.0, "by": 0.1, "unit": "times the usual", "if": "deliver",
		"help": "0: nothing hurts it. 1: only crashes do, as with a pizza. Above 1 even a light touch does: 20 is a wedding cake."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltWhole", "name": "No good under", "from": 0.0, "to": 100.0, "by": 1.0, "unit": "% whole", "if": "fragile"},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltVehicleDamage", "name": "To your vehicle", "from": 0.0, "to": 10.0, "by": 0.1, "unit": "times the usual", "if": "job"},
	{"tab": 2, "kind": Kind.TICK, "key": "bolWrecks", "name": "You flatten things", "if": "can crush",
		"help": "Your vehicle crushes cars and tears off what stands on the pavement, as a tank does. A damage bill always comes with this."},
	{"tab": 2, "kind": Kind.NUMBER, "key": "fltCaused", "name": "That you cause", "from": 0.0, "to": 10.0, "by": 0.1, "unit": "times the usual", "if": "job",
		"help": "How hard cars and street things are knocked about, up to 3 times, and how long the cars stand afterwards. Buildings can't be damaged. What you flatten doesn't need this."},

	{"tab": 3, "kind": Kind.HEAD, "name": "There is no reward without a job.", "if": "no job"},
	{"tab": 3, "kind": Kind.NUMBER, "key": "intPay", "name": "Credits for each", "from": 0.0, "to": 500.0, "by": 1.0, "unit": "place, or thing knocked about", "if": "job"},
	{"tab": 3, "kind": Kind.NUMBER, "key": "intBonus", "name": "Credits at the end", "from": 0.0, "to": 5000.0, "by": 5.0, "unit": "once", "if": "job"},
	{"tab": 3, "kind": Kind.NUMBER, "key": "intStanding", "name": "Standing", "from": 0.0, "to": 50.0, "by": 1.0, "unit": "more with whoever asked", "if": "job", "help": "Liked is from 10, trusted from 30, and 50 is the most."},
	{"tab": 3, "kind": Kind.TICK, "key": "bolLikeStops", "name": "Each place likes you", "if": "deliver", "help": "As for a quick delivery to whoever lives there."},
	{"tab": 3, "kind": Kind.TRINKET, "key": "strTrinket", "name": "A trinket", "if": "job", "help": "Once you have it the mission doesn't come again."},
	{"tab": 3, "kind": Kind.VEHICLE, "key": "intKeep", "name": "A vehicle to keep", "if": "job", "help": "Once you have it the mission doesn't come again."},
	{"tab": 3, "kind": Kind.NUMBER, "key": "fltKeepChance", "name": "How likely that is", "from": 0.05, "to": 1.0, "by": 0.05, "unit": "(1 is always, 0.5 is half the time)", "if": "keeps",
		"help": "Every time you don't get it, it is 0.3 likelier the next time."},
	{"tab": 3, "kind": Kind.TICK, "key": "bolOpensDesert", "name": "Opens Desert Pizzas", "if": "job", "help": "Shifts can start at the desert pizza parlor from then on. It stops coming once they can."},

	{"tab": 4, "kind": Kind.HEAD, "name": "{place} is the district and {who} whoever asks. News also knows {road}, {faction} and {rival}."},
	{"tab": 4, "kind": Kind.HEAD, "name": "In the news", "if": "in the news"},
	{"tab": 4, "kind": Kind.TEXT, "key": "strTitle", "name": "Headline", "if": "in the news", "help": "For a job that isn't news by itself: empty is the job's title."},
	{"tab": 4, "kind": Kind.LONG, "key": "strBanner", "name": "Line under it", "if": "in the news", "help": "On the banner. For a job that isn't news by itself: empty is no banner."},
	{"tab": 4, "kind": Kind.LONG, "key": "strWhat", "name": "On the phone", "if": "in the news"},
	{"tab": 4, "kind": Kind.HEAD, "name": "For the job", "if": "job"},
	{"tab": 4, "kind": Kind.TEXT, "key": "strJobTitle", "name": "Title", "if": "job"},
	{"tab": 4, "kind": Kind.LONG, "key": "strAsk", "name": "What they ask", "if": "job"},
	{"tab": 4, "kind": Kind.LONG, "key": "strLoaded", "name": "Once you have it", "if": "job", "help": "Empty: where to take it."},
	{"tab": 4, "kind": Kind.LONG, "key": "strLast", "name": "Before the last", "if": "graveyard", "help": "Once only the mausoleum is left."},
	{"tab": 4, "kind": Kind.TEXT, "key": "strDone", "name": "When it's done", "if": "job", "help": "Empty: Well done."},
	{"tab": 4, "kind": Kind.TEXT, "key": "strHow", "name": "How to get it", "if": "keeps", "help": "For the vehicle to keep, on the phone and at the start of a shift."},
]
## What means nothing for a mission that takes a whole shift, besides all of the tabs "The city" and "The job".
const ARR_NOT_WHOLE: Array[String] = ["Where", "intReach", "intArea", "vc2Far", "intPay", "bolLikeStops", "strLoaded"]
## Settings that are on the screen somewhere else, or not at all.
const ARR_ELSEWHERE: Array[String] = ["strId", "strShort", "strLend"]


## The lines there are, with one for every setting that has none here.
static func rows() -> Array[Dictionary]:
	var arrOut: Array[Dictionary] = []
	var arrKeys: Array[String] = ARR_ELSEWHERE.duplicate()
	for dicRow: Dictionary in ARR_ROWS:
		var dicFull: Dictionary = dicRow.duplicate()
		arrKeys.append(dicRow.get("key", ""))
		if dicRow.get("key", "") == "intArea":
			dicFull["names"] = ["Any"] + CityDistrictStyle.STR_STYLE_NAMES
		elif dicRow.get("key", "") == "intFaction":
			dicFull["names"] = ["Faction neutral"] + CityFactions.STR_NAMES
		arrOut.append(dicFull)
	for dicProperty: Dictionary in Mission.new().get_property_list():
		var strKey: String = dicProperty["name"]
		var intUsage: int = dicProperty["usage"]
		if (intUsage & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0 or (intUsage & PROPERTY_USAGE_EDITOR) == 0 or arrKeys.has(strKey):
			continue
		var dicKinds: Dictionary[int, Kind] = {TYPE_BOOL: Kind.TICK, TYPE_INT: Kind.NUMBER, TYPE_FLOAT: Kind.NUMBER, TYPE_VECTOR2: Kind.RANGE, TYPE_STRING: Kind.TEXT}
		if dicKinds.has(dicProperty["type"]):
			arrOut.append({"tab": 2, "kind": dicKinds[dicProperty["type"]], "key": strKey, "name": strKey, "from": -10000.0, "to": 10000.0,
				"by": 1.0 if dicProperty["type"] == TYPE_INT else 0.01, "unit": ""})
	return arrOut


## Whether a line means anything for this mission, by its "if".
static func is_shown(resMission: Mission, dicRow: Dictionary) -> bool:
	if resMission.is_whole() and ((int(dicRow["tab"]) == 2 and dicRow.get("key", "") != "arrParts") or int(dicRow["tab"]) == 1 or ARR_NOT_WHOLE.has(dicRow.get("key", dicRow["name"]))):
		return false # Its parts say all that.
	var bolJob: bool = resMission.has_job()
	var bolDeliver: bool = resMission.intJob == Mission.Job.DELIVER
	var bolNews: bool = resMission.intComes == Mission.Comes.NEWS
	match dicRow.get("if", ""):
		"news":
			return bolNews
		"news, not a shift":
			return bolNews and not resMission.bolWholeShift
		"whole":
			return resMission.is_whole()
		"with news":
			return resMission.intComes == Mission.Comes.WITH_NEWS
		"area":
			return not resMission.is_city_wide() or resMission.needs_area()
		"asks":
			return bolJob and (resMission.intFaction >= 0 or resMission.intPickup == Mission.Pickup.THEIR_DOOR)
		"lockdown":
			return resMission.bolLockdown
		"race":
			return resMission.bolRace
		"no job":
			return not bolJob
		"job":
			return bolJob
		"knock":
			return resMission.intJob == Mission.Job.KNOCK
		"wreck":
			return resMission.intJob == Mission.Job.WRECK
		"can crush":
			return bolJob and resMission.intJob != Mission.Job.WRECK
		"deliver":
			return bolDeliver
		"their door":
			return bolJob and resMission.intPickup == Mission.Pickup.THEIR_DOOR
		"near":
			return bolDeliver and (resMission.intWhere == Mission.Where.NEAR or resMission.intWhere == Mission.Where.VILLAGE or resMission.intWhere == Mission.Where.HOMESTEADS)
		"village":
			return bolDeliver and resMission.intWhere == Mission.Where.VILLAGE
		"graveyard":
			return bolDeliver and resMission.intWhere == Mission.Where.GRAVEYARD
		"guards":
			return bolDeliver and resMission.intWhere == Mission.Where.GUARDS
		"blimp":
			return bolDeliver and resMission.intWhere == Mission.Where.BLIMP
		"roofs":
			return bolDeliver and resMission.intWhere == Mission.Where.ROOFS
		"worked out":
			return bolJob and resMission.fltMinutes <= 0.0
		"fetch":
			return bolJob and resMission.intPickup != Mission.Pickup.NOTHING
		"lends":
			return bolJob and resMission.lends()
		"fragile":
			return bolDeliver and resMission.fltCargoDamage > 0.0
		"in the news":
			return bolNews or resMission.changes_city() or resMission.needs_area()
		"keeps":
			return bolJob and resMission.intKeep != Mission.INT_NO_VEHICLE
	return true

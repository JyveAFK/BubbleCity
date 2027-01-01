class_name Mission
extends NewsKind
## One mission: when it comes, what it changes in the city, the job in it, what you get for it, and its words. News with no job, a job
## with no news, or both. Each is a file of its own in game/missions/list/ (MissionLibrary). Make and change them in the mission editor
## (game/missions/editor/mission_editor.tscn, F6), or open one in the Inspector. What happens in the city is NewsKind's half of it,
## run by CityNews; the job is this half, run by MissionRunner.
##
## To add a setting to the job: an @export here, a line for it in MissionFields.ARR_ROWS (without one it still shows in the editor,
## under its name in the code), and what it does in MissionRunner.
##
## In the words, {place} is the district, and {who} whoever asks.

## NEWS: by itself, one of the night's events. WITH_NEWS: a job that comes when other news is on (arrNews). PHONE: somebody phones,
## whatever the news. What the last two change in the city begins once you say yes, and ends with the job.
## SHIFT: asked as a shift begins, and it takes all of it: other missions (arrParts), one after another. PART: never by itself, only as one of those.
enum Comes { NEWS, WITH_NEWS, PHONE, SHIFT, PART }
enum Weather { ANY, DRY, RAIN }
## How well whoever asks has to like you (FactionSettings).
enum Needs { NOTHING, LIKED, TRUSTED }
## DELIVER: take things to doors, roofs or the drains. KNOCK: knock cars and street things about in the area. WRECK: do so many credits of damage
## there (intBill, WreckSettings).
enum Job { NONE, DELIVER, KNOCK, WRECK }
enum Pickup { PIZZA_PLACE, THEIR_DOOR, NOTHING }
## AREA: ordinary doors in the area. ROOFS: over the tops of its towers. DRAINS: down in the storm drains under it; at doors where the
## city has none. NEAR: doors that far from where you pick up. VILLAGE: the houses of a village out past the city; doors that far from
## where you pick up, close together, where there is no village near enough. GRAVEYARD: tombs of the nearest graveyard, and its mausoleum last.
## GUARDS: the guards of a gate in the giant walls, the first at its door and the others along the top. The gate's faction asks. Only in a
## city with walls. BLIMP: the door on top of the nearest massive blimp (BlimpDeck), one stop. You have to fly there.
## PARLOR: the desert pizza parlor, one stop a very long way off (CityHome), once you own a car. HOMESTEADS: in the desert, those nearest where
## you pick up, no further off than vc2ToFar.
enum Where { AREA, ROOFS, DRAINS, NEAR, VILLAGE, GRAVEYARD, GUARDS, BLIMP, PARLOR, HOMESTEADS }

const INT_NOBODY: int = -1
const INT_NO_VEHICLE: int = -1
const INT_ANY_AREA: int = -1
const INT_PARTS_MOST: int = 6
## Each time you don't get a vehicle there was a chance of, the chance grows by this.
const FLT_LUCK: float = 0.3

@export_group("When")
@export var intComes: Comes = Comes.NEWS
## WITH_NEWS: the missions with news it can come with (strId).
@export var arrNews: Array[String] = []
@export var intWeather: Weather = Weather.ANY
## The kind of district it happens in (CityDistrictStyle.Style), or INT_ANY_AREA.
@export_range(-1, 8) var intArea: int = INT_ANY_AREA
## Whose it is (CityFactions.Faction). INT_NOBODY: faction neutral, anyone may ask.
@export_range(-1, 5) var intFaction: int = INT_NOBODY
@export var intNeeds: Needs = Needs.NOTHING

@export_group("The whole shift")
## SHIFT: the missions it is made of (strId), in this order. Each is a job as usual, but all of them have until the end of the shift, every
## stop counts, and what gets broken is fetched again. In a part, whoever asks for the whole of it asks.
@export var arrParts: Array[String] = []

@export_group("The job")
@export var intJob: Job = Job.NONE
## What you carry, one and more of them.
@export var strOne: String = "pizza"
@export var strMany: String = "pizzas"
@export var intPickup: Pickup = Pickup.PIZZA_PLACE
## THEIR_DOOR: only doors in the corporate core ask.
@export var bolCorporate: bool = false
## How far off whoever asks may be, and from the pickup to a NEAR door, metres in a straight line, at least and at most.
@export var vc2FromFar: Vector2 = Vector2(80.0, 550.0)
@export var vc2ToFar: Vector2 = Vector2(250.0, 750.0)
@export var intWhere: Where = Where.NEAR
## VILLAGE: no village further from the pickup than this, metres in a straight line.
@export_range(1000.0, 30000.0, 500.0) var fltVillageFar: float = 12000.0
## GRAVEYARD: no graveyard further from the pickup than this, metres in a straight line. It doesn't come where there is none.
@export_range(500.0, 30000.0, 500.0) var fltGraveyardFar: float = 6000.0
## GUARDS: no gate further from the pickup than this, metres in a straight line. It doesn't come where there is none.
@export_range(500.0, 30000.0, 500.0) var fltGateFar: float = 8000.0
## BLIMP: it doesn't come unless a massive blimp is as near your pizza place as this, metres in a straight line.
@export_range(500.0, 10000.0, 250.0) var fltBlimpFar: float = 5000.0
## The towers of ROOFS are at most this tall, metres.
@export_range(20.0, 400.0, 5.0) var fltTallest: float = 180.0
## How many there are, one for each stop, and how many have to get there.
@export_range(1, 12) var intStops: int = 1
@export_range(1, 12) var intEnough: int = 1
## So many of them go to each stop.
@export_range(1, 200) var intAtEach: int = 1
## The room each takes among your pizzas while you carry it (0: none).
@export_range(0, 1000) var intUnits: int = 0
## KNOCK: this many cars and street things.
@export_range(1, 500) var intKnocks: int = 30
## WRECK: this many credits of damage.
@export_range(100, 100000, 100) var intBill: int = 4000
## Minutes to fetch it, and to do the job. 0: worked out from the way there, by the next three.
@export_range(0.0, 20.0, 0.5) var fltFetchMinutes: float = 0.0
@export_range(0.0, 20.0, 0.5) var fltMinutes: float = 0.0
## This many metres a second along the way, this many seconds more for each stop, and this many once.
@export_range(1.0, 40.0, 0.1) var fltPace: float = 6.7
@export_range(0.0, 120.0, 1.0) var fltEach: float = 0.0
@export_range(0.0, 600.0, 1.0) var fltExtra: float = 81.0
## The vehicle lent to you for it (CityPlayer.Mode), or CityPlayer.Mode.LENT with strLend one from the vehicle editor (its file).
@export var intLend: int = INT_NO_VEHICLE
@export var strLend: String = ""
## It only counts on the vehicle that is lent.
@export var bolOnIt: bool = true
## Damage you take, as times the usual: what you carry (0: nothing hurts it; above 1 even the lightest knock does), and the vehicle.
@export_range(0.0, 50.0, 0.1) var fltCargoDamage: float = 1.0
@export_range(0.0, 10.0, 0.1) var fltVehicleDamage: float = 1.0
## What you carry has to be at least this whole at the end, percent.
@export_range(0.0, 100.0, 1.0) var fltWhole: float = 60.0
## Damage you do, as times the usual: how hard you knock cars and street things about, and how long the cars stand.
@export_range(0.0, 10.0, 0.1) var fltCaused: float = 1.0
## What you drive for it crushes the cars it runs into, parked or not, and tears off what stands on the pavement.
@export var bolWrecks: bool = false

@export_group("The reward")
## Credits for each stop (or each thing knocked about), and once at the end.
@export_range(0, 500) var intPay: int = 0
@export_range(0, 5000) var intBonus: int = 0
## Each stop counts as a delivery with whoever lives there.
@export var bolLikeStops: bool = false
## This much more standing with whoever asked.
@export_range(0, 50) var intStanding: int = 0
## A trinket (Trinket.strId), and a vehicle to keep (CityPlayer.Mode). With either, it stops coming once you have them.
@export var strTrinket: String = ""
@export var intKeep: int = INT_NO_VEHICLE
## How likely it is that you get that vehicle: 1 is always. Every time you don't, it is likelier the next time (keep_chance).
@export_range(0.0, 1.0, 0.05) var fltKeepChance: float = 1.0
## Your shifts can start at the desert pizza parlor from then on (ShiftBases). It stops coming once they can.
@export var bolOpensDesert: bool = false

@export_group("The job's words")
@export var strJobTitle: String = ""
## What they say on the phone.
@export_multiline var strAsk: String = ""
## Once you have it all: what to do now.
@export_multiline var strLoaded: String = ""
## GRAVEYARD: once only the mausoleum is left.
@export_multiline var strLast: String = ""
## The end of it, instead of the usual words.
@export var strDone: String = ""
## How the vehicle to keep can be had, for the phone and the start of a shift.
@export var strHow: String = ""


func has_job() -> bool:
	return intJob != Job.NONE or is_whole()


## Made of other missions, for a whole shift.
func is_whole() -> bool:
	return intComes == Comes.SHIFT


## How likely you get its vehicle after this many times without.
func keep_chance(intMisses: int) -> float:
	return minf(fltKeepChance + FLT_LUCK * float(intMisses), 1.0)


## Whether it is about doing damage in the area, not about taking anything anywhere.
func is_rampage() -> bool:
	return intJob == Job.KNOCK or intJob == Job.WRECK


## What the time for it is worked out from, in place of stops: the things to knock about, or every 100 credits of damage.
func rampage_stops() -> int:
	@warning_ignore("integer_division")
	return intBill / 100 if intJob == Job.WRECK else intKnocks


## Whether you crush cars doing it. A damage bill always comes with that.
func crushes() -> bool:
	return bolWrecks or intJob == Job.WRECK


## Whether the job happens in an area, not just at doors.
func needs_area() -> bool:
	return is_rampage() or (intJob == Job.DELIVER and [Where.AREA, Where.ROOFS, Where.DRAINS].has(intWhere))


func lends() -> bool:
	return intLend != INT_NO_VEHICLE


## Whether it may start at this hour of the game's clock.
func is_hour(fltHour: float) -> bool:
	return fposmod(fltHour - fltHourFrom, 24.0) <= fposmod(fltHourTo - fltHourFrom, 24.0)


## Whether the weather suits it (CityWeather.Kind).
func is_weather(intKind: int) -> bool:
	return intWeather == Weather.ANY or (intWeather == Weather.DRY) == (intKind == CityWeather.Kind.DRY)


## The vehicle that is lent, in words.
func lent_name() -> String:
	if intLend != CityPlayer.Mode.LENT:
		return CityPlayer.STR_NAMES[intLend] if lends() else ""
	var resRecipe: VehicleRecipe = lent_recipe()
	return resRecipe.strName if resRecipe != null else "vehicle"


## The recipe from the vehicle editor that is lent, or null.
func lent_recipe() -> VehicleRecipe:
	return load(strLend) as VehicleRecipe if intLend == CityPlayer.Mode.LENT and ResourceLoader.exists(strLend) else null


## The units the lent vehicle has room for with this box; 0 if it lends none.
func lent_room(resBox: PizzaBox) -> int:
	if not lends():
		return 0
	var resRecipe: VehicleRecipe = lent_recipe()
	return roundi(float(resRecipe.carries()) * resBox.fltRoom) if resRecipe != null else LoadoutSettings.load_shared().room_on(intLend, resBox)


## What you carry for this many stops, counted: "4 pizzas".
func cargo_text(intPlaces: int) -> String:
	return "%d %s" % [intPlaces * intAtEach, strOne if intPlaces * intAtEach == 1 else strMany]


## What you carry is this from now on: its names, its room, and what hurts it.
func carry(resItem: CargoItem) -> void:
	strOne = resItem.strName
	strMany = resItem.strNames
	intUnits = resItem.intUnits
	fltCargoDamage = resItem.fltDamage
	fltWhole = resItem.fltWhole if resItem.fltWhole > 0.0 else 60.0


## The room what goes to this many stops takes.
func units_needed(intPlaces: int) -> int:
	return intUnits * intAtEach * intPlaces if intJob == Job.DELIVER else 0


## What it does to what you carry, your vehicle and everything else, in words; none for the usual.
func risk_lines() -> Array[String]:
	var arrOut: Array[String] = []
	if intJob == Job.DELIVER and fltCargoDamage > 1.0:
		arrOut.append("Careful: knocks hurt it %s as much, even light ones, and under %.0f%% whole it is no good." % [_times(fltCargoDamage), fltWhole])
	if fltVehicleDamage != 1.0:
		arrOut.append("Crashes hurt your vehicle %s as much." % _times(fltVehicleDamage) if fltVehicleDamage > 0.0 else "Crashes don't hurt your vehicle.")
	if crushes():
		arrOut.append("You flatten cars and whatever stands on the pavement. Buses and big trucks still stop you.")
	if fltCaused != 1.0 and not crushes():
		arrOut.append("You hit everything %s as hard." % _times(fltCaused) if fltCaused > 0.0 else "What you hit hardly feels it.")
	return arrOut


static func _times(fltTimes: float) -> String:
	if fltTimes < 1.0:
		return "only half" if fltTimes == 0.5 else "only %.0f%%" % (fltTimes * 100.0)
	return "twice" if fltTimes == 2.0 else "%s times" % String.num(fltTimes, 0 if is_equal_approx(fltTimes, roundf(fltTimes)) else 1)


## What you get, in words. bolNamed: with the trinket's id; you aren't told before you have it. intMisses: as in keep_chance.
func reward_text(bolNamed: bool, intMisses: int = 0) -> String:
	var arrOut: Array[String] = []
	if intPay > 0:
		arrOut.append(("%d credits each" if intAtEach == 1 or is_rampage() else "%d credits at each place") % intPay if is_rampage() or intStops > 1 else "%d credits" % (intPay + intBonus))
	if intBonus > 0 and (intPay == 0 or is_rampage() or intStops > 1):
		arrOut.append("%d credits%s" % [intBonus, " at the end" if intPay > 0 else ""])
	if intStanding > 0 and (intFaction >= 0 or intPickup == Pickup.THEIR_DOOR or intWhere == Where.GUARDS):
		arrOut.append("%d more standing with %s" % [intStanding, CityFactions.STR_NAMES[intFaction] if intFaction >= 0 else "whoever asked"])
	if strTrinket != "":
		arrOut.append("the trinket %s" % strTrinket if bolNamed else "something odd")
	if intKeep != INT_NO_VEHICLE:
		var fltChance: float = keep_chance(intMisses)
		arrOut.append("the %s to keep" % CityPlayer.name_of(intKeep) if fltChance >= 1.0 else "a chance of the %s to keep (%.0f%%)" % [CityPlayer.name_of(intKeep), fltChance * 100.0])
	if bolOpensDesert:
		arrOut.append("%s, a new place to start your shifts" % ShiftBases.STR_NAMES[ShiftBases.Base.DESERT])
	return ", ".join(arrOut) if not arrOut.is_empty() else "their thanks"


## The same mission with nothing in it but where it is: what marks a job's area on the map when nothing else happens there.
func marker() -> Mission:
	var resOut: Mission = Mission.new()
	for strField: String in ["strId", "strShort", "strTitle", "strBanner", "strWhat", "vc2Far", "intArea", "intComes"]:
		resOut.set(strField, get(strField))
	if resOut.strTitle == "":
		resOut.strTitle = strJobTitle
	if resOut.strWhat == "":
		resOut.strWhat = strAsk
	resOut.intReach = maxi(intReach, 0)
	return resOut


## Another just like it.
func copy() -> Mission:
	var resOut: Mission = duplicate() as Mission
	resOut.arrNews = arrNews.duplicate()
	resOut.arrParts = arrParts.duplicate()
	return resOut

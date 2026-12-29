class_name CityFactions
extends RefCounted
## The six factions the city's peoples belong to, and how well you stand with each. A delivery raises
## your standing with whoever lives there and lowers it with their rival; a garage charges by it
## (FactionSettings has the numbers). Every building keeps its own people (CityPeople.Kind), so a
## faction can be split later: only ARR_OF_PEOPLE says who belongs where.

enum Faction { HUMAN, SHORTS, ELVES, GREENSKINS, UNDEAD, OTHERS }

const STR_NAMES: Array[String] = ["Humans", "Shorts", "Elves", "Greenskins", "Undead", "Others"]
## Who is in each, for the phone.
const STR_MEMBERS: Array[String] = ["humans", "dwarves, gnomes", "elves, high elves, dark elves", "orcs, goblins, trolls", "undead, Dark order",
	"mindflayers, otherworlders"]
## By CityPeople.Kind.
const ARR_OF_PEOPLE: Array[int] = [Faction.HUMAN, Faction.SHORTS, Faction.ELVES, Faction.ELVES, Faction.SHORTS, Faction.GREENSKINS,
	Faction.GREENSKINS, Faction.GREENSKINS, Faction.ELVES, Faction.UNDEAD, Faction.UNDEAD, Faction.OTHERS, Faction.OTHERS]
## By Faction: whom a delivery to them annoys.
const ARR_RIVALS: Array[int] = [Faction.UNDEAD, Faction.OTHERS, Faction.GREENSKINS, Faction.ELVES, Faction.HUMAN, Faction.SHORTS]

var resSettings: FactionSettings
## By Faction.
var arrStanding: Array[int] = [0, 0, 0, 0, 0, 0]


func _init(resNewSettings: FactionSettings) -> void:
	resSettings = resNewSettings


## The faction of a people (CityPeople.Kind).
static func of_people(intPeople: int) -> int:
	return ARR_OF_PEOPLE[intPeople] if intPeople >= 0 and intPeople < ARR_OF_PEOPLE.size() else int(Faction.HUMAN)


## You delivered to one of this people. vc2Times: how many times as much as usual it counts with them, and with
## their rival (the news, CityNews.standing_times). bolFast: with plenty of time left. intMore: what your trinkets add, or
## take off, never to below nothing. Returns what changed, in words: "Elves +2, Greenskins -1".
func delivered_to(intPeople: int, vc2Times: Vector2 = Vector2.ONE, bolFast: bool = false, intMore: int = 0) -> String:
	var intFaction: int = of_people(intPeople)
	var intUsual: int = resSettings.intFastDelivery if bolFast else resSettings.intDelivery
	var intUp: int = _add(intFaction, maxi(roundi(float(intUsual) * vc2Times.x) + intMore, 0))
	var intDown: int = _add(ARR_RIVALS[intFaction], -roundi(float(resSettings.intRivalLoses) * vc2Times.y))
	return "%s %s, %s %s" % [STR_NAMES[intFaction], signed(intUp), STR_NAMES[ARR_RIVALS[intFaction]], signed(intDown)]


## This much more with a faction, for a job well done (MissionRunner). Returns how far it really moved.
func reward(intFaction: int, intBy: int) -> int:
	return _add(intFaction, intBy)


## Returns how far it really moved.
func _add(intFaction: int, intBy: int) -> int:
	var intWas: int = arrStanding[intFaction]
	arrStanding[intFaction] = clampi(intWas + intBy, -resSettings.intMost, resSettings.intMost)
	return arrStanding[intFaction] - intWas


static func signed(intValue: int) -> String:
	return "%+d" % intValue if intValue != 0 else "0"


func word(intFaction: int) -> String:
	return resSettings.word(arrStanding[intFaction])


func price_times(intFaction: int) -> float:
	return resSettings.price_times(arrStanding[intFaction])


func time_times(intFaction: int) -> float:
	return resSettings.time_times(arrStanding[intFaction])


## What their garages charge you, in words: "12% cheaper", "usual price".
func price_text(intFaction: int) -> String:
	return _percent_text(price_times(intFaction), "cheaper", "dearer", "usual price")


func time_text(intFaction: int) -> String:
	return _percent_text(time_times(intFaction), "quicker", "slower", "usual time")


static func _percent_text(fltTimes: float, strLess: String, strMore: String, strSame: String) -> String:
	var intPercent: int = roundi((fltTimes - 1.0) * 100.0)
	return strSame if intPercent == 0 else "%d%% %s" % [absi(intPercent), strLess if intPercent < 0 else strMore]


## Goes on from a saved game (the standings in Faction order; any missing are 0).
func restore(arrSaved: Array) -> void:
	for intI: int in range(arrStanding.size()):
		arrStanding[intI] = clampi(int(arrSaved[intI]), -resSettings.intMost, resSettings.intMost) if intI < arrSaved.size() else 0

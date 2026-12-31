class_name MapLayout
extends RefCounted
## The values of a map made from scratch (NewMapMenu, kept by OwnMaps): what lies each way from the start and how far off, how
## big the city is, and its lakes; and how they go into a region preset. It starts from the Endless map, where
## the city goes on for ever each way.
##
## The values are plain numbers with these names: "north_is" (a Kind) and "north_at" (metres), the same for south, east and west,
## and those in DIC_SLIDERS. What is not there is as in blank().

enum Kind { CITY, SEA, FARMLAND, PLAINS, DESERT, MOUNTAINS }

const STR_KINDS: Array[String] = ["City", "Sea", "Farmland", "Plains", "Desert", "Mountains"]
## The band each kind sets on a CityRegionEdge. The city is where there is none.
const STR_BANDS: Array[String] = ["", "fltWaterAt", "fltFarmlandAt", "fltPlainsAt", "fltDesertAt", "fltMountainsAt"]
## As CityRegionPreset.edges() has them.
const STR_WAYS: Array[String] = ["north", "south", "east", "west"]
## The nearest that each kind may begin, metres, so that there is always a city round the start.
const ARR_NEAREST: Array[float] = [2000.0, 1500.0, 2000.0, 2000.0, 2000.0, 2000.0]
## How far out the mountains take to rise half way, for each metre of their height: any steeper, and the highways could not climb them.
const FLT_RISE: float = 5.0
const FLT_FURTHEST: float = 20000.0
const FLT_STEP: float = 500.0
## Where a kind begins until you move it, metres.
const FLT_USUAL: float = 6000.0
## The size that stands for a city without an end. One step past the biggest.
const FLT_ENDLESS: float = 20500.0
## The map underneath, by its file's name.
const STR_BASE: String = "endless"
## Name -> [words, least, most, step, to begin with, about it].
const DIC_SLIDERS: Dictionary[String, Array] = {
	"city_size": ["City size", 2000.0, FLT_ENDLESS, 500.0, FLT_ENDLESS, "How far the city reaches from the start. Past it is open country."],
	"lakes": ["Lakes", 0.0, 0.8, 0.05, 0.0, "How much of the land has lakes."],
	"lake_size": ["Lake size", 300.0, 3000.0, 100.0, 900.0, "About how far across a lake is."],
	"mountain_height": ["Mountain height", 200.0, 3000.0, 50.0, 900.0, "How high the mountains are, once you pick Mountains for a direction."],
}


## Every value as it is on a new map.
static func blank() -> Dictionary[String, float]:
	var dicOut: Dictionary[String, float] = {}
	for strWay: String in STR_WAYS:
		dicOut[strWay + "_is"] = float(Kind.CITY)
		dicOut[strWay + "_at"] = FLT_USUAL
	for strValue: String in DIC_SLIDERS:
		dicOut[strValue] = float(DIC_SLIDERS[strValue][4])
	return dicOut


## All the values, within their ranges, from ones that may be missing or wrong.
static func fitted(dicLayout: Dictionary[String, float]) -> Dictionary[String, float]:
	var dicOut: Dictionary[String, float] = blank()
	for strValue: String in dicOut:
		if dicLayout.has(strValue) and is_finite(dicLayout[strValue]):
			dicOut[strValue] = dicLayout[strValue]
	for strWay: String in STR_WAYS:
		var intKind: int = clampi(roundi(dicOut[strWay + "_is"]), 0, STR_KINDS.size() - 1)
		dicOut[strWay + "_is"] = float(intKind)
		dicOut[strWay + "_at"] = clampf(dicOut[strWay + "_at"], ARR_NEAREST[intKind], FLT_FURTHEST)
	for strValue: String in DIC_SLIDERS:
		dicOut[strValue] = clampf(dicOut[strValue], float(DIC_SLIDERS[strValue][1]), float(DIC_SLIDERS[strValue][2]))
	return dicOut


static func kind_of(dicLayout: Dictionary[String, float], strWay: String) -> int:
	return int(dicLayout.get(strWay + "_is", 0.0))


static func has_mountains(dicLayout: Dictionary[String, float]) -> bool:
	for strWay: String in STR_WAYS:
		if kind_of(dicLayout, strWay) == Kind.MOUNTAINS:
			return true
	return false


## The values as CityRegionPreset.with_overrides takes them.
static func overrides(dicLayout: Dictionary[String, float]) -> Dictionary:
	var dicAll: Dictionary[String, float] = fitted(dicLayout)
	var dicOut: Dictionary = {}
	# How far the city takes to thin out: less if there is little room for it.
	var fltFringe: float = 2000.0
	for strWay: String in STR_WAYS:
		var intKind: int = kind_of(dicAll, strWay)
		if intKind == Kind.CITY:
			continue
		var fltAt: float = dicAll[strWay + "_at"]
		dicOut["%s.%s" % [strWay, STR_BANDS[intKind]]] = fltAt
		if intKind == Kind.MOUNTAINS:
			# Where the mountains begin the ground starts to rise and the city ends: its streets could not climb that.
			var fltRise: float = maxf(dicAll["mountain_height"] * FLT_RISE, 2000.0)
			dicOut["%s.%s" % [strWay, STR_BANDS[intKind]]] = fltAt + fltRise
			dicOut[strWay + ".fltFoothillWidth"] = fltRise
			dicOut[strWay + ".fltMountainHeight"] = dicAll["mountain_height"]
			dicOut[strWay + ".fltPlainsAt"] = fltAt
		if intKind != Kind.SEA:
			fltFringe = minf(fltFringe, fltAt * 0.3)
	var fltSize: float = dicAll["city_size"]
	if fltSize < FLT_ENDLESS:
		dicOut["fltCityRadius"] = fltSize
		fltFringe = minf(fltFringe, fltSize * 0.35)
	dicOut["fltFringeWidth"] = fltFringe
	dicOut["fltLakeChance"] = dicAll["lakes"]
	dicOut["fltLakeSize"] = dicAll["lake_size"]
	return dicOut


## How much land a picture must show for all of it to be on there, metres across. fltAspect: its width over its height.
static func across(dicLayout: Dictionary[String, float], fltAspect: float) -> float:
	var fltOut: float = 16000.0
	for strWay: String in STR_WAYS:
		if kind_of(dicLayout, strWay) != Kind.CITY:
			fltOut = maxf(fltOut, dicLayout[strWay + "_at"] * 2.6 * (fltAspect if strWay == "north" or strWay == "south" else 1.0))
	if dicLayout["city_size"] < FLT_ENDLESS:
		fltOut = maxf(fltOut, dicLayout["city_size"] * 2.6 * fltAspect)
	return fltOut


## A slider's value in words: "6 km", "35%", "Goes on for ever".
static func text(strValue: String, fltValue: float) -> String:
	if strValue == "lakes":
		return "None" if fltValue < 0.01 else "%d%%" % roundi(fltValue * 100.0)
	if strValue == "city_size" and fltValue >= FLT_ENDLESS:
		return "Goes on for ever"
	return "%.1f km" % (fltValue / 1000.0) if fltValue >= 1000.0 else "%d m" % roundi(fltValue)

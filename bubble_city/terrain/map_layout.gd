class_name MapLayout
extends RefCounted
## The values of a map made from scratch (CityNewMapMenu, kept by OwnMaps): what lies each way from the start and how far off, how
## big the city is, and its lakes; and how they go into a region preset. It starts from the Endless map, where
## the city goes on for ever each way.
##
## The values are plain numbers with these names: "north_is" (a Kind) and "north_at" (metres), the same for south, east and west,
## and those in DIC_SLIDERS. What is not there is as in blank().
##
## Or the land is drawn as a line from the side ("made_by" a Way other than DIRECTIONS; CityLandCurve): then the four ways are not used, but
## DIC_DRAWN is, with "start_at" (how far along the line you start; -1: found for you) and the points of the lines:
## "across_0_x", "across_0_y", "across_1_x" and so on, and the same with "along" for the one from north to south.

enum Way { DIRECTIONS, LINE, MIDDLE, NOISE }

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
	"mountain_height": ["Mountain height", 200.0, 3000.0, 50.0, 900.0, "How high the mountains are, once there are any. Narrow ones that you draw come out lower, so that roads can climb them."],
}
## The same for land drawn as a line.
const DIC_DRAWN: Dictionary[String, Array] = {
	"across": ["Land across", 10000.0, 200000.0, 5000.0, 100000.0, "How far it is from one end of the line to the other. Past that the land carries on as it is at the end."],
	"wobble": ["Wobble", 0.0, 20.0, 0.5, 4.0, "How much the line is moved up and down as you go about, so that coasts bend and islands come up where it is near 0."],
	"wobble_size": ["Wobble size", 1000.0, 20000.0, 500.0, 6000.0, "About how far it is from one bend, island or bay to the next."],
}
const STR_WAYS_MADE: Array[String] = ["By direction", "Straight line", "Middle out", "Random noise"]
const INT_POINTS: int = 12
## The heights the two lines may have: CityLandCurve's own, and how much the second lifts or sinks the first.
const DIC_HEIGHTS: Dictionary[String, Vector2] = {"across": Vector2(CityLandCurve.FLT_BOTTOM, CityLandCurve.FLT_TOP), "along": Vector2(-100.0, 100.0)}
const FLT_POINTS_APART: float = 0.01
## Lines to begin with, by Way: words, metres across, wobble, wobble size, the line and the one from north to south (x, height, x, height...).
const DIC_SHAPES: Dictionary[int, Array] = {
	Way.LINE: [
		["Coast", 100000.0, 4.0, 6000.0, [0.0, -12.0, 0.12, -10.0, 0.18, 4.0, 0.36, 6.0, 0.5, 20.0, 0.64, 30.0, 0.8, 85.0, 1.0, 75.0], [0.0, 0.0, 1.0, 0.0]],
		["Peninsula", 100000.0, 4.0, 6000.0, [0.0, -14.0, 0.22, -10.0, 0.27, 4.0, 0.34, 6.0, 0.5, 90.0, 0.66, 6.0, 0.73, 4.0, 0.78, -10.0, 1.0, -14.0],
			[0.0, 0.0, 0.55, 0.0, 0.75, -40.0, 1.0, -100.0]],
		["Islands", 100000.0, 10.0, 5000.0, [0.0, -14.0, 0.2, 0.0, 0.8, 0.0, 1.0, -14.0], [0.0, 0.0, 1.0, 0.0]],
		["All flat", 100000.0, 0.0, 6000.0, [0.0, 5.0, 1.0, 5.0], [0.0, 0.0, 1.0, 0.0]],
	],
	Way.MIDDLE: [
		["Big lake", 100000.0, 4.0, 6000.0, [0.0, -14.0, 0.2, -10.0, 0.25, 4.0, 0.42, 6.0, 0.55, 22.0, 0.8, 80.0, 1.0, 85.0]],
		["Island", 60000.0, 4.0, 6000.0, [0.0, 85.0, 0.12, 70.0, 0.34, 7.0, 0.55, 4.0, 0.62, -10.0, 1.0, -14.0]],
	],
	Way.NOISE: [
		["Land and seas", 25000.0, 4.0, 5000.0, [0.0, -14.0, 0.34, -8.0, 0.4, 4.0, 0.6, 6.0, 0.7, 22.0, 1.0, 95.0]],
		["Islands", 15000.0, 5.0, 4000.0, [0.0, -14.0, 0.5, -8.0, 0.57, 3.0, 0.72, 6.0, 1.0, 45.0]],
	],
}


## Every value as it is on a new map.
static func blank() -> Dictionary[String, float]:
	var dicOut: Dictionary[String, float] = {}
	for strWay: String in STR_WAYS:
		dicOut[strWay + "_is"] = float(Kind.CITY)
		dicOut[strWay + "_at"] = FLT_USUAL
	for strValue: String in DIC_SLIDERS:
		dicOut[strValue] = float(DIC_SLIDERS[strValue][4])
	for strValue: String in DIC_DRAWN:
		dicOut[strValue] = float(DIC_DRAWN[strValue][4])
	dicOut["made_by"] = float(Way.DIRECTIONS)
	dicOut["start_at"] = -1.0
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
	for strValue: String in DIC_DRAWN:
		dicOut[strValue] = clampf(dicOut[strValue], float(DIC_DRAWN[strValue][1]), float(DIC_DRAWN[strValue][2]))
	dicOut["made_by"] = float(clampi(roundi(dicOut["made_by"]), 0, STR_WAYS_MADE.size() - 1))
	dicOut["start_at"] = clampf(dicOut["start_at"], -1.0, 1.0)
	if way_of(dicOut) != Way.DIRECTIONS:
		for strLine: String in DIC_HEIGHTS:
			set_line(dicOut, strLine, line_of(dicLayout, strLine))
	return dicOut


static func way_of(dicLayout: Dictionary[String, float]) -> int:
	return int(dicLayout.get("made_by", 0.0))


## The points of a drawn line ("across" or "along"), in order, from one end to the other; at least two.
static func line_of(dicLayout: Dictionary[String, float], strLine: String) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in INT_POINTS:
		var strPoint: String = "%s_%d" % [strLine, intI]
		if not dicLayout.has(strPoint + "_x") or not dicLayout.has(strPoint + "_y"):
			break
		var vc2P: Vector2 = Vector2(dicLayout[strPoint + "_x"], dicLayout[strPoint + "_y"])
		if vc2P.is_finite():
			pckOut.append(vc2P)
	return fitted_line(pckOut, strLine)


## The points in order, not on top of each other, within their heights, and with one at each end.
static func fitted_line(pckPoints: PackedVector2Array, strLine: String) -> PackedVector2Array:
	var pckOut: PackedVector2Array = pckPoints.duplicate()
	if pckOut.size() < 2:
		var fltLevel: float = 5.0 if strLine == "across" else 0.0
		pckOut = PackedVector2Array([Vector2(0.0, fltLevel), Vector2(1.0, fltLevel)])
	pckOut.sort() # By x.
	var vc2Range: Vector2 = DIC_HEIGHTS[strLine]
	var intLast: int = pckOut.size() - 1
	for intI: int in pckOut.size():
		var fltX: float = clampf(pckOut[intI].x, float(intI) * FLT_POINTS_APART, 1.0 - float(intLast - intI) * FLT_POINTS_APART)
		if intI == 0 or intI == intLast:
			fltX = 0.0 if intI == 0 else 1.0
		elif fltX < pckOut[intI - 1].x + FLT_POINTS_APART:
			fltX = pckOut[intI - 1].x + FLT_POINTS_APART
		pckOut[intI] = Vector2(fltX, clampf(pckOut[intI].y, vc2Range.x, vc2Range.y))
	return pckOut


static func set_line(dicLayout: Dictionary[String, float], strLine: String, pckPoints: PackedVector2Array) -> void:
	for intI: int in INT_POINTS:
		var strPoint: String = "%s_%d" % [strLine, intI]
		if intI < pckPoints.size():
			dicLayout[strPoint + "_x"] = pckPoints[intI].x
			dicLayout[strPoint + "_y"] = pckPoints[intI].y
		else:
			dicLayout.erase(strPoint + "_x")
			dicLayout.erase(strPoint + "_y")


## Puts one of DIC_SHAPES' lines in. The mountains' height, the city and the lakes stay as they are.
static func use_shape(dicLayout: Dictionary[String, float], intWay: int, intShape: int) -> void:
	var arrShape: Array = DIC_SHAPES[intWay][intShape]
	dicLayout["made_by"] = float(intWay)
	dicLayout["start_at"] = -1.0
	dicLayout["across"] = float(arrShape[1])
	dicLayout["wobble"] = float(arrShape[2])
	dicLayout["wobble_size"] = float(arrShape[3])
	set_line(dicLayout, "across", _points(arrShape[4] as Array))
	set_line(dicLayout, "along", _points(arrShape[5] as Array if arrShape.size() > 5 else [0.0, 0.0, 1.0, 0.0]))


static func _points(arrNumbers: Array) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(0, arrNumbers.size() - 1, 2):
		pckOut.append(Vector2(float(arrNumbers[intI]), float(arrNumbers[intI + 1])))
	return pckOut


## The drawn land as the region takes it.
static func curve_of(dicLayout: Dictionary[String, float]) -> CityLandCurve:
	var resOut: CityLandCurve = CityLandCurve.new()
	resOut.intShape = (way_of(dicLayout) - 1) as CityLandCurve.Shape
	resOut.pckAcross = line_of(dicLayout, "across")
	resOut.pckAlong = line_of(dicLayout, "along")
	resOut.fltSize = dicLayout["across"]
	resOut.fltWobble = dicLayout["wobble"]
	resOut.fltWobbleSize = dicLayout["wobble_size"]
	resOut.fltStart = dicLayout["start_at"]
	resOut.fltMountainHeight = dicLayout["mountain_height"]
	return resOut


static func kind_of(dicLayout: Dictionary[String, float], strWay: String) -> int:
	return int(dicLayout.get(strWay + "_is", 0.0))


static func has_mountains(dicLayout: Dictionary[String, float]) -> bool:
	if way_of(dicLayout) != Way.DIRECTIONS:
		return curve_of(dicLayout).has_mountains()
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
	if way_of(dicAll) != Way.DIRECTIONS:
		dicOut["resLandCurve"] = curve_of(dicAll)
	for strWay: String in STR_WAYS:
		var intKind: int = kind_of(dicAll, strWay)
		if intKind == Kind.CITY or way_of(dicAll) != Way.DIRECTIONS:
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


## By direction: how much land a picture must show for all of it to be on there, metres across. fltAspect: its width over its height.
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
	if strValue == "wobble":
		return "None" if fltValue < 0.1 else "%.1f up and down" % fltValue
	if strValue == "across":
		return "%d km" % roundi(fltValue / 1000.0)
	return "%.1f km" % (fltValue / 1000.0) if fltValue >= 1000.0 else "%d m" % roundi(fltValue)

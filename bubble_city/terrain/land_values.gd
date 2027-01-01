class_name LandValues
extends RefCounted
## The values of the ground that the terrain editor's sliders set and a map of yours (OwnMaps) keeps: their names, ranges
## and words, the starting points, and how they go into a region preset. Heights and distances in metres; the steepest road
## as a share (0.2 is 20%).
##
## The pits, mounds, canyons and mesas you place (CityLandform) are in there as well, as numbers named "shape_0_kind", "shape_0_x" and so on.
##
## Another slider: a line in DIC_SLIDERS and, if its name is not a property of CityRegionPreset, one each in read() and overrides().

## Name -> [words, least, most, step, about it].
const DIC_SLIDERS: Dictionary[String, Array] = {
	"fltHillHeight": ["Hill height", 0.0, 150.0, 1.0, "From the lowest valley to the highest hilltop."],
	"fltHillSize": ["Hill size", 300.0, 4000.0, 50.0, "How far across a hill is. Smaller hills are closer together, and steeper."],
	"fltRoadGradeMax": ["Steepest road", 0.04, 0.3, 0.01, "Ground steeper than this is cut back to it, so tall hills need a steep limit."],
	"fltBumpHeight": ["Small bumps", 0.0, 20.0, 1.0, "Little rises on top of the hills."],
	"fltBumpSize": ["Bump size", 200.0, 1500.0, 50.0, "How far across a small bump is."],
	"fltHillsStartAt": ["Flat round the start", 0.0, 8000.0, 250.0, "How far from the start the hills begin."],
	"fltCanyonDepth": ["Canyons", 0.0, 200.0, 10.0, "How deep canyons are that wind through the open country."],
	"fltMesaHeight": ["Mesas", 0.0, 250.0, 10.0, "How high flat-topped hills with cliffs are in the open country."],
	"fltMountains": ["Mountain height", 200.0, 3000.0, 50.0, "How high the mountains are."],
}
## The parts of a landform, in numbers.
const STR_PARTS: Array[String] = ["kind", "x", "z", "long", "wide", "turn", "height", "steep", "streets"]
const INT_SHAPES_MOST: int = 12
const FLT_SHAPE_FURTHEST: float = 1000000.0
## How far the hills take to reach their full height, if they begin some way from the start.
const FLT_FADE: float = 1500.0
## The starting point for steep streets. The rest stays as the map has it.
const DIC_SAN_FRANCISCO: Dictionary[String, float] = {"fltHillHeight": 80.0, "fltHillSize": 700.0, "fltRoadGradeMax": 0.2, "fltBumpHeight": 6.0,
	"fltBumpSize": 600.0, "fltHillsStartAt": 0.0}


## A preset's own values.
static func read(resPreset: CityRegionPreset) -> Dictionary[String, float]:
	var dicOut: Dictionary[String, float] = {}
	for strValue: String in DIC_SLIDERS:
		if strValue in resPreset:
			dicOut[strValue] = float(resPreset.get(strValue))
	var fltMountains: float = mountains_of(resPreset)
	if fltMountains > 0.0:
		dicOut["fltMountains"] = fltMountains
	set_shapes(dicOut, resPreset.arrLandforms)
	return dicOut


# ---------------------------------------------------------------- pits, mounds, canyons and mesas

static func is_shape(strValue: String) -> bool:
	return strValue.begins_with("shape_")


## A new one of a kind as it is before you change it.
static func new_shape(intKind: int, fltX: float, fltZ: float) -> CityLandform:
	var resOut: CityLandform = CityLandform.new()
	resOut.intKind = intKind as CityLandform.Kind
	resOut.fltX = roundf(fltX)
	resOut.fltZ = roundf(fltZ)
	match intKind:
		CityLandform.Kind.PIT:
			resOut.fltLong = 700.0
			resOut.fltWide = 700.0
			resOut.fltHeight = 80.0
			resOut.fltSteep = 0.6
		CityLandform.Kind.MOUND:
			resOut.fltLong = 1200.0
			resOut.fltWide = 1200.0
			resOut.fltHeight = 45.0
			resOut.fltSteep = 0.1
			resOut.bolStreets = true
		CityLandform.Kind.CANYON:
			resOut.fltLong = 2500.0
			resOut.fltWide = 400.0
			resOut.fltHeight = 120.0
			resOut.fltSteep = 1.2
		CityLandform.Kind.MESA:
			resOut.fltLong = 1000.0
			resOut.fltWide = 700.0
			resOut.fltHeight = 130.0
			resOut.fltSteep = 1.2
	return resOut


static func part_of(resForm: CityLandform, strPart: String) -> float:
	match strPart:
		"kind":
			return float(resForm.intKind)
		"x":
			return resForm.fltX
		"z":
			return resForm.fltZ
		"long":
			return resForm.fltLong
		"wide":
			return resForm.fltWide
		"turn":
			return resForm.fltTurn
		"height":
			return resForm.fltHeight
		"steep":
			return resForm.fltSteep
	return 1.0 if resForm.bolStreets else 0.0


## Within its range.
static func set_part(resForm: CityLandform, strPart: String, fltValue: float) -> void:
	if not is_finite(fltValue):
		return
	match strPart:
		"kind":
			resForm.intKind = clampi(roundi(fltValue), 0, CityLandform.STR_KINDS.size() - 1) as CityLandform.Kind
		"x":
			resForm.fltX = clampf(fltValue, -FLT_SHAPE_FURTHEST, FLT_SHAPE_FURTHEST)
		"z":
			resForm.fltZ = clampf(fltValue, -FLT_SHAPE_FURTHEST, FLT_SHAPE_FURTHEST)
		"long":
			resForm.fltLong = clampf(fltValue, 50.0, 10000.0)
		"wide":
			resForm.fltWide = clampf(fltValue, 50.0, 10000.0)
		"turn":
			resForm.fltTurn = fposmod(fltValue, 360.0)
		"height":
			resForm.fltHeight = clampf(fltValue, 1.0, 500.0)
		"steep":
			resForm.fltSteep = clampf(fltValue, 0.02, 3.0)
		"streets":
			resForm.bolStreets = fltValue > 0.5


## The ones in these values, in order.
static func shapes_of(dicValues: Dictionary[String, float]) -> Array[CityLandform]:
	var arrOut: Array[CityLandform] = []
	for intI: int in INT_SHAPES_MOST:
		if not dicValues.has("shape_%d_kind" % intI):
			break
		var resForm: CityLandform = CityLandform.new()
		for strPart: String in STR_PARTS:
			set_part(resForm, strPart, float(dicValues.get("shape_%d_%s" % [intI, strPart], part_of(resForm, strPart))))
		arrOut.append(resForm)
	return arrOut


## Puts these in, in place of the ones that were there.
static func set_shapes(dicValues: Dictionary[String, float], arrForms: Array[CityLandform]) -> void:
	for strValue: String in dicValues.keys():
		if is_shape(strValue):
			dicValues.erase(strValue)
	for intI: int in mini(arrForms.size(), INT_SHAPES_MOST):
		for strPart: String in STR_PARTS:
			dicValues["shape_%d_%s" % [intI, strPart]] = part_of(arrForms[intI], strPart)


## Whether a map has open country that canyons and mesas may be scattered over (CityRegion.wild_into).
static func has_open_country(resPreset: CityRegionPreset) -> bool:
	if resPreset.resLandCurve != null:
		return resPreset.resLandCurve.has_mountains() # It lies on the way up to them.
	for resEdge: CityRegionEdge in resPreset.edges():
		if resEdge.fltPlainsAt > 0.0 or resEdge.fltDesertAt > 0.0 or (resEdge.fltMountainsAt > 0.0 and resEdge.fltMountainHeight < CityLandforms.FLT_MOUNTAIN_TO):
			return true
	return false


# ---------------------------------------------------------------- into a map


## The height of a preset's highest mountains, or 0 if it has none.
static func mountains_of(resPreset: CityRegionPreset) -> float:
	if resPreset.resLandCurve != null:
		return resPreset.resLandCurve.fltMountainHeight if resPreset.resLandCurve.has_mountains() else 0.0
	var fltOut: float = 0.0
	for resEdge: CityRegionEdge in resPreset.edges():
		if resEdge.fltMountainsAt > 0.0:
			fltOut = maxf(fltOut, resEdge.fltMountainHeight)
	return fltOut


## The values as CityRegionPreset.with_overrides takes them. Only what differs from the preset, so a map keeps what you left alone.
static func overrides(resPreset: CityRegionPreset, dicValues: Dictionary[String, float]) -> Dictionary:
	var dicOut: Dictionary = {}
	var dicWas: Dictionary[String, float] = read(resPreset)
	if dicValues.has("shape_0_kind"):
		dicOut["arrLandforms"] = shapes_of(dicValues)
	for strValue: String in dicValues:
		var fltValue: float = dicValues[strValue]
		if is_shape(strValue) or not dicWas.has(strValue) or is_equal_approx(fltValue, dicWas[strValue]):
			continue
		if strValue == "fltMountains":
			var arrNames: Array[String] = ["north", "south", "east", "west"]
			var arrEdges: Array[CityRegionEdge] = resPreset.edges()
			for intI: int in arrEdges.size():
				if arrEdges[intI].fltMountainsAt > 0.0:
					dicOut[arrNames[intI] + ".fltMountainHeight"] = arrEdges[intI].fltMountainHeight * fltValue / dicWas[strValue]
			continue
		dicOut[strValue] = fltValue
		if strValue == "fltHillsStartAt":
			dicOut["fltHillsFullAt"] = fltValue + FLT_FADE if fltValue > 0.0 else 0.0
	return dicOut


## Within its slider's range.
static func fitted(strValue: String, fltValue: float) -> float:
	return clampf(fltValue, float(DIC_SLIDERS[strValue][1]), float(DIC_SLIDERS[strValue][2])) if is_finite(fltValue) else float(DIC_SLIDERS[strValue][1])


## A value in words: "80 m", "2.5 km", "20%".
static func text(strValue: String, fltValue: float) -> String:
	if (strValue == "fltCanyonDepth" or strValue == "fltMesaHeight") and fltValue < 1.0:
		return "None"
	if strValue == "fltRoadGradeMax":
		return "%d%%" % roundi(fltValue * 100.0)
	return "%.2f km" % (fltValue / 1000.0) if fltValue >= 1000.0 else "%d m" % roundi(fltValue)

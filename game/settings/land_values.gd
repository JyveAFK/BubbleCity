class_name LandValues
extends RefCounted
## The values of the ground that the terrain editor's sliders set and a map of yours (OwnMaps) keeps: their names, ranges
## and words, the starting points, and how they go into a region preset. Heights and distances in metres; the steepest road
## as a share (0.2 is 20%).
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
	"fltMountains": ["Mountain height", 200.0, 3000.0, 50.0, "How high the mountains are."],
}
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
	return dicOut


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
	for strValue: String in dicValues:
		var fltValue: float = dicValues[strValue]
		if not dicWas.has(strValue) or is_equal_approx(fltValue, dicWas[strValue]):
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
	if strValue == "fltRoadGradeMax":
		return "%d%%" % roundi(fltValue * 100.0)
	return "%.2f km" % (fltValue / 1000.0) if fltValue >= 1000.0 else "%d m" % roundi(fltValue)

@tool
class_name CityRegionPreset
extends Resource
## A full set of region values (DESIGN.md 3.7): water, city size, the bands each way, lakes,
## islands, hills and mountains. CitySettings.resRegionPreset picks one, and any value in
## CitySettings.dicRegionOverrides wins over it (keys are these property names, e.g.
## "fltCityRadius", or "north.fltWaterAt" for a direction's value).
## The heights (water level as a height, hills, mountains) are kept for M4; while the city is
## flat (M1 to M3) the region only decides land or water, bands and density.

## The presets the title screen offers, in order; index 0 keeps the city settings' own.
const STR_PRESET_NAMES: Array[String] = ["From the city settings", "Endless: the city goes on forever",
	"Seattle: sea to the west, long lakes, mountains east", "Lake and islands", "Sea with lakes",
	"Inland: farmland and plains all round", "Miami: long beach island, bay, bridges, keys to the south"]
const STR_PRESET_PATHS: Array[String] = ["", "res://bubble_city/city/region/presets/endless.tres",
	"res://bubble_city/city/region/presets/seattle.tres", "res://bubble_city/city/region/presets/lake_and_islands.tres",
	"res://bubble_city/city/region/presets/sea_with_lakes.tres", "res://bubble_city/city/region/presets/inland.tres",
	"res://bubble_city/city/region/presets/miami.tres"]

@export var strName: String = "Region"
@export_group("Water")
## The water surface's height. While the city is flat it sits a little below the city's
## ground (0), behind a seawall.
@export var fltWaterLevel: float = -1.5
## Inside a water band: how often ground rises back above the water, and how big, metres.
@export_range(0.0, 1.0) var fltIslandChance: float = 0.0
@export var fltIslandSize: float = 900.0
## Random lakes: how often (0: none), how big (metres across), and stretched along an angle
## so they come out long and narrow.
@export_range(0.0, 1.0) var fltLakeChance: float = 0.0
@export var fltLakeSize: float = 900.0
@export var fltLakeStretch: float = 3.0
@export var fltLakeAngleDegrees: float = 0.0
## Lakes, channels and islands placed by value.
@export var arrWaterOverrides: Array[CityWaterOverride] = []
## No random water nearer the start than this, metres.
@export var fltStartClearRadius: float = 300.0
@export_group("Beaches")
## How much of the open sea's coast is beach (0: none, all seawall; 1: all of it). A bay, river or lake never is.
@export_range(0.0, 1.0, 0.01) var fltBeachChance: float = 0.0
## The dry sand from the footpath to the water, about, metres.
@export_range(10.0, 90.0, 1.0) var fltBeachWidth: float = 50.0
## How far out the water must run for the coast to be on the open sea, metres.
@export var fltBeachSea: float = 3000.0
@export_group("Placed areas and roads")
## What stands where, by value: district kinds, peoples, density, street angle.
@export var arrAreaOverrides: Array[CityAreaOverride] = []
## Avenues placed by value, with the bridges they need (also longer than fltBridgeMaxSpan).
@export var arrRoadOverrides: Array[CityRoadOverride] = []
@export_group("Highways")
## An area the big loops and downtown highways (or giant walls) keep out of: its outline in
## world metres (x, z). A loop runs along its edge instead, so it all still joins up. Empty: none.
@export var pckHighwayKeepOut: PackedVector2Array = PackedVector2Array()
## A closer network than the city settings' own loops: how far across a loop is, metres (at least
## 5000; 0: the city settings' loops), the middle of one of them (the others lie round it), and how
## far from there the network reaches before the loops are as big as usual again. Giant walls keep
## the usual loops.
@export var fltHighwayLoopSize: float = 0.0
@export var vc2HighwayLoopsAt: Vector2 = Vector2.ZERO
@export var fltHighwayLoopsReach: float = 10000.0
@export_group("Airports")
## Where airports should be, world metres (x, z). Each goes beside the nearest subway station to
## that spot where all an airport needs fits, with its runway along the streets there if it can,
## instead of anywhere in that part of the map. Only the first in each square of
## CitySettings.intAirportCells districts counts, and the squares next to that one have none.
@export var pckAirports: PackedVector2Array = PackedVector2Array()
@export_group("City size")
## How far the city reaches from the start, metres (0: forever).
@export var fltCityRadius: float = 0.0
## The tower core round the start, metres (0: none; towers still cluster elsewhere).
@export var fltDowntownRadius: float = 1200.0
## How far the city takes to thin out, at its radius and ahead of each band, metres.
@export var fltFringeWidth: float = 1500.0
## Below this density (0 to 1) there is no city.
@export var fltMinCityDensity: float = 0.08
@export_group("Drawn land")
## The land as a line from the side (a map of the player's own, MapLayout): its sea and mountains then come from this, not from the bands.
@export var resLandCurve: CityLandCurve
@export_group("Pits, mounds, canyons and mesas")
## Each in its own place.
@export var arrLandforms: Array[CityLandform] = []
## Scattered over the open country (plains and desert), metres deep and high. 0: none.
@export var fltCanyonDepth: float = 0.0
@export var fltMesaHeight: float = 0.0
@export_group("Bands")
@export var resNorth: CityRegionEdge
@export var resSouth: CityRegionEdge
@export var resEast: CityRegionEdge
@export var resWest: CityRegionEdge
## How far band edges and coasts wander, metres, and the size of the wiggles.
@export var fltEdgeNoiseMetres: float = 500.0
@export var fltEdgeNoiseScale: float = 2500.0
@export_group("Villages (M3)")
@export var fltVillageSpacing: float = 3000.0
@export var fltVillageSize: float = 250.0
@export_group("Hills and mountains (M4)")
@export var fltHillsStartAt: float = 0.0
@export var fltHillsFullAt: float = 0.0
@export var fltHillHeight: float = 30.0
@export var fltHillSize: float = 2000.0
## The small bumps on top of the hills: metres tall and across.
@export var fltBumpHeight: float = 6.0
@export var fltBumpSize: float = 600.0
@export var bolHillsHaveBuildings: bool = true
@export var fltHillBuildMaxSlope: float = 0.12
## The steepest the hills may be (rise over run: 0.08 is 8%), so the roads on them stay
## drivable: steeper ground is cut back to it. 0: no limit. Mountains are not limited.
@export var fltRoadGradeMax: float = 0.08
## Lakes and ponds up in the mountains, each at its own height: how often (0: none; 1: one in
## nearly every 3 km square that has a level enough spot), and the biggest one's size, metres.
@export_range(0.0, 1.0) var fltMountainLakeChance: float = 0.35
@export var fltMountainLakeSize: float = 420.0
@export_group("Crossings (M2, M8)")
@export var fltBridgeMaxSpan: float = 700.0
@export var fltSubwayMaxUnderwater: float = 1500.0


## The four edges in order north, south, east, west (missing ones as empty edges).
func edges() -> Array[CityRegionEdge]:
	var arrOut: Array[CityRegionEdge] = []
	for resEdge: CityRegionEdge in [resNorth, resSouth, resEast, resWest]:
		arrOut.append(resEdge if resEdge != null else CityRegionEdge.new())
	return arrOut


## A copy with dicOverrides applied ("fltCityRadius": 3000, "west.fltWaterAt": 1500...).
func with_overrides(dicOverrides: Dictionary) -> CityRegionPreset:
	var resOut: CityRegionPreset = duplicate(true) as CityRegionPreset
	var arrEdges: Array[CityRegionEdge] = resOut.edges()
	resOut.resNorth = arrEdges[0]
	resOut.resSouth = arrEdges[1]
	resOut.resEast = arrEdges[2]
	resOut.resWest = arrEdges[3]
	var dicEdges: Dictionary[String, CityRegionEdge] = {"north": resOut.resNorth, "south": resOut.resSouth,
		"east": resOut.resEast, "west": resOut.resWest}
	for varKey: Variant in dicOverrides:
		var strKey: String = str(varKey)
		var varValue: Variant = dicOverrides[varKey]
		if strKey.contains("."):
			var strEdge: String = strKey.get_slice(".", 0).to_lower()
			var strProp: String = strKey.get_slice(".", 1)
			if dicEdges.has(strEdge) and strProp in dicEdges[strEdge]:
				dicEdges[strEdge].set(strProp, varValue)
			else:
				push_warning("[CityRegion] Unknown region override '%s'" % strKey)
		elif strKey in resOut:
			resOut.set(strKey, varValue)
		else:
			push_warning("[CityRegion] Unknown region override '%s'" % strKey)
	return resOut

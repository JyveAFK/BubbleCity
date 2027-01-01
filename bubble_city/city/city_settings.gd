@tool
class_name CitySettings
extends Resource
## The city's settings: the master seed and the sub-seeds drawn from it (DESIGN.md 3.1), the
## district cells, roads and styles (3.2 to 3.4), the overrides (3.5), the region (3.7) and
## the streaming (5). Every value the generator reads is here or in a resource hung off here,
## so districts are tuned by value, never built by hand.
##
## Every seed is a pure function of the master seed and ids, never of the order things are
## made in, so a cell made again (or made on another thread) always comes out the same. The
## hashes are written out here rather than using hash(), so they stay the same across Godot
## versions and platforms.

## The systems that each get their own sub-seed: changing how buildings are picked never moves
## a road.
const STR_SYSTEMS: Array[String] = ["layout", "buildings", "cables", "traffic", "sewer"]
const INT_MASK_32: int = 0xFFFFFFFF

## The master seed: one number makes the whole city. The title screen sets it for each session
## (CityOptions.intCitySeed).
@export var intMasterSeed: int = 2026

@export_group("District cells")
## One district per square of this size, its centre jittered inside (a jittered grid). Cell
## ids are the squares' coordinates, so they never change. Metres.
@export var fltCellSize: float = 400.0
## How far a district's centre can move from its square's middle, as a share of the size.
@export_range(0.0, 0.45) var fltCellJitter: float = 0.35
## One CityDistrictStyle per style, in CityDistrictStyle.Style order. A missing entry uses
## the built-in values (the button below fills the list with them, to edit).
@export var arrStyles: Array[CityDistrictStyle] = []
@export_tool_button("Fill the styles with the built-in values") var cbFillStyles: Callable = fill_default_styles

@export_group("Peoples")
## About this share of the city's buildings belong to other peoples than humans, in communities
## of a few blocks (CityCommunities). 0: humans only.
@export_range(0.0, 0.8, 0.01) var fltPeopleShare: float = 0.25
## One CityPeople per people, in CityPeople.Kind order: where they like to live, their walls,
## metal, trim and lights. A missing entry uses the built-in values (the button below fills
## the list with them, to edit).
@export var arrPeoples: Array[CityPeople] = []
@export_tool_button("Fill the peoples with the built-in values") var cbFillPeoples: Callable = fill_default_peoples

## Of the peoples who have buildings of their own shape (CityPeopleMesh), the share of their buildings that are; the rest are ordinary ones in their colours. 0: none.
@export_range(0.0, 1.0, 0.05) var fltOwnShapes: float = 0.85
## Chance that an orc community's part of a district has a nightclub.
@export_range(0.0, 1.0, 0.05) var fltNightclubs: float = 0.5
## Chance that a corporate district has a tower with a dragon's door at the top.
@export_range(0.0, 1.0, 0.01) var fltDragonTowers: float = 0.12
## Share of districts meant to have a walled block (CityWalledBlocks): a ring of houses round a
## courtyard with a gatehouse and a tower. Fewer do: it needs a community and a block that suits.
@export_range(0.0, 1.0, 0.01) var fltWalledBlocks: float = 0.15
## Share of districts meant to have two or three blocks joined by buildings that bridge the street,
## and a gate tower over a street (CityCrossings). Fewer do, as with the walled blocks.
@export_range(0.0, 1.0, 0.01) var fltBridgedBlocks: float = 0.14
@export_range(0.0, 1.0, 0.01) var fltGateTowers: float = 0.08

@export_group("Roads")
## Share of district borders that are arterials (2 + 2 lanes); the rest are ordinary streets.
@export_range(0.0, 1.0) var fltArterialChance: float = 0.55
@export var fltArterialWidth: float = 22.0
@export var fltDiagonalWidth: float = 26.0
@export var fltAlleyWidth: float = 4.5
## District borders that aren't arterials are ordinary two-lane streets this wide.
@export var fltBorderStreetWidth: float = 11.0
## Pavement round each block, metres.
@export var fltPavementWidth: float = 4.2
## Diagonal avenues: one coarse jittered grid of "avenue regions" this size, each seeding 0 to
## fltAvenuesMax long straight avenues, fltAvenueLengthMin to Max long, metres.
@export var fltAvenueRegionSize: float = 3000.0
@export var intAvenuesMax: int = 2
@export var fltAvenueLengthMin: float = 4000.0
@export var fltAvenueLengthMax: float = 9000.0
## Chance that a junction of three arterials (or two big roads) is a roundabout.
@export_range(0.0, 1.0) var fltRoundaboutChance: float = 0.35
## Chance that a street meeting an arterial gets traffic lights rather than give way.
@export_range(0.0, 1.0) var fltStreetLightsChance: float = 0.25
## Bus stops along the arterials and avenues (CityBusStops): each side of each stretch of about
## fltBusStopEvery metres has this chance of one, and each stop that chance of a bench. 0: none.
@export_range(0.0, 1.0, 0.01) var fltBusStops: float = 0.9
@export var fltBusStopEvery: float = 320.0
@export_range(0.0, 1.0, 0.01) var fltBusStopBenches: float = 0.5
## Traffic drives on the left (lanes, stop lines and signals mirrored). Off: on the right.
@export var bolDriveOnLeft: bool = false

@export_group("Highways and walls")
## Huge loops of raised highway that split the city up, and giant walls. Each may be on or off. With
## both, the walls have loops of their own, about half a loop to the side of the highways', and a
## highway goes through a wall at an extra-wide gate.
@export var bolHighways: bool = true
@export var bolWalls: bool = false
## Walls without highways as they were before the two were set apart: on the highways' loops, with
## raised downtown highways that end at their gates. Only for cities saved then (SavedGame).
@export var bolOldWalls: bool = false
## How far across a main loop is, about (the honeycomb the loops follow), metres. 9656 m is
## 6 miles.
@export var fltLoopSize: float = 9656.0
## Downtown routes: a loop may have one more highway through its middle, where the city there
## is at least this dense (0 to 1).
@export var bolDowntownRoutes: bool = true
@export_range(0.0, 1.0) var fltDowntownDensity: float = 0.5
## Smoothing: higher makes the loops' curves gentler and lets them stray further from the
## district borders they follow.
@export var intRouteSmoothing: int = 5
## On and off ramps between the highways and the streets, over the whole map. Off: no ramps
## anywhere, the highways just loop through the city (they still join each other).
@export var bolRamps: bool = true
## Smallest distance between two sets of on/off ramps, metres (5000 is about 3 miles). Islands
## get their own set on top of these. 0 turns all ramps off, like bolRamps.
@export var fltJunctionMinDistance: float = 5000.0
## A highway's width over its two carriageways and median, and how high its deck stands at
## most over the ground (4 to 5 storeys), metres.
@export var fltHighwayWidth: float = 45.0
@export var fltHighwayRaise: float = 17.0
## The steepest a highway climbs in the mountains, as a share (0.12 is 12%; elsewhere it is
## 3.5%). Lower is gentler to drive but stands on taller pillars.
@export_range(0.035, 0.2, 0.005) var fltMountainGrade: float = 0.12
## A road may cross under the deck only where its underside is this high over the ground.
@export var fltHighwayClearance: float = 5.0
## Buildings keep back this far from the highway's edge (the frontage road runs in this strip), metres.
@export var fltHighwayClear: float = 20.0
## A road crosses under the deck about this often, metres, with lights where it meets the
## frontage roads (every other one only where the deck is high enough anyway); all other roads
## end at the frontage road. 0: no crossings except at ramps.
@export var fltCrossingSpacing: float = 450.0
## The raised height changes slowly: noise on a grid of this size (metres); the deck is at grade
## where the noise is under fltRaiseLow and fully raised over fltRaiseHigh.
@export var fltRaiseScale: float = 1800.0
@export_range(0.0, 1.0) var fltRaiseLow: float = 0.3
@export_range(0.0, 1.0) var fltRaiseHigh: float = 0.7

@export_group("Giant walls")
## A wall's thickness, and the lowest and highest it stands (it changes slowly between them), metres.
@export var fltWallThickness: float = 30.0
@export var fltWallHeightLow: float = 60.0
@export var fltWallHeightHigh: float = 100.0
## Gates through a wall are about this far apart, metres, each where a district border's road
## meets it. 0: no gates (the sewers and the subway still pass underneath).
@export var fltGateSpacing: float = 1200.0
## Walled cities: a wall as big as the others also follows the coast, standing in the water just
## off it, with openings where bridges cross. Off: the walls stop at the water's edge.
@export var bolSeaWall: bool = false

@export_group("Sewers")
## Whether the city has storm drains (CitySewer): tunnels under the streets and the open trenches
## that lead down to them. In the game the title screen's choice replaces this.
@export var bolSewers: bool = true

@export_group("Subway")
## Whether the city has a subway (CitySubway): loop lines, tunnels and stations deep under it.
## In the game the title screen's choice replaces this.
@export var bolSubway: bool = true
## Stations come from a jittered grid of squares this size, metres. Loop lines run on a grid
## three times as coarse (docs/DESIGN.md section 8).
@export var fltSubwaySpacing: float = 2000.0
## The most of a span between two stations that may be under water, metres. A loop that would
## need a longer crossing loses the station on the far side.
@export var fltSubwayMaxUnderwater: float = 900.0

@export_group("Points of interest (M6)")
## One pizza shop in every square of this many by this many districts, where there is city.
## 0: none.
@export var intPizzaSpacing: int = 3
## Share of districts with a landmark building of their style's own (CityLandmarks). 0: none.
@export_range(0.0, 1.0, 0.01) var fltLandmarkCells: float = 0.17
## Share of those that have a second one.
@export_range(0.0, 1.0, 0.01) var fltSecondLandmark: float = 0.35
## Share of the gothic, fringe, open, waterfront and industrial districts that are one whole
## landmark (CityLandmarkAreas): timber lanes, walled slum, fairground, shanty town, refinery. 0: none.
@export_range(0.0, 1.0, 0.01) var fltLandmarkAreas: float = 0.02
## Share of the gothic districts, and of those where the Undead live, that are a graveyard (CityGraveyard). 0: none.
@export_range(0.0, 1.0, 0.01) var fltGraveyards: float = 0.06
## About one airport in this many districts (225 or more; fewer where no place fits). 0: none.
@export var intAirportCells: int = 1000
## About one skyport in this many districts (25 or more). 0: none.
@export var intSkyportCells: int = 200
## About one golf course in this many districts (64 or more; fewer where no place fits). Each takes two or
## three districts (CityGolf). 0: none.
@export var intGolfCells: int = 200
## Share of the highways that run through open land that have a service station beside them
## (CityCountry; needs bolRamps, none in a walled city). 0: none.
@export_range(0.0, 1.0, 0.01) var fltServiceStations: float = 0.35
## Share of the service stations and villages near mountains that have a single-lane road up to
## a lone farm, cabin, chapel, radio mast or observatory. 0: none.
@export_range(0.0, 1.0, 0.01) var fltMountainRoads: float = 0.5
## Roads out in the country (CityCountryRoads): between villages, to the nearest service station, gate or edge of the
## city, and tracks to the farms. A highway with no service station gets one where a village has none near.
@export var bolCountryRoads: bool = true
## Fields with crops, hedges, fences and gates in the farmland, and by the villages of the plains (CityFields).
@export var bolFields: bool = true

## Share of districts with a garage (CityGarages: fuel pumps in front, a repair bay behind), besides the
## one in every district with a pizza shop. Fewer do: it needs a block side with room. 0: only those.
@export_range(0.0, 1.0, 0.01) var fltGarages: float = 0.25
## Share of the shore districts that get a water garage, for the jetski, at the end of a pier. Fewer do: it needs
## open water round it.
@export_range(0.0, 1.0, 0.01) var fltWaterGarages: float = 0.4

@export_group("Shore and bridges (M2)")
## Blocks keep at least this far back from the water (lots still partly in the water become
## parking, or a small park where no road reaches them), metres.
@export var fltWaterfrontWidth: float = 12.0
## Along the water a band this wide is a park with a footpath on the seawall, not road: roads
## that run down to the shore end there (except where a bridge lands), metres.
@export var fltShoreParkWidth: float = 10.0
## The shoreline is traced on a grid of squares this size, each split 4 x 4 where the shore
## crosses it, metres (smaller: a smoother coast, slower shore cells).
@export var fltShoreStep: float = 24.0
## Along the city's waterfront, each stretch of fltShoreWayEvery metres has this chance of a way out
## of the water: a boat ramp, stairs or a small beach (CityShoreWays). 0: none.
@export_range(0.0, 1.0, 0.01) var fltShoreWays: float = 0.3
@export var fltShoreWayEvery: float = 100.0
## A bridge's middle rises at most this high over the land (its grade stays under 5%), metres.
@export var fltBridgeRise: float = 6.0
## Crossings of a lake longer than this are low floating bridges (like I-90); shorter ones,
## and crossings of the sea, are arched bridges on piers. Metres. The longest crossing is the
## region's fltBridgeMaxSpan.
@export var fltFloatingBridgeMin: float = 250.0

@export_group("Region")
## The region's values: water, city size, bands each way, lakes (CityRegionPreset). Left
## empty: the Endless preset.
@export var resRegionPreset: CityRegionPreset
## Values that win over the preset: property name to value, e.g. "fltCityRadius": 3000, or
## "west.fltWaterAt": 1500 for one direction's band.
@export var dicRegionOverrides: Dictionary = {}

@export_group("Overrides")
@export var arrCellOverrides: Array[CityCellOverride] = []
@export var arrBlockOverrides: Array[CityBlockOverride] = []
## Lakes and fills on top of the preset's own.
@export var arrWaterOverrides: Array[CityWaterOverride] = []
## Overrides by rule, for any cell asked about (extend CityOverrideProvider).
@export var resOverrideProvider: CityOverrideProvider
## Raises building heights where it is bright (only building heights), tiled across the city
## every fltHeightMapMetres. A painted image or a NoiseTexture2D.
@export var texHeightMap: Texture2D
@export var fltHeightMapMetres: float = 4000.0
## Brightest spots multiply heights by 1 + this.
@export var fltHeightMapBoost: float = 1.5

@export_group("Trees")
## Models then cards: tree models up close, dissolving into cards (impostors, below) further out.
## Models only: models at every distance. Cards only: cards everywhere, even up close.
@export_enum("Models then cards:0", "Models only:1", "Cards only:2") var intTreeDraw: int = 0
## Trees are models out to this far, then dissolve into cards over fltTreeFadeDistance, metres.
@export var fltTreeModelDistance: float = 200.0
@export var fltTreeFadeDistance: float = 60.0
## Tree impostors, with NoisyTerrain's options: the tree is baked from views x views directions
## at start-up and drawn on a card cut to each view's outline. Off: one flat side-view card.
@export_enum("Off:0", "Full quad:1", "Tight quad:2", "Bands:3", "Triangles:4") var intImpostorLayout: int = 3
## Views along each side of the atlas.
@export_range(4, 16) var intImpostorViews: int = 8
## Pixels per view.
@export_range(32, 512) var intImpostorTileSize: int = 128
## Stacked strips for the Bands layout.
@export_range(1, 16) var intImpostorSlices: int = 8
## Triangles for the Triangles layout (1 suits cone-shaped trees).
@export_range(1, 6) var intImpostorTriangles: int = 4
## Bands with nothing in them in a view take no space.
@export var bolImpostorCollapseEmpty: bool = true
## Blend the three nearest views (smooth turning). Off: the nearest view only.
@export var bolImpostorBlend: bool = true
## Also bake a normal map, so far trees are lit like the models. Doubles the atlas memory.
@export var bolImpostorNormalMap: bool = true

@export_group("Materials")
## Your own material for the road surface (streets, highway decks, bridges, country lanes):
## a StandardMaterial3D or a ShaderMaterial. Empty: the built-in wet road (road.gdshader, with
## its puddles). The road's UV (UV1 in a StandardMaterial3D) is in metres, so for a texture
## that covers 4 x 4 m set uv1_scale to 0.25; sizes that divide into fltCellSize line up
## across districts. The markings are a separate mesh and stay as they are.
@export var matRoad: Material
## The buildings' materials, one a type, for every building and every group: stone (walls, stone
## trim, roofs, and the windows on them), metal, and struts (beams, braces, masts). Load your
## tiling textures into them (mipmaps on). Each group's tint and glow are passed in: "Peoples",
## under Wall, Metal, Struts and Glow. Any other material works too, laid on by UV1 (metres), but
## then the windows and tints are yours to draw: see building.gdshaderinc for what the meshes
## carry. Empty: the ones in bubble_city/world/materials.
@export var matStone: Material
@export var matMetal: Material
@export var matStruts: Material

@export_group("Streaming")
## The ring of cells kept built round the camera, metres; it grows with height by
## fltRingPerHeight metres per metre up, to at most fltRingMax.
@export var fltRingRadius: float = 2200.0
@export var fltRingPerHeight: float = 1.2
@export var fltRingMax: float = 5000.0
## The ring that must be built before the loading cover clears, metres.
@export var fltFirstRing: float = 700.0
## Build order (DESIGN.md 5): cells within fltNearFirst of the camera are always built first,
## nearest first, so turning is never met with a hole. Beyond that, cells ahead (the way the
## camera is moving, or facing when still) come before the sides, and the sides before behind:
## a cell's distance is multiplied by 1 + fltBehindPenalty * (1 - cos of its angle off the
## heading) / 2, so straight behind counts as that much further away.
@export var fltNearFirst: float = 600.0
@export var fltBehindPenalty: float = 2.0
## The ground's squares (land, water and bands), metres.
@export var fltGroundStep: float = 20.0
## Worker threads making cells (0: one less than the processor count, at most 4).
@export var intWorkers: int = 0
## The frame rate to protect while cells are made (CityPacer): when frames come late, fewer
## cells are made at once and finished ones are added less often, and it speeds up again when
## there is room. 0 = off (always full speed). Does not cap the frame rate.
@export_enum("Off:0", "30:30", "60:60") var intTargetFps: int = 60
## Make cells with high-priority tasks. Godot gives low-priority ones only about 30% of its
## worker threads, so fewer cells were being made at once than intWorkers allowed.
@export var bolHighPriorityTasks: bool = true
## Each cell's task uses its own copy of the terrain settings (see CityGen.use_task_terrain),
## so the workers don't queue up on the shared one. The cells come out the same either way.
## Off by default: on a 4-core machine it measured about 4% slower (no contention to save);
## worth trying with many cores (set intWorkers higher too).
@export var bolTaskTerrainCopy: bool = false
## Milliseconds a frame may spend adding finished cells to the scene.
@export var fltAddBudgetMs: float = 3.0
## Cells whose centre is within this of the camera get collision (roads, kerbs, seawall,
## bridges), one cell a frame, metres.
@export var fltCollisionRadius: float = 900.0
## Cells that drop out of the ring are kept (off the scene) so coming back swaps them in
## instead of building them again. Most memory they may use, in MB (0: keep none), and how
## far out they are kept, as a multiple of the ring.
@export var fltCacheMemoryMb: float = 1000.0
@export var fltCacheKeepFactor: float = 1.8
## Off: the limit is fltCacheMemoryMb. On: the limit is fltCacheRamShare of the machine's RAM,
## kept between fltCacheRamMinMb and fltCacheRamMaxMb (fltCacheMemoryMb is used if the RAM
## cannot be read). fltCacheMemoryMb 0 still turns the cache off.
@export var bolCacheFromRam: bool = false
@export_range(0.01, 0.5) var fltCacheRamShare: float = 0.1
@export var fltCacheRamMinMb: float = 300.0
@export var fltCacheRamMaxMb: float = 2000.0


## The cache's memory limit in MB: 0 for no cache, else fltCacheMemoryMb, or (when
## bolCacheFromRam) a share of the machine's physical RAM within the min and max.
func cache_limit_mb() -> float:
	if fltCacheMemoryMb <= 0.0 or not bolCacheFromRam:
		return fltCacheMemoryMb
	var dicMemory: Dictionary = OS.get_memory_info()
	var fltPhysical: float = float(dicMemory.get("physical", -1))
	if fltPhysical <= 0.0:
		return fltCacheMemoryMb # Unknown (the engine says -1), as on some platforms.
	return clampf(fltPhysical / 1048576.0 * fltCacheRamShare, fltCacheRamMinMb, fltCacheRamMaxMb)


## The style values for a CityDistrictStyle.Style.
func style(intStyle: int) -> CityDistrictStyle:
	if intStyle >= 0 and intStyle < arrStyles.size() and arrStyles[intStyle] != null:
		return arrStyles[intStyle]
	return CityDistrictStyle.default_for(intStyle)


## Fills arrStyles with the built-in values (keeps any already set), so they can be edited.
func fill_default_styles() -> void:
	var arrNew: Array[CityDistrictStyle] = []
	for intI: int in range(CityDistrictStyle.STR_STYLE_NAMES.size()):
		if intI < arrStyles.size() and arrStyles[intI] != null:
			arrNew.append(arrStyles[intI])
		else:
			arrNew.append(CityDistrictStyle.default_for(intI))
	arrStyles = arrNew
	notify_property_list_changed()


## The values for a CityPeople.Kind.
func people(intKind: int) -> CityPeople:
	if intKind >= 0 and intKind < arrPeoples.size() and arrPeoples[intKind] != null:
		return arrPeoples[intKind]
	return CityPeople.default_for(intKind)


## Fills arrPeoples with the built-in values (keeps any already set), so they can be edited.
func fill_default_peoples() -> void:
	var arrNew: Array[CityPeople] = []
	for intI: int in range(CityPeople.STR_NAMES.size()):
		if intI < arrPeoples.size() and arrPeoples[intI] != null:
			arrNew.append(arrPeoples[intI])
		else:
			arrNew.append(CityPeople.default_for(intI))
	arrPeoples = arrNew
	notify_property_list_changed()


## The region values to use: the preset (Endless if none) with dicRegionOverrides on top.
func region_preset() -> CityRegionPreset:
	var resPreset: CityRegionPreset = resRegionPreset
	if resPreset == null:
		resPreset = load(CityRegionPreset.STR_PRESET_PATHS[1]) as CityRegionPreset
	if resPreset == null:
		resPreset = CityRegionPreset.new()
	return resPreset.with_overrides(dicRegionOverrides)


## The sub-seed for one system ("layout", "buildings", ...), from the master seed.
func system_seed(strSystem: String) -> int:
	return hash_ints([intMasterSeed, _string_id(strSystem)])


## A district cell's seed: hash(master_seed, layout, cell_id).
func cell_seed(vc2iCell: Vector2i) -> int:
	return hash_ints([system_seed("layout"), vc2iCell.x, vc2iCell.y])


## A block's seed inside its cell: hash(cell_seed, block_id).
func block_seed(vc2iCell: Vector2i, vc2iBlock: Vector2i) -> int:
	return hash_ints([cell_seed(vc2iCell), vc2iBlock.x, vc2iBlock.y])


## A number from 0 to 1 (never 1) from a list of ints, stable everywhere.
static func rand01(arrValues: Array) -> float:
	return float(hash_ints(arrValues)) / 4294967296.0


## Mixes a list of ints into one non-negative 32-bit seed (murmur3-style finaliser on each
## step). Stable everywhere, any int (negative cell ids too).
static func hash_ints(arrValues: Array) -> int:
	var intHash: int = 0x9E3779B9
	for intValue: int in arrValues:
		# Both 32-bit halves, so big ints don't collide with small ones.
		intHash = _mix(intHash ^ (intValue & INT_MASK_32))
		intHash = _mix(intHash ^ ((intValue >> 32) & INT_MASK_32) ^ 0x85EBCA6B)
	return intHash


static func _mix(intIn: int) -> int:
	var intH: int = intIn & INT_MASK_32
	intH ^= intH >> 16
	intH = _mul32(intH, 0x85EBCA6B)
	intH ^= intH >> 13
	intH = _mul32(intH, 0xC2B2AE35)
	intH ^= intH >> 16
	return intH


## A stable number for a system's name (FNV-1a over its bytes).
static func _string_id(strName: String) -> int:
	var intHash: int = 0x811C9DC5
	for intByte: int in strName.to_utf8_buffer():
		intHash = _mul32(intHash ^ intByte, 0x01000193)
	return intHash


## (intA * intB) mod 2^32, for two 32-bit values, split in 16-bit halves so it never overflows
## a 64-bit int.
static func _mul32(intA: int, intB: int) -> int:
	var intLow: int = intA * (intB & 0xFFFF)
	var intHigh: int = ((intA * (intB >> 16)) & 0xFFFF) << 16
	return (intLow + intHigh) & INT_MASK_32

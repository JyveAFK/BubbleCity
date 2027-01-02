class_name CityCellData
extends RefCounted
## One district cell's layout (DESIGN.md 3.2 to 3.4): plain data, made by CityLayout on a
## worker thread and read by the blockout mesher, the map tool and (later) traffic, sewer and
## meshing. All positions are in the cell's local metres: (x, z) from the cell's square corner
## (cell id * cell size), so they stay small and exact anywhere in the endless city.

enum RoadClass { ARTERIAL, DIAGONAL, STREET, ALLEY }
enum JunctionType { GIVE_WAY, ALL_WAY_STOP, LIGHTS, ROUNDABOUT }
enum BlockType { BUILDINGS, PLAZA, PARK, LANDMARK, COURTYARD_BLOCK }
enum Deck { GROUND, BRIDGE, FLOATING }
enum LotType { EMPTY, SKYSCRAPER, MIDRISE, GOTHIC, SHOP, WAREHOUSE, LANDMARK, COURTYARD, PLAZA, KIOSK, PARK, PARKING, CONTAINERS, HOUSE, GRAVES }
## Piers on the waterfront (M3): a plain pier, a container quay with cranes, a ferry terminal, a water garage,
## the car ferry's port and the dock on its island, and the small ferry's stops (CityFerries).
enum PierKind { PIER, CRANES, FERRY, GARAGE, PORT, DOCK, STOP }
## Buildings out past the city (M3), the SolarPunkGlider placeholders: houses round a
## village's crossroads and the farmsteads in the fields.
enum RuralKind { COTTAGE, FARMHOUSE, BARN, SHED, SILO, CHAPEL, FUEL_CANOPY, DINER, STATION_SIGN, RADIO_MAST, OBSERVATORY,
	HOMESTEAD, WATER_TANK, WIND_PUMP, WORKSHOP }

const STR_ROAD_CLASS_NAMES: Array[String] = ["Arterial", "Diagonal avenue", "Street", "Alley"]
const STR_LOT_TYPE_NAMES: Array[String] = ["Empty", "Skyscraper", "Mid-rise", "Gothic", "Shop", "Warehouse",
	"Landmark", "Courtyard", "Plaza", "Kiosk", "Park", "Parking", "Container yard", "House", "Graves"]
## The ModelOverride ids the rural placeholders are meant to go by (Jyve's tool for swapping
## them for real models later), by RuralKind.
const STR_RURAL_MODEL_IDS: Array[String] = ["village/cottage", "village/farmhouse", "village/barn", "village/shed",
	"village/silo", "village/chapel", "country/fuel_canopy", "country/diner", "country/station_sign", "country/radio_mast", "country/observatory",
	"desert/homestead", "desert/water_tank", "desert/wind_pump", "country/workshop"]


class Road:
	extends RefCounted
	var vc2A: Vector2
	var vc2B: Vector2
	var intClass: int = 2 # RoadClass.STREET
	var fltWidth: float = 10.0
	## Lanes each way.
	var intLanes: int = 1
	var strName: String = ""
	## A stable id for the road this piece belongs to (shared by all pieces of a diagonal or a
	## border road), used for street names and house numbers.
	var intRoadId: int = 0
	## Border roads: the outline edge it runs along (-1: not a border road).
	var intBorderEdge: int = -1
	## Border roads whose other district isn't built: this cell also paves the far half.
	var bolOuterHalf: bool = false
	## Deck.GROUND on the land; BRIDGE or FLOATING for a piece over water (M2).
	var intDeck: int = 0
	## Bridges: where the whole crossing starts, metres along this piece from vc2A (0 or less,
	## as the crossing may begin in another cell), how long it is, and how high its middle is.
	var fltSpanStart: float = 0.0
	var fltSpanLength: float = 0.0
	var fltRise: float = 0.0
	## Shore districts: an end that stops short of the water (a dead end at the shore park),
	## at vc2A / vc2B. Not paved on past its end.
	var bolDeadA: bool = false
	var bolDeadB: bool = false
	## One piece of a longer curved road (the highways' frontage roads): it carries on past its
	## ends, so a junction close by still breaks its markings.
	var bolCurved: bool = false
	## One-way, from vc2A to vc2B (the feet of the highways' ramps).
	var bolOneWay: bool = false
	## Out in the country (arrVillageRoads): two cars can pass on it, so the traffic and the way finder use it.
	var bolThrough: bool = false
	## Out in the country: how high over the ground it is drawn, metres, so roads that lie over each other don't
	## flicker (0: by its class), and whether it is bare earth.
	var fltTop: float = 0.0
	var bolDirt: bool = false

	func length() -> float:
		return vc2A.distance_to(vc2B)

	func direction() -> Vector2:
		return (vc2B - vc2A).normalized()

	## Bridges: how long the climb at each end of the crossing is, metres.
	var fltRamp: float = 0.0
	## Bridges: the ground's height where the whole crossing starts and ends (the hills, M4),
	## so the deck meets the approach roads however the land lies there.
	var fltBaseStart: float = 0.0
	var fltBaseEnd: float = 0.0

	## The road's height fltS metres along it from vc2A (0 on the flat ground). Over a bridge
	## the deck follows the ground's height at each end of the crossing, and climbs over fltRamp at each end (by fltRise), then stays level; the same in every cell
	## the crossing passes through.
	func height_at(fltS: float) -> float:
		if intDeck == 0 or fltSpanLength <= 0.0:
			return 0.0
		var fltT: float = clampf((fltS - fltSpanStart) / fltSpanLength, 0.0, 1.0)
		var fltBase: float = lerpf(fltBaseStart, fltBaseEnd, fltT)
		var fltR: float = minf(fltRamp / fltSpanLength, 0.5)
		if fltR <= 0.0:
			return fltBase
		var fltUp: float = smoothstep(0.0, 1.0, minf(fltT / fltR, 1.0))
		var fltDown: float = smoothstep(0.0, 1.0, minf((1.0 - fltT) / fltR, 1.0))
		return fltBase + fltRise * minf(fltUp, fltDown)


class Junction:
	extends RefCounted
	var vc2Position: Vector2
	var intType: int = 0 # JunctionType.GIVE_WAY
	## Roundabouts: the outer radius, metres.
	var fltRadius: float = 0.0
	## How many arms meet here (as far as this cell knows).
	var intArms: int = 0


class Lot:
	extends RefCounted
	var intIndex: int = 0
	var pckPolygon: PackedVector2Array
	## What a building may cover of it, leaving its style's gap to the neighbours (empty: all of it).
	## CityLayout cuts pckPolygon back to it once everything is placed.
	var pckRoom: PackedVector2Array = PackedVector2Array()
	var intType: int = 0 # LotType.EMPTY
	## The building's height, metres (0: nothing standing).
	var fltHeight: float = 0.0
	## Share of windows lit at night (0 to 1).
	var fltLit: float = 0.5
	## The door: a point on the lot's edge facing its street, the address on it (CityAddresses).
	var vc2Door: Vector2
	var intNumber: int = 0
	var strStreet: String = ""
	var strAddress: String = ""
	## The door opens onto its street's pavement (not into the middle of a deep block).
	var bolOnStreet: bool = false
	## The neighbourhood's pizza shop (M6): a sign over the door, a mark on the map.
	var bolPizza: bool = false
	## A landmark building (M6): its CityLandmarks.Kind, or -1; and the way its front faces.
	var intLandmark: int = -1
	var vc2Front: Vector2 = Vector2.RIGHT
	## Part of a whole landmark district (M6): its CityLandmarkAreas.Part, or -1; its ground along
	## its front and back from it; and how high footbridges to the next one can be (0: none).
	var intPart: int = -1
	var vc2Size: Vector2 = Vector2.ZERO
	var fltJoin: float = 0.0
	## A sewer access candidate (DESIGN.md 3.4): no tall building, near an alley, back from the
	## main roads.
	var bolSewerCandidate: bool = false
	## A trench entrance to the drains was cut into this lot (CitySewer): no building, no slab.
	var bolTrench: bool = false
	## Whose building it is (CityPeople.Kind, CityCommunities): its colours, metal and lights.
	var intPeople: int = 0 # CityPeople.Kind.HUMAN
	## An orc nightclub (CityCommunities picks it, CityPeopleMesh builds it).
	var bolNightclub: bool = false
	## A corporate tower with a dragon's door at the top (picked and built like the nightclub).
	var bolDragonTower: bool = false
	## Part of a walled block, or a side of a building over the road (CityCrossings): its
	## CityWalledBlocks.Role, or -1; and the heights of the houses that
	## touch it on the same side, before and after it along its front (0: none, or the gatehouse).
	var intWalled: int = -1
	var vc2Beside: Vector2 = Vector2.ZERO
	## How high its walls stand at the edge of the lot, metres, for the cables (0: all the way up).
	## Set by CityPeopleMesh for buildings that step back.
	var fltStreetWall: float = 0.0
	## A plaza on a slope: its level terraces, set as the cell is built (CityPlazaMesh.plan); empty: it
	## follows the ground.
	var arrTerraces: Array[CityPlazaMesh.Terrace] = []


class Block:
	extends RefCounted
	## The block's coordinate on its district's grid (its stable id with the cell id).
	var vc2iBlock: Vector2i
	## Blocks cut in two by a diagonal: which piece (0, 1).
	var intPiece: int = 0
	## The slab: the block inside its streets, pavement included.
	var pckPolygon: PackedVector2Array
	var intType: int = 0 # BlockType.BUILDINGS
	var arrLots: Array[Lot] = []
	## Partly in the water (its slab is drawn on the land only).
	var bolWet: bool = false
	## The community it is in (CityPeople.Kind; HUMAN: none). Some of its buildings are others'.
	var intPeople: int = 0


## Where a road this cell draws comes up to a junction, for the road signs (CityRoadSigns).
class Approach:
	extends RefCounted
	var objRoad: Road
	## Where the junction starts, metres along the road, and which way the traffic goes there: 1 the
	## road's way (from vc2A), -1 back.
	var fltS: float = 0.0
	var intSign: int = 1
	var intType: int = 0 # JunctionType.GIVE_WAY
	## This road gives way there.
	var bolMinor: bool = false
	## How long the junction is along the road, and the painted stretch before it, metres.
	var fltGap: float = 0.0
	var fltRoom: float = 0.0

	func _init(objRoadIn: Road, fltSIn: float, intSignIn: int, intTypeIn: int, bolMinorIn: bool, fltGapIn: float, fltRoomIn: float) -> void:
		objRoad = objRoadIn
		fltS = fltSIn
		intSign = intSignIn
		intType = intTypeIn
		bolMinor = bolMinorIn
		fltGap = fltGapIn
		fltRoom = fltRoomIn


## A painted stretch of a road, between two junctions or a junction and its end.
class Stretch:
	extends RefCounted
	var objRoad: Road
	var fltFrom: float = 0.0
	var fltTo: float = 0.0

	func _init(objRoadIn: Road, fltFromIn: float, fltToIn: float) -> void:
		objRoad = objRoadIn
		fltFrom = fltFromIn
		fltTo = fltToIn


## A garage on the edge of a block (CityGarages): a forecourt with pumps by the street, and behind it a
## shop and a repair bay.
class Garage:
	extends RefCounted
	## The middle of its ground, the way its front faces, and its ground along the street and back from it.
	var vc2Mid: Vector2
	var vc2Front: Vector2 = Vector2.RIGHT
	var vc2Size: Vector2 = Vector2(32.0, 26.0)
	## The block it is on (a water garage: the nearest): whose community that is says whose garage it is.
	var objBlock: Block
	## Out at the end of a pier, for the jetski: the middle and the size are its hall's, the front faces the open water.
	var bolWater: bool = false

	## A spot in the cell for one in its own frame: x along the street, y out of its front.
	func spot(vc2Local: Vector2) -> Vector2:
		return vc2Mid + Vector2(vc2Front.y, -vc2Front.x) * vc2Local.x + vc2Front * vc2Local.y


## A building over a street, from a lot on one side to a lot on the other (CityCrossings).
class Crossing:
	extends RefCounted
	var intKind: int = 0 # CityCrossings.Kind.BRIDGE
	## Where it crosses the middle of the road, and which way it faces along the road.
	var vc2Mid: Vector2
	var vc2Front: Vector2 = Vector2.RIGHT
	## From the middle of the road to its lots on either side, how far back they go, and how wide
	## it is along the road, metres.
	var fltHalf: float = 8.0
	var fltBase: float = 11.0
	var fltWide: float = 7.0
	## The room under it, over the road, metres; the height of the lots at its sides (a gate tower's
	## gatehouse); and how high the tower stands on that.
	var fltUnder: float = 9.0
	var fltHeight: float = 20.0
	var fltTower: float = 0.0
	var fltLit: float = 0.5
	var intPeople: int = 0
	var intSeed: int = 0
	var objBlockA: Block = null
	var objBlockB: Block = null
	var objLotA: Lot = null
	var objLotB: Lot = null

	## Across the road, from lot A's side to lot B's.
	func across() -> Vector2:
		return Vector2(-vc2Front.y, vc2Front.x)

	## A rectangle over the road, fltOut metres to each side of its middle and fltAlong along it.
	func outline(fltOut: float, fltAlong: float) -> PackedVector2Array:
		var vc2X: Vector2 = across() * fltOut
		var vc2Z: Vector2 = vc2Front * (fltAlong * 0.5)
		return CityGeom.positive(PackedVector2Array([vc2Mid - vc2X - vc2Z, vc2Mid + vc2X - vc2Z, vc2Mid + vc2X + vc2Z, vc2Mid - vc2X + vc2Z]))

	## The ground of its lot on one side (0: A, 1: B).
	func base(intSide: int) -> PackedVector2Array:
		var vc2X: Vector2 = across() * (-1.0 if intSide == 0 else 1.0)
		var vc2Z: Vector2 = vc2Front * (fltWide * 0.5)
		var vc2Near: Vector2 = vc2Mid + vc2X * fltHalf
		var vc2Far: Vector2 = vc2Near + vc2X * fltBase
		return CityGeom.positive(PackedVector2Array([vc2Near - vc2Z, vc2Near + vc2Z, vc2Far + vc2Z, vc2Far - vc2Z]))


var vc2iCell: Vector2i
## The cell's square corner in world metres (cell id * cell size).
var fltOriginX: float = 0.0
var fltOriginZ: float = 0.0
var vc2Site: Vector2
## The district's outline (Voronoi cell), winding positive (CityGeom).
var pckPolygon: PackedVector2Array
## The district across each outline edge (edge i runs from point i to point i + 1).
var arrNeighbours: Array[Vector2i] = []
## False for cells with no city (all water, or out in the bands): only the ground is drawn.
var bolBuilt: bool = false
## What kind of land the district is (CityTerrainType.Type): CITY where it is built, otherwise
## mountains, foothills, farmland and so on, for features placed by terrain.
var intTerrain: int = CityTerrainType.Type.CITY
var intStyle: int = CityDistrictStyle.Style.FRINGE
## The style's tint (its block slabs in the blockout and on the map).
var colTint: Color = Color(0.3, 0.3, 0.3)
var fltDensity: float = 0.0
## The street grid's angle, radians.
var fltGridAngle: float = 0.0
var intSeed: int = 0
var strPoi: String = ""
## The whole landmark district it is (M6, CityLandmarkAreas.Area), or -1.
var intArea: int = -1
var arrRoads: Array[Road] = []
var arrJunctions: Array[Junction] = []
var arrBlocks: Array[Block] = []
## Buildings over the streets: bridges between blocks and gate towers.
var arrCrossings: Array[Crossing] = []
## The ground: square centres (local) and what each is (CityRegion.Band), fltGroundStep wide.
var pckGroundCentres: PackedVector2Array = PackedVector2Array()
var pckGroundBands: PackedByteArray = PackedByteArray()
var fltGroundStep: float = 20.0
## Districts with no city that the coast crosses (a small island, or land running on from a
## built shore district): the ground is traced like a shore district's (arrLandPieces and
## pckShore, below) rather than drawn as squares, so it ends at a seawall. Each land piece's
## band (CityRegion.Band) is in pckLandBands.
var bolCoast: bool = false
var pckLandBands: PackedByteArray = PackedByteArray()
var fltWaterLevel: float = -1.5
## Each outline edge's border road width (edge i from point i to point i + 1).
var pckBorderWidths: PackedFloat32Array = PackedFloat32Array()
## Roads this cell doesn't draw that meet the ones it does: border roads the neighbour draws
## and the neighbour's street ends on shared borders. Read for markings and stop lines only.
var arrVirtualRoads: Array[Road] = []
## Every junction that matters to this cell (its own, plus corners, crossings and street ends
## recorded by its neighbours, and roundabouts close enough to reach its blocks).
var arrNearJunctions: Array[Junction] = []
## True if water is in or close to the district (it then has a shoreline).
var bolShore: bool = false
## Shore districts: the land inside the outline as convex pieces (the rest is water), and
## the shoreline as pairs of points (land on the left going from the first to the second,
## the way CityGeom winds polygons, so the water is to the right).
var arrLandPieces: Array[PackedVector2Array] = []
var pckShore: PackedVector2Array = PackedVector2Array()
## Where bridges meet the shore (the seawall leaves a gap there).
var pckBridgeEnds: PackedVector2Array = PackedVector2Array()
## Where a bridge lands, the strip its road takes: pairs of points (a little out over the
## water to well inland along the road) and the road's half width for each, so the shore park,
## footpath and seawall keep clear of the whole carriageway however the coast runs there.
var pckBridgeCorridors: PackedVector2Array = PackedVector2Array()
var pckBridgeCorridorHalf: PackedFloat32Array = PackedFloat32Array()
## True where the city drives on the left (CitySettings.bolDriveOnLeft).
var bolDriveOnLeft: bool = false
## Slivers left between roads too small for a block (where roads run close alongside or
## meet at a shallow angle): kerbed traffic islands.
var arrIslands: Array[PackedVector2Array] = []
## How far blocks keep back from the water, and the park band along it, metres.
var fltWaterfrontWidth: float = 12.0
var fltShoreParkWidth: float = 10.0
## Shore districts: the park band along the water: strips along each shoreline segment and
## discs at their joints (so its inland edge is smooth), clipped to the land. They overlap
## each other and arrLandPieces.
var arrParkPieces: Array[PackedVector2Array] = []
## Shore districts: car parks where a block was cut back from the water (the block's whole
## outline before the cut, paved on the land, with bays along the cut).
var arrParking: Array[Parking] = []


## A pier (M3): a deck from the shore out over the water, along vc2Dir from vc2Root.
class Pier:
	extends RefCounted
	var intKind: int = 0 # PierKind.PIER
	var vc2Root: Vector2
	## Out over the water.
	var vc2Dir: Vector2 = Vector2.RIGHT
	var fltLength: float = 40.0
	var fltWidth: float = 10.0
	## The deck's outline.
	var pckPolygon: PackedVector2Array
	var intSeed: int = 0
	## Container quays: which long side the cranes work (1 or -1, along vc2Dir turned a
	## quarter) and how far along from vc2Root each one stands, metres.
	var fltCraneSide: float = 1.0
	var pckCranes: PackedFloat32Array = PackedFloat32Array()

	## A ferry's own: the car ferry's port or dock, or a stop of the small one.
	func is_ferrys() -> bool:
		return intKind == PierKind.PORT or intKind == PierKind.DOCK or intKind == PierKind.STOP


## A building out past the city (M3): which placeholder, where its footprint's middle is,
## which way its front (door) faces, radians from +z, and its seed.
class RuralBuilding:
	extends RefCounted
	var intKind: int = 0 # RuralKind.COTTAGE
	var vc2Position: Vector2
	var fltAngle: float = 0.0
	var intSeed: int = 0


## A car park on a block cut back from the water: the outline, and the cut line the bays
## run along (vc2Normal . p = fltLine, vc2Normal pointing at the water).
class Parking:
	extends RefCounted
	var pckPolygon: PackedVector2Array
	var vc2Normal: Vector2
	var fltLine: float = 0.0


## How much magic shows in the district (its style's fltFantasyAmount, M3 details).
var fltFantasy: float = 0.0
## Shore districts (M3): piers, container quays and ferry terminals along the water.
var arrPiers: Array[Pier] = []
## Shore districts: ways out of the water: boat ramps, stairs and beaches (CityShoreWays).
var arrWaysOut: Array[CityShoreWays.WayOut] = []
## The sand of a beach on the open coast (CityBeach), in any district it reaches: three corners a triangle, with
## their heights over the ground, and the way each faces.
var pckSand: PackedVector3Array = PackedVector3Array()
var pckSandNormals: PackedVector3Array = PackedVector3Array()
## One for each pair of points in pckShore: 1 where the footpath is open to the beach, with no parapet. Empty: nowhere.
var pckBeachShore: PackedByteArray = PackedByteArray()
## Where signs and lanterns glow, for the light they throw on the road (CityGlows.to_array). Filled while
## meshing, not by the layout.
var pckGlows: PackedFloat32Array = PackedFloat32Array()
## Where shops, steam and nightclubs are heard (CitySoundSpots.gather). Filled while meshing too.
var pckSounds: PackedFloat32Array = PackedFloat32Array()
## The junctions its roads come up to and the stretches between them, for the road signs. Filled while
## the markings are painted, and emptied once the signs are up.
var arrApproaches: Array[Approach] = []
var arrStretches: Array[Stretch] = []
## What stands on its streets and walls (StreetKinds), by square of StreetThings.FLT_SQUARE metres and then by kind:
## CityInstances buffers. Filled while meshing too; what a vehicle knocks over moves in it.
var dicStreet: Dictionary[Vector2i, Dictionary] = {}
## The triangles of what is solid about those, a box each (StreetPlot.INT_BOX corners), apart from the rest of the collision so that
## one that is wrecked can be taken out (CityChunk.clear_solid).
var pckStreetSolid: PackedVector3Array = PackedVector3Array()
## The traffic lights on the roads this cell draws, for the traffic (TrafficLights.INT_FLOATS numbers
## each). Filled while meshing too.
var pckSignals: PackedFloat32Array = PackedFloat32Array()
## The landing pads on its roofs, and how high everything in it stands, for the traffic in the air. Filled while meshing too.
var arrRoofPads: Array[RoofPads.Pad] = []
## The masts blimps dock at, on roofs and at airports. Filled while meshing too.
var arrDocks: Array[DockingSpires.Dock] = []
## The places for stacks of containers on its yards and quays, for the cranes in the air (SkyCranes): INT_STACK numbers each, x, z, the height
## of the ground under it, the way it lies (x, z), and how many containers stand there. Filled while meshing too (note_stack).
const INT_STACK: int = 6
var pckStacks: PackedFloat32Array = PackedFloat32Array()
var objTops: SkyTops = null
## Out past the city (M3): village and farm buildings standing in this cell (each in the one
## cell its middle is in), and the village lanes that cross it (whole dry pieces; the mesher
## clips their ribbons to the outline, so they meet the next cell's exactly).
var arrRural: Array[RuralBuilding] = []
var arrVillageRoads: Array[Road] = []
## The roads between villages and the farm tracks near this cell (CityCountryRoads): whole, for keeping clear of them.
var arrWays: Array[CityCountryRoads.Way] = []
## What stands on its leftover corners, only while it is meshed.
var arrKiosks: Array[CityKiosks.Shop] = []
## Its fields, only while it is meshed.
var objFields: CityFields = null
## Garages (CityGarages): fuel and repairs.
var arrGarages: Array[Garage] = []
## Bus stops on this district's pavements (CityBusStops).
var arrBusStops: Array[CityBusStops.Stop] = []
## Named places out there for the map (M6: service stations and what mountain roads lead to),
## each in the cell its middle is in: [name, Vector2 middle].
var arrPlaces: Array = []


## The big loops (CityHighways) that reach this cell, as [Route or Interchange, Vector2 shift
## to this cell's metres]. Both are empty where there are none.
var arrRoutes: Array = []
var arrInterchanges: Array = []
## The gates in the giant walls whose middle is in this cell, city or not (CityWallGates).
var arrWallGates: Array[CityWallGates.Gate] = []
## The ground the highways take, out to the far kerb of their frontage roads (any shape,
## they may overlap): the block slabs are cut back to it.
var arrCorridors: Array[PackedVector2Array] = []
## Drains under a giant wall, from side road to side road (nothing shows on the surface): this
## cell's, and the parts of them in the cells round it. Read by CitySewer.
var arrDrains: Array[Road] = []
var arrVirtualDrains: Array[Road] = []
## Where a ramp is still low (convex): the shore's parapet leaves a gap there.
var arrLowRamps: Array[PackedVector2Array] = []
## Airports and skyports (M6) that are in this district or keep its buildings low
## (CityAirports.Site; Site.dicCells says which are in it).
var arrLowSites: Array = []
## Holes in the ground where something lays its own instead (a golf course): CitySewer.Entrance, only
## for its rectangle.
var arrSiteHoles: Array = []
## Kerbed ground under and beside the decks (any shape, inside the cell), and which of them
## is grass (1) rather than paving (0).
var arrVerges: Array[PackedVector2Array] = []
var pckVergeGrass: PackedByteArray = PackedByteArray()

## The storm drains under this cell (M7, CitySewer): tunnels and trench entrances. Null until the
## layout has made them, and always null when the sewers are off (CitySettings.bolSewers).
var objSewer: CitySewer = null
## Stair holes the subway's entrances cut in the street here (CitySewer.Entrance rectangles, see
## CitySubway.holes_for), cut by CitySewer.carve with the trenches.
var arrSubwayHoles: Array = []


## A local position as world metres (x, z), in 64-bit floats.
func to_world(vc2Local: Vector2) -> Array[float]:
	var arrOut: Array[float] = [fltOriginX + float(vc2Local.x), fltOriginZ + float(vc2Local.y)]
	return arrOut


func lot_count() -> int:
	var intCount: int = 0
	for objBlock: Block in arrBlocks:
		intCount += objBlock.arrLots.size()
	return intCount


## True if the segment P to Q (a shore segment) comes within fltMargin of a bridge landing's
## carriageway.
func near_bridge_corridor(vc2P: Vector2, vc2Q: Vector2, fltMargin: float) -> bool:
	for intC: int in range(pckBridgeCorridorHalf.size()):
		var vc2A: Vector2 = pckBridgeCorridors[intC * 2]
		var vc2B: Vector2 = pckBridgeCorridors[intC * 2 + 1]
		var fltReach: float = pckBridgeCorridorHalf[intC] + fltMargin
		if CityGeom.segment_cross(vc2P, vc2Q, vc2A, vc2B) != null:
			return true
		if CityGeom.closest_on_segment(vc2P, vc2A, vc2B).distance_to(vc2P) < fltReach \
				or CityGeom.closest_on_segment(vc2Q, vc2A, vc2B).distance_to(vc2Q) < fltReach \
				or CityGeom.closest_on_segment(vc2A, vc2P, vc2Q).distance_to(vc2A) < fltReach \
				or CityGeom.closest_on_segment(vc2B, vc2P, vc2Q).distance_to(vc2B) < fltReach:
			return true
	return false


## Notes a place for a stack of containers, its middle at vc2At and lying along vc2Way.
func note_stack(vc2At: Vector2, vc2Way: Vector2, fltY: float, intMany: int) -> void:
	pckStacks.append_array(PackedFloat32Array([vc2At.x, vc2At.y, fltY, vc2Way.x, vc2Way.y, float(intMany)]))

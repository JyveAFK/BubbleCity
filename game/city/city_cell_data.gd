class_name CityCellData
extends RefCounted
## One district cell's layout (DESIGN.md 3.2 to 3.4): plain data, made by CityLayout on a
## worker thread and read by the blockout mesher, the map tool and (later) traffic, sewer and
## meshing. All positions are in the cell's local metres: (x, z) from the cell's square corner
## (cell id * cell size), so they stay small and exact anywhere in the endless city.

enum RoadClass { ARTERIAL, DIAGONAL, STREET, ALLEY }
enum JunctionType { GIVE_WAY, ALL_WAY_STOP, LIGHTS, ROUNDABOUT }
enum BlockType { BUILDINGS, PLAZA, PARK, LANDMARK, COURTYARD_BLOCK }
enum LotType { EMPTY, SKYSCRAPER, MIDRISE, GOTHIC, SHOP, WAREHOUSE, LANDMARK, COURTYARD, PLAZA, KIOSK, PARK }

const STR_ROAD_CLASS_NAMES: Array[String] = ["Arterial", "Diagonal avenue", "Street", "Alley"]
const STR_LOT_TYPE_NAMES: Array[String] = ["Empty", "Skyscraper", "Mid-rise", "Gothic", "Shop", "Warehouse",
	"Landmark", "Courtyard", "Plaza", "Kiosk", "Park"]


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
	var intType: int = 0 # LotType.EMPTY
	## The building's height, metres (0: nothing standing).
	var fltHeight: float = 0.0
	## Share of windows lit at night (0 to 1).
	var fltLit: float = 0.5
	## The door: a point on the lot's edge facing its street, the address on it.
	var vc2Door: Vector2
	var intNumber: int = 0
	var strStreet: String = ""
	var strAddress: String = ""
	## A sewer access candidate (DESIGN.md 3.4): no tall building, near an alley, back from the
	## main roads.
	var bolSewerCandidate: bool = false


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
var intStyle: int = CityDistrictStyle.Style.FRINGE
## The style's tint (its block slabs in the blockout and on the map).
var colTint: Color = Color(0.3, 0.3, 0.3)
var fltDensity: float = 0.0
## The street grid's angle, radians.
var fltGridAngle: float = 0.0
var intSeed: int = 0
var strPoi: String = ""
var arrRoads: Array[Road] = []
var arrJunctions: Array[Junction] = []
var arrBlocks: Array[Block] = []
## The ground: square centres (local) and what each is (CityRegion.Band), fltGroundStep wide.
var pckGroundCentres: PackedVector2Array = PackedVector2Array()
var pckGroundBands: PackedByteArray = PackedByteArray()
var fltGroundStep: float = 20.0
var fltWaterLevel: float = -1.5


## A local position as world metres (x, z), in 64-bit floats.
func to_world(vc2Local: Vector2) -> Array[float]:
	var arrOut: Array[float] = [fltOriginX + float(vc2Local.x), fltOriginZ + float(vc2Local.y)]
	return arrOut


func lot_count() -> int:
	var intCount: int = 0
	for objBlock: Block in arrBlocks:
		intCount += objBlock.arrLots.size()
	return intCount

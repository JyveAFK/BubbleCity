class_name SheetLayout
extends Resource
## What is where on your texture sheet, and which part of a building gets what (SharedSheet). The values in use are in
## game/world/materials/sheet_layout.tres: open it in the inspector.

const STR_PATH: String = "res://game/world/materials/sheet_layout.tres"
## The most areas the shader can choose a wall from (building.gdshaderinc).
const INT_WALLS: int = 8
## And the most that take paint.
const INT_PAINT: int = 16

## The size of the picture that all places below were measured on. Your files can be any size.
@export var intPictureSize: int = 4096
## The areas that repeat.
@export var arrAreas: Array[SheetArea] = []

@export_group("Which goes where")
## By the areas' names. Each building picks one of these; a name that is here twice comes up twice as often. At most eight.
@export var arrWalls: Array[String] = []
## The peoples who have walls of their own (CityPeople.Kind and an area's name).
@export var dicPeopleWalls: Dictionary[CityPeople.Kind, String] = {}
@export var strTrim: String = ""
@export var strRoof: String = ""
@export var strMetal: String = ""
@export var strStruts: String = ""

@export_group("The game's own vehicles")
## By the areas' names: the panels that take each one's paint and stripes, the metal, and the tyres' tread. Empty: one plain colour.
@export var strCarPaint: String = ""
@export var strCarMetal: String = ""
@export var strCarTyre: String = ""
## How big an area is on them: times its size on a building. The second is for blimps, cargo ships and planes.
@export_range(0.05, 10.0) var fltCarSize: float = 0.4
@export_range(0.05, 10.0) var fltGiantSize: float = 2.0
## How metallic they are, times the metallic map. The glass has all of it.
@export_range(0.0, 1.0) var fltCarShine: float = 0.4

@export_group("Windows")
## The glass: one colour, taken from the middle of this area, as is how metallic and rough it is.
@export var rctGlass: Rect2 = Rect2()
## Where on the glow map the colours of the lit windows are.
@export var vc2Warm: Vector2 = Vector2.ZERO
@export var vc2Cool: Vector2 = Vector2.ZERO
@export var vc2Office: Vector2 = Vector2.ZERO
@export var vc2NeonA: Vector2 = Vector2.ZERO
@export var vc2NeonB: Vector2 = Vector2.ZERO
@export var vc2Stained: Vector2 = Vector2.ZERO

@export_group("Paint on your vehicles")
## The areas that take a vehicle's paint: a name of your choice, and where it is. In them only the area's main colour changes, so rivets,
## gaps and vents keep theirs. At most sixteen.
@export var dicPaint: Dictionary[String, Rect2] = {}
## How much the paint replaces the sheet's colour: 0 not at all.
@export_range(0.0, 1.0) var fltPaint: float = 1.0
## The paint of the ones you ride or drive yourself. Those not here have the sheet's own colours, until you repaint them in a faction's.
@export var dicVehicles: Dictionary[CityPlayer.Mode, Color] = {}

@export_group("Look")
## How much a building's own colour replaces the sheet's, for buildings of no people: 0 the sheet's colours, 1 only its light and dark.
@export_range(0.0, 1.0) var fltTint: float = 0.6
@export_range(0.0, 4.0) var fltNormal: float = 1.0

@export_group("Memory")
## The size each area is kept at for the buildings, and the size of the whole sheet for your own models; and both for the light
## picture (web and phones).
@export var intAreaSize: int = 512
@export var intModelSize: int = 4096
@export var intAreaSizeLight: int = 256
@export var intModelSizeLight: int = 1024


static func load_shared() -> SheetLayout:
	var resOut: SheetLayout = load(STR_PATH) as SheetLayout
	return resOut if resOut != null else SheetLayout.new()


## The number of the area with this name, or -1.
func area(strName: String) -> int:
	for intI: int in range(arrAreas.size()):
		if arrAreas[intI].strName == strName:
			return intI
	return -1


## The areas of the vehicles' looks (SheetVehicles.Look).
func looks() -> PackedInt32Array:
	return PackedInt32Array([area(strCarMetal), area(strCarPaint), -1, area(strCarTyre)])

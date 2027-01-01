class_name StreetSettings
extends Resource
## How much stands on the streets and walls, and how far off it is drawn. The values in use are in
## bubble_city/world/street/street_settings.tres: open it in the inspector to change them. A change to how much
## there is shows in districts made after it.

const STR_PATH: String = "res://bubble_city/world/street/street_settings.tres"

@export_group("How much")
## Each is a share of the usual amount: 0 none, 1 as made, up to 3.
## Bins, hydrants, bollards, newspaper boxes, phone booths and cabinets along the kerbs.
@export_range(0.0, 3.0, 0.05) var fltKerb: float = 1.0
## Dumpsters, trash bags, boxes and pallets, mostly between buildings and in alleys.
@export_range(0.0, 3.0, 0.05) var fltTrash: float = 1.0
## Vending machines and food stalls.
@export_range(0.0, 3.0, 0.05) var fltStalls: float = 1.0
## Power and phone boxes, air conditioners, pipes and posters.
@export_range(0.0, 3.0, 0.05) var fltWalls: float = 1.0
@export_range(0.0, 3.0, 0.05) var fltFireEscapes: float = 1.0
## Benches round the parks and squares, and along the water.
@export_range(0.0, 3.0, 0.05) var fltBenches: float = 1.0
@export_range(0.0, 3.0, 0.05) var fltParkedCars: float = 1.0
@export_range(0.0, 3.0, 0.05) var fltRoadworks: float = 1.0
## Headstones in the graveyards, and the low mist between them (0: none).
@export_range(0.0, 3.0, 0.05) var fltGraves: float = 1.0
@export_range(0.0, 3.0, 0.05) var fltMist: float = 1.0
## Oil, tar, cracks, old skid marks and burnt patches on roads, pavements and car parks; and posters pasted on walls.
@export_range(0.0, 3.0, 0.05) var fltStains: float = 1.0
@export_range(0.0, 3.0, 0.05) var fltPasted: float = 1.0
@export var bolSigns: bool = true
@export var bolSteam: bool = true

@export_group("Drawing")
## How far off things are drawn, as a share of StreetKinds' distances.
@export_range(0.2, 2.0, 0.05) var fltReach: float = 1.0
## On web and phones: how much there is, as a share of the above. (How far off follows QualitySettings.fltDetailRange.)
@export_range(0.0, 1.0, 0.05) var fltLightShare: float = 0.5

@export_group("Knocking things over")
## Off: vehicles go straight through bins, bags, cones and signs.
@export var bolKnock: bool = true
## The slowest a vehicle knocks something over, metres a second.
@export var fltKnockSpeed: float = 2.0
## At most this many are tumbling at once.
@export_range(1, 40) var intTumbling: int = 16


static func load_shared() -> StreetSettings:
	var resOut: StreetSettings = load(STR_PATH) as StreetSettings
	return resOut if resOut != null else StreetSettings.new()


## A copy for web and phones, with less of everything but the signs.
func lighter() -> StreetSettings:
	var resOut: StreetSettings = duplicate() as StreetSettings
	for strName: String in ["fltKerb", "fltTrash", "fltStalls", "fltWalls", "fltFireEscapes", "fltBenches", "fltParkedCars", "fltRoadworks", "fltGraves", "fltMist", "fltStains", "fltPasted"]:
		resOut.set(strName, float(get(strName)) * fltLightShare)
	@warning_ignore("integer_division")
	resOut.intTumbling = maxi(intTumbling / 2, 1)
	return resOut

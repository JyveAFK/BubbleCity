@tool
class_name CityAreaOverride
extends Resource
## Says what a stretch of the map is like, by value: which kind of district stands there, whose it
## is, how dense it is and which way its streets run (the Miami preset, 2026-12-28). Where a
## CityCellOverride changes one district of every map, this covers any size of area and belongs to a
## region preset (CityRegionPreset.arrAreaOverrides), so a map keeps its shape on any seed while the
## seed still makes the streets and buildings.
##
## Only the values set here change; -1 means "leave as generated". Where areas overlap the later one
## in the list wins, value by value. Asked on worker threads: don't change one once the city runs.

## Only for whoever edits the preset.
@export var strName: String = ""
## The middle, in world metres (x, z) from the start.
@export var vc2Position: Vector2 = Vector2.ZERO
## Full width (x) and length (z) before turning, metres.
@export var vc2Size: Vector2 = Vector2(1000.0, 1000.0)
@export var fltRotationDegrees: float = 0.0
## How round the corners are: 0 square, 1 as round as they go.
@export_range(0.0, 1.0) var fltRoundness: float = 0.5
## A CityDistrictStyle.Style, for districts whose middle is in the area. An airport still wins.
@export_enum("As generated:-1", "Corporate core:0", "Eixample grid:1", "Gothic quarter:2", "Mixed fringe:3",
	"Open / plaza:4", "Waterfront:5", "Industrial area:6", "Suburb:7", "Keys homes:8") var intStyle: int = -1
## Whose neighbourhood it is (CityPeople.Kind): most of its buildings are theirs.
@export_enum("As generated:-1", "Humans:0", "Dwarves:1", "Elves:2", "High elves:3", "Gnomes:4", "Goblins:5", "Trolls:6",
	"Orcs:7", "Dark elves:8", "Undead:9", "Dark order:10", "Mindflayers:11", "Otherworlders:12") var intPeople: int = -1
## How dense the city is, 0 to 1: 0.8 and up is skyscrapers, unless intStyle says otherwise.
@export_range(-1.0, 1.0) var fltDensity: float = -1.0
## The street grid's angle, degrees (0: streets run north to south and east to west).
@export var fltGridAngleDegrees: float = -1.0


## True if the spot (world x, z) is in the area.
func inside(fltX: float, fltZ: float) -> bool:
	return CityWaterOverride.box_distance(fltX - vc2Position.x, fltZ - vc2Position.y, vc2Size, fltRotationDegrees, fltRoundness) < 0.0

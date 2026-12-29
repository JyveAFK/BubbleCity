@tool
class_name CityCellOverride
extends Resource
## Changes one district (cell) by value (DESIGN.md 3.5). Only the values set here change;
## -1 (or 0 for sizes, "" for text) means "leave as generated". Put it in
## CitySettings.arrCellOverrides, or add it from a script with CityGen.add_cell_override().
## The cell ids show on the ground with the borders toggle (B) and on the map tool's PNG.

## The district's id (its square on the jittered grid).
@export var vc2iCell: Vector2i = Vector2i.ZERO
## A CityDistrictStyle.Style (-1: as generated).
@export_enum("As generated:-1", "Corporate core:0", "Eixample grid:1", "Gothic quarter:2", "Mixed fringe:3",
	"Open / plaza:4", "Waterfront:5", "Industrial area:6", "Suburb:7", "Keys homes:8") var intStyle: int = -1
## Makes it a whole landmark district (CityLandmarkAreas.Area) or keeps it from being one; it
## then has that area's own style.
@export_enum("As generated:-1", "None:-2", "Crooked timber lanes:0", "Walled slum:1", "Night fairground:2", "Shanty town:3",
	"Refinery:4", "Graveyard:5") var intLandmarkArea: int = -1
## Gives the whole district to one people (CityPeople.Kind), or keeps it to humans.
@export_enum("As generated:-1", "Humans only:0", "Dwarves:1", "Elves:2", "High elves:3", "Gnomes:4", "Goblins:5", "Trolls:6",
	"Orcs:7", "Dark elves:8", "Undead:9", "Dark order:10", "Mindflayers:11", "Otherworlders:12") var intPeople: int = -1
## Re-rolls just this cell (-1: its own seed).
@export var intSeed: int = -1
## The street grid's angle, degrees (-1: as generated).
@export var fltGridAngleDegrees: float = -1.0
## Distance between streets, metres (0: the style's).
@export var fltBlockSize: float = 0.0
## Building heights, metres (-1: the style's).
@export var fltHeightMin: float = -1.0
@export var fltHeightMax: float = -1.0
## Chances (-1: the style's).
@export var fltSkyscraperChance: float = -1.0
@export var fltAlleyChance: float = -1.0
## A point of interest placed here (kept for M6; the blockout marks the cell with a beacon).
@export var strPoi: String = ""

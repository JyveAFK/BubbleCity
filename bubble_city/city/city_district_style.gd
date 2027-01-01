@tool
class_name CityDistrictStyle
extends Resource
## One district style's values (DESIGN.md 3.2): its street grid, blocks, lots and height
## profile. CitySettings.arrStyles holds one per Style, in order; a CityCellOverride can
## change some of them for one district.

enum Style { CORE, EIXAMPLE, GOTHIC, FRINGE, OPEN, WATERFRONT, INDUSTRIAL, SUBURB, KEYS }

const STR_STYLE_NAMES: Array[String] = ["Corporate core", "Eixample grid", "Gothic quarter", "Mixed fringe",
	"Open / plaza", "Waterfront", "Industrial area", "Suburb", "Keys homes"]

@export var strName: String = "Style"
## The block slabs' (pavements') tint in the blockout and on the map.
@export var colTint: Color = Color(0.3, 0.3, 0.35)
@export_group("Street grid")
## Distance between streets across the grid's u and v directions, metres (v 0: same as u).
@export var fltBlockSize: float = 110.0
@export var fltBlockSizeV: float = 0.0
## How much each street's spacing varies, 0 (a strict grid) to 0.6 (the gothic quarter).
@export_range(0.0, 0.6) var fltBlockJitter: float = 0.0
## How far a district's grid can turn from its neighbourhood's angle, degrees.
@export var fltAngleJitterDegrees: float = 10.0
## The street width (1 + 1 lanes), metres.
@export var fltStreetWidth: float = 10.0
## Cut block corners (Eixample chamfers), metres (0: square corners).
@export var fltChamfer: float = 0.0
@export_group("Blocks and lots")
## Lot width along the street, metres.
@export var fltLotSize: float = 24.0
## Perimeter lots only, this deep, with a courtyard inside (0: lots fill the block).
@export var fltLotDepth: float = 0.0
## The gap between neighbouring buildings, wall to wall, metres. Wider ones make the buildings
## narrower at the sides and back; how many there are and their line along the street stay the same.
@export_range(1.3, 8.0, 0.1) var fltBuildingGap: float = 3.0
## Chance that a block over fltAlleyMinLength gets an alley through it.
@export_range(0.0, 1.0) var fltAlleyChance: float = 0.2
@export var fltAlleyMinLength: float = 80.0
## Chance that a lot is left as a plaza, and that a whole block is a park.
@export_range(0.0, 1.0) var fltPlazaChance: float = 0.05
@export_range(0.0, 1.0) var fltParkChance: float = 0.03
@export_group("Height profile")
## Ordinary buildings, metres.
@export var fltHeightMin: float = 12.0
@export var fltHeightMax: float = 36.0
## Chance of a tower on a lot, and its height range, metres.
@export_range(0.0, 1.0) var fltSkyscraperChance: float = 0.02
@export var fltSkyscraperMin: float = 60.0
@export var fltSkyscraperMax: float = 140.0
## Chance per block of a landmark (a cathedral or market hall) taking the whole block.
@export_range(0.0, 1.0) var fltLandmarkChance: float = 0.0
@export var fltLandmarkHeight: float = 60.0
## How much magic shows (DESIGN.md 4), kept for M3.
@export_range(0.0, 1.0) var fltFantasyAmount: float = 0.2


func block_size_v() -> float:
	return fltBlockSizeV if fltBlockSizeV > 0.0 else fltBlockSize


## The built-in values for a style, used when CitySettings.arrStyles has none for it.
static func default_for(intStyle: int) -> CityDistrictStyle:
	var resStyle: CityDistrictStyle = CityDistrictStyle.new()
	resStyle.strName = STR_STYLE_NAMES[clampi(intStyle, 0, STR_STYLE_NAMES.size() - 1)]
	match intStyle:
		Style.CORE:
			resStyle.colTint = Color(0.22, 0.32, 0.5)
			resStyle.fltBlockSize = 150.0
			resStyle.fltBlockSizeV = 130.0
			resStyle.fltAngleJitterDegrees = 6.0
			resStyle.fltStreetWidth = 14.0
			resStyle.fltLotSize = 50.0
			resStyle.fltAlleyChance = 0.1
			resStyle.fltPlazaChance = 0.15
			resStyle.fltParkChance = 0.04
			resStyle.fltHeightMin = 40.0
			resStyle.fltHeightMax = 95.0
			resStyle.fltSkyscraperChance = 0.45
			resStyle.fltSkyscraperMin = 120.0
			resStyle.fltSkyscraperMax = 350.0
			resStyle.fltFantasyAmount = 0.05
		Style.EIXAMPLE:
			resStyle.colTint = Color(0.45, 0.36, 0.28)
			resStyle.fltBlockSize = 113.0
			resStyle.fltAngleJitterDegrees = 3.0
			resStyle.fltStreetWidth = 12.0
			resStyle.fltChamfer = 10.0
			resStyle.fltLotSize = 18.0
			resStyle.fltLotDepth = 26.0
			resStyle.fltBuildingGap = 1.3
			resStyle.fltAlleyChance = 0.0
			resStyle.fltPlazaChance = 0.02
			resStyle.fltParkChance = 0.03
			resStyle.fltHeightMin = 19.0
			resStyle.fltHeightMax = 38.0
			resStyle.fltSkyscraperChance = 0.015
			resStyle.fltSkyscraperMin = 60.0
			resStyle.fltSkyscraperMax = 120.0
			resStyle.fltLandmarkChance = 0.02
			resStyle.fltLandmarkHeight = 22.0
			resStyle.fltFantasyAmount = 0.2
		Style.GOTHIC:
			resStyle.colTint = Color(0.32, 0.26, 0.36)
			resStyle.fltBlockSize = 58.0
			resStyle.fltBlockSizeV = 48.0
			resStyle.fltBlockJitter = 0.45
			resStyle.fltAngleJitterDegrees = 25.0
			resStyle.fltStreetWidth = 7.0
			resStyle.fltLotSize = 11.0
			resStyle.fltBuildingGap = 1.3
			resStyle.fltAlleyChance = 0.45
			resStyle.fltAlleyMinLength = 45.0
			resStyle.fltPlazaChance = 0.06
			resStyle.fltParkChance = 0.02
			resStyle.fltHeightMin = 9.0
			resStyle.fltHeightMax = 22.0
			resStyle.fltSkyscraperChance = 0.005
			resStyle.fltSkyscraperMin = 50.0
			resStyle.fltSkyscraperMax = 90.0
			resStyle.fltLandmarkChance = 0.025
			resStyle.fltLandmarkHeight = 70.0
			resStyle.fltFantasyAmount = 0.7
		Style.FRINGE:
			resStyle.colTint = Color(0.3, 0.33, 0.3)
			resStyle.fltBlockSize = 100.0
			resStyle.fltBlockSizeV = 160.0
			resStyle.fltBlockJitter = 0.15
			resStyle.fltAngleJitterDegrees = 15.0
			resStyle.fltLotSize = 30.0
			resStyle.fltAlleyChance = 0.25
			resStyle.fltPlazaChance = 0.08
			resStyle.fltParkChance = 0.06
			resStyle.fltHeightMin = 6.0
			resStyle.fltHeightMax = 30.0
			resStyle.fltSkyscraperChance = 0.03
			resStyle.fltSkyscraperMin = 50.0
			resStyle.fltSkyscraperMax = 110.0
			resStyle.fltFantasyAmount = 0.3
		Style.OPEN:
			resStyle.colTint = Color(0.2, 0.38, 0.22)
			resStyle.fltBlockSize = 180.0
			resStyle.fltAngleJitterDegrees = 20.0
			resStyle.fltLotSize = 60.0
			resStyle.fltAlleyChance = 0.0
			resStyle.fltPlazaChance = 0.5
			resStyle.fltParkChance = 0.55
			resStyle.fltHeightMin = 4.0
			resStyle.fltHeightMax = 12.0
			resStyle.fltSkyscraperChance = 0.0
			resStyle.fltLandmarkChance = 0.25
			resStyle.fltLandmarkHeight = 18.0
			resStyle.fltFantasyAmount = 0.4
		Style.WATERFRONT:
			resStyle.colTint = Color(0.35, 0.34, 0.3)
			resStyle.fltBlockSize = 140.0
			resStyle.fltBlockSizeV = 90.0
			resStyle.fltAngleJitterDegrees = 8.0
			resStyle.fltLotSize = 42.0
			resStyle.fltAlleyChance = 0.1
			resStyle.fltPlazaChance = 0.08
			resStyle.fltParkChance = 0.02
			resStyle.fltHeightMin = 8.0
			resStyle.fltHeightMax = 18.0
			resStyle.fltSkyscraperChance = 0.03
			resStyle.fltSkyscraperMin = 50.0
			resStyle.fltSkyscraperMax = 120.0
			resStyle.fltFantasyAmount = 0.15
		Style.INDUSTRIAL:
			# Big plots: warehouses, factories and container yards on wide, plain blocks.
			resStyle.colTint = Color(0.55, 0.45, 0.12)
			resStyle.fltBlockSize = 190.0
			resStyle.fltBlockSizeV = 140.0
			resStyle.fltAngleJitterDegrees = 6.0
			resStyle.fltStreetWidth = 12.0
			resStyle.fltLotSize = 70.0
			resStyle.fltAlleyChance = 0.05
			resStyle.fltPlazaChance = 0.03
			resStyle.fltParkChance = 0.01
			resStyle.fltHeightMin = 10.0
			resStyle.fltHeightMax = 32.0
			resStyle.fltSkyscraperChance = 0.0
			resStyle.fltFantasyAmount = 0.1
		Style.SUBURB:
			# Single-storey houses in yards, two deep in a long block (CityHomes). Only where an area or override says so.
			resStyle.colTint = Color(0.38, 0.4, 0.36)
			resStyle.fltBlockSize = 72.0
			resStyle.fltBlockSizeV = 180.0
			resStyle.fltAngleJitterDegrees = 6.0
			resStyle.fltStreetWidth = 9.0
			resStyle.fltLotSize = 22.0
			resStyle.fltBuildingGap = 1.3
			resStyle.fltAlleyChance = 0.0
			resStyle.fltPlazaChance = 0.0
			resStyle.fltParkChance = 0.06
			resStyle.fltHeightMin = 12.0
			resStyle.fltHeightMax = 16.0
			resStyle.fltSkyscraperChance = 0.0
			resStyle.fltFantasyAmount = 0.1
		Style.KEYS:
			# Small wooden homes on stilts, on small plots. Only where an area or override says so.
			resStyle.colTint = Color(0.44, 0.42, 0.36)
			resStyle.fltBlockSize = 51.0
			resStyle.fltBlockSizeV = 130.0
			resStyle.fltBlockJitter = 0.05
			resStyle.fltAngleJitterDegrees = 10.0
			resStyle.fltStreetWidth = 8.0
			resStyle.fltLotSize = 17.0
			resStyle.fltBuildingGap = 1.3
			resStyle.fltAlleyChance = 0.0
			resStyle.fltPlazaChance = 0.0
			resStyle.fltParkChance = 0.08
			resStyle.fltHeightMin = 12.0
			resStyle.fltHeightMax = 14.0
			resStyle.fltSkyscraperChance = 0.0
			resStyle.fltFantasyAmount = 0.1
	return resStyle

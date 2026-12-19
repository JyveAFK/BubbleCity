@tool
class_name CityBlockOverride
extends Resource
## Changes one block by value (DESIGN.md 3.5). Only the values set here change; -1 (or 0 for
## sizes) means "leave as generated". Block ids are the block's coordinate on its district's
## grid; they stay valid while that district's grid angle and block size don't change.
## Put it in CitySettings.arrBlockOverrides, or add it with CityGen.add_block_override().

enum BlockType { AS_GENERATED = -1, BUILDINGS = 0, PLAZA = 1, PARK = 2, EMPTY = 3, LANDMARK = 4 }

@export var vc2iCell: Vector2i = Vector2i.ZERO
@export var vc2iBlock: Vector2i = Vector2i.ZERO
@export var intBlockType: BlockType = BlockType.AS_GENERATED
## Lot width, metres (0: the style's).
@export var fltLotSize: float = 0.0
## Building heights, metres (-1: the style's).
@export var fltHeightMin: float = -1.0
@export var fltHeightMax: float = -1.0
## Only these lot types (CityCellData.LotType values); empty: as generated.
@export var arrLotTypes: Array[int] = []
## No towers in this block.
@export var bolNoTallBuildings: bool = false
## A sewer access here (-1: as generated, 0: never, 1: yes). Used from M7.
@export_enum("As generated:-1", "Never:0", "Yes:1") var intSewerAccess: int = -1

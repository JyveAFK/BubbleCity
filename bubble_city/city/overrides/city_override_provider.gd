@tool
class_name CityOverrideProvider
extends Resource
## Overrides by rule, for an endless city ("every cell along this line is gothic"): extend this
## script, set an instance on CitySettings.resOverrideProvider, and return an override for any
## cell or block you want to change (null leaves it as generated). Overrides in the settings'
## arrays win over these.
##
## These are called on worker threads while cells are made, in any order: work only from
## the ids passed in (no scene tree, no shared state that changes).


## An override for this district, or null.
func get_cell_override(_vc2iCell: Vector2i) -> CityCellOverride:
	return null


## An override for this block, or null.
func get_block_override(_vc2iCell: Vector2i, _vc2iBlock: Vector2i) -> CityBlockOverride:
	return null

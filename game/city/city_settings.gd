@tool
class_name CitySettings
extends Resource
## The city's settings: for M0, the master seed and the sub-seeds drawn from it (DESIGN.md 3.1).
## Later milestones add the region, district and override values here.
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
## (GameSettings.intCitySeed).
@export var intMasterSeed: int = 2026


## The sub-seed for one system ("layout", "buildings", ...), from the master seed.
func system_seed(strSystem: String) -> int:
	return hash_ints([intMasterSeed, _string_id(strSystem)])


## A district cell's seed: hash(master_seed, layout, cell_id).
func cell_seed(vc2iCell: Vector2i) -> int:
	return hash_ints([system_seed("layout"), vc2iCell.x, vc2iCell.y])


## A block's seed inside its cell: hash(cell_seed, block_id).
func block_seed(vc2iCell: Vector2i, vc2iBlock: Vector2i) -> int:
	return hash_ints([cell_seed(vc2iCell), vc2iBlock.x, vc2iBlock.y])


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

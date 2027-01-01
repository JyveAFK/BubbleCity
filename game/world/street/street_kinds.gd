class_name StreetKinds
extends RefCounted
## The things on the streets and walls that are only drawn close by (StreetThings): what each kind is
## called, how far off it is drawn, how solid it is, and whether a vehicle knocks it aside.
## CityClutter and CityRoadSigns say where they go, StreetModels makes the placeholders.
##
## Every kind stands in its own frame: the origin on the ground at its middle, its length along x, its front
## facing -Z. Things on a wall have their origin on the wall, and the front faces away from it.
##
## To place one from any mesher: CityMeshBuilder.instance(StreetKinds.BIN, ...), as for CityInstanceKinds.
## To add one: a name, a line in DIC_KINDS, a mesh in StreetModels._make(), and for your own models a
## ModelSlot in game/models/model_showroom.tscn and a line in docs/OWN_MODELS.md.

const BIN: String = "bin"
const DUMPSTER: String = "dumpster"
const BAG: String = "trash_bag"
const CRATE: String = "crate"
const PALLET: String = "pallet"
const BENCH: String = "bench"
const HYDRANT: String = "hydrant"
const BOLLARD: String = "bollard"
const NEWSPAPER: String = "newspaper_box"
const PHONE: String = "phone_booth"
const CABINET: String = "junction_cabinet"
const VENDING: String = "vending_machine"
const STALL: String = "food_stall"
const MANHOLE: String = "manhole"
const VENT: String = "steam_vent"
const WALL_VENT: String = "wall_vent"
const STEAM: String = "steam"
const CONE: String = "cone"
## The graveyards' (CityGraveyardMesh). A railing is 2.5 m long and stands on the wall, which is what is solid.
const HEADSTONE: String = "headstone"
const HEADSTONE_CROSS: String = "headstone_cross"
const GRAVE_SLAB: String = "grave_slab"
const GRAVE_RAILING: String = "grave_railing"
const GRAVE_LANTERN: String = "grave_lantern"
const MIST: String = "mist"
## Out in the farmland (CityFieldsMesh).
const FIELD_GATE: String = "field_gate"
const HAY_BALE: String = "hay_bale"
const SCARECROW: String = "scarecrow"
const TROUGH: String = "water_trough"
const TRACTOR: String = "tractor"
const MAILBOX: String = "mailbox"
## Out in the desert (CityDesertMesh).
const CACTUS: String = "cactus"
const CACTUS_SMALL: String = "cactus_small"
const SCRUB: String = "desert_scrub"
const ROCK: String = "desert_rock"
const BONES: String = "desert_bones"
const TUMBLEWEED: String = "tumbleweed"
const BARRIER: String = "barrier"
const ROADWORK: String = "road_hole"
const POWER_BOX: String = "power_box"
const PHONE_BOX: String = "phone_box"
const AIR_CON: String = "air_conditioner"
const FIRE_ESCAPE: String = "fire_escape"
const PIPE: String = "wall_pipe"
## Marks on the ground (drips, tar, cracks, old skid marks) and posters pasted on walls: each is one kind with many looks, by the piece's colour (MarkTiles).
const STAIN: String = "stain"
const PASTED: String = "pasted_poster"
const POSTERS: Array[String] = ["poster_gig", "poster_noodles", "poster_wanted"]
## The parked cars, by the TrafficModels.Kind they look like.
const PARKED: Dictionary[int, String] = {
	TrafficModels.Kind.SALOON: "parked_saloon",
	TrafficModels.Kind.HATCHBACK: "parked_hatchback",
	TrafficModels.Kind.SPORTS: "parked_sports_car",
	TrafficModels.Kind.VAN: "parked_van",
	TrafficModels.Kind.POLICE: "parked_police",
}
const SIGN_ALL_WAY: String = "sign_stop_all_way"
const SIGN_GIVE_WAY: String = "sign_give_way"
const SIGN_ROUNDABOUT: String = "sign_roundabout"
const SIGN_LEFT_ONLY: String = "sign_left_only"
const SIGN_RIGHT_ONLY: String = "sign_right_only"
const SIGN_LEFT_OR_RIGHT: String = "sign_left_or_right"
const SIGN_NO_LEFT: String = "sign_no_left_turn"
const SIGN_NO_RIGHT: String = "sign_no_right_turn"
const SIGN_NO_ENTRY: String = "sign_do_not_enter"
const SIGN_ONE_WAY: String = "sign_one_way"
const SIGN_DEAD_END: String = "sign_dead_end"
const SIGN_NO_PASSING: String = "sign_no_passing"
const SIGN_ROADWORKS: String = "sign_road_work"

## How far off a kind is drawn, metres: small things, larger ones, and the ones that show over the rest.
const FLT_NEAR: float = 100.0
const FLT_MIDDLE: float = 170.0
const FLT_FAR: float = 220.0
## There is nothing in the way out in the desert.
const FLT_DESERT: float = 380.0

## Kind -> [how far off it is drawn, the box that is solid (width, height, depth; zero: none), whether a
## vehicle knocks it aside, its mass then in kilograms, whether it throws a shadow].
const DIC_KINDS: Dictionary[String, Array] = {
	"bin": [FLT_NEAR, Vector3.ZERO, true, 25.0, false],
	"dumpster": [FLT_MIDDLE, Vector3(1.9, 1.3, 1.1), false, 0.0, true],
	"trash_bag": [FLT_NEAR, Vector3.ZERO, true, 6.0, false],
	"crate": [FLT_NEAR, Vector3.ZERO, true, 8.0, false],
	"pallet": [FLT_NEAR, Vector3.ZERO, true, 18.0, false],
	"bench": [FLT_MIDDLE, Vector3(1.8, 0.5, 0.55), false, 0.0, false],
	"hydrant": [FLT_NEAR, Vector3(0.3, 0.8, 0.3), false, 0.0, false],
	"bollard": [FLT_NEAR, Vector3(0.18, 0.95, 0.18), false, 0.0, false],
	"newspaper_box": [FLT_NEAR, Vector3.ZERO, true, 30.0, false],
	"phone_booth": [FLT_MIDDLE, Vector3(1.0, 2.3, 1.0), false, 0.0, true],
	"junction_cabinet": [FLT_NEAR, Vector3(1.1, 1.25, 0.45), false, 0.0, false],
	"vending_machine": [FLT_MIDDLE, Vector3(1.0, 1.95, 0.8), false, 0.0, true],
	"food_stall": [FLT_MIDDLE, Vector3(2.2, 1.05, 1.0), false, 0.0, true],
	"manhole": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"steam_vent": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"wall_vent": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"steam": [FLT_FAR, Vector3.ZERO, false, 0.0, false],
	"headstone": [FLT_MIDDLE, Vector3.ZERO, true, 90.0, false],
	"headstone_cross": [FLT_MIDDLE, Vector3.ZERO, true, 90.0, false],
	"grave_slab": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"grave_railing": [FLT_FAR, Vector3.ZERO, false, 0.0, false],
	"grave_lantern": [FLT_FAR, Vector3.ZERO, true, 40.0, false],
	"mist": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"field_gate": [FLT_FAR, Vector3.ZERO, true, 60.0, false],
	"hay_bale": [FLT_FAR, Vector3.ZERO, true, 220.0, true],
	"scarecrow": [FLT_MIDDLE, Vector3.ZERO, true, 15.0, true],
	"water_trough": [FLT_MIDDLE, Vector3(2.2, 0.75, 0.8), false, 0.0, false],
	"tractor": [FLT_FAR, Vector3(2.0, 2.4, 3.6), false, 0.0, true],
	"mailbox": [FLT_MIDDLE, Vector3.ZERO, true, 12.0, false],
	"cactus": [FLT_DESERT, Vector3.ZERO, true, 90.0, true],
	"cactus_small": [FLT_FAR, Vector3.ZERO, true, 20.0, false],
	"desert_scrub": [FLT_FAR, Vector3.ZERO, false, 0.0, false],
	"desert_rock": [FLT_DESERT, Vector3(1.9, 1.3, 1.5), false, 0.0, true],
	"desert_bones": [FLT_MIDDLE, Vector3.ZERO, true, 8.0, false],
	"tumbleweed": [FLT_FAR, Vector3.ZERO, true, 2.0, false],
	"cone": [FLT_NEAR, Vector3.ZERO, true, 4.0, false],
	"barrier": [FLT_MIDDLE, Vector3.ZERO, true, 20.0, false],
	"road_hole": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"power_box": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"phone_box": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"air_conditioner": [FLT_MIDDLE, Vector3.ZERO, false, 0.0, false],
	"fire_escape": [FLT_FAR, Vector3.ZERO, false, 0.0, false],
	"wall_pipe": [FLT_MIDDLE, Vector3.ZERO, false, 0.0, false],
	"poster_gig": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"poster_noodles": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"poster_wanted": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"stain": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"pasted_poster": [FLT_NEAR, Vector3.ZERO, false, 0.0, false],
	"parked_saloon": [FLT_FAR, Vector3(1.8, 1.4, 4.5), false, 0.0, true],
	"parked_hatchback": [FLT_FAR, Vector3(1.7, 1.45, 3.8), false, 0.0, true],
	"parked_sports_car": [FLT_FAR, Vector3(1.85, 1.1, 4.4), false, 0.0, true],
	"parked_van": [FLT_FAR, Vector3(1.95, 2.2, 5.2), false, 0.0, true],
	"parked_police": [FLT_FAR, Vector3(1.8, 1.4, 4.5), false, 0.0, true],
	"sign_stop_all_way": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_give_way": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_roundabout": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_left_only": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_right_only": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_left_or_right": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_no_left_turn": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_no_right_turn": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_do_not_enter": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_one_way": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_dead_end": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_no_passing": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
	"sign_road_work": [FLT_MIDDLE, Vector3.ZERO, true, 25.0, false],
}


static func has(strKind: String) -> bool:
	return DIC_KINDS.has(strKind)


static func reach(strKind: String) -> float:
	return float(DIC_KINDS[strKind][0])


static func solid(strKind: String) -> Vector3:
	return DIC_KINDS[strKind][1]


static func is_loose(strKind: String) -> bool:
	return bool(DIC_KINDS[strKind][2])


static func mass(strKind: String) -> float:
	return float(DIC_KINDS[strKind][3])


static func has_shadow(strKind: String) -> bool:
	return bool(DIC_KINDS[strKind][4])


## Its ModelOverride id, for swapping in your own model.
static func model_id(strKind: String) -> String:
	return "street/" + strKind


## The kinds you can swap for a model of your own: all but the steam and the mist, which are not solid things, and
## the marks and pasted posters, which are pictures (game/decals/).
static func own_kinds() -> Array[String]:
	var arrOut: Array[String] = DIC_KINDS.keys()
	arrOut.erase(STEAM)
	arrOut.erase(MIST)
	arrOut.erase(STAIN)
	arrOut.erase(PASTED)
	return arrOut

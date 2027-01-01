class_name Rides
extends RefCounted
## Every way to get about that the vehicles have: a number for each (Mode), its name, how the camera looks at it, and its shape and weight
## for whatever it runs into. Whoever plays (a Rider) goes by these numbers. The ones from INT_FIRST on have their rows in PlayerVehicles.

## LENT: whichever vehicle from the vehicle editor a mission lends you (Mission.strLend). Never yours to keep, so never saved.
## The numbers are in saved games and in the missions' files: put a new one at the end. Yours from the vehicle editor that are for sale
## are numbered after these (PlayerVehicles.load_own): go through them all with vehicles(), and ask name_of() for names.
enum Mode { FOOT, BICYCLE, HOVERBIKE, CAR, JETSKI, MICROLIGHT, COUPE, WEDGE, BIG_VAN, OFF_ROADER,
	LONG_BUGGY, SMALL_TRUCK, SIX_WHEEL_VAN, GIANT_CAMPER, TINY_JET_CAR, STRETCHED_VAN, SCRAMBLER, FAT_TYRE_BIKE,
	BIG_WHEEL_BIKE, SLEEK_BIKE, LIGHT_BIKE, JET_BIKE, JET_POD, LENT, HEARSE, HAULER, TANKER,
	INTERCEPTOR, DRAGSTER, SALT_RACER, ENGINE_RACER, ARMOURED_COUPE, ROVER_BUGGY }
const STR_NAMES: Array[String] = ["on foot", "bicycle", "hoverbike", "car", "jetski", "microlight", "coupe", "wedge", "big van", "4WD van",
	"long buggy", "small truck", "six wheel van", "giant camper", "tiny jet car", "stretched van", "scrambler", "fat tyre bike",
	"big wheel bike", "sleek bike", "light bike", "jet bike", "jet pod", "lent vehicle", "hearse", "hauler", "tanker",
	"interceptor", "dragster", "salt racer", "engine racer", "armoured coupe", "rover buggy"]
const ARR_VEHICLES: Array[int] = [Mode.BICYCLE, Mode.HOVERBIKE, Mode.CAR, Mode.COUPE, Mode.WEDGE, Mode.BIG_VAN, Mode.OFF_ROADER, Mode.HEARSE, Mode.JETSKI, Mode.MICROLIGHT,
	Mode.SCRAMBLER, Mode.FAT_TYRE_BIKE, Mode.BIG_WHEEL_BIKE, Mode.SLEEK_BIKE, Mode.LIGHT_BIKE, Mode.LONG_BUGGY,
	Mode.SMALL_TRUCK, Mode.SIX_WHEEL_VAN, Mode.GIANT_CAMPER, Mode.TINY_JET_CAR, Mode.STRETCHED_VAN, Mode.HAULER, Mode.TANKER, Mode.JET_BIKE, Mode.JET_POD,
	Mode.INTERCEPTOR, Mode.DRAGSTER, Mode.SALT_RACER, Mode.ENGINE_RACER, Mode.ARMOURED_COUPE, Mode.ROVER_BUGGY, Mode.LENT]
## The ones with stripes to pick (CourierKit.stripes), and which of the traffic's models each is.
const DIC_STRIPED: Dictionary[int, int] = {Mode.COUPE: TrafficModels.Kind.COUPE, Mode.WEDGE: TrafficModels.Kind.WEDGE,
	Mode.BIG_VAN: TrafficModels.Kind.CRUISER_VAN, Mode.OFF_ROADER: TrafficModels.Kind.LIFTED_VAN}
## The next arrays are for the first ten: the rest have a row in PlayerVehicles (camera_for(), weight_of() and so on have both).
## By Mode: the camera's distance, the extra distance at speed, and how high over the body's
## origin it looks, metres.
const ARR_CAM_DISTANCE: Array[float] = [3.6, 4.8, 6.0, 8.0, 6.2, 12.0, 8.0, 7.6, 9.8, 9.6]
const ARR_CAM_FAST: Array[float] = [0.6, 1.5, 4.0, 4.0, 4.0, 4.0, 4.2, 5.0, 3.6, 3.6]
const ARR_CAM_HEIGHT: Array[float] = [1.55, 1.5, 0.9, 1.7, 1.3, 2.0, 1.65, 1.5, 2.3, 2.5]
## Half the width and length that each vehicle knocks things over with, by Mode, metres.
const ARR_BUMPERS: Array[Vector2] = [Vector2.ZERO, Vector2(0.35, 0.95), Vector2(0.45, 1.2), Vector2(1.0, 2.25), Vector2(0.6, 1.6), Vector2(0.9, 1.5),
	Vector2(1.0, 2.35), Vector2(1.05, 2.3), Vector2(1.1, 2.8), Vector2(1.05, 2.55)]
## What each weighs with you on it, kg: in a hit the lighter one is thrown more.
const ARR_WEIGHTS: Array[float] = [80.0, 90.0, 300.0, 1300.0, 400.0, 350.0, 1250.0, 950.0, 2300.0, 2100.0]
## The wheels that throw water, on the ground, by Mode.
const DIC_WHEELS: Dictionary[int, Array] = {
	Mode.BICYCLE: [Vector3(0.0, 0.08, 0.7)],
	Mode.CAR: [Vector3(-0.84, 0.1, 1.65), Vector3(0.84, 0.1, 1.65)],
	Mode.COUPE: [Vector3(-0.84, 0.1, 1.65), Vector3(0.84, 0.1, 1.65)],
	Mode.WEDGE: [Vector3(-0.9, 0.1, 1.7), Vector3(0.9, 0.1, 1.7)],
	Mode.BIG_VAN: [Vector3(-0.92, 0.1, 1.95), Vector3(0.92, 0.1, 1.95)],
	Mode.OFF_ROADER: [Vector3(-0.86, 0.1, 1.8), Vector3(0.86, 0.1, 1.8)],
}


## The camera's distance, the extra at speed, and how high over the origin it looks, metres.
static func camera_for(intWhich: int) -> Vector3:
	return PlayerVehicles.camera(intWhich) if PlayerVehicles.has(intWhich) else Vector3(ARR_CAM_DISTANCE[intWhich], ARR_CAM_FAST[intWhich], ARR_CAM_HEIGHT[intWhich])


## In the car, or one of the others on four wheels.
static func is_car(intWhich: int) -> bool:
	return intWhich == Mode.CAR or DIC_STRIPED.has(intWhich) or PlayerVehicles.is_car(intWhich)


## On the hoverbike, or one of the jet bikes.
static func is_hover(intWhich: int) -> bool:
	return intWhich == Mode.HOVERBIKE or PlayerVehicles.is_hover(intWhich)


## What flies, or hovers high enough: the hoverbike, a jet bike or the microlight.
static func is_flyer(intWhich: int) -> bool:
	return intWhich == Mode.MICROLIGHT or is_hover(intWhich)


## On two wheels: the bicycle, or a motorbike.
static func is_two_wheeled(intWhich: int) -> bool:
	return intWhich == Mode.BICYCLE or PlayerVehicles.is_motorbike(intWhich)


## The vehicle kit's recipe for a vehicle, or null for the ones not made from it.
static func recipe_of(intWhich: int) -> VehicleRecipe:
	if PlayerVehicles.has(intWhich):
		return PlayerVehicles.recipe(intWhich)
	return TrafficModels.recipe(DIC_STRIPED[intWhich]) if DIC_STRIPED.has(intWhich) else null


## Every vehicle there is by number: ARR_VEHICLES, and yours from the vehicle editor that are for sale (PlayerVehicles.load_own).
static func vehicles() -> Array[int]:
	return PlayerVehicles.all()


## A vehicle's name at the start of a line: "Big van".
static func title_of(intWhich: int) -> String:
	return name_of(intWhich).left(1).to_upper() + name_of(intWhich).substr(1)


## The same in a line: "big van". Those from the vehicle editor have their own.
static func name_of(intWhich: int) -> String:
	if PlayerVehicles.is_own(intWhich):
		return PlayerVehicles.recipe(intWhich).strName
	return PlayerVehicles.resLent.strName if intWhich == Mode.LENT and PlayerVehicles.resLent != null else STR_NAMES[intWhich]


## Where a vehicle's back wheels touch the ground, in its own frame (none: it has no wheels).
static func back_wheels(intMode: int) -> Array:
	return PlayerVehicles.back_wheels(intMode) if PlayerVehicles.has(intMode) else DIC_WHEELS.get(intMode, [])


## Your outlines from above, in metres to your right and behind you, each with the heights over your
## origin it is solid between: [PackedVector2Array, from, to]. fltBall: the radius of the ball a car rolls on.
static func shapes_of(intMode: int, fltBall: float) -> Array[Array]:
	match intMode:
		Mode.FOOT:
			return [[_box(0.3, 0.3), 0.0, 1.8]]
		Mode.BICYCLE:
			return [[_box(0.45, 0.9), 0.0, 1.6]]
		Mode.HOVERBIKE:
			return [[_box(0.4, 1.1), -0.4, 0.4]]
		Mode.JETSKI:
			return []
		Mode.MICROLIGHT:
			var vc3Wing: Vector3 = MicrolightController.VC3_WING_SIZE
			return [[_box(1.0, 1.7), 0.0, 2.0], [_box(vc3Wing.x * 0.5, vc3Wing.z * 0.5),
				MicrolightController.FLT_WING_HEIGHT - vc3Wing.y * 0.5, MicrolightController.FLT_WING_HEIGHT + vc3Wing.y * 0.5]]
	if PlayerVehicles.has(intMode) and not is_car(intMode):
		var vc2Half: Vector2 = PlayerVehicles.half(intMode)
		return [[_box(vc2Half.x, vc2Half.y), -0.4, 0.4]] if is_hover(intMode) else [[_box(vc2Half.x, vc2Half.y), 0.0, 1.6]]
	# A car or van: its body, and the ball it rides on, which is wider than that.
	var fltWide: float = 1.0
	var fltLong: float = 2.1
	if DIC_STRIPED.has(intMode):
		fltLong = TrafficModels.size_of(DIC_STRIPED[intMode]).z * 0.5
	elif PlayerVehicles.has(intMode):
		fltWide = PlayerVehicles.half(intMode).x
		fltLong = PlayerVehicles.half(intMode).y
	return [[PackedVector2Array([Vector2(-fltWide, -fltLong), Vector2(fltWide, -fltLong), Vector2(fltBall, -0.6), Vector2(fltBall, 0.6), Vector2(fltWide, fltLong),
		Vector2(-fltWide, fltLong), Vector2(-fltBall, 0.6), Vector2(-fltBall, -0.6)]), 0.0, 1.5]]


static func _box(fltHalfX: float, fltHalfZ: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-fltHalfX, -fltHalfZ), Vector2(fltHalfX, -fltHalfZ), Vector2(fltHalfX, fltHalfZ), Vector2(-fltHalfX, fltHalfZ)])


## Half your width and length as the traffic's drivers see you, metres.
static func half_of(intMode: int) -> Vector2:
	if PlayerVehicles.has(intMode):
		return PlayerVehicles.half(intMode)
	if DIC_STRIPED.has(intMode):
		var vc3Size: Vector3 = TrafficModels.size_of(DIC_STRIPED[intMode])
		return Vector2(vc3Size.x * 0.5, vc3Size.z * 0.5)
	match intMode:
		Mode.CAR:
			return Vector2(1.0, 2.1)
		Mode.MICROLIGHT: # Its wing is over the cars.
			return Vector2(1.0, 1.8)
		Mode.FOOT:
			return Vector2(0.5, 0.4)
	return Vector2(0.5, 1.1)


## Half the width and length it knocks things over with, metres.
static func bumper_of(intMode: int) -> Vector2:
	return PlayerVehicles.half(intMode) if PlayerVehicles.has(intMode) else ARR_BUMPERS[intMode]


static func weight_of(intMode: int) -> float:
	return PlayerVehicles.weight(intMode) if PlayerVehicles.has(intMode) else ARR_WEIGHTS[intMode]

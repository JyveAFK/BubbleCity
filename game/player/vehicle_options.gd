class_name VehicleOptions
extends RefCounted
## The options of the vehicles: the steering keys, which era's vehicles are about, and whether crashes damage them. The game's options card
## changes them, and GameSettings saves and loads them. How hard crashes are: HitFeels.intCrashes.

const STR_VEHICLE_ERA_NAMES: Array[String] = ["Mixed", "Old", "Contemporary", "Futuristic"]
## How quickly a steering key builds up to the full turn, and what each leaves of a vehicle's own tap strength and
## build-up time (VehicleHandling, "Steering keys").
const STR_STEERING_NAMES: Array[String] = ["Gentle", "Normal", "Quick"]
const ARR_STEER_TAPS: Array[float] = [0.6, 1.0, 2.0]
const ARR_STEER_TIMES: Array[float] = [1.6, 1.0, 0.4]
## How old the traffic looks: 0 every era mixed, else a VehicleRecipe.Era + 1. It never touches the vehicles you own.
static var intVehicleEra: int = 0
## The steering keys (STR_STEERING_NAMES).
static var intSteering: int = 1
static var bolCrashDamage: bool = true


static func steer_tap() -> float:
	return ARR_STEER_TAPS[intSteering]


static func steer_time() -> float:
	return ARR_STEER_TIMES[intSteering]

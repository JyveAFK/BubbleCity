class_name VehicleHandling
extends Resource
## How a vehicle drives, as a file you edit in the Inspector (neon_vehicles/player/handling/*.tres) and save. The
## game (CityPlayer) and the vehicle test scene (neon_vehicles/player/test/vehicle_test.tscn) both read it.
##
## Each value has the same name as the one it sets on the vehicle's controller, and wins over the
## number written in that script. To make another value tunable, add it here under its name there.
## Only the steering keys' values below are not the controller's: SteerRamp uses them, before it.

## Not on any controller.
const ARR_OWN: Array[String] = ["fltSteerTap", "fltSteerBuild", "fltSteerBack"]

@export_group("Steering keys")
## How much a quick tap of a steering key turns, as a share of the full turn. ("Steering" on the options
## card makes this and the next one gentler or quicker. Pad and touch sticks go straight through.)
@export_range(0.0, 1.0, 0.01) var fltSteerTap: float = 0.2
## Seconds a key is held before it gives the full turn.
@export_range(0.0, 3.0, 0.05, "or_greater") var fltSteerBuild: float = 0.5
## Seconds to straighten up from a full turn, once it is let go.
@export_range(0.0, 1.0, 0.01, "or_greater") var fltSteerBack: float = 0.08


## Copies every value onto a vehicle. Works before it is in the scene, or while it is being driven.
func apply_to(nodVehicle: Node) -> void:
	for dicValue: Dictionary in get_property_list():
		var intUsage: int = dicValue["usage"]
		if intUsage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or intUsage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var strValue: String = dicValue["name"]
		if ARR_OWN.has(strValue):
			continue
		if strValue in nodVehicle:
			nodVehicle.set(strValue, get(strValue))
		else:
			push_error("[VehicleHandling] %s has no value called %s" % [nodVehicle.name, strValue])

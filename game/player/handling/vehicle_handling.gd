class_name VehicleHandling
extends Resource
## How a vehicle drives, as a file you edit in the Inspector (game/player/handling/*.tres) and save. The
## game (CityPlayer) and the vehicle test scene (game/player/test/vehicle_test.tscn) both read it.
##
## Each value has the same name as the one it sets on the vehicle's controller, and wins over the
## number written in that script. To make another value tunable, add it here under its name there.


## Copies every value onto a vehicle. Works before it is in the scene, or while it is being driven.
func apply_to(nodVehicle: Node) -> void:
	for dicValue: Dictionary in get_property_list():
		var intUsage: int = dicValue["usage"]
		if intUsage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or intUsage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var strValue: String = dicValue["name"]
		if strValue in nodVehicle:
			nodVehicle.set(strValue, get(strValue))
		else:
			push_error("[VehicleHandling] %s has no value called %s" % [nodVehicle.name, strValue])

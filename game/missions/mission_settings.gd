class_name MissionSettings
extends Resource
## Every mission that earns a vehicle, and how often they come. The values in use are in game/missions/mission_settings.tres: open it
## in the inspector to change them.

const STR_PATH: String = "res://game/missions/mission_settings.tres"

@export var arrMissions: Array[VehicleMission] = []
## With a mission you could have, a shift with no news for it gets some this often.
@export_range(0.0, 1.0, 0.05) var fltNewsChance: float = 0.6
## That news starts between these minutes of play into the shift.
@export var vc2NewsMinutes: Vector2 = Vector2(2.0, 6.0)
## Minutes of play to pick up the pizzas once you have said yes.
@export_range(1.0, 15.0, 0.5) var fltLoadMinutes: float = 5.0


static func load_shared() -> MissionSettings:
	var resOut: MissionSettings = load(STR_PATH) as MissionSettings
	return resOut if resOut != null else MissionSettings.new()


## The mission that earns a vehicle, or null.
func for_vehicle(intVehicle: int) -> VehicleMission:
	for resMission: VehicleMission in arrMissions:
		if resMission.intVehicle == intVehicle:
			return resMission
	return null

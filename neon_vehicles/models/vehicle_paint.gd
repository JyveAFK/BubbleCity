class_name VehiclePaint
extends Resource
## The paint of your own models of the vehicles you ride or drive, where they are on the shared texture sheet (neon_shared/docs/OWN_MODELS.md,
## "Paint on your vehicles"). The values are in neon_vehicles/models/vehicle_paint.tres: open it in the inspector.

const STR_PATH: String = "res://neon_vehicles/models/vehicle_paint.tres"

## The paint of the ones you ride or drive yourself. Those not here have the sheet's own colours, until you repaint them in a faction's.
@export var dicVehicles: Dictionary[Rides.Mode, Color] = {}


static func load_shared() -> VehiclePaint:
	var resOut: VehiclePaint = load(STR_PATH) as VehiclePaint
	return resOut if resOut != null else VehiclePaint.new()

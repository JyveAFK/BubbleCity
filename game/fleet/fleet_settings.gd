class_name FleetSettings
extends Resource
## Which vehicles this game has in the city's traffic. The values in use are in game/fleet/fleet_settings.tres: open it in the inspector.
## How much traffic there is, and how it drives, is the city's: bubble_city/traffic/traffic_settings.tres.

const STR_PATH: String = "res://game/fleet/fleet_settings.tres"

## What each of the night's bands drives. A band that isn't here drives anything.
@export var arrBands: Array[BandCars] = []
## More kinds of ordinary car and van, made from the vehicle kit (VehicleRecipe). The ones you make in the vehicle editor
## don't need to be here: tick "In the city's traffic" there.
@export var arrMoreVehicles: Array[VehicleRecipe] = []
## Used when the Models dock (OwnModels) has none of yours, by TrafficModels.Kind: facing -Z with the
## origin on the ground, keeping their own materials. Left empty: the placeholder.
@export var arrMeshes: Array[Mesh] = []


static func load_shared() -> FleetSettings:
	var resOut: FleetSettings = load(STR_PATH) as FleetSettings
	return resOut if resOut != null else FleetSettings.new()


## What a band drives, or nothing.
func of_band(strBand: String) -> Array[TrafficModels.Kind]:
	for resBand: BandCars in arrBands:
		if resBand != null and resBand.strBand == strBand:
			return resBand.arrKinds
	return []

class_name PizzaTraffic
extends TrafficFleet
## The cars of this game's traffic: every kind in TrafficModels, those of the "Road vehicles" option (VehicleOptions.intVehicleEra) only, and who drives
## what (FleetSettings). Of the striped ones, the stripes follow who lives where.

## What the city treats in a way of its own. In the order of TrafficFleet.Role.
const DIC_ROLES: Dictionary[int, TrafficFleet.Role] = {
	TrafficModels.Kind.SPORTS: Role.SPORTS,
	TrafficModels.Kind.TRUCK: Role.TRUCK,
	TrafficModels.Kind.POLICE: Role.POLICE,
	TrafficModels.Kind.BUS: Role.BUS,
	TrafficModels.Kind.LORRY: Role.LORRY,
	TrafficModels.Kind.TRAILER: Role.TRAILER,
}
## Out on the roads whatever the "Road vehicles" option says.
const ARR_ALWAYS: Array[int] = [TrafficModels.Kind.POLICE, TrafficModels.Kind.BUS, TrafficModels.Kind.LORRY, TrafficModels.Kind.TRAILER]
## What the city's parked cars are (StreetKinds.ARR_PARKED).
const DIC_PARKED: Dictionary[String, int] = {
	"parked_saloon": TrafficModels.Kind.SALOON,
	"parked_hatchback": TrafficModels.Kind.HATCHBACK,
	"parked_sports_car": TrafficModels.Kind.SPORTS,
	"parked_van": TrafficModels.Kind.VAN,
	"parked_police": TrafficModels.Kind.POLICE,
}
## Of the striped cars in the traffic: this share has the stripes of whoever lives there, this one the classic
## ones, and this one none. The rest are from another faction, passing through.
const FLT_LOCAL: float = 0.5
const FLT_CLASSIC: float = 0.2
const FLT_PLAIN: float = 0.12

var resSettings: FleetSettings = FleetSettings.load_shared()


func _init() -> void:
	TrafficModels.arrMore = resSettings.arrMoreVehicles
	fltHitch = TrafficModels.FLT_HITCH
	fltPin = TrafficModels.FLT_PIN
	fltTrailerWheels = TrafficModels.FLT_TRAILER_WHEELS


func count() -> int:
	return TrafficModels.count()


func name_of(intKind: int) -> String:
	return TrafficModels.name_of(intKind)


func role_of(intKind: int) -> Role:
	return DIC_ROLES.get(intKind, Role.CAR)


func kind_of(enmRole: Role) -> int:
	var varKind: Variant = DIC_ROLES.find_key(enmRole)
	return int(varKind) if varKind != null else -1


func size_of(intKind: int) -> Vector3:
	return TrafficModels.size_of(intKind)


func weight_of(intKind: int) -> float:
	return TrafficModels.weight_of(intKind)


func wheel_of(intKind: int) -> float:
	return VehicleKit.largest_wheel(TrafficModels.recipe(intKind)) if has_stripes(intKind) else 0.0


func has_stripes(intKind: int) -> bool:
	return TrafficModels.has_recipe(intKind)


## Its recipe's own stripes, or whatever is worn there.
func stripes_of(intKind: int, fltX: float, fltZ: float) -> int:
	var intOwn: int = TrafficModels.recipe(intKind).intStripes
	return intOwn if intOwn != VehicleRecipe.INT_ANY_STRIPES else pick_stripes(fltX, fltZ)


## What a car seen at world x, z might have.
static func pick_stripes(fltX: float, fltZ: float) -> int:
	var fltRoll: float = randf()
	if fltRoll < FLT_LOCAL:
		return CarStripes.of_faction(CityFactions.of_people(CityGen.people_at(fltX, fltZ)))
	if fltRoll < FLT_LOCAL + FLT_CLASSIC:
		return CarStripes.Kind.CLASSIC
	if fltRoll < FLT_LOCAL + FLT_CLASSIC + FLT_PLAIN:
		return CarStripes.Kind.NONE
	return CarStripes.of_faction(randi() % CityFactions.STR_NAMES.size())


func is_for_highways(intKind: int) -> bool:
	return TrafficModels.where_of(intKind) == VehicleRecipe.Where.HIGHWAYS


func is_wanted(intKind: int) -> bool:
	return TrafficModels.is_wanted(intKind) or intKind in ARR_ALWAYS


func pick_common(bolWilds: bool) -> int:
	return TrafficModels.pick_common(bolWilds)


func pick_highway_truck() -> int:
	return TrafficModels.pick_highway_truck()


## From the era the option asks for. With bolAlways the band's first kind, if that era has none.
func pick_for(strBand: String, bolAlways: bool) -> int:
	var arrKinds: Array[TrafficModels.Kind] = resSettings.of_band(strBand)
	var intPicked: int = TrafficModels.pick_of(arrKinds)
	return arrKinds[0] if intPicked < 0 and bolAlways and not arrKinds.is_empty() else intPicked


## The futuristic ones are too wide for the streets.
func has_street_lorries() -> bool:
	return VehicleOptions.intVehicleEra != VehicleRecipe.Era.FUTURISTIC + 1


func mesh(intKind: int, matCar: Material, matPool: Material, bolLeft: bool) -> Mesh:
	var arrSlots: Array[Mesh] = resSettings.arrMeshes
	return OwnModels.traffic(intKind, matCar, matPool, arrSlots[intKind] if intKind < arrSlots.size() else null, bolLeft)


## Parked ones without a model of their own look like your car of that kind in the traffic.
func parked_model(strKind: String) -> Mesh:
	return OwnMeshes.mesh(OwnModels.traffic_id(DIC_PARKED[strKind]), null, true)


func parked_shape(strKind: String) -> ArrayMesh:
	return TrafficModels.make(DIC_PARKED[strKind])

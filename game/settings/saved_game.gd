class_name SavedGame
extends RefCounted
## The one saved game: written at the pizza place between two shifts (BreakScreen), and carried on
## from with the title's Continue. It holds the city's choices, which night and shift come next,
## where the pizza place is, your credits, the orders you still carry, how you stand with the factions,
## your vehicles' damage and fuel, and what you own and have fitted (CourierKit). The city itself comes from its seed.

const STR_PATH: String = "user://night.cfg"
const INT_VERSION: int = 1

## Set by the title's Continue: the world starts from the saved game instead of a new night.
static var bolContinue: bool = false


static func exists() -> bool:
	return _read() != null


## Saves the city as it is set up now, with the shift to start with next.
static func save(intNight: int, intShift: int, intNightSeed: int, fltHomeX: float, fltHomeZ: float, intCredits: int, arrOrders: Array,
		arrStanding: Array, dicWear: Dictionary, dicKit: Dictionary) -> bool:
	var objConfig: ConfigFile = ConfigFile.new()
	objConfig.set_value("meta", "version", INT_VERSION)
	objConfig.set_value("city", "seed", GameSettings.intCitySeed)
	objConfig.set_value("city", "weather", GameSettings.intWeather)
	objConfig.set_value("city", "region_preset", GameSettings.intRegionPreset)
	objConfig.set_value("city", "route_kind", GameSettings.intRouteKind)
	objConfig.set_value("city", "subway", GameSettings.bolSubway)
	objConfig.set_value("city", "sewers", GameSettings.bolSewers)
	objConfig.set_value("night", "night", intNight)
	objConfig.set_value("night", "shift", intShift)
	objConfig.set_value("night", "seed", intNightSeed)
	objConfig.set_value("home", "x", fltHomeX)
	objConfig.set_value("home", "z", fltHomeZ)
	objConfig.set_value("courier", "credits", intCredits)
	objConfig.set_value("courier", "orders", arrOrders)
	objConfig.set_value("courier", "standing", arrStanding)
	objConfig.set_value("courier", "wear", dicWear)
	objConfig.set_value("courier", "kit", dicKit)
	var intError: Error = objConfig.save(STR_PATH)
	if intError != OK:
		push_warning("[SavedGame] Could not save to %s: %s" % [STR_PATH, error_string(intError)])
	return intError == OK


## Sets the city up as it was saved (GameSettings), for the world to load. False if there is none.
static func apply() -> bool:
	var objConfig: ConfigFile = _read()
	if objConfig == null:
		return false
	GameSettings.intCitySeed = clampi(int(objConfig.get_value("city", "seed", 1)), 0, GameSettings.INT_MAX_SEED)
	GameSettings.intWeather = clampi(int(objConfig.get_value("city", "weather", 0)), 0, CityWeather.STR_CHOICE_NAMES.size() - 1)
	GameSettings.intRegionPreset = clampi(int(objConfig.get_value("city", "region_preset", 0)), 0, CityRegionPreset.STR_PRESET_NAMES.size() - 1)
	GameSettings.intRouteKind = clampi(int(objConfig.get_value("city", "route_kind", 0)), 0, CitySettings.RouteKind.WALL)
	GameSettings.bolSubway = bool(objConfig.get_value("city", "subway", false))
	GameSettings.bolSewers = bool(objConfig.get_value("city", "sewers", false))
	GameSettings.intTimeOfNight = CityNight.TimeOfNight.FULL_NIGHT
	return true


## The night, shift and night's seed to start with, the pizza place, and what you had: {night, shift, seed, x, z,
## credits, orders, standing, wear, kit} (orders: DeliveryOrder.to_save; standing: CityFactions.arrStanding; wear: VehicleWear.to_save;
## kit: CourierKit.to_save).
static func night() -> Dictionary:
	var objConfig: ConfigFile = _read()
	if objConfig == null:
		return {}
	return {"night": int(objConfig.get_value("night", "night", 0)), "shift": int(objConfig.get_value("night", "shift", 0)),
		"seed": int(objConfig.get_value("night", "seed", 0)), "x": float(objConfig.get_value("home", "x", 0.0)), "z": float(objConfig.get_value("home", "z", 0.0)),
		"credits": int(objConfig.get_value("courier", "credits", 0)), "orders": objConfig.get_value("courier", "orders", []),
		"standing": objConfig.get_value("courier", "standing", []), "wear": objConfig.get_value("courier", "wear", {}),
		"kit": objConfig.get_value("courier", "kit", {})}


## For the title: "Night 2, shift 3 of 3 (3:00 am), seed 1".
static func text(resNight: NightSettings) -> String:
	var dicNight: Dictionary = night()
	if dicNight.is_empty():
		return ""
	var intShift: int = clampi(int(dicNight["shift"]), 0, resNight.intShifts - 1)
	return "Night %d, shift %d of %d (%s), seed %d" % [int(dicNight["night"]) + 1, intShift + 1, resNight.intShifts,
		NightSettings.watch_text(resNight.hour_at(float(intShift) / float(resNight.intShifts))), int(_read().get_value("city", "seed", 1))]


static func _read() -> ConfigFile:
	var objConfig: ConfigFile = ConfigFile.new()
	if objConfig.load(STR_PATH) != OK or int(objConfig.get_value("meta", "version", 0)) != INT_VERSION:
		return null
	return objConfig

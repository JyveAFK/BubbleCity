class_name TrinketSettings
extends Resource
## The trinkets there are (Trinket) and how many you can wear. The missions that bring them are in game/missions/list/. The values in use are
## in game/trinkets/trinket_settings.tres: open it in the inspector to change them.

const STR_PATH: String = "res://game/trinkets/trinket_settings.tres"

@export var arrTrinkets: Array[Trinket] = []
## How many you can wear at once.
@export_range(1, 6) var intWorn: int = 2
## Seconds in hard rain before a suit is ruined, and how hard that is (0 to 1, CityWeather.rain).
@export var fltSoaked: float = 60.0
@export_range(0.0, 1.0, 0.05) var fltHardRain: float = 0.5


static func load_shared() -> TrinketSettings:
	var resOut: TrinketSettings = load(STR_PATH) as TrinketSettings
	return resOut if resOut != null else TrinketSettings.new()


## The trinket with this id; "suit:2" is the suit. Null if there is none.
func by_id(strId: String) -> Trinket:
	for resTrinket: Trinket in arrTrinkets:
		if resTrinket.strId == strId.get_slice(":", 0):
			return resTrinket
	return null


## Every id there is to get, one for each faction where there is one from each.
func all_ids() -> Array[String]:
	var arrOut: Array[String] = []
	for resTrinket: Trinket in arrTrinkets:
		if not resTrinket.bolOneEach:
			arrOut.append(resTrinket.strId)
			continue
		for intFaction: int in range(CityFactions.STR_NAMES.size()):
			arrOut.append("%s:%d" % [resTrinket.strId, intFaction])
	return arrOut

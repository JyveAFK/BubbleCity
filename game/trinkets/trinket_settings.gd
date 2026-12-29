class_name TrinketSettings
extends Resource
## The trinkets there are (Trinket), how many you can wear, and the odd requests that bring them. The values in use are
## in game/trinkets/trinket_settings.tres: open it in the inspector to change them.

const STR_PATH: String = "res://game/trinkets/trinket_settings.tres"

@export var arrTrinkets: Array[Trinket] = []
## How many you can wear at once.
@export_range(1, 6) var intWorn: int = 2
## Seconds in hard rain before a suit is ruined, and how hard that is (0 to 1, CityWeather.rain).
@export var fltSoaked: float = 60.0
@export_range(0.0, 1.0, 0.05) var fltHardRain: float = 0.5

@export_group("Odd requests")
## Minutes of play from the start of a shift, and from the last one, until the next request, at least and at most.
@export var vc2FirstMinutes: Vector2 = Vector2(2.5, 5.0)
@export var vc2NextMinutes: Vector2 = Vector2(5.0, 8.0)
## It is taken back if you don't answer in this many minutes.
@export var fltAnswerMinutes: float = 2.5
## How far off whoever asks may be, and from there to where it goes, metres in a straight line, at least and at most.
@export var vc2FromFar: Vector2 = Vector2(80.0, 550.0)
@export var vc2ToFar: Vector2 = Vector2(250.0, 750.0)
## The time for each leg, as times what an ordinary order that far would get.
@export_range(0.2, 3.0, 0.05) var fltTime: float = 0.9
## The parcel has to be at least this whole when it gets there, percent. Crashes harm it as they do pizzas.
@export_range(0.0, 100.0, 1.0) var fltWhole: float = 60.0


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

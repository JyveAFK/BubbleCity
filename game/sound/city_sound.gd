class_name CitySound
extends Node
## The city's background sound: the rain, the hum of the city, and what each kind of area sounds like,
## as loops ("beds") that fade into each other as the camera moves. What is heard follows the camera, on
## foot or flying: streets fade out with height and the wind comes in; under a bridge the rain is
## muffled; in the drains and the subway only their own sounds are left. Only beds that can be heard play.
## The sounds and their loudness are in SoundSettings; CitySoundSpots plays what is close up.
##
## Everything goes through the "City" bus into "Effects" (the options card's slider), the rain through a
## "Rain" bus of its own, which has the filter that muffles it.

## Beds that are not a kind of area.
const STR_BEDS: Array[String] = ["rain_light", "rain_heavy", "city_hum", "wind", "sea", "country", "birds", "drains", "subway",
	"corporate", "eixample", "gothic", "fringe", "open", "waterfront", "industrial"]
## A district's bed, by CityDistrictStyle.Style.
const STR_STYLE_BEDS: Array[String] = ["corporate", "eixample", "gothic", "fringe", "open", "waterfront", "industrial",
	"open", "waterfront"]
const STR_BUS: String = "City"
const STR_RAIN_BUS: String = "Rain"
## Seconds between looks at where the camera is, and at each of the INT_POINTS spots round it (one at a
## time, so no frame pays for them all).
const FLT_WAIT: float = 0.2
const FLT_POINT_WAIT: float = 0.025
const INT_POINTS: int = 9
## Under the ground by this much, metres: in the drains, and in the subway below them.
const FLT_UNDER: float = 2.5
const FLT_SUBWAY: float = 14.0
## Beds quieter than this share of their loudness stop.
const FLT_SILENT: float = 0.002
## Muffled no more than this, Hz: as good as no filter.
const FLT_OPEN_HZ: float = 20000.0
## The project setting's number for unpacking sounds whole, which is Godot's choice in a browser.
const INT_SAMPLES: int = 1

var resSettings: SoundSettings
var nodCamera: Camera3D
var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodWeather: CityWeather
## How much of the high winds in the news is heard down here, 0 to 1 (NewsWind).
var fltNewsWind: float = 0.0
## The same for a dust storm (NewsDust).
var fltDustWind: float = 0.0
var nodRain: CityRain
var nodClock: NightClock
## By bed: its player, how loud it is now and how loud it should be (0 to 1).
var dicPlayers: Dictionary[String, AudioStreamPlayer] = {}
var dicNow: Dictionary[String, float] = {}
var dicWant: Dictionary[String, float] = {}
## The camera's height over the ground, metres, and whether it is below it.
var fltHeight: float = 0.0
var bolUnder: bool = false
## How much of what is round the camera is city, 0 to 1.
var fltCity: float = 0.0
var fltCovered: float = 0.0
var fltWantCovered: float = 0.0
var fltWait: float = 0.0
## The bed of each spot round the camera, as last looked at ("": not known, its district is not built yet).
var arrPoints: Array[String] = []
var intPoint: int = 0
var fltPointWait: float = 0.0
var fxMuffle: AudioEffectLowPassFilter
## The sounds prepare_next() still has to unpack, and whether it has listed them.
var arrPrepare: Array[AudioStream] = []
var bolPrepared: bool = false


func setup(resNewSettings: SoundSettings, nodNewCamera: Camera3D, nodNewOrigin: CityOrigin, nodNewStreamer: CityStreamer,
		nodNewWeather: CityWeather, nodNewRain: CityRain, nodNewClock: NightClock) -> void:
	resSettings = resNewSettings
	nodCamera = nodNewCamera
	nodOrigin = nodNewOrigin
	nodStreamer = nodNewStreamer
	nodWeather = nodNewWeather
	nodRain = nodNewRain
	nodClock = nodNewClock
	_make_bus(STR_BUS, "Effects")
	_make_bus(STR_RAIN_BUS, STR_BUS)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(STR_BUS), resSettings.fltCityDb)
	var intBus: int = AudioServer.get_bus_index(STR_RAIN_BUS)
	if AudioServer.get_bus_effect_count(intBus) == 0:
		AudioServer.add_bus_effect(intBus, AudioEffectLowPassFilter.new())
	fxMuffle = AudioServer.get_bus_effect(intBus, 0) as AudioEffectLowPassFilter
	fxMuffle.cutoff_hz = FLT_OPEN_HZ
	AudioServer.set_bus_volume_db(intBus, 0.0)
	for strBed: String in STR_BEDS:
		dicNow[strBed] = 0.0
		dicWant[strBed] = 0.0
		var sndBed: AudioStream = resSettings.dicBeds.get(strBed)
		if sndBed == null:
			continue
		var nodPlayer: AudioStreamPlayer = AudioStreamPlayer.new()
		nodPlayer.name = strBed.to_pascal_case()
		nodPlayer.stream = SoundSettings.loop(sndBed)
		# Also in a browser, where the default would unpack each bed whole (some 12 MB) as it first plays,
		# and leave out the filter that muffles the rain.
		nodPlayer.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		nodPlayer.bus = STR_RAIN_BUS if strBed.begins_with("rain") else STR_BUS
		add_child(nodPlayer)
		dicPlayers[strBed] = nodPlayer


## In a browser a sound is unpacked whole the first time it plays, which holds everything up (some 100 ms
## for a bed). Beds are streamed there instead (setup()); this unpacks the close-up sounds, which are
## short, behind the loading cover: call it once a frame until it returns true.
func prepare_next() -> bool:
	if int(ProjectSettings.get_setting_with_override("audio/general/default_playback_type")) != INT_SAMPLES:
		return true
	if not bolPrepared:
		bolPrepared = true
		arrPrepare.append_array(resSettings.dicLoops.values())
		arrPrepare.append_array(resSettings.arrShop)
		arrPrepare.append_array(resSettings.arrSirens)
	while not arrPrepare.is_empty():
		var sndNext: AudioStream = arrPrepare.pop_front()
		if sndNext != null and sndNext.can_be_sampled() and not AudioServer.is_stream_registered_as_sample(sndNext):
			AudioServer.register_stream_as_sample(sndNext)
			break
	return arrPrepare.is_empty()


func _process(fltDelta: float) -> void:
	# Nothing behind the loading cover.
	if nodCamera == null or not nodClock.bolRunning:
		return
	fltPointWait -= fltDelta
	if fltPointWait <= 0.0:
		fltPointWait = FLT_POINT_WAIT
		_look_at_point()
	fltWait -= fltDelta
	if fltWait <= 0.0:
		fltWait = FLT_WAIT
		_listen()
	var fltEase: float = 1.0 - exp(-fltDelta * 3.0 / maxf(resSettings.fltBlendSeconds, 0.05))
	for strBed: String in dicPlayers:
		var fltNow: float = lerpf(dicNow[strBed], dicWant[strBed], fltEase)
		if fltNow < FLT_SILENT and dicWant[strBed] < FLT_SILENT:
			fltNow = 0.0
		dicNow[strBed] = fltNow
		var nodPlayer: AudioStreamPlayer = dicPlayers[strBed]
		if fltNow > 0.0:
			nodPlayer.volume_db = float(resSettings.dicBedDb.get(strBed, 0.0)) + linear_to_db(fltNow)
			if not nodPlayer.playing:
				# From anywhere in the loop, so a place does not always start the same.
				nodPlayer.play(randf() * nodPlayer.stream.get_length())
		elif nodPlayer.playing:
			nodPlayer.stop()
	fltCovered = move_toward(fltCovered, fltWantCovered, fltDelta * 2.5)
	fxMuffle.cutoff_hz = FLT_OPEN_HZ * pow(resSettings.fltCoverHz / FLT_OPEN_HZ, fltCovered)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(STR_RAIN_BUS), resSettings.fltCoverDb * fltCovered)


## Works out how loud each bed should be from where the camera is.
func _listen() -> void:
	var vc3At: Vector3 = nodCamera.global_position
	var fltX: float = nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodOrigin.world_z(vc3At.z)
	fltHeight = vc3At.y - CityGen.ground_height(fltX, fltZ)
	bolUnder = fltHeight < -FLT_UNDER
	for strBed: String in STR_BEDS:
		dicWant[strBed] = 0.0
	if bolUnder:
		dicWant["subway"] = smoothstep(FLT_SUBWAY - 4.0, FLT_SUBWAY + 4.0, -fltHeight)
		dicWant["drains"] = 1.0 - dicWant["subway"]
		fltWantCovered = 1.0
		return
	var fltStreet: float = 1.0 - smoothstep(30.0, 260.0, fltHeight)
	var fltHigh: float = smoothstep(80.0, 500.0, fltHeight)
	var fltDawn: float = _daylight()
	var dicShares: Dictionary[String, float] = _surroundings()
	fltCity = 0.0
	for strBed: String in dicShares:
		if STR_STYLE_BEDS.has(strBed):
			fltCity += dicShares[strBed]
		# Two half shares sound as loud as one whole.
		dicWant[strBed] = sqrt(dicShares[strBed]) * fltStreet
	dicWant["city_hum"] = sqrt(fltCity) * (1.0 - smoothstep(300.0, 1800.0, fltHeight))
	dicWant["wind"] = maxf(maxf(dicWant["wind"], fltHigh), maxf(fltNewsWind, fltDustWind))
	# Crickets stop as it gets light, and few sing in the rain.
	var fltRain: float = nodWeather.rain()
	dicWant["country"] *= (1.0 - 0.85 * fltDawn) * (1.0 - 0.7 * fltRain)
	dicWant["birds"] = fltDawn * fltStreet * (1.0 - 0.8 * fltRain) * (1.0 - dicShares.get("sea", 0.0))
	var fltHeard: float = lerpf(1.0, 0.4, fltHigh)
	dicWant["rain_light"] = smoothstep(0.0, 0.25, fltRain) * (1.0 - 0.8 * smoothstep(0.4, 0.95, fltRain)) * fltHeard
	dicWant["rain_heavy"] = smoothstep(0.35, 1.0, fltRain) * fltHeard
	fltWantCovered = nodRain.covered(vc3At) if fltRain > 0.002 else 0.0


## Looks at the next spot round the camera: its middle, then a ring near and far by turns.
func _look_at_point() -> void:
	if arrPoints.is_empty():
		arrPoints.resize(INT_POINTS)
	intPoint = (intPoint + 1) % INT_POINTS
	if bolUnder:
		return
	var vc3At: Vector3 = nodCamera.global_position
	var vc2Off: Vector2 = Vector2.ZERO
	if intPoint > 0:
		var fltRadius: float = resSettings.fltListenRadius + maxf(fltHeight, 0.0) * 0.5
		vc2Off = Vector2.from_angle(float(intPoint) * TAU / float(INT_POINTS - 1)) * fltRadius * (1.0 if intPoint % 2 == 0 else 0.5)
	arrPoints[intPoint] = _bed_at(nodOrigin.world_x(vc3At.x + vc2Off.x), nodOrigin.world_z(vc3At.z + vc2Off.y))


## What is round the camera: how much of it (adding up to 1) belongs to each bed. Empty where nothing
## is built yet.
func _surroundings() -> Dictionary[String, float]:
	var dicOut: Dictionary[String, float] = {}
	var intKnown: int = INT_POINTS - arrPoints.count("")
	for strBed: String in arrPoints:
		if strBed != "":
			dicOut[strBed] = dicOut.get(strBed, 0.0) + 1.0 / float(intKnown)
	return dicOut


func _bed_at(fltX: float, fltZ: float) -> String:
	if not is_nan(CityGen.water_height(fltX, fltZ)):
		return "sea"
	var nodChunk: CityChunk = nodStreamer.dicChunks.get(nodStreamer.objLayout.cell_at(fltX, fltZ))
	if nodChunk != null and nodChunk.objData.bolBuilt:
		return STR_STYLE_BEDS[nodChunk.objData.intStyle]
	if nodChunk == null and CityGen.terrain_at(fltX, fltZ) == CityTerrainType.Type.CITY:
		return ""
	match CityGen.terrain_at(fltX, fltZ):
		CityTerrainType.Type.DESERT, CityTerrainType.Type.FOOTHILLS, CityTerrainType.Type.MOUNTAINS:
			return "wind"
	return "country"


## How far the birds have woken: 0 in the night, 1 at sunrise and by day.
func _daylight() -> float:
	if nodClock.ends():
		return smoothstep(0.3, 0.95, nodClock.dawn())
	match nodClock.intTime:
		CityNight.TimeOfNight.MIDDAY:
			return 1.0
		CityNight.TimeOfNight.BEFORE_DAWN:
			return 0.3
	return 0.0


static func _make_bus(strName: String, strInto: String) -> void:
	if AudioServer.get_bus_index(strName) >= 0:
		return
	AudioServer.add_bus()
	var intIndex: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(intIndex, strName)
	AudioServer.set_bus_send(intIndex, strInto)

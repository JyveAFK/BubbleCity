class_name CityWorld
extends Node3D
## The city as a place to be in (M1): the endless city streamed round a free-fly camera, with a floating origin so it holds together however far
## out you fly, and its night, weather, sound, trains, street things, traffic and sky traffic. It knows no game and no vehicles: a game's world
## extends this one and adds its own in the functions under "what a game adds" (the pizza game's is PizzaWorld). By itself it is a city to
## fly round: bubble_city/city_demo.tscn (CityVisit).
##
## As it enters the tree it copies the city settings and sets the master seed (and region
## preset, if one was picked) from the title screen. The Sun and WorldEnvironment are nodes in
## the scene, so they can be edited there; the time of night (or the machine's clock)
## only sets their colours and angle (CityNight.apply_time), unless bolTimeSetsLook is off.
## NightClock runs the night; its night_over signal says the sun is up.
##
## Keys (CityControls): B shows district borders and cell ids, T
## teleports to coordinates, 1 / 2 / 3 jump 10 / 100 / 1000 km ahead, F3 shows or hides the overlay
## (hidden when the world starts; its list of keys is part of it).
## The loading cover waits for the first ring of cells round the camera and the trees (CityLoading).

## The city's settings. Left empty: res://bubble_city/city/city_settings.tres. The world works on a
## copy, with the seed from the title screen.
@export var resCitySettings: CitySettings
## How long the night lasts. Left empty: res://bubble_city/world/night_settings.tres.
@export var resNight: NightSettings
## What the weather does. Left empty: res://bubble_city/world/weather_settings.tres.
@export var resWeather: WeatherSettings
## The traffic. Left empty: res://bubble_city/traffic/traffic_settings.tres.
@export var resTraffic: TrafficSettings
## The everyday traffic in the air. Left empty: res://bubble_city/air/air_settings.tres.
@export var resAir: AirSettings
## The blimps and the flying cranes; null: bubble_city/air/blimps/blimp_settings.tres.
@export var resBlimps: BlimpSettings
## The city's sounds. Left empty: res://bubble_city/sound/sound_settings.tres.
@export var resSound: SoundSettings
## What stands on the streets and walls. Left empty: res://bubble_city/world/street/street_settings.tres.
@export var resStreet: StreetSettings
## The scene's sun (or moon) and its WorldEnvironment.
@export var nodSun: DirectionalLight3D
@export var nodEnvironment: WorldEnvironment
## Off: the time of night leaves the Sun and environment exactly as edited in the scene.
@export var bolTimeSetsLook: bool = true
## Where the camera starts, and the point it looks at.
@export var vc3StartPosition: Vector3 = LandSurvey.VC3_START
@export var vc3StartLookAt: Vector3 = Vector3(0.0, 0.0, 0.0)
@export_group("Debug")
## Tools for trying things out. The teleport card: a list of things to find the nearest of.
@export var bolDebugTools: bool = false

var nodCamera: FlyCamera
var nodCover: LoadingCover
var nodTeleport: TeleportPopup
var nodHud: Label
var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodTrains: CityTrains
## Whoever is out in the city (_make_rider): nobody, with no game.
var nodRider: Rider
## The night: when it ends, and its signals for a game (night_over).
var nodNightClock: NightClock
## How hard it rains and how wet the roads are (CityWeather.rain(), wet()).
var nodWeather: CityWeather
var nodRain: CityRain
## The background sound, and the sounds close up.
var nodSound: CitySound
var nodSoundSpots: CitySoundSpots
## The bins, benches, signs, parked cars and so on, near the camera.
var nodStreetThings: StreetThings
## The other cars on the road, and the traffic lights' clock.
var nodTraffic: CityTraffic
## The taxis and other flying craft over the city, or null with none to fly (SkyFleet); so too the next two.
var nodAir: AirTraffic
## The planes and cargo ships.
var nodAirports: AirportTraffic
## Cargo blimps, massive ones, and flying cranes.
var nodBlimps: Blimps
## The neighbourhood in the sky, with its shuttle and its visitors.
var nodTown: SkyTown
## The car ferry to an island, where this city has one.
var nodFerries: FerryBoats
## The boats in the background.
var nodBoats: SeaBoats
var objLayout: CityLayout
var resEnv: Environment
var bolHud: bool = false
var bolBorders: bool = false
## The district under the camera, and what the HUD shows for it.
var vc2iHudCell: Vector2i = Vector2i(2147483647, 0)
var dicHudCell: Dictionary = {}
var fltHudWait: float = 0.0
## Seconds until the look is next brought up to date with the night.
var fltLookWait: float = 0.0
## The fog's colour by the time of night, before a dust storm's.
var colTimeFog: Color = Color.BLACK
## The haze of the time of night, before the rain's.
var fltTimeHaze: float = 1.0
## The game minute the clocks on the buildings show.
var intClockMinute: int = -1
## The road reflections shown now (CityOptions.intReflections; -1 before the first).
var intShownReflections: int = -1
## The building textures picked (CityOptions.intSheet; -1 before the first).
var intShownSheet: int = -1
## The light picture, for web and phones (QualitySettings): settled as the world loads.
## enmFullMsaa: what is put back on leaving.
var bolLight: bool = false
var enmFullMsaa: Viewport.MSAA = Viewport.MSAA_DISABLED
var fltLampWait: float = 0.0
## A lamp that comes on when the camera is below the ground.
var nodHeadlamp: OmniLight3D


func _enter_tree() -> void:
	# Physics interpolation only for what the player moves: everything else here is moved frame
	# by frame, or jumps with the floating origin.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().physics_interpolation = true
	CityWebLooks.add()
	if WebLooks.is_on():
		WebLooks.skip_unused()
		add_child(WebLooks.new())
	StartUp.run()
	bolLight = ViewOptions.is_light()
	resCitySettings = LandSurvey.settings_now(resCitySettings)
	CityChunk.fltRangeShare = ViewOptions.light().fltDetailRange if bolLight else 1.0


## The nodes below have left before this, waiting for their worker tasks, so nothing still reads the
## layout. Unless a new world has put its own there already, it is let go here.
func _exit_tree() -> void:
	get_tree().physics_interpolation = false
	if CityClutter.resSettings == resStreet:
		CityClutter.resSettings = null
	if objLayout != null:
		objLayout.objAirports.finish()
		LandSurvey.save(objLayout.objAirports)
		if CityGen.objLayout == objLayout:
			CityGen.objLayout = null
			CityGen.objTerrain = null
	if bolLight:
		get_window().size_changed.disconnect(_fit_view)
		get_window().msaa_3d = enmFullMsaa
		get_window().scaling_3d_scale = 1.0


## The light picture again for a new window size (a phone turned round, a browser window dragged).
func _fit_view() -> void:
	ViewOptions.light().apply_to_view(get_window(), LiveQuality.most_lines())


func _ready() -> void:
	nodNightClock = _make_clock()
	add_child(nodNightClock)
	if resWeather == null:
		resWeather = WeatherSettings.load_shared()
	nodWeather = CityWeather.new()
	nodWeather.name = "Weather"
	nodWeather.setup(resWeather, nodNightClock, _weather_choice())
	add_child(nodWeather)
	_setup_look()
	nodCamera = _find_existing("FlyCamera") as FlyCamera
	if nodCamera == null:
		nodCamera = FlyCamera.new()
		nodCamera.name = "FlyCamera"
		add_child(nodCamera)
	nodCamera.current = true
	nodHeadlamp = OmniLight3D.new()
	nodHeadlamp.name = "Headlamp"
	nodHeadlamp.omni_range = 32.0
	nodHeadlamp.light_energy = 1.5
	nodHeadlamp.light_color = Color(1.0, 0.86, 0.68)
	nodHeadlamp.shadow_enabled = false
	nodHeadlamp.visible = false
	nodCamera.add_child(nodHeadlamp)
	nodCamera.position = vc3StartPosition
	nodCamera.look_toward(vc3StartLookAt)

	nodOrigin = CityOrigin.new()
	nodOrigin.name = "CityOrigin"
	nodOrigin.nodTarget = nodCamera
	add_child(nodOrigin)
	objLayout = LandSurvey.take(resCitySettings)
	resCitySettings = objLayout.resSettings
	objLayout.objAirports.bolNeverWait = true
	CityChunk.set_peoples(objLayout.objCommunities.arrPeoples)
	if resStreet == null:
		resStreet = StreetSettings.load_shared()
	if bolLight:
		resStreet = resStreet.lighter()
	CityClutter.resSettings = resStreet
	nodStreamer = CityStreamer.new()
	nodStreamer.name = "City"
	add_child(nodStreamer)
	CityTrees.setup(resCitySettings, get_tree().root)
	nodStreamer.setup(objLayout, nodOrigin, nodCamera)
	nodRain = CityRain.new()
	nodRain.name = "Rain"
	add_child(nodRain)
	nodRain.setup(nodCamera, nodOrigin, nodWeather)
	nodRain.set_look(nodNightClock.values())
	var nodSignLights: CitySignLights = CitySignLights.new()
	nodSignLights.name = "SignLights"
	add_child(nodSignLights)
	nodSignLights.setup(nodCamera, nodStreamer)
	if resSound == null:
		resSound = SoundSettings.load_shared()
	nodSound = CitySound.new()
	nodSound.name = "Sound"
	add_child(nodSound)
	nodSound.setup(resSound, nodCamera, nodOrigin, nodStreamer, nodWeather, nodRain, nodNightClock)
	nodSoundSpots = CitySoundSpots.new()
	nodSoundSpots.name = "SoundSpots"
	add_child(nodSoundSpots)
	nodSoundSpots.setup(resSound, nodCamera, nodStreamer, nodSound, nodOrigin)
	nodTrains = CityTrains.new()
	nodTrains.name = "Trains"
	add_child(nodTrains)
	nodTrains.setup(objLayout, nodOrigin, nodCamera)
	nodRider = _make_rider()
	nodStreetThings = StreetThings.new()
	nodStreetThings.name = "StreetThings"
	add_child(nodStreetThings)
	nodStreetThings.setup(resStreet, nodCamera, nodOrigin, nodStreamer, nodRider)
	if resTraffic == null:
		resTraffic = TrafficSettings.load_shared()
	nodTraffic = CityTraffic.new()
	nodTraffic.name = "Traffic"
	add_child(nodTraffic)
	nodTraffic.setup(resTraffic, nodOrigin, nodCamera, nodStreamer, nodRider, nodNightClock)
	nodFerries = FerryBoats.new()
	nodFerries.name = "Ferries"
	add_child(nodFerries)
	nodFerries.setup(objLayout, nodOrigin, nodCamera, nodRider)
	nodBoats = SeaBoats.new()
	nodBoats.name = "Boats"
	add_child(nodBoats)
	nodBoats.setup(objLayout, nodOrigin, nodCamera, nodStreamer)
	if not SkyFleet.objNow.is_empty():
		_make_sky()
	_add_game()
	print("[World] City seed %d (layout sub-seed %d), %s, region %s" % [resCitySettings.intMasterSeed, objLayout.intLayoutSeed,
		CityNight.short_name(CityOptions.intTimeOfNight), objLayout.objRegion.resPreset.strName])

	# The horizon past the built ring: the M0 grid ground, a little below the city's own.
	var nodGround: CityGround = _find_existing("CityGround") as CityGround
	if nodGround == null:
		nodGround = CityGround.new()
		nodGround.name = "CityGround"
		nodGround.fltHeightOffset = -3.0
		nodGround.bolSolid = false
		add_child(nodGround)
	nodGround.nodCamera = nodCamera
	# Near the camera the city's own ground covers it, and the subway's stairs pass down through its
	# height, so the plane is only drawn further out.
	nodGround.fltHoleRadius = 500.0
	# The hills past the built ring (M4). The flat plane is not drawn.
	nodGround.nodPlane.visible = false
	var nodFar: CityFarGround = CityFarGround.new()
	nodFar.name = "CityFarGround"
	add_child(nodFar)
	nodFar.setup(objLayout, nodOrigin, nodCamera, nodStreamer)
	_make_ui()
	if bolLight:
		var nodLiveQuality: LiveQuality = LiveQuality.new()
		nodLiveQuality.name = "LiveQuality"
		add_child(nodLiveQuality)
		nodLiveQuality.setup(nodCover, nodStreamer, nodStreetThings, nodTraffic, nodRain)


## Everything that flies.
func _make_sky() -> void:
	if resAir == null:
		resAir = AirSettings.load_shared()
	nodAir = AirTraffic.new()
	nodAir.name = "AirTraffic"
	add_child(nodAir)
	nodAir.setup(resAir, nodOrigin, nodCamera, nodStreamer, nodRider, nodTraffic, resCitySettings.intMasterSeed)
	nodAirports = AirportTraffic.new()
	nodAirports.name = "AirportTraffic"
	add_child(nodAirports)
	nodAirports.setup(AirportSettings.load_shared(), nodAir, objLayout)
	nodBlimps = Blimps.new()
	nodBlimps.name = "Blimps"
	add_child(nodBlimps)
	nodBlimps.setup(resBlimps if resBlimps != null else BlimpSettings.load_shared(), nodAir, objLayout)
	nodTown = SkyTown.new()
	nodTown.name = "SkyTown"
	add_child(nodTown)
	nodTown.setup(objLayout, nodAir, nodBlimps)


# ---------------------------------------------------------------- what a game adds

## The night, not yet started. With no game nobody works shifts, so it goes straight on from one to the next.
func _make_clock() -> NightClock:
	if resNight == null:
		resNight = NightSettings.load_shared()
	var nodClock: NightClock = NightClock.new()
	nodClock.name = "NightClock"
	nodClock.setup(resNight, CityOptions.intTimeOfNight)
	nodClock.shift_started.connect(_on_shift_started)
	nodClock.shift_ended.connect(func(_intShift: int) -> void: nodClock.next_shift.call_deferred())
	return nodClock


## CityWeather.Choice.
func _weather_choice() -> int:
	return CityOptions.intWeather


## Whoever is out in the city, already in the tree.
func _make_rider() -> Rider:
	var nodNobody: Rider = Rider.new()
	nodNobody.name = "Rider"
	add_child(nodNobody)
	return nodNobody


## The game's own nodes: all of the city's are there but the ground far away and the screen.
func _add_game() -> void:
	pass


## The game's own on the screen: over the overlay and the compass, under the teleport card and the loading cover.
func _add_to_ui(_nodLayer: CanvasLayer) -> void:
	pass


## What makes more materials the first time it is wanted, to do behind the cover instead (CityWarmup).
func _first_makers() -> Array[Callable]:
	return [nodStreetThings.make_ready]


## Every frame.
func _update_game(_fltDelta: float) -> void:
	pass


## A key the game wants: true if nothing of the city's should have it.
func _game_key(_evInput: InputEvent) -> bool:
	return false


## Something in the air, such as a dust storm: how far you see as a share of the usual, the fog's colour in it, and how much of the sky goes (0 to 1).
func _air_sight() -> float:
	return 1.0


func _air_tint(colFog: Color) -> Color:
	return colFog


func _air_over_sky() -> float:
	return 0.0


## The overlay's list of keys, and lines of the game's own under it.
func _keys_text() -> Array[String]:
	return ["E on / off  ·  B borders  ·  T teleport  ·  U underground %s  ·  R ride  ·  1 / 2 / 3 jump 10 / 100 / 1000 km  ·  F3 hide" % ("ON" if nodCamera.bolUnderground else "off")]


## The cover is gone.
func _begin() -> void:
	nodStreamer.begin_play()
	nodNightClock.start()


func _on_shift_started(intShift: int) -> void:
	if intShift == 0:
		nodWeather.new_night()
	fltLookWait = 0.0


# ---------------------------------------------------------------- the look

## The scene's Sun and WorldEnvironment, set for the time of night.
func _setup_look() -> void:
	if nodEnvironment == null:
		nodEnvironment = _find_existing("WorldEnvironment") as WorldEnvironment
	if nodSun == null:
		nodSun = _find_existing("DirectionalLight3D") as DirectionalLight3D
	if nodEnvironment == null or nodSun == null:
		push_warning("[World] The scene needs a WorldEnvironment and a Sun (DirectionalLight3D): see bubble_city/city_demo.tscn")
	if nodSun != null:
		# The drains are on render layer 2 (CityChunk): the Sun does not light them.
		nodSun.light_cull_mask = 0xFFFFF & ~2
	if nodEnvironment != null and nodEnvironment.environment != null:
		# A copy, so the time of night never changes the saved resource.
		nodEnvironment.environment = nodEnvironment.environment.duplicate(true)
		resEnv = nodEnvironment.environment
	if bolLight:
		ViewOptions.light().apply_to_look(resEnv, nodSun)
		enmFullMsaa = get_window().msaa_3d
		_fit_view()
		get_window().size_changed.connect(_fit_view)
	_apply_time()


func _apply_time() -> void:
	var dicTime: Dictionary = nodNightClock.values()
	# The windows follow the time even when the scene's own sky and light are kept.
	CityNight.set_windows(dicTime)
	WebLooks.set_light(dicTime)
	if nodRain != null:
		nodRain.set_look(dicTime)
	if bolTimeSetsLook:
		CityNight.apply_time(dicTime, nodSun, resEnv)
		if bolLight:
			ViewOptions.light().dim(resEnv, nodSun)
		fltTimeHaze = float(dicTime["haze"])
	if resEnv != null:
		if bolTimeSetsLook or colTimeFog == Color.BLACK:
			colTimeFog = resEnv.fog_light_color
	_update_weather_look()


## The fog, with the haze the rain adds and reaching as far as the built ring does, and the reflections
## picked on the options card. Every frame: setting the fog is cheap, and does not make the sky's
## reflections anew.
func _update_weather_look() -> void:
	if resEnv == null:
		return
	var fltReach: float = 1.0
	if nodStreamer != null and nodStreamer.fltRing > 0.0:
		fltReach = nodStreamer.fltRing / resCitySettings.fltRingRadius
	var fltSight: float = _air_sight()
	CityNight.set_fog(resEnv, fltTimeHaze * nodWeather.haze(), fltReach * fltSight)
	var colFog: Color = _air_tint(colTimeFog)
	if resEnv.fog_light_color != colFog:
		resEnv.fog_light_color = colFog
	resEnv.fog_sky_affect = _air_over_sky()
	FarLook.follow(colFog, fltTimeHaze * nodWeather.haze() / fltSight)
	if intShownReflections != CityOptions.intReflections:
		intShownReflections = CityOptions.intReflections
		CityNight.set_reflections(resEnv, intShownReflections)
	if intShownSheet != CityOptions.intSheet:
		intShownSheet = CityOptions.intSheet
		SharedSheet.follow()


# ---------------------------------------------------------------- the screen

func _make_ui() -> void:
	var nodLayer: CanvasLayer = CanvasLayer.new()
	nodLayer.name = "Ui"
	add_child(nodLayer)
	nodHud = Ui.text("", 15)
	nodHud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	nodHud.add_theme_constant_override("shadow_offset_x", 1)
	nodHud.add_theme_constant_override("shadow_offset_y", 1)
	nodHud.position = Vector2(16, 12)
	nodHud.visible = bolHud
	nodLayer.add_child(nodHud)
	var nodCompass: Compass = Compass.new()
	nodCompass.name = "Compass"
	nodCompass.setup(nodCamera, nodOrigin)
	nodLayer.add_child(nodCompass)
	_add_to_ui(nodLayer)
	nodTeleport = TeleportPopup.new()
	nodTeleport.name = "TeleportPopup"
	nodLayer.add_child(nodTeleport)
	if bolDebugTools:
		nodTeleport.add_finder(objLayout)
	nodTeleport.teleport_to.connect(_teleport)
	nodTeleport.teleport_to_cell.connect(func(vc2iCell: Vector2i) -> void:
		var arrSite: Array[float] = objLayout.site_world(vc2iCell)
		_teleport(arrSite[0], arrSite[1]))
	nodTeleport.closed.connect(_on_teleport_closed)
	var nodCoverLayer: CanvasLayer = CanvasLayer.new()
	nodCoverLayer.name = "CoverLayer"
	nodCoverLayer.layer = 10
	add_child(nodCoverLayer)
	nodCover = LoadingCover.new()
	nodCover.name = "LoadingCover"
	var nodLoading: CityLoading = CityLoading.new()
	nodLoading.name = "Loading"
	var arrMakers: Array[Callable] = []
	if nodAir != null and nodAir.share() > 0.0:
		arrMakers = [nodAir.nodDraw.make_next, nodAirports.nodDraw.make_next.bind(true)]
	# From where the camera is: a game may have put it somewhere else.
	var vc3Start: Vector3 = nodCamera.global_position
	nodLoading.setup(self, nodCover, nodStreamer, objLayout, nodOrigin.world_x(vc3Start.x), nodOrigin.world_z(vc3Start.z), nodSound, _make_warmup(), arrMakers,
		func() -> int: return nodAir.nodDraw.arrTodo.size() + nodAirports.nodDraw.arrTodo.size() if nodAir != null else 0)
	nodCover.cbIsReady = nodLoading.is_ready
	nodCover.cleared.connect(_begin)
	nodCoverLayer.add_child(nodCover)
	if nodCover.bolIsCleared:
		_begin()
	add_child(nodLoading)


## What gets the materials ready behind the cover, or null where nothing needs that.
func _make_warmup() -> CityWarmup:
	if not CityWarmup.is_needed():
		return null
	var nodWarmup: CityWarmup = CityWarmup.new()
	nodWarmup.setup(self, nodCamera, nodSun)
	nodWarmup.arrFirst = _first_makers()
	nodCamera.add_child(nodWarmup)
	return nodWarmup


func _process(fltDelta: float) -> void:
	_update_headlamp(fltDelta)
	_update_time(fltDelta)
	_update_clocks()
	_update_weather_look()
	_update_game(fltDelta)
	LandSurvey.save(objLayout.objAirports) # Those found on the way, if any.
	if nodHud == null or nodCamera == null:
		return
	fltHudWait -= fltDelta
	if fltHudWait > 0.0:
		return
	fltHudWait = 0.1
	nodHud.visible = bolHud
	if bolHud:
		nodHud.text = _hud_text()


## Keeps the look with the night. In steps, as each change makes the sky's reflections anew: small
## ones while dawn comes, and seldom otherwise.
func _update_time(fltDelta: float) -> void:
	if not nodNightClock.ends():
		return
	fltLookWait -= fltDelta
	if fltLookWait <= 0.0:
		fltLookWait = 0.25 if nodNightClock.is_changing() else 5.0
		_apply_time()


## The clocks on the buildings, once a game minute.
func _update_clocks() -> void:
	var intMinute: int = NightSettings.minutes_of(nodNightClock.hour())
	if intMinute != intClockMinute:
		intClockMinute = intMinute
		CityChunk.set_clock(float(intMinute) / 60.0)


## A lamp on the camera while it is underground (in the drains or a trench), where the city's
## own light does not reach, and all the way through a manhole.
func _update_headlamp(fltDelta: float) -> void:
	fltLampWait -= fltDelta
	if fltLampWait > 0.0 or nodHeadlamp == null or nodCamera == null or nodOrigin == null:
		return
	fltLampWait = 0.15
	var vc3At: Vector3 = nodCamera.global_position
	var fltGround: float = CityGen.ground_height(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z))
	nodHeadlamp.visible = vc3At.y < fltGround - 2.5 or (nodRider != null and nodRider.is_on_ladder())


func _hud_text() -> String:
	var vc3At: Vector3 = nodCamera.global_position
	var fltX: float = nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodOrigin.world_z(vc3At.z)
	var vc2iCell: Vector2i = objLayout.cell_at(fltX, fltZ)
	if vc2iCell != vc2iHudCell:
		vc2iHudCell = vc2iCell
		dicHudCell = objLayout.cell_summary(vc2iCell)
	var strLand: String = CityTerrainType.STR_TYPE_NAMES[CityGen.terrain_at(fltX, fltZ)]
	# The fly camera's speed only means something while flying.
	var strFlySpeed: String = "" if nodRider.bolPlaying else "   ·   " + _speed_text(nodCamera.fltSpeed)
	var arrLines: Array[String] = [
		"Seed %d   ·   %s   ·   %s   ·   %s%s" % [resCitySettings.intMasterSeed, nodNightClock.text(), nodWeather.text(),
			objLayout.objRegion.resPreset.strName, strFlySpeed],
		"World x %s  z %s m   ·   height %.0f m   ·   %s km from the start" % [_big(fltX), _big(fltZ),
			vc3At.y - CityGen.ground_height(fltX, fltZ), _big(sqrt(fltX * fltX + fltZ * fltZ) / 1000.0, 1)],
		"District %d, %d   ·   %s   ·   density %.2f   ·   %s   ·   lived in by %s" % [vc2iCell.x, vc2iCell.y, dicHudCell.get("style_name", "?"),
			float(dicHudCell.get("density", 0.0)), strLand, _people_text(vc2iCell, fltX, fltZ)],
		"Cells %d built, %d being made, %d kept (%.0f MB) (ring %.1f km)   ·   origin shifts %d, origin at %s, %s" % [nodStreamer.loaded_count(),
			nodStreamer.pending_count(), nodStreamer.cached_count(), nodStreamer.cache_mb(), nodStreamer.fltRing / 1000.0, nodOrigin.intShifts, _big(float(nodOrigin.intOriginX)), _big(float(nodOrigin.intOriginZ))],
	]
	arrLines.append_array(_keys_text())
	if nodTrains != null and nodTrains.riding():
		arrLines.append(nodTrains.ride_text())
	return "\n".join(arrLines)


## Whose community the camera is over, for the overlay ("nobody" where there is no city).
func _people_text(vc2iCell: Vector2i, fltX: float, fltZ: float) -> String:
	if not bool(dicHudCell.get("built", false)):
		return "nobody"
	var resOverride: CityCellOverride = objLayout.cell_override(vc2iCell)
	var intPeople: int = CityGen.people_at(fltX, fltZ)
	if resOverride != null and resOverride.intPeople >= 0:
		intPeople = resOverride.intPeople
	return objLayout.objCommunities.arrPeoples[intPeople].strName.to_lower()


# ---------------------------------------------------------------- keys, and going somewhere else

func _unhandled_input(evInput: InputEvent) -> void:
	if get_tree().paused or nodTeleport.visible or _game_key(evInput):
		return
	if evInput.is_action_pressed("city_borders"):
		bolBorders = not bolBorders
		nodStreamer.set_debug(bolBorders)
	elif evInput.is_action_pressed("city_underground"):
		if not nodRider.bolPlaying:
			nodCamera.bolUnderground = not nodCamera.bolUnderground
		fltHudWait = 0.0
	elif evInput.is_action_pressed("city_ride"):
		nodTrains.toggle_ride()
		fltHudWait = 0.0
	elif evInput.is_action_pressed("city_hud"):
		bolHud = not bolHud
		fltHudWait = 0.0
	elif evInput.is_action_pressed("city_teleport"):
		get_viewport().set_input_as_handled()
		_open_teleport()
	elif evInput.is_action_pressed("city_jump_10"):
		_jump(10000.0)
	elif evInput.is_action_pressed("city_jump_100"):
		_jump(100000.0)
	elif evInput.is_action_pressed("city_jump_1000"):
		_jump(1000000.0)


func _open_teleport() -> void:
	nodCamera.set_process(false)
	nodCamera.vc3Velocity = Vector3.ZERO
	nodCamera.bolLooking = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var vc3At: Vector3 = nodCamera.global_position
	nodTeleport.fltFromX = nodOrigin.world_x(vc3At.x)
	nodTeleport.fltFromZ = nodOrigin.world_z(vc3At.z)
	nodTeleport.open("%.0f, %.0f" % [nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)])


func _on_teleport_closed() -> void:
	nodCamera.set_process(true)


## Jumps fltMetres ahead (the way the camera faces, along the ground).
func _jump(fltMetres: float) -> void:
	var vc3Ahead: Vector3 = -nodCamera.global_transform.basis.z
	var vc2Dir: Vector2 = Vector2(vc3Ahead.x, vc3Ahead.z)
	if vc2Dir.length_squared() < 0.0001:
		vc2Dir = Vector2(0.0, -1.0)
	vc2Dir = vc2Dir.normalized()
	var vc3At: Vector3 = nodCamera.global_position
	_teleport(nodOrigin.world_x(vc3At.x) + float(vc2Dir.x) * fltMetres, nodOrigin.world_z(vc3At.z) + float(vc2Dir.y) * fltMetres)


## Moves the camera to world x, z (keeping its height); the city round it is made afresh.
func _teleport(fltX: float, fltZ: float) -> void:
	print("[World] Teleport to %.1f, %.1f" % [fltX, fltZ])
	nodCamera.vc3Velocity = Vector3.ZERO
	nodOrigin.teleport(fltX, fltZ)
	nodStreamer.clear_all()
	nodRider.on_teleport(fltX, fltZ)


## Back to the start: the origin back at zero and the camera where it began.
func _to_start() -> void:
	nodCamera.vc3Velocity = Vector3.ZERO
	nodOrigin.teleport(vc3StartPosition.x, vc3StartPosition.z)
	nodCamera.global_position = vc3StartPosition - Vector3(float(nodOrigin.intOriginX), 0.0, float(nodOrigin.intOriginZ))
	nodCamera.look_toward(nodCamera.global_position + (vc3StartLookAt - vc3StartPosition))
	nodStreamer.clear_all()
	nodRider.on_teleport(vc3StartPosition.x, vc3StartPosition.z)


## The fly speed in words: m/s, and km/h for scale.
func _speed_text(fltSpeed: float) -> String:
	return "%.1f m/s (%.0f km/h)" % [fltSpeed, fltSpeed * 3.6]


## A big number with thousands separators ("1,234,567"), intDecimals after the point.
static func _big(fltValue: float, intDecimals: int = 0) -> String:
	var intScale: int = 1
	for intI: int in range(intDecimals):
		intScale *= 10
	var intScaled: int = roundi(absf(fltValue) * float(intScale))
	var strSign: String = "-" if fltValue < 0.0 and intScaled != 0 else ""
	@warning_ignore("integer_division")
	var strWhole: String = str(intScaled / intScale)
	var strOut: String = ""
	while strWhole.length() > 3:
		strOut = "," + strWhole.substr(strWhole.length() - 3) + strOut
		strWhole = strWhole.substr(0, strWhole.length() - 3)
	strOut = strWhole + strOut
	if intDecimals > 0:
		strOut += "." + str(intScaled % intScale).pad_zeros(intDecimals)
	return strSign + strOut


## The first node of this class already in the scene (anywhere under this one), or null.
func _find_existing(strClass: String) -> Node:
	for nodChild: Node in find_children("*", "", true, false):
		var resScript: Script = nodChild.get_script() as Script
		if nodChild.is_class(strClass) or (resScript != null and resScript.get_global_name() == StringName(strClass)):
			return nodChild
	return null

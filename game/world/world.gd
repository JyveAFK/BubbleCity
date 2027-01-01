extends Node3D
## The world scene's root (M1): the endless city streamed round a free-fly camera, as a flat
## 3D blockout, with a floating origin so it holds together however far out you fly.
##
## As it enters the tree it copies the city settings and sets the master seed (and region
## preset, if one was picked) from the title screen. The Sun and WorldEnvironment are nodes in
## game/world.tscn, so they can be edited there; the time of night (or the machine's clock)
## only sets their colours and angle (CityNight.apply_time), unless bolTimeSetsLook is off.
## NightClock runs the night; its night_over signal says the sun is up and the session has ended.
##
## Keys (CityControls): Esc pauses (PauseMenu), B shows district borders and cell ids, T
## teleports to coordinates, 1 / 2 / 3 jump 10 / 100 / 1000 km ahead, F3 shows or hides the overlay
## (hidden when the world starts; its list of keys is part of it).
## A night with shifts begins at the StartScreen: pick a vehicle and a loadout, and you start at your pizza
## place. Any other night begins with the fly camera. With a mission to try out from the mission editor (MissionTry) it goes straight to that.
## F goes down to the street and back up (CityPlayer, M5): on foot, by bicycle, hoverbike or
## car. M opens the full map (CityMapView). Tab holds up the phone (CityPhone), which also hides the minimap:
## your orders, the map, your vehicles (and garages), the factions and the news; the game runs on behind it.
## The loading cover waits for the first ring of cells round the camera and the trees (CityLoading).

const STR_TITLE_SCENE: String = "res://game/title.tscn"

## The city's settings. Left empty: res://game/city/city_settings.tres. The world works on a
## copy, with the seed from the title screen.
@export var resCitySettings: CitySettings
## How long the night lasts. Left empty: res://game/world/night_settings.tres.
@export var resNight: NightSettings
## What the weather does. Left empty: res://game/world/weather_settings.tres.
@export var resWeather: WeatherSettings
## The traffic. Left empty: res://game/traffic/traffic_settings.tres.
@export var resTraffic: TrafficSettings
## The everyday traffic in the air. Left empty: res://game/air/air_settings.tres.
@export var resAir: AirSettings
## The blimps and the flying cranes; null: game/air/blimps/blimp_settings.tres.
@export var resBlimps: BlimpSettings
## The news events. Left empty: res://game/news/news_settings.tres.
@export var resNews: NewsSettings
## The deliveries: distances, times, pay. Left empty: res://game/world/delivery_settings.tres.
@export var resDelivery: DeliverySettings
## Vehicle prices, pizza boxes, loadouts. Left empty: res://game/loadout/loadout_settings.tres.
@export var resLoadout: LoadoutSettings
## The trinkets. Left empty: res://game/trinkets/trinket_settings.tres.
@export var resTrinkets: TrinketSettings
## How often jobs come. Left empty: game/missions/mission_settings.tres. The missions themselves are files (MissionLibrary).
@export var resMissions: MissionSettings
## The factions, what crashes and driving cost, and what garages charge. Left empty: the .tres files of
## the same names in game/world and game/player.
@export var resFactions: FactionSettings
@export var resWear: WearSettings
@export var resGarage: GarageSettings
## The city's sounds. Left empty: res://game/sound/sound_settings.tres.
@export var resSound: SoundSettings
## What stands on the streets and walls. Left empty: res://game/world/street/street_settings.tres.
@export var resStreet: StreetSettings
## Sparks, shaking, steam and the like. Left empty: res://game/juice/juice_settings.tres.
@export var resJuice: JuiceSettings
## The scene's sun (or moon) and its WorldEnvironment.
@export var nodSun: DirectionalLight3D
@export var nodEnvironment: WorldEnvironment
## Off: the time of night leaves the Sun and environment exactly as edited in the scene.
@export var bolTimeSetsLook: bool = true
## Where the camera starts, and the point it looks at.
@export var vc3StartPosition: Vector3 = LandSurvey.VC3_START
@export var vc3StartLookAt: Vector3 = Vector3(0.0, 0.0, 0.0)
@export_group("Debug")
## Tools for trying things out, not for the game itself. G: an order near you in your bag, with
## the way to it on the map (CityDelivery). The phone's News: a button to start each kind of event.
@export var bolDebugTools: bool = false

var nodCamera: FlyCamera
var nodPause: PauseMenu
var nodConfirm: ConfirmPopup
var nodCover: LoadingCover
var nodTeleport: TeleportPopup
var nodHud: Label
var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodTrains: CityTrains
var nodPlayer: CityPlayer
## The night: when it ends, and its signals for the delivery game (night_over).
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
## The taxis and other flying craft over the city.
var nodAir: AirTraffic
## The planes and cargo ships.
var nodAirports: AirportTraffic
## Cargo blimps, massive ones, and flying cranes.
var nodBlimps: Blimps
var nodMap: CityMapView
## Where you are heading, and the orders.
var nodWaypoint: CityWaypoint
var nodDelivery: CityDelivery
## Night sight and the side step.
var nodGadget: GadgetKey
## The jobs of the missions: those that come with the news, and those that come by phone.
var arrRunners: Array[MissionRunner] = []
## Trying out a mission from the mission editor, or null.
var nodTry: MissionTry = null
## What happens in the city tonight: late matches, jams, closed bridges and so on.
var nodNews: CityNews
## How you stand with the factions, your vehicles' damage and fuel, and the garages.
var objFactions: CityFactions
var nodWear: VehicleWear
var nodGarages: GarageService
## What makes it all react: sparks, screen shake, steam, the fuss when you deliver.
var nodJuice: GameJuice
## The doors in the giant walls' gates, and their guards.
var nodWallGates: WallGates
## Your pizza place, where the breaks between shifts are, and the break's screen.
var nodHome: CityHome
var nodBreak: BreakScreen
## Setting up at the start of a shift, and what you own and have fitted.
var nodStart: StartScreen
var objKit: CourierKit
## This city's saved game is of this night, to bring up to date with what you buy.
var bolHasSave: bool = false
var nodPhone: CityPhone
var nodOrdersApp: PhoneOrdersApp
var nodVehiclesApp: PhoneVehiclesApp
var nodTouch: TouchControls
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
## The road reflections shown now (GameSettings.intReflections; -1 before the first).
var intShownReflections: int = -1
## The building textures picked (GameSettings.intSheet; -1 before the first).
var intShownSheet: int = -1
## The light picture, for web and phones (QualitySettings): settled as the world loads.
## enmFullMsaa: what is put back on leaving.
var bolLight: bool = false
var enmFullMsaa: Viewport.MSAA = Viewport.MSAA_DISABLED
var fltLampWait: float = 0.0
## The saved game this world carries on from (SavedGame.night), or empty.
var dicSaved: Dictionary = {}
## A lamp that comes on when the camera is below the ground.
var nodHeadlamp: OmniLight3D


func _enter_tree() -> void:
	# Physics interpolation only for what CityPlayer moves: everything else here is moved frame
	# by frame, or jumps with the floating origin.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().physics_interpolation = true
	if WebLooks.is_on():
		WebLooks.skip_unused()
		add_child(WebLooks.new())
	GameSettings.setup()
	bolLight = GameSettings.is_light()
	resCitySettings = LandSurvey.settings_now(resCitySettings)
	CityChunk.fltRangeShare = GameSettings.light().fltDetailRange if bolLight else 1.0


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
	GameSettings.light().apply_to_view(get_window(), LiveQuality.most_lines())


func _ready() -> void:
	if resNight == null:
		resNight = NightSettings.load_shared()
	nodNightClock = NightClock.new()
	nodNightClock.name = "NightClock"
	nodNightClock.setup(resNight, int(CityNight.TimeOfNight.FULL_NIGHT) if MissionTry.is_on() else GameSettings.intTimeOfNight)
	if MissionTry.is_on():
		nodNightClock.skip_to(MissionTry.start_at(resNight))
	elif SavedGame.bolContinue and nodNightClock.has_shifts():
		dicSaved = SavedGame.night()
	SavedGame.bolContinue = false
	PlayerVehicles.load_own(CourierKit.bought_files(dicSaved.get("kit", {})))
	if not dicSaved.is_empty():
		nodNightClock.restore(int(dicSaved["night"]), int(dicSaved["shift"]), int(dicSaved["seed"]))
	nodNightClock.shift_started.connect(_on_shift_started)
	add_child(nodNightClock)
	if resWeather == null:
		resWeather = WeatherSettings.load_shared()
	nodWeather = CityWeather.new()
	nodWeather.name = "Weather"
	nodWeather.setup(resWeather, nodNightClock, MissionTry.weather() if MissionTry.is_on() else GameSettings.intWeather)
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
	nodPlayer = _find_existing("CityPlayer") as CityPlayer
	if nodPlayer == null:
		nodPlayer = CityPlayer.new()
		nodPlayer.name = "CityPlayer"
		add_child(nodPlayer)
	nodPlayer.setup(objLayout, nodOrigin, nodCamera, nodStreamer, nodTrains)
	nodStreetThings = StreetThings.new()
	nodStreetThings.name = "StreetThings"
	add_child(nodStreetThings)
	nodStreetThings.setup(resStreet, nodCamera, nodOrigin, nodStreamer, nodPlayer)
	if resTraffic == null:
		resTraffic = TrafficSettings.load_shared()
	nodTraffic = CityTraffic.new()
	nodTraffic.name = "Traffic"
	add_child(nodTraffic)
	nodTraffic.setup(resTraffic, nodOrigin, nodCamera, nodStreamer, nodPlayer, nodNightClock)
	if resAir == null:
		resAir = AirSettings.load_shared()
	nodAir = AirTraffic.new()
	nodAir.name = "AirTraffic"
	add_child(nodAir)
	nodAir.setup(resAir, nodOrigin, nodCamera, nodStreamer, nodPlayer, nodTraffic, resCitySettings.intMasterSeed)
	nodAirports = AirportTraffic.new()
	nodAirports.name = "AirportTraffic"
	add_child(nodAirports)
	nodAirports.setup(AirportSettings.load_shared(), nodAir, objLayout)
	nodBlimps = Blimps.new()
	nodBlimps.name = "Blimps"
	add_child(nodBlimps)
	nodBlimps.setup(resBlimps if resBlimps != null else BlimpSettings.load_shared(), nodAir, objLayout)
	nodWaypoint = CityWaypoint.new()
	nodWaypoint.name = "Waypoint"
	add_child(nodWaypoint)
	nodWaypoint.setup(objLayout, nodOrigin, nodCamera, nodStreamer, nodPlayer)
	nodHome = CityHome.new()
	nodHome.name = "Home"
	add_child(nodHome)
	nodHome.setup(objLayout, nodOrigin, nodCamera, nodStreamer, nodPlayer, nodWaypoint, nodNightClock, vc3StartPosition)
	nodHome.break_ready.connect(_open_break)
	if resNews == null:
		resNews = NewsSettings.load_shared()
	nodNews = CityNews.new()
	nodNews.name = "News"
	add_child(nodNews)
	nodNews.setup(resNews, objLayout, nodOrigin, nodCamera, nodStreamer, nodPlayer, nodHome, nodNightClock)
	nodNews.nodWeather = nodWeather
	nodNews.ended.connect(func(objEvent: NewsEvent) -> void:
		if not objEvent.bolJob:
			nodPlayer.say("Over: %s" % objEvent.title(), 5.0))
	nodTraffic.nodNews = nodNews
	nodTrains.nodNews = nodNews
	nodPlayer.nodFlood = nodNews.nodFlood
	var nodCisterns: CityCisterns = CityCisterns.new()
	nodCisterns.name = "Cisterns"
	add_child(nodCisterns)
	nodCisterns.setup(nodNews, nodOrigin, nodStreamer, nodPlayer)
	nodPlayer.nodCisterns = nodCisterns
	nodNews.nodWind.nodRain = nodRain
	nodNews.nodWind.nodSound = nodSound
	nodNews.nodDust.nodSound = nodSound
	nodNews.started.connect(func(_objEvent: NewsEvent) -> void: _rain_for_news())
	nodNews.ended.connect(func(_objEvent: NewsEvent) -> void: _rain_for_news())
	if resDelivery == null:
		resDelivery = DeliverySettings.load_shared()
	nodDelivery = CityDelivery.new()
	nodDelivery.name = "Delivery"
	add_child(nodDelivery)
	if resFactions == null:
		resFactions = FactionSettings.load_shared()
	objFactions = CityFactions.new(resFactions)
	if resLoadout == null:
		resLoadout = LoadoutSettings.load_shared()
	if resTrinkets == null:
		resTrinkets = TrinketSettings.load_shared()
	objKit = CourierKit.new(resLoadout, resTrinkets, nodNightClock.has_shifts() and not MissionTry.is_on())
	nodPlayer.objKit = objKit
	nodDelivery.nodNews = nodNews
	nodDelivery.setup(resDelivery, objKit, objFactions, objLayout, nodOrigin, nodCamera, nodStreamer, nodPlayer, nodWaypoint, nodHome, nodNightClock)
	if resWear == null:
		resWear = WearSettings.load_shared()
	nodWear = VehicleWear.new()
	nodWear.name = "Wear"
	add_child(nodWear)
	nodWear.setup(resWear, nodPlayer, nodDelivery, nodOrigin)
	nodWear.bumped.connect(nodDelivery.touch)
	nodPlayer.knocked.connect(nodDelivery.touch)
	nodWear.crashed.connect(func(_objHit: VehicleHit) -> void: _spoil_suit(objKit.objTrinkets.crash()))
	objKit.objTrinkets.changed.connect(nodPlayer.wear_trinkets)
	nodWallGates = WallGates.new()
	nodWallGates.name = "WallGates"
	add_child(nodWallGates)
	nodWallGates.setup(nodOrigin, nodStreamer, nodPlayer, nodDelivery)
	if resMissions == null:
		resMissions = MissionSettings.load_shared()
	for bolPhone: bool in [false, true]:
		var nodRunner: MissionRunner = MissionRunner.new()
		nodRunner.name = "PhoneJobs" if bolPhone else "NewsJobs"
		add_child(nodRunner)
		nodRunner.setup(resMissions, bolPhone, nodDelivery, nodWear, nodWeather)
		nodRunner.watch(nodTraffic, nodStreetThings)
		arrRunners.append(nodRunner)
	nodBlimps.nodDeck.fell.connect(_on_fell)
	if MissionTry.is_on():
		nodTry = MissionTry.new()
		nodTry.name = "Try"
		add_child(nodTry)
		nodTry.setup(arrRunners, nodDelivery, _start_shift.bind(MissionTry.vehicle()))
	nodGadget = GadgetKey.new()
	nodGadget.name = "Gadget"
	add_child(nodGadget)
	nodGadget.setup(objKit, nodPlayer, nodWaypoint, nodOrigin, nodNightClock)
	if resGarage == null:
		resGarage = GarageSettings.load_shared()
	nodGarages = GarageService.new()
	nodGarages.name = "Garages"
	add_child(nodGarages)
	nodGarages.nodNews = nodNews
	nodGarages.nodDeck = nodBlimps.nodDeck
	nodGarages.setup(resGarage, nodOrigin, nodStreamer, nodPlayer, nodDelivery, nodWear)
	if resJuice == null:
		resJuice = JuiceSettings.load_shared()
	nodJuice = GameJuice.new()
	nodJuice.name = "Juice"
	add_child(nodJuice)
	nodJuice.setup(resJuice, nodPlayer, nodCamera, nodOrigin, nodWear, nodTraffic, nodStreetThings, nodDelivery, nodGarages, nodWeather, nodRain)
	nodNews.nodMound.nodFeel = nodJuice.nodView
	if not dicSaved.is_empty():
		bolHasSave = true
		_teleport(float(dicSaved["x"]), float(dicSaved["z"]))
		objKit.restore(dicSaved["kit"])
		nodHome.objBases.restore(dicSaved["bases"])
		nodHome.intBase = nodHome.objBases.intPicked
		nodDelivery.restore(int(dicSaved["credits"]), dicSaved["orders"])
		objFactions.restore(dicSaved["standing"])
		objKit.open_trusted(objFactions) # An older save has the trust, but not what it opened.
		nodWear.restore(dicSaved["wear"])
	print("[World] City seed %d (layout sub-seed %d), %s, region %s" % [resCitySettings.intMasterSeed, objLayout.intLayoutSeed,
		CityNight.short_name(GameSettings.intTimeOfNight), objLayout.objRegion.resPreset.strName])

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


## Off the edge of a massive blimp: back on the ground, with whatever you carried spoiled.
func _on_fell() -> void:
	var bolCarried: bool = nodDelivery.units() > 0
	nodDelivery.spoil(100.0, VehicleHit.new())
	for nodRunner: MissionRunner in arrRunners:
		nodRunner.fell()
	nodPlayer._respawn("You fell off the blimp, and your pizza is spoiled" if bolCarried else "You fell off the blimp")


## The scene's Sun and WorldEnvironment, set for the time of night.
func _setup_look() -> void:
	if nodEnvironment == null:
		nodEnvironment = _find_existing("WorldEnvironment") as WorldEnvironment
	if nodSun == null:
		nodSun = _find_existing("DirectionalLight3D") as DirectionalLight3D
	if nodEnvironment == null or nodSun == null:
		push_warning("[World] The scene needs a WorldEnvironment and a Sun (DirectionalLight3D): see game/world.tscn")
	if nodSun != null:
		# The drains are on render layer 2 (CityChunk): the Sun does not light them.
		nodSun.light_cull_mask = 0xFFFFF & ~2
	if nodEnvironment != null and nodEnvironment.environment != null:
		# A copy, so the time of night never changes the saved resource.
		nodEnvironment.environment = nodEnvironment.environment.duplicate(true)
		resEnv = nodEnvironment.environment
	if bolLight:
		GameSettings.light().apply_to_look(resEnv, nodSun)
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
			GameSettings.light().dim(resEnv, nodSun)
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
	var fltStorm: float = nodNews.nodDust.thick() if nodNews != null else 0.0
	CityNight.set_fog(resEnv, fltTimeHaze * nodWeather.haze(), fltReach * NewsDust.sight(fltStorm))
	var colFog: Color = NewsDust.tint(colTimeFog, fltStorm)
	if resEnv.fog_light_color != colFog:
		resEnv.fog_light_color = colFog
	resEnv.fog_sky_affect = fltStorm * 0.9 # The sky goes too.
	FarLook.follow(colFog, fltTimeHaze * nodWeather.haze() / NewsDust.sight(fltStorm))
	if intShownReflections != GameSettings.intReflections:
		intShownReflections = GameSettings.intReflections
		CityNight.set_reflections(resEnv, intShownReflections)
	if intShownSheet != GameSettings.intSheet:
		intShownSheet = GameSettings.intSheet
		SharedSheet.follow()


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
	var nodShift: ShiftLabel = ShiftLabel.new()
	nodShift.name = "Shift"
	nodShift.setup(nodNightClock)
	nodLayer.add_child(nodShift)
	var nodDials: Dials = Dials.new()
	nodDials.name = "Dials"
	nodDials.setup(nodPlayer, nodWear)
	nodLayer.add_child(nodDials)
	nodJuice.make_ui(nodLayer)
	nodTouch = TouchControls.new()
	nodTouch.name = "TouchControls"
	nodLayer.add_child(nodTouch)
	nodPhone = CityPhone.new()
	nodPhone.name = "Phone"
	nodPhone.setup(nodPlayer, nodNightClock)
	var nodOrders: OrdersLabel = OrdersLabel.new()
	nodOrders.name = "Orders"
	var nodNewsLabel: NewsLabel = NewsLabel.new()
	nodNewsLabel.name = "NewsLine"
	nodNewsLabel.setup(nodNews, nodPhone)
	nodLayer.add_child(nodNewsLabel)
	nodOrders.setup(nodDelivery, nodWaypoint, nodPhone, nodNewsLabel, arrRunners)
	nodLayer.add_child(nodOrders)
	nodLayer.add_child(nodPhone)
	nodMap = CityMapView.new()
	nodMap.name = "Map"
	nodMap.setup(objLayout, nodOrigin, nodCamera, nodStreamer, nodPlayer)
	nodMap.nodDelivery = nodDelivery
	nodMap.nodWaypoint = nodWaypoint
	nodMap.nodHome = nodHome
	nodMap.nodNews = nodNews
	nodMap.nodBlimps = nodBlimps
	nodLayer.add_child(nodMap) # After the phone: it draws the phone's map over it.
	nodMap.closed.connect(_on_map_closed)
	nodPhone.raised.connect(func(bolRaised: bool) -> void:
		nodMap.bolPhoneUp = bolRaised
		nodCamera.bolLooking = false)
	nodOrdersApp = PhoneOrdersApp.new()
	nodOrdersApp.setup(nodDelivery, nodWaypoint, nodHome, nodCamera, arrRunners)
	nodPhone.add_app(nodOrdersApp)
	var nodMapApp: PhoneMapApp = PhoneMapApp.new()
	nodMapApp.setup(nodMap, nodWaypoint, nodDelivery, nodHome)
	nodPhone.add_app(nodMapApp)
	nodVehiclesApp = PhoneVehiclesApp.new()
	nodVehiclesApp.setup(nodPlayer, nodWear, nodGarages, nodWaypoint, nodHome)
	nodPhone.add_app(nodVehiclesApp)
	var nodFactionsApp: PhoneFactionsApp = PhoneFactionsApp.new()
	nodFactionsApp.setup(objFactions, nodPlayer, nodOrigin)
	nodPhone.add_app(nodFactionsApp)
	var nodTrinketsApp: PhoneTrinketsApp = PhoneTrinketsApp.new()
	nodTrinketsApp.setup(objKit, nodDelivery)
	nodPhone.add_app(nodTrinketsApp)
	var nodNewsApp: PhoneNewsApp = PhoneNewsApp.new()
	nodNewsApp.setup(nodNews, nodDelivery, nodGarages, nodWear, func(objEvent: NewsEvent) -> void:
		nodPhone.show_app(nodPhone.arrApps.find(nodMapApp))
		nodMapApp.show_event(objEvent), bolDebugTools)
	nodPhone.add_app(nodNewsApp)
	var nodBanner: NewsBanner = NewsBanner.new()
	nodBanner.name = "NewsBanner"
	nodBanner.setup(nodNews, nodPhone)
	nodLayer.add_child(nodBanner)
	nodPlayer.make_ui(nodLayer)
	nodTouch.setup(nodPlayer, nodCamera, nodTrains, nodPhone, nodGadget, _is_covered)
	nodPause = PauseMenu.new()
	nodPause.name = "PauseMenu"
	nodPause.bolTrying = MissionTry.is_on()
	nodLayer.add_child(nodPause)
	nodPause.resume_pressed.connect(_resume)
	nodPause.restart_pressed.connect(func() -> void:
		_to_start()
		_resume())
	nodPause.title_pressed.connect(_back_to_title)
	nodPause.again_pressed.connect(func() -> void:
		nodTry.again()
		_resume())
	nodBreak = BreakScreen.new()
	nodBreak.name = "BreakScreen"
	nodLayer.add_child(nodBreak)
	nodBreak.next_pressed.connect(func() -> void:
		nodBreak.hide()
		_open_start())
	nodBreak.later_pressed.connect(_close_break)
	nodBreak.title_pressed.connect(_leave_for_title)
	nodStart = StartScreen.new()
	nodStart.name = "StartScreen"
	nodStart.setup(objKit, nodDelivery, nodHome)
	nodLayer.add_child(nodStart)
	nodStart.start_pressed.connect(_start_shift)
	nodStart.kit_changed.connect(func() -> void:
		if bolHasSave:
			_save_game())
	nodStart.back_pressed.connect(func() -> void:
		if not nodNightClock.bolWaiting:
			_leave_for_title()
			return
		nodStart.hide()
		nodBreak.open(nodNightClock, nodDelivery, _save_game()))
	nodConfirm = ConfirmPopup.new()
	nodConfirm.name = "ConfirmPopup"
	nodLayer.add_child(nodConfirm)
	nodTeleport = TeleportPopup.new()
	nodTeleport.name = "TeleportPopup"
	nodLayer.add_child(nodTeleport)
	if bolDebugTools:
		nodTeleport.add_finder(objLayout)
	nodTeleport.teleport_to.connect(_teleport)
	nodTeleport.teleport_to_cell.connect(func(vc2iCell: Vector2i) -> void:
		var arrSite: Array[float] = objLayout.site_world(vc2iCell)
		_teleport(arrSite[0], arrSite[1]))
	nodTeleport.closed.connect(func() -> void:
		nodCamera.set_process(true)
		nodPlayer.bolInputEnabled = true
		nodPlayer.capture_mouse())
	var nodCoverLayer: CanvasLayer = CanvasLayer.new()
	nodCoverLayer.name = "CoverLayer"
	nodCoverLayer.layer = 10
	add_child(nodCoverLayer)
	nodCover = LoadingCover.new()
	nodCover.name = "LoadingCover"
	var nodLoading: CityLoading = CityLoading.new()
	nodLoading.name = "Loading"
	var arrMakers: Array[Callable] = []
	if nodAir.share() > 0.0:
		arrMakers = [nodAir.nodDraw.make_next, nodAirports.nodDraw.make_next.bind(true)]
	# From where the camera is: a saved game starts at the pizza place.
	var vc3Start: Vector3 = nodCamera.global_position
	nodLoading.setup(self, nodCover, nodStreamer, objLayout, nodOrigin.world_x(vc3Start.x), nodOrigin.world_z(vc3Start.z), nodSound, _make_warmup(), arrMakers,
		func() -> int: return nodAir.nodDraw.arrTodo.size() + nodAirports.nodDraw.arrTodo.size())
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
	nodWarmup.arrFirst = [nodPlayer.make_bodies, nodWear.make_ready, nodStreetThings.make_ready]
	nodCamera.add_child(nodWarmup)
	return nodWarmup


## True while a menu, the full map or the loading cover is over the game.
## A flood brings a downpour with it.
func _rain_for_news() -> void:
	nodWeather.fltNewsRain = nodWeather.resSettings.fltDownpourStrength if nodNews.is_flood() else 0.0


func _is_covered() -> bool:
	return get_tree().paused or nodMap.bolFull or nodTeleport.visible or nodConfirm.visible or not nodCover.bolIsCleared


func _process(fltDelta: float) -> void:
	_update_headlamp(fltDelta)
	_update_time(fltDelta)
	_update_clocks()
	_update_weather_look()
	if nodPlayer.bolPlaying and nodNightClock.bolRunning and not nodPlayer.bolRiding and not CityPlayer.is_car(nodPlayer.intMode):
		_spoil_suit(objKit.objTrinkets.get_wet(nodWeather.rain(), fltDelta))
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
	nodHeadlamp.visible = vc3At.y < fltGround - 2.5 or (nodPlayer != null and nodPlayer.fltLadder > 0.0)


func _spoil_suit(bolSpoilt: bool) -> void:
	if bolSpoilt:
		nodPlayer.say("Your suit is ruined: no more corporate tips this shift", 6.0)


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
	var strFlySpeed: String = "" if nodPlayer.bolPlaying else "   ·   " + _speed_text(nodCamera.fltSpeed)
	var arrLines: Array[String] = [
		"Seed %d   ·   %s   ·   %s   ·   %s%s" % [resCitySettings.intMasterSeed, nodNightClock.text(), nodWeather.text(),
			objLayout.objRegion.resPreset.strName, strFlySpeed],
		"World x %s  z %s m   ·   height %.0f m   ·   %s km from the start" % [_big(fltX), _big(fltZ),
			vc3At.y - CityGen.ground_height(fltX, fltZ), _big(sqrt(fltX * fltX + fltZ * fltZ) / 1000.0, 1)],
		"District %d, %d   ·   %s   ·   density %.2f   ·   %s   ·   lived in by %s" % [vc2iCell.x, vc2iCell.y, dicHudCell.get("style_name", "?"),
			float(dicHudCell.get("density", 0.0)), strLand, _people_text(vc2iCell, fltX, fltZ)],
		"Cells %d built, %d being made, %d kept (%.0f MB) (ring %.1f km)   ·   origin shifts %d, origin at %s, %s" % [nodStreamer.loaded_count(),
			nodStreamer.pending_count(), nodStreamer.cached_count(), nodStreamer.cache_mb(), nodStreamer.fltRing / 1000.0, nodOrigin.intShifts, _big(float(nodOrigin.intOriginX)), _big(float(nodOrigin.intOriginZ))],
		"F street / fly  ·  E on / off  ·  Tab phone  ·  V lock the view (driving)  ·  M map",
		"B borders  ·  T teleport  ·  U underground %s  ·  R ride  ·  1 / 2 / 3 jump 10 / 100 / 1000 km  ·  F3 hide" % ("ON" if nodCamera.bolUnderground else "off"),
	]
	if bolDebugTools:
		arrLines.append("Debug: G an order near you and the way there")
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


func _unhandled_input(evInput: InputEvent) -> void:
	if get_tree().paused or nodTeleport.visible:
		return
	if nodMap.bolFull:
		if evInput.is_action_pressed("city_pause") or evInput.is_action_pressed("city_map"):
			get_viewport().set_input_as_handled()
			nodMap.close_full()
		return
	if evInput.is_action_pressed("city_phone"):
		# At a garage it comes up at your vehicles, and where you can take orders, at them.
		if not nodPhone.bolUp and nodGarages.vehicle() != CityPlayer.Mode.FOOT:
			nodPhone.intApp = nodPhone.arrApps.find(nodVehiclesApp)
		elif not nodPhone.bolUp and nodDelivery.why_not() == "":
			nodPhone.intApp = nodPhone.arrApps.find(nodOrdersApp)
		nodPhone.toggle()
	elif evInput.is_action_pressed("city_pause") and nodPhone.bolUp:
		get_viewport().set_input_as_handled()
		nodPhone.put_away()
	elif evInput.is_action_pressed("city_pause"):
		get_viewport().set_input_as_handled()
		_pause()
	elif evInput.is_action_pressed("city_map"):
		_open_map()
	elif evInput.is_action_pressed("city_play"):
		nodPlayer.toggle_play()
	elif evInput.is_action_pressed("city_address") and bolDebugTools:
		nodDelivery.pick()
	elif evInput.is_action_pressed("city_gadget"):
		nodGadget.use()
	elif evInput.is_action_pressed("city_borders"):
		bolBorders = not bolBorders
		nodStreamer.set_debug(bolBorders)
	elif evInput.is_action_pressed("city_underground"):
		if not nodPlayer.bolPlaying:
			nodCamera.bolUnderground = not nodCamera.bolUnderground
		fltHudWait = 0.0
	elif evInput.is_action_pressed("city_ride"):
		if nodPlayer.bolPlaying:
			nodPlayer.toggle_ride()
		else:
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


func _open_map() -> void:
	nodPhone.put_away()
	nodCamera.set_process(false)
	nodCamera.vc3Velocity = Vector3.ZERO
	nodCamera.bolLooking = false
	nodPlayer.bolInputEnabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	nodMap.open_full()


func _on_map_closed() -> void:
	nodCamera.set_process(true)
	nodPlayer.bolInputEnabled = true
	nodPlayer.capture_mouse()


func _open_teleport() -> void:
	nodPhone.put_away()
	nodCamera.set_process(false)
	nodPlayer.bolInputEnabled = false
	nodCamera.vc3Velocity = Vector3.ZERO
	nodCamera.bolLooking = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var vc3At: Vector3 = nodCamera.global_position
	nodTeleport.fltFromX = nodOrigin.world_x(vc3At.x)
	nodTeleport.fltFromZ = nodOrigin.world_z(vc3At.z)
	nodTeleport.open("%.0f, %.0f" % [nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)])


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
	nodPlayer.on_teleport(fltX, fltZ)


func _pause() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	nodCamera.bolLooking = false
	get_tree().paused = true
	nodPause.show()


func _resume() -> void:
	nodPause.hide()
	get_tree().paused = false
	nodPlayer.capture_mouse()


## The cover is gone: you set up for the first shift. A night without shifts just runs.
func _begin() -> void:
	nodStreamer.begin_play()
	if nodTry != null:
		nodTry.begin()
	elif nodNightClock.has_shifts():
		_open_start()
	else:
		nodNightClock.start()


# ---------------------------------------------------------------- the start of a shift

## Everything stands still while you pick a vehicle and a loadout (StartScreen).
func _open_start() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	for nodRunner: MissionRunner in arrRunners:
		nodRunner.end_shift()
	nodPlayer.nodPrompt.text = "" # The hint to press F, or that the shift is over.
	var intShift: int = int(_coming_shift()["shift"])
	var fltShifts: float = float(resNight.intShifts)
	nodStart.open("Shift %d of %d" % [intShift + 1, resNight.intShifts], "%s to %s" % [NightSettings.watch_text(resNight.hour_at(float(intShift) / fltShifts)),
		NightSettings.watch_text(resNight.hour_at(float(intShift + 1) / fltShifts))], nodNightClock.bolWaiting)


## And off you go, from the pizza place you picked.
func _start_shift(intVehicle: int) -> void:
	nodStart.hide()
	_use_base(nodStart.intBase)
	get_tree().paused = false
	objKit.begin(intVehicle)
	objKit.objTrinkets.freshen()
	if nodNightClock.bolWaiting:
		nodNightClock.next_shift()
	else:
		nodDelivery.fit_box()
		nodNightClock.start()
	if bolHasSave:
		_save_game()
	var arrHome: Array[float] = _home_spot()
	if nodHome.objHome != null:
		# The city is only solid near the camera, so that goes there first.
		if not nodStreamer.dicChunks.has(objLayout.cell_at(arrHome[0], arrHome[1])):
			_teleport(arrHome[0], arrHome[1])
		elif nodHome.distance_from(nodCamera.global_position) > CityHome.FLT_AWAY:
			nodCamera.global_position = Vector3(nodOrigin.scene_x(arrHome[0]), nodCamera.global_position.y, nodOrigin.scene_z(arrHome[1]))
	nodPlayer.start_shift(intVehicle, arrHome[0], arrHome[1], nodHome.objHome.vc2Out if nodHome.objHome != null else Vector2.ZERO)
	_say_shift(nodNightClock.intShift)
	nodPlayer.capture_mouse()


## The shift that starts next, or the one at hand if it hasn't begun: {night, shift, seed}.
func _coming_shift() -> Dictionary:
	if nodNightClock.bolWaiting:
		return nodNightClock.next_up()
	return {"night": nodNightClock.intNight, "shift": nodNightClock.intShift, "seed": nodNightClock.intNightSeed}


## Your shifts are from this pizza place from now on (ShiftBases.Base), if there is one.
func _use_base(intBase: int) -> void:
	if intBase != nodHome.intBase and nodHome.use_base(intBase):
		nodDelivery.arrOffers.clear() # Those waiting are at the other.


## Where the pizza place is, world x and z; with none, where you are.
func _home_spot() -> Array[float]:
	if nodHome.objHome != null:
		return [nodHome.objHome.fltX, nodHome.objHome.fltZ]
	if not nodHome.bolSearched and not dicSaved.is_empty():
		return [float(dicSaved["x"]), float(dicSaved["z"])]
	var vc3At: Vector3 = nodPlayer.where()
	return [nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)]


## The saved game: the shift that comes, with what you have now. False if it can't be written, or you are only trying something out.
func _save_game() -> bool:
	if MissionTry.is_on():
		return false
	var dicNext: Dictionary = _coming_shift()
	var arrHome: Array[float] = _home_spot()
	return SavedGame.save(int(dicNext["night"]), int(dicNext["shift"]), int(dicNext["seed"]), arrHome[0], arrHome[1],
		nodDelivery.intCredits, nodDelivery.to_save(), objFactions.arrStanding, nodWear.to_save(), objKit.to_save(),
		nodHome.objBases.to_save())


# ---------------------------------------------------------------- the break between shifts

## You are at your pizza place and the shift is over: everything stops, and the game is saved.
func _open_break() -> void:
	if nodMap.bolFull or nodTeleport.visible or get_tree().paused:
		nodHome.bolOffered = false # In a moment, then.
		return
	nodPhone.put_away()
	nodPhone.fltRaised = 0.0
	nodPhone.visible = false # Paused, it would stop half way down.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	nodCamera.bolLooking = false
	if nodHome.objHome != null and nodDelivery.carried() == 0:
		_use_base(nodHome.nearest_base()) # The one you are at; with its orders still on you, you go on from the other.
	var bolSaved: bool = _save_game()
	bolHasSave = bolHasSave or bolSaved
	get_tree().paused = true
	nodBreak.open(nodNightClock, nodDelivery, bolSaved)


func _close_break() -> void:
	nodBreak.hide()
	get_tree().paused = false
	nodPlayer.capture_mouse()


func _on_shift_started(intShift: int) -> void:
	if intShift == 0:
		nodWeather.new_night()
	fltLookWait = 0.0
	_say_shift(intShift)


func _say_shift(intShift: int) -> void:
	nodPlayer.say("%s. Shift %d begins" % [NightSettings.watch_text(nodNightClock.hour()), intShift + 1], 6.0)


func _back_to_title() -> void:
	if MissionTry.is_on():
		_leave_for_title()
		return
	nodPause.hide()
	var bolYes: bool = await nodConfirm.ask("Back to title?")
	if not bolYes:
		nodPause.show()
		return
	_leave_for_title()


## Or for the mission editor, if you came from there.
func _leave_for_title() -> void:
	get_tree().paused = false
	GameSettings.save_settings()
	get_tree().change_scene_to_file(MissionTry.STR_EDITOR if MissionTry.is_on() else STR_TITLE_SCENE)


## Back to the start: the origin back at zero and the camera where it began.
func _to_start() -> void:
	nodCamera.vc3Velocity = Vector3.ZERO
	nodOrigin.teleport(vc3StartPosition.x, vc3StartPosition.z)
	nodCamera.global_position = vc3StartPosition - Vector3(float(nodOrigin.intOriginX), 0.0, float(nodOrigin.intOriginZ))
	nodCamera.look_toward(nodCamera.global_position + (vc3StartLookAt - vc3StartPosition))
	nodStreamer.clear_all()
	nodPlayer.on_teleport(vc3StartPosition.x, vc3StartPosition.z)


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

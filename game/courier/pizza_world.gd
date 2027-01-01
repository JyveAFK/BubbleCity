class_name PizzaWorld
extends CityWorld
## The pizza game's world, the root of game/world.tscn: the city (CityWorld) with you, your pizza place, the deliveries, the news, missions,
## factions, garages and everything on the screen. The vehicles that drive and fly about come from GameLinks.
##
## Keys besides the city's (CityControls): Esc pauses (PauseMenu).
## A night with shifts begins at the StartScreen: pick a vehicle and a loadout, and you start at your pizza
## place. Any other night begins with the fly camera. With a mission to try out from the mission editor (MissionTry) it goes straight to that.
## F goes down to the street and back up (CityPlayer, M5): on foot, by bicycle, hoverbike or
## car. M opens the full map (CityMapView). Tab holds up the phone (CityPhone), which also hides the minimap:
## your orders, the map, your vehicles (and garages), the factions and the news; the game runs on behind it.
## bolDebugTools also brings G: an order near you in your bag, with the way to it on the map (CityDelivery), and in the phone's News a button to
## start each kind of event.

const STR_TITLE_SCENE: String = "res://game/title.tscn"

## The news events. Left empty: res://game/news/news_settings.tres.
@export var resNews: NewsSettings
## The deliveries: distances, times, pay. Left empty: res://game/courier/delivery_settings.tres.
@export var resDelivery: DeliverySettings
## Vehicle prices, pizza boxes, loadouts. Left empty: res://game/loadout/loadout_settings.tres.
@export var resLoadout: LoadoutSettings
## The trinkets. Left empty: res://game/trinkets/trinket_settings.tres.
@export var resTrinkets: TrinketSettings
## How often jobs come. Left empty: game/missions/mission_settings.tres. The missions themselves are files (MissionLibrary).
@export var resMissions: MissionSettings
## The factions, what crashes and driving cost, and what garages charge. Left empty: the .tres files of
## the same names in bubble_city/world and neon_vehicles/player.
@export var resFactions: FactionSettings
@export var resWear: WearSettings
@export var resGarage: GarageSettings
## Sparks, shaking, steam and the like. Left empty: res://game/juice/juice_settings.tres.
@export var resJuice: JuiceSettings

## You: nodRider, as the game knows them.
var nodPlayer: CityPlayer
var nodPause: PauseMenu
var nodConfirm: ConfirmPopup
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
## The saved game this world carries on from (SavedGame.night), or empty.
var dicSaved: Dictionary = {}


# ---------------------------------------------------------------- what the city asks for (CityWorld)

func _make_clock() -> NightClock:
	if resNight == null:
		resNight = NightSettings.load_shared()
	var nodClock: NightClock = NightClock.new()
	nodClock.name = "NightClock"
	nodClock.setup(resNight, int(CityNight.TimeOfNight.FULL_NIGHT) if MissionTry.is_on() else GameSettings.intTimeOfNight)
	if MissionTry.is_on():
		nodClock.skip_to(MissionTry.start_at(resNight))
	elif SavedGame.bolContinue and nodClock.has_shifts():
		dicSaved = SavedGame.night()
	SavedGame.bolContinue = false
	PlayerVehicles.load_own(CourierKit.bought_files(dicSaved.get("kit", {})))
	if not dicSaved.is_empty():
		nodClock.restore(int(dicSaved["night"]), int(dicSaved["shift"]), int(dicSaved["seed"]))
	nodClock.shift_started.connect(_on_shift_started)
	return nodClock


func _weather_choice() -> int:
	return MissionTry.weather() if MissionTry.is_on() else GameSettings.intWeather


func _make_rider() -> Rider:
	nodPlayer = _find_existing("CityPlayer") as CityPlayer
	if nodPlayer == null:
		nodPlayer = CityPlayer.new()
		nodPlayer.name = "CityPlayer"
		add_child(nodPlayer)
	nodPlayer.setup(objLayout, nodOrigin, nodCamera, nodStreamer, nodTrains)
	return nodPlayer


func _add_game() -> void:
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
	nodCisterns.setup(nodOrigin, nodStreamer, nodPlayer)
	nodNews.started.connect(func(objEvent: NewsEvent) -> void:
		if objEvent.resKind.bolFlood:
			nodCisterns.begin(objEvent))
	nodNews.ended.connect(nodCisterns.end)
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
	nodWear.setup(resWear, nodPlayer)
	nodWear.cbSpoil = _spoil
	nodPlayer.nodWear = nodWear
	nodOrigin.origin_shifted.connect(nodWear.on_origin_shifted)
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


func _add_to_ui(nodLayer: CanvasLayer) -> void:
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


func _first_makers() -> Array[Callable]:
	return [nodPlayer.make_bodies, nodWear.make_ready, nodStreetThings.make_ready]


func _update_game(fltDelta: float) -> void:
	if nodPlayer.bolPlaying and nodNightClock.bolRunning and not nodPlayer.bolRiding and not Rides.is_car(nodPlayer.intMode):
		_spoil_suit(objKit.objTrinkets.get_wet(nodWeather.rain(), fltDelta))


func _storm() -> float:
	return nodNews.nodDust.thick() if nodNews != null else 0.0


func _air_sight() -> float:
	return NewsDust.sight(_storm())


func _air_tint(colFog: Color) -> Color:
	return NewsDust.tint(colFog, _storm())


func _air_over_sky() -> float:
	return _storm() * 0.9


func _keys_text() -> Array[String]:
	var arrLines: Array[String] = [
		"F street / fly  ·  E on / off  ·  Tab phone  ·  V lock the view (driving)  ·  M map",
		"B borders  ·  T teleport  ·  U underground %s  ·  R ride  ·  1 / 2 / 3 jump 10 / 100 / 1000 km  ·  F3 hide" % ("ON" if nodCamera.bolUnderground else "off"),
	]
	if bolDebugTools:
		arrLines.append("Debug: G an order near you and the way there")
	return arrLines


func _game_key(evInput: InputEvent) -> bool:
	if nodMap.bolFull:
		if evInput.is_action_pressed("city_pause") or evInput.is_action_pressed("city_map"):
			get_viewport().set_input_as_handled()
			nodMap.close_full()
		return true
	if evInput.is_action_pressed("city_phone"):
		# At a garage it comes up at your vehicles, and where you can take orders, at them.
		if not nodPhone.bolUp and nodGarages.vehicle() != Rides.Mode.FOOT:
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
	elif evInput.is_action_pressed("city_ride") and nodPlayer.bolPlaying:
		nodPlayer.toggle_ride()
		fltHudWait = 0.0
	else:
		return false
	return true


func _open_teleport() -> void:
	nodPhone.put_away()
	nodPlayer.bolInputEnabled = false
	super()


func _on_teleport_closed() -> void:
	super()
	nodPlayer.bolInputEnabled = true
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


func _on_shift_started(intShift: int) -> void:
	super(intShift)
	_say_shift(intShift)


# ---------------------------------------------------------------- what happens to you

## What a crash does to the pizzas you carry; words for it, or none.
func _spoil(fltSpoilt: float, objHit: VehicleHit) -> String:
	return nodDelivery.spoil(fltSpoilt, objHit) if GameSettings.bolCrashPizzas else ""


## Off the edge of a massive blimp: back on the ground, with whatever you carried spoiled.
func _on_fell() -> void:
	var bolCarried: bool = nodDelivery.units() > 0
	nodDelivery.spoil(100.0, VehicleHit.new())
	for nodRunner: MissionRunner in arrRunners:
		nodRunner.fell()
	nodPlayer._respawn("You fell off the blimp, and your pizza is spoiled" if bolCarried else "You fell off the blimp")


func _spoil_suit(bolSpoilt: bool) -> void:
	if bolSpoilt:
		nodPlayer.say("Your suit is ruined: no more corporate tips this shift", 6.0)


## A flood brings a downpour with it.
func _rain_for_news() -> void:
	nodWeather.fltNewsRain = nodWeather.resSettings.fltDownpourStrength if nodNews.is_flood() else 0.0


# ---------------------------------------------------------------- menus and the map

## True while a menu, the full map or the loading cover is over the game.
func _is_covered() -> bool:
	return get_tree().paused or nodMap.bolFull or nodTeleport.visible or nodConfirm.visible or not nodCover.bolIsCleared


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


func _pause() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	nodCamera.bolLooking = false
	get_tree().paused = true
	nodPause.show()


func _resume() -> void:
	nodPause.hide()
	get_tree().paused = false
	nodPlayer.capture_mouse()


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

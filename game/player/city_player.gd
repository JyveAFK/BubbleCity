class_name CityPlayer
extends Node3D
## Getting around the city (M5): on foot (and swimming), by bicycle, hoverbike, car, jetski or
## microlight. The world starts with the fly camera; F steps down to the nearest street (or, over a highway, onto it; below the
## ground, to the floor under the camera) on foot, and F again flies off. Over open water, F starts you
## swimming instead. No vehicle comes by itself: each is called with the phone.
##
## This node owns the person and the vehicles, passes them the keys and pad, gets on and
## off, and carries the world's FlyCamera behind whichever is in use. The camera stays the one
## everything else follows (streaming, floating origin, trains, compass).
##
## - Bodies only move where the city under them has its collision; until then they are held.
## - Water: on foot you swim, the hoverbike and the jet bikes float over it and the jetski only goes there. What
##   has wheels sinks, and you are put back on the nearest road.
## - The microlight comes to the nearest road with room for its wings, or to a roof or open ground.
##   In the water it is lost like the car.
## - The cars and vans stay out of the drains: posts and railings keep it out of the trenches, and if it
##   gets below the ground some other way it is put back on the road.
## - In a vehicle the view swings back behind it slowly once you stop looking round; V locks it
##   where you have put it, turning with the vehicle, until V again or you get off.
## - The vehicles only come when asked for on the phone (CityPhone): why_not() says if one can't,
##   bring_vehicle() brings it. One then stays where you leave it, until a teleport.
## - Positions that must last (where to be put, the last safe spot) are world metres; the rest
##   are scene positions, moved with the floating origin.
##
## Your own models: the Models dock (ModelOverride, see OwnModels and docs/OWN_MODELS.md).

## One of the traffic's cars has hit your vehicle, or you it (knock, nudge).
signal knocked(objHit: VehicleHit)
## A vehicle's body has been made, the first time it is wanted.
signal vehicle_made(intWhich: int)

## LENT: whichever vehicle from the vehicle editor a mission lends you (Mission.strLend). Never yours to keep, so never saved.
## The numbers are in saved games and in the missions' files: put a new one at the end. Yours from the vehicle editor that are for sale
## are numbered after these (PlayerVehicles.load_own): go through them all with vehicles(), and ask name_of() for names.
enum Mode { FOOT, BICYCLE, HOVERBIKE, CAR, JETSKI, MICROLIGHT, COUPE, WEDGE, BIG_VAN, OFF_ROADER,
	LONG_BUGGY, SMALL_TRUCK, SIX_WHEEL_VAN, GIANT_CAMPER, TINY_JET_CAR, STRETCHED_VAN, SCRAMBLER, FAT_TYRE_BIKE,
	BIG_WHEEL_BIKE, SLEEK_BIKE, LIGHT_BIKE, JET_BIKE, JET_POD, LENT, HEARSE, HAULER, TANKER,
	INTERCEPTOR, DRAGSTER, SALT_RACER, ENGINE_RACER, ARMOURED_COUPE, ROVER_BUGGY }

const STR_NAMES: Array[String] = ["on foot", "bicycle", "hoverbike", "car", "jetski", "microlight", "coupe", "wedge", "big van", "4WD van",
	"long buggy", "small truck", "six wheel van", "giant camper", "tiny jet car", "stretched van", "scrambler", "fat tyre bike",
	"big wheel bike", "sleek bike", "light bike", "jet bike", "jet pod", "lent vehicle", "hearse", "hauler", "tanker",
	"interceptor", "dragster", "salt racer", "engine racer", "armoured coupe", "rover buggy"]
const ARR_VEHICLES: Array[int] = [Mode.BICYCLE, Mode.HOVERBIKE, Mode.CAR, Mode.COUPE, Mode.WEDGE, Mode.BIG_VAN, Mode.OFF_ROADER, Mode.HEARSE, Mode.JETSKI, Mode.MICROLIGHT,
	Mode.SCRAMBLER, Mode.FAT_TYRE_BIKE, Mode.BIG_WHEEL_BIKE, Mode.SLEEK_BIKE, Mode.LIGHT_BIKE, Mode.LONG_BUGGY,
	Mode.SMALL_TRUCK, Mode.SIX_WHEEL_VAN, Mode.GIANT_CAMPER, Mode.TINY_JET_CAR, Mode.STRETCHED_VAN, Mode.HAULER, Mode.TANKER, Mode.JET_BIKE, Mode.JET_POD,
	Mode.INTERCEPTOR, Mode.DRAGSTER, Mode.SALT_RACER, Mode.ENGINE_RACER, Mode.ARMOURED_COUPE, Mode.ROVER_BUGGY, Mode.LENT]
## The ones with stripes to pick (CourierKit.stripes), and which of the traffic's models each is.
const DIC_STRIPED: Dictionary[int, int] = {Mode.COUPE: TrafficModels.Kind.COUPE, Mode.WEDGE: TrafficModels.Kind.WEDGE,
	Mode.BIG_VAN: TrafficModels.Kind.CRUISER_VAN, Mode.OFF_ROADER: TrafficModels.Kind.LIFTED_VAN}
## The next arrays are for the first ten: the rest have a row in PlayerVehicles (camera_for(), _reach() and so on have both).
## By Mode: the camera's distance, the extra distance at speed, and how high over the body's
## origin it looks, metres.
const ARR_CAM_DISTANCE: Array[float] = [3.6, 4.8, 6.0, 8.0, 6.2, 12.0, 8.0, 7.6, 9.8, 9.6]
const ARR_CAM_FAST: Array[float] = [0.6, 1.5, 4.0, 4.0, 4.0, 4.0, 4.2, 5.0, 3.6, 3.6]
const ARR_CAM_HEIGHT: Array[float] = [1.55, 1.5, 0.9, 1.7, 1.3, 2.0, 1.65, 1.5, 2.3, 2.5]
## How close to a vehicle's middle you must be to get on, and how far to its side and its ends
## you get off, metres.
const ARR_REACH: Array[float] = [0.0, 2.2, 2.6, 3.6, 2.8, 3.2, 3.6, 3.6, 4.0, 3.8]
const ARR_SIDE: Array[float] = [0.0, 0.95, 1.1, 1.95, 1.3, 1.6, 1.95, 1.95, 2.2, 2.25]
const ARR_END: Array[float] = [0.0, 1.4, 1.8, 2.9, 2.0, 2.6, 3.0, 2.95, 3.4, 3.2]
## Where each is parked when they are brought to you, metres ahead (negative: behind). On foot
## or a bike, and in a car or van. (The jetski comes to your side in the water: _bring_jetski. The
## microlight: _microlight_spot.)
const ARR_PARK: Array[float] = [0.0, 3.5, -4.0, 9.0, 0.0, 9.0, 9.0, 9.0, 9.0, 9.0]
const ARR_PARK_CAR: Array[float] = [0.0, -5.0, -8.5, 9.0, 0.0, 10.0, 9.0, 9.0, 9.5, 9.5]
## Faster than this (m/s) you can't get off.
const FLT_GET_OFF_SPEED: float = 4.0
## This far below the ground counts as underground, metres.
const FLT_UNDERGROUND: float = 2.5
## In a vehicle the view stays where you turned it this long after you last looked round, seconds.
const FLT_LOOK_HOLD: float = 1.5
## Then it drifts back behind: the share of the way it goes a second, its fastest (radians a
## second), and how long it takes to get going, seconds. Smaller, smaller and longer: gentler.
const FLT_DRIFT: float = 0.9
const FLT_DRIFT_MAX: float = 0.6
const FLT_DRIFT_START: float = 1.0
const FLT_CAM_PITCH: float = -0.2
const FLT_MOUSE_TURN: float = 0.0025
## Radians a second with the pad's right stick.
const FLT_STICK_TURN: float = 2.6
## The other places a vehicle called on its own may stand, if its usual one (ARR_PARK) is taken:
## this much further out, metres.
const FLT_PARK_FURTHER: float = 5.0
const FLT_PARK_PAST_TRUCK: float = 11.0
## The microlight comes to a road up to this far away; and it likes this much clear road (or roof)
## ahead of it to take off, metres.
const FLT_RUNWAY_REACH: float = 60.0
const FLT_RUNWAY: float = 30.0
## The height over the ground that has to be clear there: the wing's, metres.
const FLT_RUNWAY_OVER: float = 2.6
## Seconds in the water before being put back on the road.
const FLT_SINK_TIME: float = 1.2
## Seconds to wait for the city at a new spot before giving up.
const FLT_WAIT_MAX: float = 60.0
## Falling below the ground (or the water) with nothing solid this far down means it has gone through
## the world, metres; after this long it is put back, seconds.
const FLT_NOTHING_BELOW: float = 150.0
const FLT_FALL_MAX: float = 0.25
## In the water the camera stays this far over the surface, and looks this far over it, metres.
const FLT_CAM_OVER_WATER: float = 0.35
const FLT_CAM_SWIM_HEIGHT: float = 0.55
## Near the water's edge, water within this distance still counts: the walls stand up to a metre or
## two off the exact line, metres.
const FLT_WATER_EDGE: float = 3.0
## In a manhole the view is from inside the shaft: this far over the feet going down, and this far under them coming up,
## metres. It takes this long to get there and back, seconds.
const FLT_LADDER_OVER: float = 2.9
const FLT_LADDER_UNDER: float = 1.5
const FLT_LADDER_EASE: float = 0.45
## How far under the street the view is clear of the cover, metres.
const FLT_LADDER_COVER: float = 0.35
## Coming up, it starts beside the ladder's foot, this far out and this far over the floor, and is under you by the time
## you are the third and fourth over the floor, metres.
const FLT_LADDER_BESIDE: float = 1.3
const FLT_LADDER_LOW: float = 0.35
const FLT_LADDER_IN_FROM: float = 0.8
const FLT_LADDER_IN_BY: float = 3.6
## With this little to go up, your head is over the street, and the view is the usual one again, metres.
const FLT_LADDER_OUT: float = 1.3

## Used when the Models dock has none of yours.
@export var scnPerson: PackedScene
@export var scnBicycle: PackedScene
@export var scnHoverbike: PackedScene
@export var scnCar: PackedScene
@export var scnJetski: PackedScene
@export var scnMicrolight: PackedScene

## How each vehicle drives. Edit and save these files in the Inspector (try them out in
## game/player/test/vehicle_test.tscn).
@export var resBicycle: CarHandling = preload("res://game/player/handling/bicycle.tres")
@export var resHoverbike: HoverbikeHandling = preload("res://game/player/handling/hoverbike.tres")
@export var resCar: CarHandling = preload("res://game/player/handling/car.tres")
@export var resJetski: JetskiHandling = preload("res://game/player/handling/jetski.tres")
@export var resMicrolight: MicrolightHandling = preload("res://game/player/handling/microlight.tres")
@export var resCoupe: CarHandling = preload("res://game/player/handling/coupe.tres")
@export var resWedge: CarHandling = preload("res://game/player/handling/wedge.tres")
@export var resBigVan: CarHandling = preload("res://game/player/handling/big_van.tres")
@export var resOffRoader: CarHandling = preload("res://game/player/handling/off_roader.tres")

var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: FlyCamera
var nodStreamer: CityStreamer
## Something holds the vehicle back this tick (slow_to): no more throttle until it is slow enough.
var bolSlowed: bool = false
## The flood in the streets, or null.
var nodFlood: NewsFlood = null
## The flood's water in the cisterns under the parks, or null.
var nodCisterns: CityCisterns = null
var nodTrains: CityTrains
## The top of a massive blimp, or null.
var nodDeck: BlimpDeck = null
## The vehicles' damage and fuel, or null: they never wear.
var nodWear: VehicleWear = null
var objSteer: SteerRamp = SteerRamp.new()
## Which vehicles are yours, or null: all of them.
var objKit: CourierKit = null

var nodWalker: WalkController
var nodBicycle: BicycleController
var nodHoverbike: HoverBikeController
## The car, coupe, wedge and vans, by Mode, and of PlayerVehicles the cars and motorbikes that have been made.
var dicCars: Dictionary[int, CarController] = {}
## The jet bikes among PlayerVehicles that have been made.
var dicHovers: Dictionary[int, HoverBikeController] = {}
var nodJetski: JetskiController
var nodMicrolight: MicrolightController
## By Mode: the model (its "Rider" and "Headlight" are switched), and whether it stands
## somewhere in the world yet. PlayerVehicles have none, and no body, until one is wanted (make_vehicle).
var arrModels: Array[Node3D] = []
var arrPlaced: Array[bool] = []
var intMode: int = Mode.FOOT
## Off while a popup or the full map has the keys.
var bolInputEnabled: bool = true
## On while the phone is up: the mouse is its, so it doesn't turn the view. The keys still drive.
var bolMouseFree: bool = false
## True on the ground (F), false with the fly camera.
var bolPlaying: bool = false
var bolRiding: bool = false

# --- being put somewhere (place_at) ---
var bolWaiting: bool = false
var fltPlaceX: float = 0.0
var fltPlaceZ: float = 0.0
## Look for a floor below this height; NAN: at the street.
var fltPlaceY: float = NAN
var fltPlaceHeading: float = 0.0
## A highway under the spot and below this height comes before the streets; NAN: streets only.
var fltPlaceOver: float = NAN
var bolPlaceRoad: bool = false
## Say how to call a vehicle once you stand there (F).
var bolPlaceHint: bool = false
## Open water at the spot comes before the streets: start swimming there (F, teleport).
var bolPlaceWater: bool = false
var fltWaited: float = 0.0
var intSettle: int = 0

# --- held over a cell with no collision yet ---
var bolHeld: bool = false
var vc3HeldVelocity: Vector3 = Vector3.ZERO
var vc3HeldSpin: Vector3 = Vector3.ZERO

var fltSink: float = 0.0
var fltFalling: float = 0.0
var fltSafeWait: float = 0.0
var bolHasSafe: bool = false
var fltSafeX: float = 0.0
var fltSafeY: float = 0.0
var fltSafeZ: float = 0.0

var fltCamYaw: float = 0.0
var fltCamPitch: float = FLT_CAM_PITCH
var fltCamDistance: float = 4.0
## In a manhole: how far the view has gone over from behind you (0) to the shaft (1), and where it is from there.
var fltLadder: float = 0.0
var vc3LadderCam: Vector3 = Vector3.ZERO
var fltLadderPitch: float = 0.0
var fltLookHold: float = 0.0
## In a vehicle the view is these two together: the way it goes by itself, following the vehicle
## (radians, world), and how far you have looked round from that.
var fltCamBehind: float = 0.0
var fltLookYaw: float = 0.0
## V: the view stays as far round as you put it.
var bolViewLocked: bool = false
## How far the drift back has got going, 0 to 1.
var fltDrift: float = 0.0
## The floating origin has just moved everything, the camera too (see _on_origin_shifted).
var bolShifted: bool = false

var nodPrompt: Label
var strMessage: String = ""
var fltMessage: float = 0.0
var fltUiWait: float = 0.0


func _init() -> void:
	arrPlaced.resize(PlayerVehicles.count())
	arrPlaced.fill(false)


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: FlyCamera, nodStreamerIn: CityStreamer, nodTrainsIn: CityTrains) -> void:
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodTrains = nodTrainsIn
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


## The prompt line at the bottom of the screen (the speed and the rest are Dials').
func make_ui(nodLayer: CanvasLayer) -> void:
	nodPrompt = _bottom_label(nodLayer, 18, 44.0)
	say("%s: get down to the street" % GameSettings.prompt_text("city_play"), 15.0)


static func _bottom_label(nodLayer: CanvasLayer, intSize: int, fltUp: float) -> Label:
	var nodLabel: Label = Ui.text("", intSize)
	nodLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodLabel.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	nodLabel.add_theme_constant_override("shadow_offset_x", 1)
	nodLabel.add_theme_constant_override("shadow_offset_y", 1)
	nodLabel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodLabel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nodLabel.offset_top = -fltUp
	nodLabel.offset_bottom = -fltUp + 36.0
	nodLayer.add_child(nodLabel)
	return nodLabel


## A line at the bottom of the screen for a few seconds.
func say(strText: String, fltSeconds: float = 3.0) -> void:
	strMessage = strText
	fltMessage = fltSeconds
	fltUiWait = 0.0


## The camera's distance, the extra at speed, and how high over the origin it looks, metres.
static func camera_for(intWhich: int) -> Vector3:
	return PlayerVehicles.camera(intWhich) if PlayerVehicles.has(intWhich) else Vector3(ARR_CAM_DISTANCE[intWhich], ARR_CAM_FAST[intWhich], ARR_CAM_HEIGHT[intWhich])


static func _reach(intWhich: int) -> float:
	return maxf(PlayerVehicles.half(intWhich).y + 0.9, 2.4) if PlayerVehicles.has(intWhich) else ARR_REACH[intWhich]


static func _side(intWhich: int) -> float:
	return PlayerVehicles.half(intWhich).x + (0.95 if PlayerVehicles.is_car(intWhich) else 0.65) if PlayerVehicles.has(intWhich) else ARR_SIDE[intWhich]


static func _end(intWhich: int) -> float:
	return PlayerVehicles.half(intWhich).y + 0.55 if PlayerVehicles.has(intWhich) else ARR_END[intWhich]


# ---------------------------------------------------------------- on the ground, or flying

## F: down to the street, or off with the fly camera again.
func toggle_play() -> void:
	if bolRiding:
		return
	if bolPlaying:
		stop_playing()
		return
	_take_over()
	var vc3Cam: Vector3 = nodCamera.global_position
	var fltX: float = nodOrigin.world_x(vc3Cam.x)
	var fltZ: float = nodOrigin.world_z(vc3Cam.z)
	# Over water, being put in it comes before going back to someone further off on land.
	var fltNear: float = 30.0 if in_water() or is_nan(CityGen.water_height(fltX, fltZ)) else 12.0
	if arrPlaced[intMode] and _body(intMode).global_position.distance_to(vc3Cam) < fltNear:
		var arrDeck: Array[float] = _highway_below(fltX, fltZ, vc3Cam.y)
		if arrDeck.is_empty() or _body(intMode).global_position.y > arrDeck[2] - 2.5:
			_set_live(intMode, true) # Still right here (not under the highway the camera is over): carry on.
			return
	if arrPlaced[intMode] and intMode != Mode.FOOT:
		_set_live(intMode, false)
		if intMode == Mode.MICROLIGHT and not nodMicrolight.is_on_floor():
			_put_away(intMode) # Left in the air.
	_use(Mode.FOOT)
	if vc3Cam.y < CityGen.ground_height(fltX, fltZ) - FLT_UNDERGROUND:
		place_at(fltX, fltZ, vc3Cam.y, false)
	else:
		place_at(fltX, fltZ, NAN, true, vc3Cam.y, true)
	bolPlaceHint = true


## From the fly camera to being someone on the ground.
func _take_over() -> void:
	make_bodies()
	bolPlaying = true
	fltMessage = 0.0 # The hint to press F, if it is still up.
	nodCamera.bolFrozen = true
	nodCamera.vc3Velocity = Vector3.ZERO
	nodCamera.bolLooking = false
	nodCamera.set_process_unhandled_input(false)
	capture_mouse()
	_set_view(nodCamera.fltYaw)


## A shift begins: in the pizza place's bay, on this vehicle, along the street (vc2Out: the way out of
## its door). The microlight's wings need the road, and so does everything where there is no pizza place
## (vc2Out zero). The jetski can't stand there, so then you are on foot. If you are at the door on it
## already, nothing moves; another one you came on is put away, for the phone to bring.
func start_shift(intWhich: int, fltX: float, fltZ: float, vc2Out: Vector2) -> void:
	var bolWas: bool = bolPlaying
	if not bolPlaying:
		_take_over()
	if objKit != null:
		for nodModel: Node3D in arrModels:
			if nodModel != null:
				PlayerModels.fit_box(nodModel, objKit.resBox)
		wear_stripes()
		fit_upgrades()
		wear_trinkets()
		wear_liveries()
	var intOn: int = Mode.FOOT if intWhich == Mode.JETSKI else intWhich
	var vc3At: Vector3 = _body(intMode).global_position
	if bolWas and not bolWaiting and intMode == intOn and Vector2(nodOrigin.world_x(vc3At.x) - fltX, nodOrigin.world_z(vc3At.z) - fltZ).length() < CityHome.FLT_THERE:
		return
	_leave_jetski()
	if intMode != Mode.FOOT:
		_put_away(intMode)
	_use(intOn)
	if vc2Out == Vector2.ZERO or intOn == Mode.MICROLIGHT:
		place_at(fltX, fltZ, NAN, true)
		return
	var fltOut: float = CityHome.FLT_BAY_LONG if PlayerVehicles.is_long(intOn) else CityHome.FLT_BAY
	place_at(fltX + vc2Out.x * fltOut, fltZ + vc2Out.y * fltOut, NAN, false)
	# With the traffic: the shop on the right, or on the left where they drive on the left.
	fltPlaceHeading = atan2(vc2Out.y, -vc2Out.x) + (PI if objLayout.resSettings.bolDriveOnLeft else 0.0)


func stop_playing() -> void:
	if not bolPlaying:
		return
	bolPlaying = false
	bolWaiting = false
	bolHeld = false
	_set_live(intMode, false)
	var vc3Cam: Vector3 = nodCamera.global_position
	if not in_water() and vc3Cam.y < CityGen.ground_height(nodOrigin.world_x(vc3Cam.x), nodOrigin.world_z(vc3Cam.z)) + nodCamera.fltMinClearance:
		nodCamera.bolUnderground = true
	nodCamera.bolFrozen = false
	nodCamera.set_process_unhandled_input(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Takes the mouse for looking round (after a menu, too).
func capture_mouse() -> void:
	if bolPlaying and not bolMouseFree:
		GameSettings.capture_mouse()


## Puts whoever is playing at world x, z as soon as the city there is solid. fltY NAN: on the
## street; otherwise on the first floor below that height. bolRoad: on the nearest road to it.
## fltOver (with bolRoad): on a highway instead, if there is
## one there below this height. bolWater (with bolRoad): in the water instead, if it is open there.
func place_at(fltX: float, fltZ: float, fltY: float, bolRoad: bool, fltOver: float = NAN, bolWater: bool = false) -> void:
	_set_live(intMode, false)
	fltPlaceX = fltX
	fltPlaceZ = fltZ
	fltPlaceY = fltY
	fltPlaceOver = fltOver
	fltPlaceHeading = fltCamYaw
	bolPlaceRoad = bolRoad
	bolPlaceHint = false
	bolPlaceWater = bolWater
	bolWaiting = true
	bolHeld = false
	fltWaited = 0.0
	intSettle = 0
	fltSink = 0.0
	fltFalling = 0.0


## The world moved the camera to world x, z (teleport, jump, restart).
func on_teleport(fltX: float, fltZ: float) -> void:
	bolHasSafe = false
	if nodWalker == null:
		return
	if bolPlaying and not bolRiding:
		_leave_jetski()
		place_at(fltX, fltZ, NAN, true, NAN, true)
	# The vehicles left behind are gone until the phone brings them; the one you are on comes along.
	for intI: int in vehicles():
		if not bolPlaying or intI != intMode:
			_put_away(intI)


# ---------------------------------------------------------------- the bodies

## Makes them, out of sight, if they are not there yet.
func make_bodies() -> void:
	if nodWalker != null:
		return
	nodWalker = WalkController.new()
	nodWalker.name = "Walker"
	nodBicycle = BicycleController.new()
	nodBicycle.name = "Bicycle"
	nodHoverbike = HoverBikeController.new()
	nodHoverbike.name = "Hoverbike"
	nodHoverbike.cbWaterHeight = func(vc3At: Vector3) -> float: return _or_flood(vc3At, _water_under(vc3At))
	for intCar: int in vehicles():
		if is_car(intCar) and not PlayerVehicles.has(intCar):
			var nodCar: CarController = CarController.new()
			nodCar.name = title_of(intCar).to_pascal_case()
			nodCar.bolMakeCamera = false
			dicCars[intCar] = nodCar
	nodJetski = JetskiController.new()
	nodJetski.name = "Jetski"
	nodJetski.cbWaterHeight = func(vc3At: Vector3) -> float: return _or_flood(vc3At, _water_near(vc3At))
	nodMicrolight = MicrolightController.new()
	nodMicrolight.name = "Microlight"
	nodMicrolight.cbWaterHeight = _water_under
	nodWalker.cbWaterHeight = func(vc3At: Vector3) -> float: return _or_flood(vc3At, _water_near(vc3At))
	var arrRolling: Array[CarController] = dicCars.values()
	arrRolling.append(nodBicycle)
	for nodRolling: CarController in arrRolling:
		nodRolling.bolPlayerControlled = false
		nodRolling.bolUseOverride = true
		# The traffic (TrafficDraw) is on a layer of its own: solid to all of these, but not ground.
		nodRolling.intBallMask |= TrafficDraw.INT_LAYER
	resBicycle.apply_to(nodBicycle)
	resHoverbike.apply_to(nodHoverbike)
	for intCar: int in dicCars:
		_handling(intCar).apply_to(dicCars[intCar])
	resJetski.apply_to(nodJetski)
	resMicrolight.apply_to(nodMicrolight)
	nodMicrolight.fltRefuelSeconds = 0.0 # Here a garage fills it up.
	arrModels.clear()
	arrModels.resize(PlayerVehicles.count())
	for intI: int in range(PlayerVehicles.INT_FIRST):
		_dress(intI)
	wear_stripes()
	fit_upgrades()
	wear_trinkets()


## Every vehicle as its handling file has it, with what the engine part fitted to it changes.
func fit_upgrades() -> void:
	if objKit == null or nodWalker == null:
		return
	for intI: int in vehicles():
		if _body(intI) != null:
			_fit(intI)
	if nodWear != null:
		nodWear.fit_tank()


## The same for one vehicle that has a body.
func _fit(intWhich: int) -> void:
	_handling(intWhich).apply_to(_body(intWhich))
	if intWhich == Mode.MICROLIGHT:
		nodMicrolight.fltRefuelSeconds = 0.0 # Here a garage fills it up.
	var resEngine: VehicleUpgrade = engine_on(intWhich)
	if resEngine == null:
		return
	var nodRolling: CarController = _rolling(intWhich)
	if nodRolling != null:
		nodRolling.fltBoostMultiplier *= resEngine.fltBoost
		nodRolling.fltGrip *= resEngine.fltGrip
		nodRolling.fltSideGrip *= resEngine.fltGrip
		nodRolling.fltKerbHeight *= resEngine.fltKerb
	elif is_hover(intWhich):
		_hovering(intWhich).fltBoostMultiplier *= resEngine.fltBoost
	elif intWhich == Mode.JETSKI:
		nodJetski.fltBoostMultiplier *= resEngine.fltBoost
	elif intWhich == Mode.MICROLIGHT:
		nodMicrolight.fltMinSink *= resEngine.fltSink
		nodMicrolight.fltStallSpeed *= resEngine.fltStall
		nodMicrolight.fltFuelSeconds /= maxf(resEngine.fltBurns, 0.01)


## The engine part and the gadget on a vehicle, or null.
func engine_on(intWhich: int) -> VehicleUpgrade:
	return objKit.engine_on(intWhich) if objKit != null else null


func gadget_on(intWhich: int) -> VehicleUpgrade:
	return objKit.gadget_on(intWhich) if objKit != null else null


## Shows what you wear on you and on the riders.
func wear_trinkets() -> void:
	if objKit == null:
		return
	for nodModel: Node3D in arrModels:
		if nodModel != null:
			TrinketLooks.dress(nodModel, objKit.objTrinkets)


## Makes one of PlayerVehicles, out of sight, if it isn't there yet. Not all at the start: they would take a second or two together.
func make_vehicle(intWhich: int) -> void:
	if not PlayerVehicles.has(intWhich) or _body(intWhich) != null:
		return
	var nodBody: Node3D = PlayerVehicles.make_body(intWhich, nodHoverbike.cbWaterHeight)
	if nodBody is HoverBikeController:
		dicHovers[intWhich] = nodBody
	else:
		dicCars[intWhich] = nodBody
		dicCars[intWhich].intBallMask |= TrafficDraw.INT_LAYER
	nodBody.name = title_of(intWhich).to_pascal_case()
	_fit(intWhich)
	_dress(intWhich)
	if objKit != null and objKit.resBox != null:
		PlayerModels.fit_box(arrModels[intWhich], objKit.resBox)
	if objKit != null:
		TrinketLooks.dress(arrModels[intWhich], objKit.objTrinkets)
		_wear_livery(intWhich)
	for strPart: String in ["Rider", "Headlight"]:
		var nodPart: Node3D = arrModels[intWhich].find_child(strPart, true, false) as Node3D
		if nodPart != null:
			nodPart.visible = false
	vehicle_made.emit(intWhich)


## Gives a body its model and puts it in the world, out of sight.
func _dress(intWhich: int) -> void:
	var arrScenes: Array[PackedScene] = [scnPerson, scnBicycle, scnHoverbike, scnCar, scnJetski, scnMicrolight]
	var scnOwn: PackedScene = arrScenes[intWhich] if intWhich < arrScenes.size() else null
	arrModels[intWhich] = OwnModels.player(intWhich, scnOwn)
	var nodBody: Node3D = _body(intWhich)
	nodBody.add_child(arrModels[intWhich])
	# The world leaves physics interpolation off; these move in physics ticks, so they want it.
	nodBody.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_child(nodBody)
	if nodBody is CharacterBody3D:
		(nodBody as CharacterBody3D).collision_mask |= TrafficDraw.INT_LAYER | BlimpDeck.INT_LAYER
		(nodBody as CharacterBody3D).platform_floor_layers &= ~BlimpDeck.INT_LAYER # That carries by itself.
		if intWhich == Mode.MICROLIGHT or is_hover(intWhich):
			nodBody.set("intGroundMask", 1 | BlimpDeck.INT_LAYER)
	_set_live(intWhich, false)
	nodBody.visible = false
	_solid(intWhich, false)


## Puts the vehicles earned or lent in the colours of whoever they are from, or whoever's you painted them in.
func wear_liveries() -> void:
	for intI: int in range(arrModels.size()):
		if objKit != null and arrModels[intI] != null:
			_wear_livery(intI)


func _wear_livery(intWhich: int) -> void:
	SharedSheet.wear(arrModels[intWhich], intWhich, objKit.livery(intWhich))
	if [Mode.HOVERBIKE, Mode.JETSKI, Mode.MICROLIGHT].has(intWhich):
		PlayerModels.fit_livery(arrModels[intWhich], objKit.livery(intWhich))
	elif PlayerVehicles.has(intWhich) and intWhich != Mode.LENT:
		PlayerModels.fit_paint(arrModels[intWhich], intWhich, objKit.livery(intWhich))


## Puts the stripes picked for each vehicle on it.
func wear_stripes() -> void:
	for intI: int in DIC_STRIPED:
		if objKit != null and intI < arrModels.size():
			PlayerModels.fit_stripes(arrModels[intI], objKit.stripes(intI))


## What you are now: the walker, or the vehicle you are on.
func body() -> Node3D:
	return _body(intMode)


## In the car, or one of the others on four wheels.
static func is_car(intWhich: int) -> bool:
	return intWhich == Mode.CAR or DIC_STRIPED.has(intWhich) or PlayerVehicles.is_car(intWhich)


## On the hoverbike, or one of the jet bikes.
static func is_hover(intWhich: int) -> bool:
	return intWhich == Mode.HOVERBIKE or PlayerVehicles.is_hover(intWhich)


## What flies, or hovers high enough: the hoverbike, a jet bike or the microlight.
static func is_flyer(intWhich: int) -> bool:
	return intWhich == Mode.MICROLIGHT or is_hover(intWhich)


## On two wheels: the bicycle, or a motorbike.
static func is_two_wheeled(intWhich: int) -> bool:
	return intWhich == Mode.BICYCLE or PlayerVehicles.is_motorbike(intWhich)


## The vehicle kit's recipe for a vehicle, or null for the ones not made from it.
static func recipe_of(intWhich: int) -> VehicleRecipe:
	if PlayerVehicles.has(intWhich):
		return PlayerVehicles.recipe(intWhich)
	return TrafficModels.recipe(DIC_STRIPED[intWhich]) if DIC_STRIPED.has(intWhich) else null


## Every vehicle there is by number: ARR_VEHICLES, and yours from the vehicle editor that are for sale (PlayerVehicles.load_own).
static func vehicles() -> Array[int]:
	return PlayerVehicles.all()


## A vehicle's name at the start of a line: "Big van".
static func title_of(intWhich: int) -> String:
	return name_of(intWhich).left(1).to_upper() + name_of(intWhich).substr(1)


## The same in a line: "big van". Those from the vehicle editor have their own.
static func name_of(intWhich: int) -> String:
	if PlayerVehicles.is_own(intWhich):
		return PlayerVehicles.recipe(intWhich).strName
	return PlayerVehicles.resLent.strName if intWhich == Mode.LENT and PlayerVehicles.resLent != null else STR_NAMES[intWhich]


## Makes another recipe from the vehicle editor the one a mission lends (Mode.LENT), or none.
func lend(resRecipe: VehicleRecipe) -> void:
	if intMode == Mode.LENT:
		return
	if nodWalker != null and _body(Mode.LENT) != null:
		_put_away(Mode.LENT)
		_body(Mode.LENT).queue_free()
		arrModels[Mode.LENT] = null
		dicCars.erase(Mode.LENT)
		dicHovers.erase(Mode.LENT)
	PlayerVehicles.lend(resRecipe)


## How a vehicle drives.
func _handling(intWhich: int) -> VehicleHandling:
	if PlayerVehicles.has(intWhich):
		return PlayerVehicles.recipe(intWhich).handling()
	match intWhich:
		Mode.BICYCLE:
			return resBicycle
		Mode.HOVERBIKE:
			return resHoverbike
		Mode.JETSKI:
			return resJetski
		Mode.MICROLIGHT:
			return resMicrolight
		Mode.COUPE:
			return resCoupe
		Mode.WEDGE:
			return resWedge
		Mode.BIG_VAN:
			return resBigVan
		Mode.OFF_ROADER:
			return resOffRoader
	return resCar


## Where you are, a scene position: the camera's while you fly, when body() is null until you have been on
## the ground once, and afterwards is where you left it.
func where() -> Vector3:
	return body().global_position if bolPlaying and body() != null else nodCamera.global_position


func _body(intWhich: int) -> Node3D:
	match intWhich:
		Mode.BICYCLE:
			return nodBicycle
		Mode.HOVERBIKE:
			return nodHoverbike
		Mode.JETSKI:
			return nodJetski
		Mode.MICROLIGHT:
			return nodMicrolight
		Mode.FOOT:
			return nodWalker
	return dicHovers[intWhich] if dicHovers.has(intWhich) else dicCars.get(intWhich)


## The bicycle, a motorbike, a car or a van as a CarController, or null.
func _rolling(intWhich: int) -> CarController:
	return _body(intWhich) as CarController


## The hoverbike or a jet bike as a HoverBikeController, or null.
func _hovering(intWhich: int) -> HoverBikeController:
	return _body(intWhich) as HoverBikeController


## Takes a vehicle out of the world, until the phone brings it.
func _put_away(intWhich: int) -> void:
	_set_live(intWhich, false)
	arrPlaced[intWhich] = false
	if _body(intWhich) == null:
		return
	_body(intWhich).visible = false
	_solid(intWhich, false)


## Lets a body move, or stops it where it is.
func _set_live(intWhich: int, bolLive: bool) -> void:
	var nodBody: Node3D = _body(intWhich)
	if nodBody == null:
		return
	if intWhich == Mode.JETSKI:
		# Left alone it still bobs.
		nodJetski.set_live(bolLive)
		return
	var nodRolling: CarController = _rolling(intWhich)
	if nodRolling != null:
		if not bolLive:
			nodRolling.nodBall.linear_velocity = Vector3.ZERO
			nodRolling.nodBall.angular_velocity = Vector3.ZERO
			for nodPuff: Node in nodRolling.find_children("*", "GPUParticles3D", false, false):
				(nodPuff as GPUParticles3D).emitting = false
		nodRolling.nodBall.freeze = not bolLive
	elif not bolLive:
		(nodBody as CharacterBody3D).velocity = Vector3.ZERO
	nodBody.set_physics_process(bolLive)


## Whether other things bump into a body (off while it isn't anywhere, or you are on a vehicle).
func _solid(intWhich: int, bolSolid: bool) -> void:
	var nodRolling: CarController = _rolling(intWhich)
	var nodBody: CollisionObject3D = nodRolling.nodBall if nodRolling != null else _body(intWhich) as CollisionObject3D
	nodBody.collision_layer = 1 if bolSolid else 0


## Switches who you are: hides or shows the person, the riders and the headlights.
func _use(intNew: int) -> void:
	make_vehicle(intNew)
	intMode = intNew
	if objKit != null:
		objKit.ride(intMode)
	nodWalker.visible = intMode == Mode.FOOT
	_solid(Mode.FOOT, intMode == Mode.FOOT)
	for intI: int in vehicles():
		if arrModels[intI] == null:
			continue
		for strPart: String in ["Rider", "Headlight"]:
			var nodPart: Node3D = arrModels[intI].find_child(strPart, true, false) as Node3D
			if nodPart != null:
				nodPart.visible = intI == intMode
	fltSink = 0.0
	fltFalling = 0.0
	fltCamDistance = minf(fltCamDistance, camera_for(intMode).x)
	# From the way you were looking it swings behind at once: only looking round holds it.
	fltCamBehind = fltCamYaw
	fltLookYaw = 0.0
	fltLookHold = 0.0
	bolViewLocked = false


func _put(intWhich: int, vc3Ground: Vector3, fltHeading: float) -> void:
	make_vehicle(intWhich)
	var trnTo: Transform3D = Transform3D(Basis(Vector3.UP, fltHeading), vc3Ground)
	match intWhich:
		Mode.FOOT:
			nodWalker.teleport(trnTo)
		Mode.JETSKI:
			nodJetski.teleport(trnTo)
		Mode.MICROLIGHT:
			nodMicrolight.teleport(trnTo)
		_:
			_body(intWhich).call("teleport", trnTo)
	arrPlaced[intWhich] = true
	_body(intWhich).visible = intWhich != Mode.FOOT or intMode == Mode.FOOT
	_solid(intWhich, intWhich != Mode.FOOT or intMode == Mode.FOOT)


func _speed(intWhich: int) -> float:
	match intWhich:
		Mode.FOOT:
			return nodWalker.fltSpeed
		Mode.JETSKI:
			return nodJetski.velocity.length()
		Mode.MICROLIGHT:
			return nodMicrolight.velocity.length()
	if is_hover(intWhich):
		return _hovering(intWhich).velocity.length()
	return _rolling(intWhich).nodBall.linear_velocity.length()


## How fast you are going and which way, metres a second.
func velocity() -> Vector3:
	var nodRolling: CarController = _rolling(intMode)
	return nodRolling.nodBall.linear_velocity if nodRolling != null else (_body(intMode) as CharacterBody3D).velocity


## In the car or on the bicycle, which are rolling balls to whatever they touch.
func is_on_ball() -> bool:
	return _rolling(intMode) != null


## On top of a massive blimp, or right over it.
func is_on_blimp() -> bool:
	return nodDeck != null and nodDeck.is_aboard(where())


## Something has hit your vehicle: its speed changes by vc3Change (m/s) and it spins (radians a second).
## (On foot and on the jetski nothing does this.)
func knock(vc3Change: Vector3, fltSpin: float, objHit: VehicleHit) -> void:
	if not bolHeld and not bolWaiting and _body(intMode).has_method("knock"):
		_body(intMode).call("knock", vc3Change, fltSpin)
		knocked.emit(objHit)


## The same for a lighter touch: its speed changes, but you keep control.
func nudge(vc3Change: Vector3, objHit: VehicleHit) -> void:
	if not bolHeld and not bolWaiting and _body(intMode).has_method("nudge"):
		_body(intMode).call("nudge", vc3Change)
		knocked.emit(objHit)


## True while you are on a vehicle and it is moving by itself: not being put somewhere, nor held.
func is_driving() -> bool:
	return bolPlaying and not bolRiding and not bolWaiting and not bolHeld and intMode != Mode.FOOT


## Still sliding and spinning from that.
func is_knocked() -> bool:
	return _body(intMode).has_method("is_knocked") and _body(intMode).call("is_knocked")


func _grounded(intWhich: int) -> bool:
	match intWhich:
		Mode.FOOT:
			return nodWalker.is_on_floor() or nodWalker.bolSwimming or nodWalker.bolClimbing
		Mode.JETSKI:
			return nodJetski.bolAfloat
		Mode.MICROLIGHT:
			return nodMicrolight.is_on_floor()
	return _hovering(intWhich).bolGrounded if is_hover(intWhich) else _rolling(intWhich).bolGrounded


func _on_origin_shifted(vc3Offset: Vector3) -> void:
	if nodWalker == null:
		return
	# Until the next frame Godot still gives the bodies' interpolated positions from before the
	# shift. Following those would carry the camera back out, and set off shift after shift.
	bolShifted = true
	vc3LadderCam -= vc3Offset
	nodWalker.shift(vc3Offset)
	nodJetski.shift(vc3Offset)
	for intI: int in range(PlayerVehicles.count()):
		var nodBody: Node3D = _body(intI)
		if nodBody == null:
			continue
		var nodRolling: CarController = _rolling(intI)
		nodBody.global_position -= vc3Offset
		if nodRolling != null:
			nodRolling.nodBall.global_position -= vc3Offset
			nodRolling.nodBall.reset_physics_interpolation()
		nodBody.reset_physics_interpolation()


# ---------------------------------------------------------------- each physics tick

func _physics_process(fltDelta: float) -> void:
	if not bolPlaying or bolRiding:
		return
	if bolWaiting:
		_try_place(fltDelta)
		return
	var vc3At: Vector3 = _body(intMode).global_position
	var fltX: float = nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodOrigin.world_z(vc3At.z)
	if not _hold_for_ground(is_on_blimp() or _ground_ready(fltX, fltZ)):
		_drive()
		_watch(fltDelta, vc3At, fltX, fltZ)


## Passes the keys and pad to whoever is moving.
func _drive() -> void:
	var fltThrottle: float = 0.0
	var fltSteer: float = 0.0
	var bolFast: bool = false
	var bolJump: bool = false
	var bolSlide: bool = false
	if bolInputEnabled:
		fltThrottle = Input.get_axis("move_back", "move_forward")
		if intMode == Mode.FOOT:
			fltSteer = Input.get_axis("move_left", "move_right")
		else:
			fltSteer = objSteer.steer("move_left", "move_right", _handling(intMode), get_physics_process_delta_time())
		bolFast = Input.is_action_pressed("move_fast")
		bolJump = Input.is_action_pressed("move_jump")
		bolSlide = Input.is_action_pressed("move_slide")
	if intMode == Mode.FOOT or not bolInputEnabled:
		objSteer.reset()
	if nodWear != null and intMode != Mode.FOOT:
		fltThrottle = nodWear.drive(fltThrottle, bolFast, bolJump) if intMode != Mode.MICROLIGHT else fltThrottle
		bolFast = bolFast and nodWear.can_boost(intMode)
		bolJump = bolJump and (intMode == Mode.MICROLIGHT or nodWear.can_boost(intMode))
	if bolSlowed:
		fltThrottle = 0.0
		bolSlowed = false
	match intMode:
		Mode.FOOT:
			nodWalker.vc3Move = (Basis(Vector3.UP, fltCamYaw) * Vector3(fltSteer, 0.0, -fltThrottle)).limit_length(1.0)
			nodWalker.bolRun = bolFast
			nodWalker.bolJump = bolJump
		Mode.JETSKI:
			nodJetski.fltThrottle = fltThrottle
			nodJetski.fltSteer = fltSteer
			nodJetski.bolBoost = bolFast
		Mode.MICROLIGHT:
			nodMicrolight.fltBar = fltThrottle
			nodMicrolight.fltSteer = fltSteer
			nodMicrolight.bolEngine = bolFast
			nodMicrolight.bolRun = bolJump
		_ when is_hover(intMode):
			var nodHover: HoverBikeController = _hovering(intMode)
			nodHover.fltThrottle = fltThrottle
			nodHover.fltSteer = fltSteer
			nodHover.bolBoost = bolFast
			nodHover.bolThrust = bolJump
			nodHover.bolClutch = bolSlide
		_:
			var nodRolling: CarController = _rolling(intMode)
			nodRolling.fltThrottleOverride = fltThrottle
			nodRolling.fltSteerOverride = fltSteer
			nodRolling.bolBoostOverride = bolFast


## True if the city at world x, z is built and solid.
func _ground_ready(fltX: float, fltZ: float) -> bool:
	var nodChunk: CityChunk = _chunk(objLayout.cell_at(fltX, fltZ))
	return nodChunk != null and nodChunk.has_collision()


func _chunk(vc2iCell: Vector2i) -> CityChunk:
	return nodStreamer.dicChunks[vc2iCell] if nodStreamer.dicChunks.has(vc2iCell) else null


## Stops the body, keeping its speed, while there is nothing solid below it yet. True if held.
func _hold_for_ground(bolReady: bool) -> bool:
	if bolReady != bolHeld: # Nothing has changed.
		return bolHeld
	bolHeld = not bolReady
	var nodRolling: CarController = _rolling(intMode)
	if bolHeld:
		if nodRolling != null:
			vc3HeldVelocity = nodRolling.nodBall.linear_velocity
			vc3HeldSpin = nodRolling.nodBall.angular_velocity
		else:
			vc3HeldVelocity = (_body(intMode) as CharacterBody3D).velocity
		_set_live(intMode, false)
		return true
	_set_live(intMode, true)
	if nodRolling != null:
		nodRolling.nodBall.linear_velocity = vc3HeldVelocity
		nodRolling.nodBall.angular_velocity = vc3HeldSpin
	else:
		(_body(intMode) as CharacterBody3D).velocity = vc3HeldVelocity
	return false


## Water, the car below the ground, falling out of the world; and the last safe spot.
func _watch(fltDelta: float, vc3At: Vector3, fltX: float, fltZ: float) -> void:
	var fltGround: float = CityGen.ground_height(fltX, fltZ)
	var fltWater: float = _water_under(vc3At)
	if is_on_ball() and not is_nan(fltWater) and vc3At.y < fltWater - 0.7 and vc3At.y > fltWater - 8.0 \
			and not _grounded(intMode):
		fltSink += fltDelta
		# Sinking slowly, not falling.
		var nodRolling: CarController = _rolling(intMode)
		nodRolling.nodBall.linear_velocity = nodRolling.nodBall.linear_velocity.limit_length(1.5)
		if fltSink > FLT_SINK_TIME:
			_respawn("Out of the water, back on the road")
		return
	if intMode == Mode.MICROLIGHT and nodMicrolight.enmPhase == MicrolightController.Phase.IN_WATER:
		fltSink += fltDelta
		if fltSink > FLT_SINK_TIME:
			_respawn("Out of the water, back on the road")
		return
	fltSink = 0.0
	if intMode == Mode.MICROLIGHT and is_nan(fltWater) and vc3At.y < fltGround - FLT_UNDERGROUND:
		_respawn("The microlight doesn't fit down there")
		return
	if is_car(intMode) and vc3At.y < fltGround - FLT_UNDERGROUND:
		# Down a beach or a boat ramp until the water is over the wheels, or in the drains.
		_respawn("Cars don't fit down there" if is_nan(fltWater) or vc3At.y < fltWater - CityBeach.FLT_DEEP else "Out of the water, back on the road")
		return
	var bolGrounded: bool = _grounded(intMode)
	fltFalling = fltFalling + fltDelta if not bolGrounded and _is_under_the_world(vc3At, fltX, fltZ, fltGround) else 0.0
	if fltFalling > FLT_FALL_MAX:
		_catch_fall(vc3At, fltX, fltZ)
		return
	fltSafeWait -= fltDelta
	if bolGrounded and fltSafeWait <= 0.0 and not is_on_blimp() and is_nan(fltWater) and not in_water() and not (intMode == Mode.FOOT and nodWalker.bolClimbing):
		fltSafeWait = 0.5
		bolHasSafe = true
		fltSafeX = fltX
		fltSafeY = vc3At.y + 1.0
		fltSafeZ = fltZ


## True below the ground or the water's surface with nothing solid underneath. (In the drains and the
## subway there is always a floor.)
func _is_under_the_world(vc3At: Vector3, fltX: float, fltZ: float, fltGround: float) -> bool:
	var fltWater: float = CityGen.water_height(fltX, fltZ)
	var fltTop: float = fltGround if is_nan(fltWater) else fltWater
	return vc3At.y < fltTop - FLT_UNDERGROUND and _floor(vc3At, vc3At.y - FLT_NOTHING_BELOW) == null


## Fallen through the world: the hoverbike goes back up onto the water if that is what is above it,
## anything else onto the nearest road.
func _catch_fall(vc3At: Vector3, fltX: float, fltZ: float) -> void:
	fltFalling = 0.0
	if is_hover(intMode) and _open_water(fltX, fltZ, NAN):
		_put(intMode, Vector3(vc3At.x, CityGen.water_height(fltX, fltZ), vc3At.z), _hovering(intMode).fltHeading)
		return
	_respawn("You fell out of the city, back on the road")


func _respawn(strWhy: String) -> void:
	say(strWhy)
	var vc3At: Vector3 = _body(intMode).global_position
	_leave_jetski()
	place_at(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z), NAN, true, vc3At.y + 1.0)


## The water's height at a scene position, or NAN: none, or far overhead (the subway).
func _water_under(vc3At: Vector3) -> float:
	var fltWater: float = CityGen.water_height(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z))
	return NAN if is_nan(fltWater) or vc3At.y < fltWater - 8.0 else fltWater


## The same, or if the spot is below the banks with no water at it, that of the water close by: right
## against a quay's wall the exact line of the water can be a little way off.
func _water_near(vc3At: Vector3) -> float:
	var fltWater: float = _water_under(vc3At)
	if not is_nan(fltWater) or vc3At.y > objLayout.objRegion.resPreset.fltWaterLevel + 0.4:
		return fltWater
	for intI: int in range(8):
		var vc2Off: Vector2 = Vector2.from_angle(TAU * float(intI) / 8.0) * FLT_WATER_EDGE
		fltWater = _water_under(vc3At + Vector3(vc2Off.x, 0.0, vc2Off.y))
		if not is_nan(fltWater):
			return fltWater
	return NAN


## That water's height, or where there is none, the flood's in the street (NewsFlood) or in a cistern (CityCisterns), or NAN.
func _or_flood(vc3At: Vector3, fltWater: float) -> float:
	return _flood_at(vc3At) if is_nan(fltWater) else fltWater


func _flood_at(vc3At: Vector3) -> float:
	var fltFlood: float = nodFlood.surface(vc3At) if nodFlood != null else NAN
	return nodCisterns.surface(vc3At) if is_nan(fltFlood) and nodCisterns != null else fltFlood


## Slows the car or bicycle to a speed along the ground, by at most fltBy this tick, metres a second.
func slow_to(fltMost: float, fltBy: float) -> void:
	var nodRolling: CarController = _rolling(intMode)
	if nodRolling == null or bolHeld:
		return
	var vc3Now: Vector3 = nodRolling.nodBall.linear_velocity
	var fltFlat: float = Vector2(vc3Now.x, vc3Now.z).length()
	if fltFlat <= fltMost:
		return
	bolSlowed = true
	var fltKeep: float = maxf(fltFlat - fltBy, fltMost) / fltFlat
	nodRolling.nodBall.linear_velocity = Vector3(vc3Now.x * fltKeep, vc3Now.y, vc3Now.z * fltKeep)
	nodRolling.nodBall.angular_velocity *= fltKeep


## True while swimming or on the jetski.
func in_water() -> bool:
	return nodWalker != null and (intMode == Mode.JETSKI or (intMode == Mode.FOOT and nodWalker.bolSwimming))


## Off the jetski, which stays where it is, to be put somewhere else on foot.
func _leave_jetski() -> void:
	if intMode == Mode.JETSKI:
		_set_live(Mode.JETSKI, false)
		_use(Mode.FOOT)


# ---------------------------------------------------------------- being put somewhere

func _try_place(fltDelta: float) -> void:
	fltWaited += fltDelta
	if fltWaited > FLT_WAIT_MAX:
		say("The city there isn't ready", 5.0)
		stop_playing()
		return
	if not _ground_ready(fltPlaceX, fltPlaceZ):
		intSettle = 0
		return
	if bolPlaceRoad:
		bolPlaceRoad = false
		var arrDeck: Array[float] = _highway_below(fltPlaceX, fltPlaceZ, fltPlaceOver)
		var fltOver: float = fltPlaceOver
		bolPlaceWater = bolPlaceWater and not is_nan(CityGen.water_height(fltPlaceX, fltPlaceZ))
		if not bolPlaceWater:
			fltPlaceOver = NAN # Once only: if there is no floor there after all, the street.
		if not arrDeck.is_empty():
			fltPlaceX = arrDeck[0]
			fltPlaceZ = arrDeck[1]
			fltPlaceY = arrDeck[2] + 2.0
			fltPlaceHeading = arrDeck[3]
			intSettle = 0
			return # The lane may be in the next district.
		if bolPlaceWater:
			bolPlaceRoad = true
			intSettle += 1
			if intSettle < 4:
				return # The physics server needs a few ticks to take in the piers and bridges.
			bolPlaceWater = false
			intSettle = 0
			if _open_water(fltPlaceX, fltPlaceZ, fltOver):
				_place_in_water()
			return
		var arrRoad: Array[float] = _nearest_road(fltPlaceX, fltPlaceZ, intMode == Mode.MICROLIGHT)
		if not arrRoad.is_empty():
			fltPlaceX = arrRoad[0]
			fltPlaceZ = arrRoad[1]
			fltPlaceHeading = arrRoad[2]
		elif bolHasSafe and _ground_ready(fltSafeX, fltSafeZ):
			# Only if it is near: a district far from the camera is never built, so waiting for it
			# would hold the camera here until the wait runs out. Once only, like the highway.
			bolHasSafe = false
			fltPlaceX = fltSafeX
			fltPlaceY = fltSafeY
			fltPlaceZ = fltSafeZ
		elif _open_water(fltPlaceX, fltPlaceZ, NAN):
			_place_in_water() # Far out: no road to go back to, so swim.
			say("No road near here")
			return
		intSettle = 0
		return # The road may be in the next district: that has to be ready too.
	# A few ticks for the physics server to take in the collision.
	intSettle += 1
	if intSettle < 4:
		return
	var fltGround: float = CityGen.ground_height(fltPlaceX, fltPlaceZ)
	var fltFrom: float = fltGround + 4.0 if is_nan(fltPlaceY) else fltPlaceY
	var fltTo: float = fltGround - 6.0 if is_nan(fltPlaceY) else fltPlaceY - 60.0
	var vc3Spot: Vector3 = Vector3(nodOrigin.scene_x(fltPlaceX), fltFrom, nodOrigin.scene_z(fltPlaceZ))
	var varFloor: Variant = _floor(vc3Spot, fltTo)
	if varFloor == null:
		if not is_nan(fltPlaceY):
			# No floor down there after all: the street instead.
			fltPlaceY = NAN
			bolPlaceRoad = true
			return
		varFloor = Vector3(vc3Spot.x, maxf(fltGround, 0.0), vc3Spot.z)
	bolWaiting = false
	_put(intMode, varFloor, fltPlaceHeading)
	_set_live(intMode, true)
	_set_view(fltPlaceHeading)
	if bolPlaceHint and nearest_vehicle() == Mode.FOOT:
		say("%s: call a vehicle with your phone" % GameSettings.prompt_text("city_phone"), 6.0)


## True if world x, z is water with nothing solid over it (up to height fltOver, or NAN: high up).
func _open_water(fltX: float, fltZ: float, fltOver: float) -> bool:
	var fltWater: float = CityGen.water_height(fltX, fltZ)
	if is_nan(fltWater):
		return false
	var vc3Low: Vector3 = Vector3(nodOrigin.scene_x(fltX), fltWater - 0.5, nodOrigin.scene_z(fltZ))
	var fltTop: float = fltWater + 300.0 if is_nan(fltOver) else maxf(fltOver, fltWater + 1.0)
	return _ray(Vector3(vc3Low.x, fltTop, vc3Low.z), vc3Low).is_empty()


## Into the water at the spot, swimming.
func _place_in_water() -> void:
	bolPlaceRoad = false
	bolWaiting = false
	if intMode != Mode.FOOT:
		_set_live(intMode, false)
		_use(Mode.FOOT)
	var fltWater: float = CityGen.water_height(fltPlaceX, fltPlaceZ)
	_put(Mode.FOOT, _float_at(Vector3(nodOrigin.scene_x(fltPlaceX), fltWater, nodOrigin.scene_z(fltPlaceZ))), fltPlaceHeading)
	_set_live(Mode.FOOT, true)
	_set_view(fltPlaceHeading)


## Where a swimmer's feet are at a spot on the surface: hanging down, or on the bed if it is shallow.
func _float_at(vc3Surface: Vector3) -> Vector3:
	var varBed: Variant = _floor(vc3Surface, vc3Surface.y - nodWalker.fltSwimDepth)
	return varBed if varBed != null else vc3Surface + Vector3.DOWN * nodWalker.fltSwimDepth


## The jetski to the swimmer's side (or ahead or behind, or further off, if there is no room there), clear of the
## vehicles left there: in a flood that is mostly the one you just got off.
## False if there is no room at all.
func _bring_jetski(fltWater: float) -> bool:
	var vc3Here: Vector3 = Vector3(nodWalker.global_position.x, fltWater, nodWalker.global_position.z)
	var fltHeading: float = nodWalker.fltHeading
	var basHeading: Basis = Basis(Vector3.UP, fltHeading)
	var resBox: BoxShape3D = BoxShape3D.new()
	resBox.size = nodJetski.vc3Size + Vector3(0.2, 0.0, 0.2)
	for vc3Way: Vector3 in [basHeading.x * 1.7, -basHeading.x * 1.7, -basHeading.z * 2.6, basHeading.z * 2.6,
			basHeading.x * 3.4, -basHeading.x * 3.4, -basHeading.z * 4.2, basHeading.z * 4.2]:
		var vc3Spot: Vector3 = vc3Here + vc3Way
		if is_nan(_or_flood(vc3Spot, _water_under(vc3Spot))) or not _ray(vc3Here + Vector3.UP * 0.3, vc3Spot + Vector3.UP * 0.3).is_empty():
			continue
		if not _is_clear(resBox, Transform3D(basHeading, vc3Spot + Vector3.UP * (nodJetski.vc3Size.y * 0.5 - nodJetski.fltDraught + 0.05))):
			continue
		if not _is_free_of_vehicles(Mode.JETSKI, vc3Spot):
			continue
		_set_live(Mode.JETSKI, false)
		_put(Mode.JETSKI, vc3Spot, fltHeading)
		return true
	say("No room for the jetski here")
	return false


## Where the first solid thing below vc3From is (down to height fltTo), or null.
func _floor(vc3From: Vector3, fltTo: float) -> Variant:
	var dicHit: Dictionary = _ray(vc3From, Vector3(vc3From.x, fltTo, vc3From.z))
	return dicHit["position"] if not dicHit.is_empty() else null


## A ray through the city that ignores the player and the vehicles.
func _ray(vc3From: Vector3, vc3To: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, 1 | BlimpDeck.INT_LAYER, _own_rids()))


## You and all your vehicles, for rays that should miss them.
func _own_rids() -> Array[RID]:
	var arrOut: Array[RID] = [nodWalker.get_rid(), nodHoverbike.get_rid(), nodBicycle.nodBall.get_rid(), nodJetski.get_rid(), nodMicrolight.get_rid()]
	for nodCar: CarController in dicCars.values():
		arrOut.append(nodCar.nodBall.get_rid())
	for nodHover: HoverBikeController in dicHovers.values():
		arrOut.append(nodHover.get_rid())
	return arrOut


## The highway road (or the top of a giant wall) under world x, z and below height fltY (NAN: none wanted), if its district is
## built: [world x, world z, surface height, heading] in a lane there; empty if there is none.
func _highway_below(fltX: float, fltZ: float, fltY: float) -> Array[float]:
	var nodChunk: CityChunk = _chunk(objLayout.cell_at(fltX, fltZ))
	if nodChunk == null or is_nan(fltY):
		return []
	var objData: CityCellData = nodChunk.objData
	var arrOut: Array[float] = CityHighways.road_below(objData, Vector2(fltX - objData.fltOriginX, fltZ - objData.fltOriginZ), fltY)
	if arrOut.is_empty():
		arrOut = CityWallGates.top_below(objLayout.objWalls, objData, Vector2(fltX - objData.fltOriginX, fltZ - objData.fltOriginZ), fltY)
	if not arrOut.is_empty():
		arrOut[0] += objData.fltOriginX
		arrOut[1] += objData.fltOriginZ
	return arrOut


## The nearest spot on a road to world x, z, in the lane you drive in, from the districts round
## it: [world x, world z, heading]; empty if there is none. bolMiddle: in the middle of the road.
func _nearest_road(fltX: float, fltZ: float, bolMiddle: bool = false) -> Array[float]:
	var arrOut: Array[float] = []
	var fltBest: float = INF
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intDz: int in range(-1, 2):
		for intDx: int in range(-1, 2):
			var nodChunk: CityChunk = _chunk(vc2iHere + Vector2i(intDx, intDz))
			if nodChunk == null:
				continue
			var objData: CityCellData = nodChunk.objData
			var vc2At: Vector2 = Vector2(fltX - objData.fltOriginX, fltZ - objData.fltOriginZ)
			for objRoad: CityCellData.Road in objData.arrRoads + objData.arrVillageRoads:
				var fltLength: float = objRoad.length()
				if objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.intClass == CityCellData.RoadClass.ALLEY or fltLength < 8.0:
					continue
				var vc2Way: Vector2 = objRoad.direction()
				var fltAlong: float = clampf((vc2At - objRoad.vc2A).dot(vc2Way), 4.0, fltLength - 4.0)
				# The right-hand side of the road going A to B (x east, z south), or the left.
				var vc2Lane: Vector2 = Vector2(-vc2Way.y, vc2Way.x) * objRoad.fltWidth * (-0.25 if objData.bolDriveOnLeft else 0.25)
				if objRoad.bolOneWay or bolMiddle:
					vc2Lane = Vector2.ZERO
				var vc2Spot: Vector2 = objRoad.vc2A + vc2Way * fltAlong + vc2Lane
				var fltFar: float = vc2Spot.distance_squared_to(vc2At)
				if fltFar < fltBest:
					fltBest = fltFar
					arrOut = [objData.fltOriginX + vc2Spot.x, objData.fltOriginZ + vc2Spot.y, atan2(-vc2Way.x, -vc2Way.y)]
	return arrOut


## The phone's button: brings one vehicle to you. True if it came.
func bring_vehicle(intWhich: int) -> bool:
	if why_not(intWhich) != "":
		return false
	if intWhich == Mode.JETSKI:
		return _bring_jetski(nodWalker.fltWaterY)
	if intWhich == Mode.MICROLIGHT:
		var varTo: Variant = _microlight_spot()
		if varTo == null:
			return false
		var trnTo: Transform3D = varTo
		_set_live(intWhich, false)
		_put(intWhich, trnTo.origin, trnTo.basis.get_euler().y)
		return true
	var varSpot: Variant = _free_spot(intWhich)
	if varSpot == null:
		return false
	_park(intWhich, varSpot)
	return true


func owns(intWhich: int) -> bool:
	return objKit == null or objKit.owns(intWhich)


## Why a vehicle can't come to you now, in a few words for the phone; "" if it can.
func why_not(intWhich: int) -> String:
	if not owns(intWhich):
		return "Not yours yet"
	if not bolPlaying:
		return "Get down to the street first (%s)" % GameSettings.prompt_text("city_play")
	if bolRiding:
		return "Not on the train"
	if bolWaiting or bolHeld:
		return "Building the city here..."
	var strWhy: String = _cannot_come(intWhich)
	if strWhy != "":
		return strWhy
	if intMode != Mode.FOOT and _speed(intMode) > FLT_GET_OFF_SPEED:
		return "Slow down first"
	if intMode == Mode.FOOT and nodWalker.bolClimbing:
		return "Not while climbing"
	if intWhich == Mode.MICROLIGHT:
		return "" if _microlight_spot() != null else "No room for its wings"
	if intWhich != Mode.JETSKI and _free_spot(intWhich) == null:
		return "No room here"
	return ""


## How far away a vehicle stands, metres, or NAN if it isn't anywhere yet.
func vehicle_distance(intWhich: int) -> float:
	if nodWalker == null or not arrPlaced[intWhich]:
		return NAN
	return _body(intWhich).global_position.distance_to(_body(intMode).global_position)


## Why the place you are in keeps a vehicle away, or "".
func _cannot_come(intWhich: int) -> String:
	if intWhich == intMode:
		return "You're on it"
	if intWhich == Mode.JETSKI:
		return "" if in_water() or (intMode == Mode.FOOT and not is_nan(_flood_at(nodWalker.global_position))) else "Needs water"
	if in_water():
		return "Needs dry land"
	if is_too_full(intWhich):
		return _full_text(intWhich)
	if is_on_blimp() and not is_flyer(intWhich):
		return "Can't get up here"
	var vc3Here: Vector3 = _body(intMode).global_position
	if (is_car(intWhich) or intWhich == Mode.MICROLIGHT) and vc3Here.y < CityGen.ground_height(nodOrigin.world_x(vc3Here.x), nodOrigin.world_z(vc3Here.z)) - FLT_UNDERGROUND:
		return "Doesn't fit down here"
	return ""


## You carry more than there is room for on another vehicle than the last one.
func is_too_full(intWhich: int) -> bool:
	return objKit != null and objKit.is_too_full(intWhich)


func _full_text(intWhich: int) -> String:
	return "Only room for %s, you carry %d" % [CargoItem.units_text(objKit.room_on(intWhich)), int(objKit.cbUnits.call())]


## Where a vehicle usually stands, metres ahead of you (negative: behind).
func _park_offset(intWhich: int) -> float:
	if PlayerVehicles.has(intWhich):
		if PlayerVehicles.is_car(intWhich):
			return maxf(9.0 + (0.8 if is_car(intMode) else 0.0), _end(intWhich) + _end(intMode) + 0.5) # The long ones need more.
		return -9.0 if is_car(intMode) else -4.4 if PlayerVehicles.is_hover(intWhich) else 4.6
	return ARR_PARK_CAR[intWhich] if is_car(intMode) else ARR_PARK[intWhich]


## The first spot ahead of or behind you with room for a vehicle and none of the others on it, or null.
func _free_spot(intWhich: int) -> Variant:
	var fltUsual: float = _park_offset(intWhich)
	var fltFurther: float = fltUsual + signf(fltUsual) * FLT_PARK_FURTHER
	var fltPastTruck: float = fltUsual + signf(fltUsual) * FLT_PARK_PAST_TRUCK
	for fltOffset: float in [fltUsual, -fltUsual, fltFurther, -fltFurther, fltPastTruck, -fltPastTruck]:
		var varSpot: Variant = _parking_spot(intWhich, fltOffset)
		if varSpot != null and _is_free_of_vehicles(intWhich, varSpot):
			return varSpot
	return null


## The ground fltOffset metres ahead of you, or nearer if something is in the way; null if there
## is no room or no ground.
func _parking_spot(intWhich: int, fltOffset: float) -> Variant:
	var vc3Here: Vector3 = _body(intMode).global_position
	var vc3Eye: Vector3 = vc3Here + Vector3.UP
	var vc3Way: Vector3 = -Basis(Vector3.UP, _body(intMode).global_rotation.y).z * signf(fltOffset)
	var fltRoom: float = _end(intWhich) + 0.2
	var fltFar: float = absf(fltOffset)
	var dicWall: Dictionary = _ray(vc3Eye, vc3Eye + vc3Way * (fltFar + fltRoom))
	if not dicWall.is_empty():
		fltFar = vc3Eye.distance_to(dicWall["position"]) - fltRoom
		if fltFar < _end(intWhich) + _end(intMode) + 0.3:
			return null # No room that way.
	return _floor(vc3Eye + vc3Way * fltFar + Vector3.UP, vc3Here.y - 8.0)


## True if no other vehicle stands where this one would.
func _is_free_of_vehicles(intWhich: int, vc3Spot: Vector3) -> bool:
	for intI: int in vehicles():
		if intI == intWhich or not arrPlaced[intI]:
			continue
		if _body(intI).global_position.distance_to(vc3Spot) < _end(intI) + _end(intWhich) + 0.2:
			return false
	return true


## Where the microlight can come to and which way it faces, or null: by you if it can take off from
## there, else the middle of the nearest road, else by you wherever its wings fit.
func _microlight_spot() -> Variant:
	var fltFacing: float = _body(intMode).global_rotation.y
	var varCramped: Variant = null
	for fltOffset: float in [9.0, -9.0, 14.0, -14.0]:
		var varSpot: Variant = _parking_spot(Mode.MICROLIGHT, fltOffset)
		if varSpot == null or not _is_free_of_vehicles(Mode.MICROLIGHT, varSpot):
			continue
		for fltTurn: float in [0.0, PI]:
			var trnBy: Transform3D = Transform3D(Basis(Vector3.UP, fltFacing + fltTurn), varSpot)
			if not _has_wing_room(trnBy):
				break
			if _has_runway(trnBy):
				return trnBy
			if varCramped == null:
				varCramped = trnBy
	var varRoad: Variant = _microlight_road(fltFacing)
	return varRoad if varRoad != null else varCramped


## The same on the nearest road, if you are at street level near one.
func _microlight_road(fltFacing: float) -> Variant:
	var vc3Here: Vector3 = _body(intMode).global_position
	var fltX: float = nodOrigin.world_x(vc3Here.x)
	var fltZ: float = nodOrigin.world_z(vc3Here.z)
	if absf(vc3Here.y - CityGen.ground_height(fltX, fltZ)) > 6.0:
		return null
	var arrRoad: Array[float] = _nearest_road(fltX, fltZ, true)
	if arrRoad.is_empty():
		return null
	# Of the road's two ways, first the one nearer to yours.
	var fltHeading: float = arrRoad[2]
	if cos(fltHeading - fltFacing) < 0.0:
		fltHeading += PI
	var vc3Way: Vector3 = -Basis(Vector3.UP, fltHeading).z
	var varCramped: Variant = null
	for fltAlong: float in [6.0, -6.0, 14.0, -14.0, 24.0, -24.0]:
		var vc3Over: Vector3 = Vector3(nodOrigin.scene_x(arrRoad[0]), vc3Here.y + 8.0, nodOrigin.scene_z(arrRoad[1])) + vc3Way * fltAlong
		if Vector2(vc3Over.x - vc3Here.x, vc3Over.z - vc3Here.z).length() > FLT_RUNWAY_REACH:
			continue
		if not _ground_ready(nodOrigin.world_x(vc3Over.x), nodOrigin.world_z(vc3Over.z)):
			continue
		var varSpot: Variant = _floor(vc3Over, vc3Here.y - 8.0)
		if varSpot == null or not _is_free_of_vehicles(Mode.MICROLIGHT, varSpot) \
				or vc3Here.distance_to(varSpot) < _end(Mode.MICROLIGHT) + _end(intMode) + 0.5:
			continue
		for fltTurn: float in [0.0, PI]:
			var trnAt: Transform3D = Transform3D(Basis(Vector3.UP, fltHeading + fltTurn), varSpot)
			if not _has_wing_room(trnAt):
				break
			if _has_runway(trnAt):
				return trnAt
			if varCramped == null:
				varCramped = trnAt
	return varCramped


## True if the microlight fits standing there.
func _has_wing_room(trnAt: Transform3D) -> bool:
	var resPod: BoxShape3D = BoxShape3D.new()
	resPod.size = Vector3(2.2, 1.4, 3.4)
	var resWing: BoxShape3D = BoxShape3D.new()
	resWing.size = MicrolightController.VC3_WING_SIZE + Vector3(0.4, 0.2, 0.4)
	return _is_clear(resPod, trnAt.translated_local(Vector3.UP * 1.3)) \
		and _is_clear(resWing, trnAt.translated_local(Vector3.UP * MicrolightController.FLT_WING_HEIGHT))


## True if nothing is in its wings' way along the ground ahead (over an edge counts as clear), and
## none of your other vehicles stands there.
func _has_runway(trnAt: Transform3D) -> bool:
	for intI: int in vehicles():
		if intI == Mode.MICROLIGHT or not arrPlaced[intI]:
			continue
		var vc3Local: Vector3 = trnAt.affine_inverse() * _body(intI).global_position
		if vc3Local.z < 0.0 and vc3Local.z > -FLT_RUNWAY - _end(intI) and absf(vc3Local.y) < 4.0 \
				and absf(vc3Local.x) < _end(intI) + _side(Mode.MICROLIGHT):
			return false
	var vc3Far: Vector3 = trnAt.origin - trnAt.basis.z * FLT_RUNWAY
	var varFloor: Variant = _floor(vc3Far + Vector3.UP * 5.0, vc3Far.y - 5.0)
	var vc3To: Vector3 = varFloor if varFloor != null else vc3Far
	var resWay: BoxShape3D = BoxShape3D.new()
	resWay.size = Vector3(MicrolightController.VC3_WING_SIZE.x, 1.0, trnAt.origin.distance_to(vc3To))
	var basWay: Basis = Basis.looking_at(vc3To - trnAt.origin)
	return _is_clear(resWay, Transform3D(basWay, (trnAt.origin + vc3To) * 0.5 + Vector3.UP * FLT_RUNWAY_OVER))


func _park(intWhich: int, vc3Spot: Vector3) -> void:
	_set_live(intWhich, false)
	_put(intWhich, vc3Spot, _body(intMode).global_rotation.y)


# ---------------------------------------------------------------- getting on and off

## E: on to the nearest vehicle, or off this one. On foot with none near, through a manhole.
func use() -> void:
	if not bolPlaying or bolWaiting or bolHeld or bolRiding:
		return
	if intMode != Mode.FOOT:
		_get_off()
		return
	var intNear: int = nearest_vehicle()
	if nodWalker.bolClimbing:
		return
	if intNear == Mode.FOOT:
		_climb_manhole()
		return
	if is_too_full(intNear):
		say("%s: %s" % [title_of(intNear), _full_text(intNear)])
		return
	_set_live(Mode.FOOT, false)
	_use(intNear)
	_set_live(intNear, true)
	if intNear == Mode.MICROLIGHT:
		say("%s: engine, and take off   ·   %s / %s: nose up / down   ·   %s / %s: turn" % [_key("move_fast"),
			_key("move_back"), _key("move_forward"), _key("move_left"), _key("move_right")], 8.0)


## The way through the manhole you stand at, or empty (CityManholes).
func manhole_way() -> PackedVector3Array:
	if intMode != Mode.FOOT or nodWalker.bolClimbing or nodWalker.bolSwimming:
		return PackedVector3Array()
	var vc3Feet: Vector3 = nodWalker.global_position
	return CityManholes.way_from(vc3Feet, nodStreamer, nodOrigin, objLayout.cell_at(nodOrigin.world_x(vc3Feet.x), nodOrigin.world_z(vc3Feet.z)))


func _climb_manhole() -> void:
	var pckWay: PackedVector3Array = manhole_way()
	if pckWay.is_empty():
		return
	if not _fits(pckWay[1]):
		say("Something is in the way at the other end")
		return
	nodWalker.climb_way(pckWay)


## The vehicle close enough to get on, or Mode.FOOT for none.
func nearest_vehicle() -> int:
	var intBest: int = Mode.FOOT
	var fltBest: float = INF
	var vc3Here: Vector3 = nodWalker.global_position
	for intI: int in vehicles():
		if not arrPlaced[intI]:
			continue
		var vc3To: Vector3 = _body(intI).global_position - vc3Here
		var fltFar: float = Vector2(vc3To.x, vc3To.z).length()
		if absf(vc3To.y) < 2.5 and fltFar < _reach(intI) and fltFar < fltBest:
			fltBest = fltFar
			intBest = intI
	return intBest


func _get_off() -> void:
	if _speed(intMode) > FLT_GET_OFF_SPEED:
		say("Slow down to get off")
		return
	if intMode == Mode.JETSKI and nodJetski.bolAfloat:
		_get_off_in_water()
		return
	# (A jetski run up a beach is got off like the rest.)
	if (not _grounded(intMode) and intMode != Mode.JETSKI) or fltSink > 0.0:
		say("You can't get off here")
		return
	var nodBody: Node3D = _body(intMode)
	var vc3Here: Vector3 = nodBody.global_position
	var fltHeading: float = nodBody.global_rotation.y
	var basHeading: Basis = Basis(Vector3.UP, fltHeading)
	for vc3Way: Vector3 in [-basHeading.x * _side(intMode), basHeading.x * _side(intMode),
			basHeading.z * _end(intMode), -basHeading.z * _end(intMode)]:
		var varFloor: Variant = _standing_room(vc3Here, vc3Here + vc3Way)
		if varFloor == null:
			continue
		if intMode == Mode.MICROLIGHT:
			nodMicrolight.stop()
		_set_live(intMode, false)
		_use(Mode.FOOT)
		_put(Mode.FOOT, varFloor, fltHeading)
		_set_live(Mode.FOOT, true)
		return
	say("No room to get off here")


## Off the jetski, into the water beside it.
func _get_off_in_water() -> void:
	var vc3Here: Vector3 = nodJetski.global_position
	var fltHeading: float = nodJetski.global_rotation.y
	var basHeading: Basis = Basis(Vector3.UP, fltHeading)
	for vc3Way: Vector3 in [-basHeading.x * _side(intMode), basHeading.x * _side(intMode),
			basHeading.z * _end(intMode), -basHeading.z * _end(intMode)]:
		var vc3Spot: Vector3 = vc3Here + vc3Way
		if is_nan(_or_flood(vc3Spot, _water_under(vc3Spot))) or not _ray(vc3Here + Vector3.UP * 0.3, vc3Spot + Vector3.UP * 0.3).is_empty():
			continue
		var vc3Feet: Vector3 = _float_at(vc3Spot)
		if not _fits(vc3Feet):
			continue
		_set_live(Mode.JETSKI, false)
		_use(Mode.FOOT)
		_put(Mode.FOOT, vc3Feet, fltHeading)
		_set_live(Mode.FOOT, true)
		return
	say("No room to get off here")


## The floor at vc3To if a person fits there and can get to it from vc3From, else null.
func _standing_room(vc3From: Vector3, vc3To: Vector3) -> Variant:
	var vc3Up: Vector3 = Vector3.UP * 0.9
	if not _ray(vc3From + vc3Up, vc3To + vc3Up).is_empty():
		return null
	var varFloor: Variant = _floor(vc3To + vc3Up, vc3To.y - 2.5)
	if varFloor == null:
		return null
	return varFloor if _fits(varFloor) else null


## True if a person fits standing at vc3Feet.
func _fits(vc3Feet: Vector3) -> bool:
	var resCapsule: CapsuleShape3D = CapsuleShape3D.new()
	resCapsule.radius = nodWalker.fltRadius
	resCapsule.height = nodWalker.fltHeight
	# A little off the floor, so a slope or kerb isn't in the way.
	return _is_clear(resCapsule, Transform3D(Basis.IDENTITY, vc3Feet + Vector3.UP * (nodWalker.fltHeight * 0.5 + 0.2)))


## True if nothing of the city is in a shape's way at a spot.
func _is_clear(resShape: Shape3D, trnAt: Transform3D) -> bool:
	var prmRoom: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmRoom.shape = resShape
	prmRoom.collision_mask = 1 | TrafficDraw.INT_LAYER | BlimpDeck.INT_LAYER
	prmRoom.exclude = _own_rids()
	prmRoom.transform = trnAt
	return get_world_3d().direct_space_state.intersect_shape(prmRoom, 1).is_empty()


## Why the side step can't take you now, or "".
func why_no_jump() -> String:
	if not bolPlaying or bolWaiting or bolHeld or bolRiding:
		return "Not now"
	if in_water():
		return "Not from the water"
	if intMode == Mode.MICROLIGHT and not _grounded(intMode):
		return "Not in the air"
	return "Not underground" if where().y < CityGen.ground_height(nodOrigin.world_x(where().x), nodOrigin.world_z(where().z)) - FLT_UNDERGROUND else ""


## Puts you, and what you ride, on the road nearest to world x, z, not far off.
func jump_to(fltX: float, fltZ: float) -> void:
	# The city is only solid near the camera, and it stays here until you are there.
	nodCamera.global_position = Vector3(nodOrigin.scene_x(fltX), nodCamera.global_position.y, nodOrigin.scene_z(fltZ))
	place_at(fltX, fltZ, NAN, true)


## Backspace: back on the nearest road, if stuck.
func back_to_road() -> void:
	if bolPlaying and not bolWaiting and not bolRiding:
		_respawn("Back on the road")


# ---------------------------------------------------------------- the subway

## R: on to the nearest train (the bicycle or hoverbike comes along), or off it.
func toggle_ride() -> void:
	if bolRiding:
		nodTrains.toggle_ride() # _process sees the ride has ended.
		return
	if bolWaiting or bolHeld:
		return
	if is_car(intMode) or intMode == Mode.JETSKI or intMode == Mode.MICROLIGHT or PlayerVehicles.has(intMode):
		say("Not with the %s" % name_of(intMode))
		return
	nodTrains.toggle_ride()
	if not nodTrains.riding():
		return
	bolRiding = true
	_set_live(intMode, false)
	_body(intMode).visible = false
	_solid(intMode, false)
	nodCamera.set_process_unhandled_input(true) # Looking round is the fly camera's own.


func _end_ride() -> void:
	bolRiding = false
	nodCamera.bolFrozen = true
	nodCamera.set_process_unhandled_input(false)
	var vc3Cam: Vector3 = nodCamera.global_position
	_set_view(nodCamera.fltYaw)
	place_at(nodOrigin.world_x(vc3Cam.x), nodOrigin.world_z(vc3Cam.z), vc3Cam.y, false)


# ---------------------------------------------------------------- camera, looking and prompts

func _unhandled_input(evInput: InputEvent) -> void:
	if not bolPlaying or bolRiding or not bolInputEnabled:
		return
	if evInput is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var vc2Moved: Vector2 = (evInput as InputEventMouseMotion).relative * FLT_MOUSE_TURN * GameSettings.fltMouseSensitivity
		_look(-vc2Moved.x, -vc2Moved.y)
	elif bolMouseFree and evInput is InputEventMouseButton:
		pass # The phone is up.
	elif evInput is InputEventMouseButton and evInput.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		capture_mouse()
	elif evInput.is_action_pressed("move_use"):
		use()
	elif evInput.is_action_pressed("city_view_lock"):
		toggle_view_lock()
	elif evInput.is_action_pressed("city_unstick"):
		back_to_road()


func _look(fltYaw: float, fltPitch: float) -> void:
	fltCamYaw = wrapf(fltCamYaw + fltYaw, -PI, PI)
	fltLookYaw = wrapf(fltLookYaw + fltYaw, -PI, PI)
	fltCamPitch = clampf(fltCamPitch + fltPitch * (-1.0 if GameSettings.bolInvertY else 1.0), -1.35, 0.9)
	fltLookHold = FLT_LOOK_HOLD
	fltDrift = 0.0


## The view goes round with what carries you (BlimpDeck), radians.
func turn_view(fltTurn: float) -> void:
	fltCamYaw = wrapf(fltCamYaw + fltTurn, -PI, PI)
	fltCamBehind = wrapf(fltCamBehind + fltTurn, -PI, PI)


## The view straight behind something facing fltHeading.
func _set_view(fltHeading: float) -> void:
	fltCamYaw = fltHeading
	fltCamBehind = fltHeading
	fltLookYaw = 0.0
	fltCamPitch = FLT_CAM_PITCH
	fltLookHold = 0.0
	fltDrift = 0.0
	fltLadder = 0.0


## V: in a vehicle, keeps the view where you have turned it, or lets it drift back again.
func toggle_view_lock() -> void:
	if intMode == Mode.FOOT or bolWaiting:
		return
	bolViewLocked = not bolViewLocked
	fltLookHold = 0.0
	fltDrift = 0.0
	say("View locked. %s: let it go" % GameSettings.prompt_text("city_view_lock") if bolViewLocked else "View unlocked")


## Turns the view with the vehicle, and lets what you looked round drift back.
func _follow_heading(fltDelta: float, fltHeading: float) -> void:
	if not is_knocked(): # Or it would whirl round with it.
		fltCamBehind = lerp_angle(fltCamBehind, fltHeading, 1.0 - exp(-4.0 * fltDelta))
	if not bolViewLocked and fltLookHold <= 0.0:
		fltDrift = minf(fltDrift + fltDelta / FLT_DRIFT_START, 1.0)
		fltLookYaw = move_toward(fltLookYaw, 0.0, minf(absf(fltLookYaw) * FLT_DRIFT, FLT_DRIFT_MAX) * fltDrift * fltDelta)
		var fltUp: float = fltCamPitch - FLT_CAM_PITCH
		fltCamPitch -= signf(fltUp) * minf(absf(fltUp) * FLT_DRIFT, FLT_DRIFT_MAX) * fltDrift * fltDelta
	fltCamYaw = wrapf(fltCamBehind + fltLookYaw, -PI, PI)


func _process(fltDelta: float) -> void:
	if bolRiding and not nodTrains.riding():
		_end_ride()
	if bolPlaying and not bolRiding and not bolWaiting and not bolShifted:
		_follow(fltDelta)
	bolShifted = false
	_update_ui(fltDelta)


## The chase camera: behind the body, pulled in when something is in the way.
func _follow(fltDelta: float) -> void:
	if bolInputEnabled:
		var vc2Stick: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
		if vc2Stick != Vector2.ZERO:
			_look(-vc2Stick.x * FLT_STICK_TURN * fltDelta, -vc2Stick.y * FLT_STICK_TURN * 0.7 * fltDelta)
	var nodBody: Node3D = _body(intMode)
	var trnBody: Transform3D = nodBody.get_global_transform_interpolated()
	var fltShare: float = 0.0
	fltLookHold = maxf(fltLookHold - fltDelta, 0.0)
	if intMode != Mode.FOOT:
		var fltFast: float = 1.0
		match intMode:
			Mode.JETSKI:
				fltFast = nodJetski.fltMaxSpeed
			Mode.MICROLIGHT:
				fltFast = nodMicrolight.fltMaxSpeed
			_:
				fltFast = _body(intMode).get("fltMaxSpeed")
		fltShare = clampf(_speed(intMode) / fltFast, 0.0, 1.0)
		if _speed(intMode) > 0.5: # Standing still, look round as long as you like.
			_follow_heading(fltDelta, atan2(trnBody.basis.z.x, trnBody.basis.z.z))
	var vc3Target: Vector3 = (nodWalker.feet_drawn() if intMode == Mode.FOOT else trnBody.origin) + Vector3.UP * camera_for(intMode).z
	if intMode == Mode.FOOT and nodWalker.bolSwimming and not nodWalker.bolClimbing:
		vc3Target.y = nodWalker.fltWaterY + FLT_CAM_SWIM_HEIGHT
	var vc3Back: Vector3 = Basis.from_euler(Vector3(fltCamPitch, fltCamYaw, 0.0)).z
	var fltWant: float = camera_for(intMode).x + camera_for(intMode).y * fltShare
	fltCamDistance = lerpf(fltCamDistance, fltWant, 1.0 - exp(-3.0 * fltDelta))
	var dicWall: Dictionary = _ray(vc3Target, vc3Target + vc3Back * (fltCamDistance + 0.3))
	if not dicWall.is_empty():
		fltCamDistance = maxf(vc3Target.distance_to(dicWall["position"]) - 0.3, 0.15)
	nodCamera.global_position = vc3Target + vc3Back * fltCamDistance
	if in_water():
		var fltSurface: float = nodJetski.global_position.y if intMode == Mode.JETSKI else nodWalker.fltWaterY
		nodCamera.global_position.y = maxf(nodCamera.global_position.y, fltSurface + FLT_CAM_OVER_WATER)
	nodCamera.fltYaw = fltCamYaw
	nodCamera.fltPitch = fltCamPitch
	if intMode == Mode.FOOT:
		_follow_ladder(fltDelta)
		# Right up against a wall the camera is inside the person: don't draw them.
		nodWalker.visible = fltCamDistance > 0.7 or fltLadder > 0.0
	nodCamera._apply_rotation()


## Through a manhole: from over your head looking down on the way down, and from under your feet looking up on the way up.
## Behind you there is only earth, and the shaft's walls don't stop the camera.
func _follow_ladder(fltDelta: float) -> void:
	var fltLeft: float = nodWalker.ladder_left()
	if fltLeft > 0.0 and fltLeft < FLT_LADDER_OUT:
		fltLadder = 0.0 # At once: on the way back it would go through the street.
		return
	fltLadder = move_toward(fltLadder, 0.0 if is_zero_approx(fltLeft) else 1.0, fltDelta / FLT_LADDER_EASE)
	if fltLadder <= 0.0:
		return
	var vc3Feet: Vector3 = nodWalker.feet_drawn()
	if fltLeft < 0.0:
		var fltDown: float = maxf(CitySewer.FLT_FLOOR + fltLeft, 0.0)
		var fltOver: float = FLT_LADDER_OVER
		if fltDown > nodWalker.fltHeight + FLT_LADDER_COVER + 0.3:
			fltOver = minf(fltOver, fltDown - FLT_LADDER_COVER) # Under the cover as soon as there is room over your head.
		vc3LadderCam = vc3Feet + Vector3.UP * fltOver
		fltLadderPitch = -PI * 0.5
	elif fltLeft > 0.0:
		var fltUp: float = maxf(CitySewer.FLT_FLOOR - fltLeft, 0.0)
		var vc3Out: Vector3 = Basis(Vector3.UP, fltCamYaw).z
		var vc3Low: Vector3 = vc3Feet + Vector3.UP * maxf(FLT_LADDER_LOW - fltUp, -FLT_LADDER_UNDER)
		var fltOut: float = FLT_LADDER_BESIDE * (1.0 - smoothstep(FLT_LADDER_IN_FROM, FLT_LADDER_IN_BY, fltUp))
		var dicWall: Dictionary = _ray(vc3Low, vc3Low + vc3Out * (fltOut + 0.3))
		if not dicWall.is_empty():
			fltOut = clampf(vc3Low.distance_to(dicWall["position"]) - 0.3, 0.0, fltOut)
		vc3LadderCam = vc3Low + vc3Out * fltOut
		# At the middle of you from beside, straight up from below.
		fltLadderPitch = atan2(vc3Feet.y + nodWalker.fltHeight * 0.6 - vc3LadderCam.y, fltOut)
	var fltShare: float = smoothstep(0.0, 1.0, fltLadder)
	nodCamera.global_position = nodCamera.global_position.lerp(vc3LadderCam, fltShare)
	nodCamera.fltPitch = lerpf(fltCamPitch, fltLadderPitch, fltShare)


func _update_ui(fltDelta: float) -> void:
	fltMessage = maxf(fltMessage - fltDelta, 0.0)
	fltUiWait -= fltDelta
	if nodPrompt == null or fltUiWait > 0.0:
		return
	fltUiWait = 0.1
	nodPrompt.text = _prompt()


## The first of an action's keys.
static func _key(strAction: String) -> String:
	return GameSettings.prompt_text(strAction).get_slice(",", 0)


## How high you are over the street or the water, metres.
func height_over_ground() -> float:
	var vc3At: Vector3 = _body(intMode).global_position
	var fltX: float = nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodOrigin.world_z(vc3At.z)
	var fltWater: float = CityGen.water_height(fltX, fltZ)
	return maxf(vc3At.y - (CityGen.ground_height(fltX, fltZ) if is_nan(fltWater) else fltWater), 0.0)


func _prompt() -> String:
	if fltMessage > 0.0:
		return strMessage
	if not bolPlaying:
		return ""
	if bolRiding:
		return nodTrains.ride_text()
	if bolWaiting or bolHeld:
		return "Building the city here..."
	if intMode != Mode.FOOT:
		return ""
	var intNear: int = nearest_vehicle()
	if nodWalker.bolClimbing:
		return ""
	if nodWalker.bolSwimming:
		if intNear == Mode.JETSKI:
			return "%s: climb on the jetski, or swim" % GameSettings.prompt_text("move_use")
		if nodWalker.bolBankTooHigh:
			return "Too high to climb: find steps, a boat ramp, a beach or a pier"
		if intNear == Mode.FOOT and owns(Mode.JETSKI):
			return "%s: call your jetski with your phone" % GameSettings.prompt_text("city_phone")
	if intNear != Mode.FOOT:
		return "%s: get %s the %s" % [GameSettings.prompt_text("move_use"), "in" if is_car(intNear) else "on", name_of(intNear)]
	if nodTrains.can_board():
		return "%s: board the train" % GameSettings.prompt_text("city_ride")
	var pckWay: PackedVector3Array = manhole_way()
	if not pckWay.is_empty():
		return "%s: climb %s" % [GameSettings.prompt_text("move_use"), "down into the storm drain" if CityManholes.goes_down(pckWay) else "up to the street"]
	return ""

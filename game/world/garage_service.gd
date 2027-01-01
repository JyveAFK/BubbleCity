class_name GarageService
extends Node3D
## The garages at work: it finds the ones round you, puts their signs up, and fills up or mends the
## vehicle you are on, or on foot the nearest one you left there, for credits. Stop at the pumps for fuel and at the bay for repairs; the
## phone's Vehicles app has the buttons (PhoneVehiclesApp). It costs and takes less where their
## faction likes you (CityFactions), and you pay as it goes: drive off and it stops there.
##
## Where they stand comes from CityGarages. The service stations out by the highways have pumps and a repair workshop too,
## the humans' (CityCountry). Water garages, at the end of a pier, are for the jetski: its pumps are
## along the pier's sides and its bay is the dock in the end. The prices are in GarageSettings.
##
## What flies (CityPlayer.is_flyer) is filled up and mended on a landing pad too: those of the skyports and airports (CityAirports.pads) and the
## one on top of a massive blimp (BlimpDeck). There both are done in the one spot. The humans run them, and they never run dry.

enum Job { NONE, FUEL, REPAIR }

const FLT_LOOK: float = 0.5
## Slower than this you have stopped, metres a second.
const FLT_STOPPED: float = 1.0
## How far over or under the ground still counts, metres.
const FLT_UP: float = 4.0
## Signs are up on garages this near, metres.
const FLT_SIGNS: float = 260.0
## A service station's pumps, from its canopy's middle, metres.
const FLT_STATION: float = 15.0
## Its repair bay from there, in its own frame (x along the highway, y towards it): in front of the workshop, and in through its open door.
const RCT_STATION_BAY: Rect2 = Rect2(-19.5, -34.0, 19.0, 21.0)
## The end of a landing pad's hose, from its post, and how high up, metres.
const FLT_HOSE: float = 0.7
const FLT_HOSE_UP: float = 1.3


## A garage near you, in world metres.
class Stop:
	extends RefCounted
	var objGarage: CityCellData.Garage = null
	## The middle of its ground, or of a service station's canopy.
	var fltX: float = 0.0
	var fltZ: float = 0.0
	## Its cell's origin, for objGarage's own metres.
	var fltCellX: float = 0.0
	var fltCellZ: float = 0.0
	var fltAngle: float = 0.0
	var intFaction: int = CityFactions.Faction.HUMAN
	var nodSigns: Node3D = null
	## A landing pad: of the skyport or airport called strPad, or on a massive blimp (bolDeck), which moves. How far out it counts, how high up it
	## is, and where its post stands from its middle, world metres.
	var bolPad: bool = false
	var bolDeck: bool = false
	var strPad: String = ""
	var fltRadius: float = 0.0
	var fltLevel: float = 0.0
	var vc2Post: Vector2 = Vector2.ZERO

	func title() -> String:
		if bolPad:
			return strPad
		return "Service station" if objGarage == null else GarageService.name_of(objGarage)

	## A service station by a highway.
	func is_station() -> bool:
		return objGarage == null and not bolPad

	func on_water() -> bool:
		return objGarage != null and objGarage.bolWater


const STR_WHOSE: Array[String] = ["Human", "Shorts'", "Elven", "Greenskin", "Undead", "Others'"]

var resSettings: GarageSettings
var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodDelivery: CityDelivery
var nodWear: VehicleWear
var objFactions: CityFactions
## The news, or null: a fuel shortage.
var nodNews: CityNews = null
## The top of the massive blimp near you, or null.
var nodDeck: BlimpDeck = null

## The garages in the districts that are built, by "x,z".
var dicStops: Dictionary[String, Stop] = {}
var fltLook: float = 0.0
## The one you are at, or null, and whether you are at its pumps or its bay.
var objHere: Stop = null
var bolAtPumps: bool = false
var bolAtBay: bool = false
## The vehicle it works on (CityPlayer.Mode): the one you are on, or on foot the nearest that stands here.
var intVehicle: int = CityPlayer.Mode.FOOT

var intJob: int = Job.NONE
## How much of the job was to do at the start and is left (a tank's share or percent), its price a
## unit, and what of that isn't a whole credit yet.
var fltJobAll: float = 0.0
var fltJobLeft: float = 0.0
var fltJobPrice: float = 0.0
var fltOwed: float = 0.0


func setup(resNewSettings: GarageSettings, nodOriginIn: CityOrigin, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer,
		nodDeliveryIn: CityDelivery, nodWearIn: VehicleWear) -> void:
	resSettings = resNewSettings
	nodOrigin = nodOriginIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodDelivery = nodDeliveryIn
	nodWear = nodWearIn
	objFactions = nodDelivery.objFactions
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _place_signs())


static func name_of(objGarage: CityCellData.Garage) -> String:
	return "%s %s" % [STR_WHOSE[CityFactions.of_people(objGarage.objBlock.intPeople)], "water garage" if objGarage.bolWater else "garage"]


# ---------------------------------------------------------------- for the phone

## The vehicle being looked after, or CityPlayer.Mode.FOOT for none.
func vehicle() -> int:
	return intVehicle


## What the rest of a job costs here, credits.
func price(intWhich: int) -> int:
	return ceili(_amount(intWhich) * _unit_price(intWhich) - 0.001)


## And how long it takes, seconds.
func seconds(intWhich: int) -> float:
	return _amount(intWhich) / maxf(_rate(intWhich), 0.0001)


## Why a job can't be done now, or "".
func why_not(intWhich: int) -> String:
	if objHere == null:
		return "Not at a garage"
	if vehicle() == CityPlayer.Mode.FOOT:
		return "Only for what flies" if objHere.bolPad else "Bring your vehicle here"
	if intWhich == Job.FUEL and not VehicleWear.has_engine(vehicle()):
		return "Needs no fuel"
	if _amount(intWhich) <= 0.0:
		return "Tank is full" if intWhich == Job.FUEL else "No damage"
	if intWhich == Job.FUEL and is_dry(objHere) and not _burns_anything():
		return "The pumps are dry"
	if intWhich == Job.FUEL and not bolAtPumps:
		return "Stop at the pumps"
	if intWhich == Job.REPAIR and not bolAtBay:
		if objHere.on_water():
			return "Ride into the dock"
		return "Stop at the workshop" if objHere.is_station() else "Stop at the repair bay"
	return "" if nodDelivery.intCredits > 0 else "No credits"


## Whether a garage has no fuel just now.
func is_dry(objStop: Stop) -> bool:
	return nodNews != null and not objStop.bolPad and nodNews.is_dry(objStop.fltX, objStop.fltZ)


## A burn-anything tank fills up on whatever there is.
func _burns_anything() -> bool:
	return nodPlayer.engine_on(vehicle()) != null and nodPlayer.engine_on(vehicle()).bolBurnsAnything


func start_job(intWhich: int) -> void:
	if why_not(intWhich) != "":
		return
	intJob = intWhich
	fltJobAll = _amount(intWhich)
	fltJobLeft = fltJobAll
	fltJobPrice = _unit_price(intWhich)
	fltOwed = 0.0


func stop_job() -> void:
	intJob = Job.NONE


## How far the job is, 0 to 1.
func progress() -> float:
	return 1.0 - fltJobLeft / maxf(fltJobAll, 0.0001)


## Whether you need a water garage: on the jetski, or swimming.
func wants_water() -> bool:
	return nodPlayer.bolPlaying and nodPlayer.in_water()


## The nearest garages with a repair bay that you can get to as you are now (on land, or on the water), nearest
## first: only those in the districts that are built.
func nearest() -> Array[Stop]:
	var arrOut: Array[Stop] = []
	for objStop: Stop in dicStops.values():
		if (objStop.bolPad and not objStop.bolDeck and nodPlayer.bolPlaying and CityPlayer.is_flyer(nodPlayer.intMode)) or (not objStop.bolPad and objStop.on_water() == wants_water()):
			arrOut.append(objStop)
	arrOut.sort_custom(func(objA: Stop, objB: Stop) -> bool: return distance(objA) < distance(objB))
	return arrOut


## The cheapest of the nearest few, the nearer of two alike; null if there are none.
func cheapest() -> Stop:
	var objBest: Stop = null
	for objStop: Stop in nearest().slice(0, 8):
		if objBest == null or objFactions.price_times(objStop.intFaction) < objFactions.price_times(objBest.intFaction) - 0.001:
			objBest = objStop
	return objBest


## Metres in a straight line from you.
func distance(objStop: Stop) -> float:
	var vc3At: Vector3 = _you()
	return Vector2(nodOrigin.world_x(vc3At.x) - objStop.fltX, nodOrigin.world_z(vc3At.z) - objStop.fltZ).length()


# ---------------------------------------------------------------- the sums

## What there is to do: a share of a tank, or percent.
func _amount(intWhich: int) -> float:
	if vehicle() == CityPlayer.Mode.FOOT:
		return 0.0
	if intWhich == Job.REPAIR:
		return nodWear.damage(vehicle())
	var fltMissing: float = 1.0 - nodWear.fuel(vehicle())
	return fltMissing if fltMissing > 0.005 and VehicleWear.has_engine(vehicle()) else 0.0


## Credits for all of a tank's share of 1, or for one percent.
func _unit_price(intWhich: int) -> float:
	var fltTimes: float = objFactions.price_times(objHere.intFaction) if objHere != null else 1.0
	if intWhich == Job.FUEL:
		var resEngine: VehicleUpgrade = nodPlayer.engine_on(vehicle())
		if resEngine != null:
			fltTimes *= resEngine.fltFuelPrice
		if _burns_anything():
			return resSettings.fltFuelPrice * fltTimes
		return resSettings.fltFuelPrice * fltTimes * (nodNews.fuel_times() if nodNews != null else 1.0)
	return resSettings.fltRepairPrice * 0.01 * fltTimes * (resSettings.fltBicycle if vehicle() == CityPlayer.Mode.BICYCLE else 1.0)


## How much of it is done a second.
func _rate(intWhich: int) -> float:
	var fltTimes: float = objFactions.time_times(objHere.intFaction) if objHere != null else 1.0
	return 1.0 / (resSettings.fltFuelSeconds * fltTimes) if intWhich == Job.FUEL else 100.0 / (resSettings.fltRepairSeconds * fltTimes)


# ---------------------------------------------------------------- the running of it

func _process(fltDelta: float) -> void:
	if nodPlayer == null:
		return
	if dicStops.has("deck") and nodDeck.objOf != null:
		_move_deck(dicStops["deck"])
	fltLook -= fltDelta
	if fltLook <= 0.0:
		fltLook = FLT_LOOK
		_find_stops()
		_look_for_you()
	if intJob != Job.NONE:
		_work(fltDelta)


func _work(fltDelta: float) -> void:
	var bolThere: bool = objHere != null and (bolAtPumps if intJob == Job.FUEL else bolAtBay) and _is_stopped()
	if not bolThere or nodDelivery.intCredits <= 0:
		nodPlayer.say("Stopped: %s" % ("out of credits" if bolThere else "you moved off"), 4.0)
		stop_job()
		return
	var fltDone: float = minf(_rate(intJob) * fltDelta, fltJobLeft)
	fltJobLeft -= fltDone
	fltOwed += fltDone * fltJobPrice
	if intJob == Job.FUEL:
		nodWear.fill(vehicle(), fltDone)
	else:
		nodWear.mend(vehicle(), fltDone)
	var bolFinished: bool = fltJobLeft <= 0.00001
	if bolFinished and intJob == Job.FUEL:
		nodWear.fill(vehicle(), 1.0) # To the brim, past any rounding.
	var intPay: int = mini(ceili(fltOwed - 0.001) if bolFinished else floori(fltOwed), nodDelivery.intCredits)
	nodDelivery.intCredits -= intPay
	fltOwed -= float(intPay)
	if bolFinished:
		nodPlayer.say("Tank full" if intJob == Job.FUEL else "Repaired", 4.0)
		stop_job()


## Every garage and service station in the districts that are built.
func _find_stops() -> void:
	var dicNow: Dictionary[String, Stop] = {}
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		var nodChunk: CityChunk = nodStreamer.dicChunks[vc2iCell]
		if nodChunk == null or nodChunk.objData == null:
			continue
		var objData: CityCellData = nodChunk.objData
		for objGarage: CityCellData.Garage in objData.arrGarages:
			var objStop: Stop = _stop_at(dicNow, objData, objGarage.vc2Mid)
			objStop.objGarage = objGarage
			objStop.fltAngle = atan2(objGarage.vc2Front.x, objGarage.vc2Front.y)
			objStop.intFaction = CityFactions.of_people(objGarage.objBlock.intPeople)
		for objRural: CityCellData.RuralBuilding in objData.arrRural:
			if objRural.intKind == CityCellData.RuralKind.FUEL_CANOPY:
				_stop_at(dicNow, objData, objRural.vc2Position).fltAngle = objRural.fltAngle
		for varSite: Variant in objData.arrLowSites:
			_find_pads(dicNow, objData, varSite)
	if nodDeck != null and nodDeck.objOf != null:
		var objDeck: Stop = dicStops["deck"] if dicStops.has("deck") else Stop.new()
		objDeck.bolPad = true
		objDeck.bolDeck = true
		objDeck.strPad = "Massive blimp"
		dicNow["deck"] = objDeck
		_move_deck(objDeck)
	for strKey: String in dicStops:
		if not dicNow.has(strKey) and dicStops[strKey].nodSigns != null:
			dicStops[strKey].nodSigns.queue_free()
	dicStops = dicNow
	for objStop: Stop in dicStops.values():
		var bolNear: bool = distance(objStop) < FLT_SIGNS
		if bolNear and objStop.nodSigns == null:
			objStop.nodSigns = _make_signs(objStop)
			_place_signs()
		elif not bolNear and objStop.nodSigns != null:
			objStop.nodSigns.queue_free()
			objStop.nodSigns = null


## The landing pads of a skyport or an airport that lie in a district.
func _find_pads(dicNow: Dictionary[String, Stop], objData: CityCellData, objSite: CityAirports.Site) -> void:
	for objPad: CityAirports.Pad in CityAirports.pads(objSite):
		var vc2At: Vector2 = objSite.in_cell(objData, objPad.vc2At)
		if not CityGeom.contains_convex(objData.pckPolygon, vc2At):
			continue
		var objStop: Stop = _stop_at(dicNow, objData, vc2At)
		objStop.bolPad = true
		objStop.strPad = "Skyport" if objSite.intKind == CityAirports.Kind.SKYPORT else "Airport"
		objStop.fltRadius = objPad.fltRadius
		objStop.fltLevel = objSite.fltLevel
		objStop.vc2Post = objSite.vc2Along * (objPad.vc2Post.x - objPad.vc2At.x) + objSite.vc2Front * (objPad.vc2Post.y - objPad.vc2At.y)
		objStop.fltAngle = atan2(objSite.vc2Front.x, objSite.vc2Front.y)


## Where the pad on the blimp is now.
func _move_deck(objStop: Stop) -> void:
	var vc3Pad: Vector3 = nodDeck.pad_at()
	objStop.fltX = nodOrigin.world_x(vc3Pad.x)
	objStop.fltZ = nodOrigin.world_z(vc3Pad.z)
	objStop.fltLevel = vc3Pad.y
	objStop.fltRadius = BlimpDeck.FLT_PAD_NEAR


func _stop_at(dicNow: Dictionary[String, Stop], objData: CityCellData, vc2At: Vector2) -> Stop:
	var strKey: String = "%d,%d" % [roundi(objData.fltOriginX + vc2At.x), roundi(objData.fltOriginZ + vc2At.y)]
	var objStop: Stop = dicStops[strKey] if dicStops.has(strKey) else Stop.new()
	objStop.fltX = objData.fltOriginX + vc2At.x
	objStop.fltZ = objData.fltOriginZ + vc2At.y
	objStop.fltCellX = objData.fltOriginX
	objStop.fltCellZ = objData.fltOriginZ
	dicNow[strKey] = objStop
	return objStop


func _you() -> Vector3:
	return nodPlayer.where()


## Whether you, or one of your vehicles beside you, are at a garage.
func _look_for_you() -> void:
	var objWas: Stop = objHere
	objHere = null
	bolAtPumps = false
	bolAtBay = false
	intVehicle = CityPlayer.Mode.FOOT
	if not nodPlayer.bolPlaying or nodPlayer.bolWaiting or nodPlayer.bolRiding or nodPlayer.bolHeld:
		return
	for objStop: Stop in dicStops.values():
		if distance(objStop) < 60.0 and _part_of(objStop, _you()) != Job.NONE:
			objHere = objStop
			break
	if objHere == null:
		return
	# The one you are on; on foot, the nearest of those standing here.
	var fltNearest: float = INF
	for intI: int in CityPlayer.vehicles():
		if not nodPlayer.arrPlaced[intI] or (nodPlayer.intMode != CityPlayer.Mode.FOOT and nodPlayer.intMode != intI):
			continue
		if objHere.bolPad and not CityPlayer.is_flyer(intI):
			continue
		var vc3At: Vector3 = nodPlayer._body(intI).global_position
		var intPart: int = _part_of(objHere, vc3At)
		if intPart != Job.NONE and vc3At.distance_to(_you()) < fltNearest:
			fltNearest = vc3At.distance_to(_you())
			intVehicle = intI
			bolAtPumps = intPart & Job.FUEL != 0
			bolAtBay = intPart & Job.REPAIR != 0
	if objHere.bolPad and intVehicle == CityPlayer.Mode.FOOT and nodPlayer.intMode != CityPlayer.Mode.FOOT:
		objHere = null # Nothing here for what drives.
		return
	if objWas != objHere and nodPlayer.intMode != CityPlayer.Mode.FOOT and nodPlayer.velocity().length() < 12.0 \
			and (_amount(Job.FUEL) > 0.05 or _amount(Job.REPAIR) > 0.0):
		if objHere.bolPad:
			nodPlayer.say("%s. Stop on the pad for fuel and repairs  ·  %s: pay with your phone" % [objHere.title(), GameSettings.prompt_text("city_phone")], 6.0)
			return
		nodPlayer.say("%s. Stop at the pumps for fuel%s  ·  %s: pay with your phone" % [objHere.title(),
			", at the workshop for repairs" if objHere.is_station() else ", in the dock for repairs" if objHere.on_water() else ", in the bay for repairs", GameSettings.prompt_text("city_phone")], 6.0)


func _is_stopped() -> bool:
	return nodPlayer.velocity().length() < FLT_STOPPED or nodPlayer.intMode == CityPlayer.Mode.FOOT


## Which part of a garage a scene position is at: its pumps (Job.FUEL), its bay (Job.REPAIR), neither, or on a landing pad both together.
func _part_of(objStop: Stop, vc3At: Vector3) -> int:
	var fltX: float = nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodOrigin.world_z(vc3At.z)
	if absf(vc3At.y - _level(objStop)) > FLT_UP:
		return Job.NONE
	if objStop.bolPad:
		return Job.FUEL | Job.REPAIR if Vector2(fltX - objStop.fltX, fltZ - objStop.fltZ).length() < objStop.fltRadius else Job.NONE
	var vc2Off: Vector2 = Vector2(fltX - objStop.fltX, fltZ - objStop.fltZ)
	if objStop.is_station():
		if vc2Off.length() < FLT_STATION:
			return Job.FUEL
		var vc2Out: Vector2 = Vector2(sin(objStop.fltAngle), cos(objStop.fltAngle))
		return Job.REPAIR if RCT_STATION_BAY.has_point(Vector2(vc2Off.dot(Vector2(vc2Out.y, -vc2Out.x)), vc2Off.dot(vc2Out))) else Job.NONE
	var vc2F: Vector2 = objStop.objGarage.vc2Front
	var vc2Local: Vector2 = Vector2(vc2Off.dot(Vector2(vc2F.y, -vc2F.x)), vc2Off.dot(vc2F))
	if CityGarages.at_water_pumps(vc2Local) if objStop.on_water() else CityGarages.pumps(objStop.objGarage).has_point(vc2Local):
		return Job.FUEL
	return Job.REPAIR if CityGarages.bay(objStop.objGarage).has_point(vc2Local) else Job.NONE


## The end of the nearest pump's hose to a scene position, at the garage you are at (as CityGarageMesh and
## CityPlaceholders.fuel_canopy build them).
func pump_near(vc3At: Vector3) -> Vector3:
	if objHere.bolDeck and nodDeck.objOf != null:
		return nodDeck.hose_at()
	if objHere.bolPad:
		var vc2Hose: Vector2 = objHere.vc2Post - objHere.vc2Post.normalized() * FLT_HOSE
		return Vector3(nodOrigin.scene_x(objHere.fltX + vc2Hose.x), objHere.fltLevel + FLT_HOSE_UP, nodOrigin.scene_z(objHere.fltZ + vc2Hose.y))
	var arrPumps: Array[Vector3] = []
	for intI: int in range(-1, 2):
		if objHere.objGarage == null:
			for fltRow: float in [-4.0, 4.0]:
				arrPumps.append(Vector3(float(intI) * 5.0, 1.1, fltRow))
		elif objHere.on_water():
			for fltSide: float in [-1.0, 1.0]:
				arrPumps.append(Vector3(fltSide * (CityGarages.FLT_PIER_WIDE * 0.5 - 0.38), 1.3,
					CityGarages.FLT_DOCK * -0.5 + (CityGarages.FLT_HALL - CityGarages.FLT_DOCK) * 0.25 * float(intI) + 0.52))
		else:
			var vc2H: Vector2 = objHere.objGarage.vc2Size * 0.5
			arrPumps.append(Vector3((vc2H.x - 5.0) * 0.36 * float(intI) + 0.52, 1.3, vc2H.y - CityGarages.FLT_PUMPS))
	var trnHere: Transform3D = Transform3D(Basis(Vector3.UP, objHere.fltAngle), Vector3(nodOrigin.scene_x(objHere.fltX), _level(objHere), nodOrigin.scene_z(objHere.fltZ)))
	var vc3Best: Vector3 = trnHere * arrPumps[0]
	for vc3Pump: Vector3 in arrPumps:
		if (trnHere * vc3Pump).distance_squared_to(vc3At) < vc3Best.distance_squared_to(vc3At):
			vc3Best = trnHere * vc3Pump
	return vc3Best


## The height its ground or deck is at.
func _level(objStop: Stop) -> float:
	if objStop.bolPad:
		return objStop.fltLevel
	return CityGarageMesh.Y_DECK if objStop.on_water() else CityGen.ground_height(objStop.fltX, objStop.fltZ) + CityGarageMesh.Y_SLAB


# ---------------------------------------------------------------- signs

## Words on the canopy, over the bay and on the tall sign; and a light over each part.
func _make_signs(objStop: Stop) -> Node3D:
	var nodSigns: Node3D = Node3D.new()
	add_child(nodSigns)
	if objStop.bolDeck:
		return nodSigns # BlimpDeck has them.
	if objStop.bolPad:
		var vc2Along: Vector2 = Vector2(cos(objStop.fltAngle), -sin(objStop.fltAngle))
		var vc3Post: Vector3 = Vector3(objStop.vc2Post.dot(vc2Along), 0.0, objStop.vc2Post.dot(Vector2(-vc2Along.y, vc2Along.x)))
		for fltSide: float in [-1.0, 1.0]:
			_text(nodSigns, "FUEL + REPAIRS", vc3Post + Vector3(0.0, CityAirportMesh.FLT_BOARD, fltSide * 0.14), 92, 0.0 if fltSide > 0.0 else PI)
		_light(nodSigns, vc3Post + Vector3(0.0, 3.6, -2.5))
		return nodSigns
	if objStop.objGarage == null:
		# Its own model has signs, but for the workshop's.
		var vc2Door: Vector2 = CityCountry.VC2_WORKSHOP - CityCountry.VC2_CANOPY
		_text(nodSigns, "REPAIRS", Vector3(vc2Door.x, 4.6, vc2Door.y + 5.8), 110, 0.0)
		_light(nodSigns, Vector3(vc2Door.x + 4.6, 3.4, vc2Door.y + 7.5))
		return nodSigns
	if objStop.on_water():
		_make_water_signs(nodSigns, objStop.title().to_upper())
		return nodSigns
	var vc2H: Vector2 = objStop.objGarage.vc2Size * 0.5
	var fltPumps: float = vc2H.y - CityGarages.FLT_PUMPS
	var fltFront: float = -vc2H.y + CityGarages.FLT_BUILDING
	var fltBay: float = vc2H.x - CityGarages.FLT_BAY * 0.5
	_text(nodSigns, "FUEL", Vector3(0.0, 5.72, fltPumps + 5.65), 120, 0.0)
	_text(nodSigns, "REPAIRS", Vector3(fltBay, 4.72, fltFront + 0.12), 88, 0.0)
	_text(nodSigns, objStop.title().to_upper(), Vector3(-CityGarages.FLT_BAY * 0.5, 4.2, fltFront + 0.12), 84, 0.0)
	for fltSide: float in [-1.0, 1.0]:
		_text(nodSigns, "FUEL\n+\nFIX", Vector3(-vc2H.x + 1.0 + fltSide * 0.27, 7.75, vc2H.y - 1.0), 104, fltSide * PI * 0.5)
	for vc3At: Vector3 in [Vector3(0.0, 3.3, fltPumps), Vector3(fltBay, 3.4, fltFront - 3.5)]:
		_light(nodSigns, vc3At)
	return nodSigns


## On a water garage: over the pumps on both sides, over the dock, and its name towards the land.
static func _make_water_signs(nodInto: Node3D, strTitle: String) -> void:
	var fltEnd: float = CityGarages.FLT_HALL * 0.5
	var fltPumps: float = CityGarages.FLT_DOCK * -0.5
	var fltOut: float = CityGarages.FLT_PIER_WIDE * 0.5 + CityGarageMesh.FLT_CANOPY_OUT
	_text(nodInto, "REPAIRS", Vector3(0.0, 5.2, fltEnd + 0.1), 110, 0.0)
	_text(nodInto, strTitle, Vector3(0.0, 4.6, -fltEnd - 0.1), 84, PI)
	_light(nodInto, Vector3(0.0, 3.4, fltEnd - CityGarages.FLT_DOCK * 0.5))
	for fltSide: float in [-1.0, 1.0]:
		_text(nodInto, "FUEL", Vector3(fltSide * (fltOut + 0.15), CityGarageMesh.FLT_SIDE_CANOPY + 0.25, fltPumps), 120, fltSide * PI * 0.5)
		_light(nodInto, Vector3(fltSide * (CityGarages.FLT_PIER_WIDE * 0.5 + 1.0), 3.0, fltPumps))


static func _light(nodInto: Node3D, vc3At: Vector3) -> void:
	var nodLight: OmniLight3D = OmniLight3D.new()
	nodLight.position = vc3At
	nodLight.light_color = Color(1.0, 0.94, 0.84)
	nodLight.light_energy = 2.2
	nodLight.omni_range = 13.0
	nodLight.light_specular = 0.1 # No hot spots in the wet ground and the ceiling.
	nodLight.shadow_enabled = false
	nodLight.distance_fade_enabled = true
	nodLight.distance_fade_begin = 120.0
	nodInto.add_child(nodLight)


static func _text(nodInto: Node3D, strText: String, vc3At: Vector3, intSize: int, fltTurn: float) -> void:
	var nodText: Label3D = Label3D.new()
	nodText.text = strText
	nodText.font_size = intSize
	nodText.pixel_size = 0.008
	nodText.line_spacing = -30.0
	nodText.outline_size = 16
	nodText.outline_modulate = Color(0.04, 0.04, 0.06)
	nodText.position = vc3At
	nodText.rotation.y = fltTurn
	nodText.double_sided = false
	nodInto.add_child(nodText)


func _place_signs() -> void:
	for objStop: Stop in dicStops.values():
		if objStop.nodSigns == null:
			continue
		objStop.nodSigns.position = Vector3(nodOrigin.scene_x(objStop.fltX), _level(objStop), nodOrigin.scene_z(objStop.fltZ))
		objStop.nodSigns.rotation.y = objStop.fltAngle

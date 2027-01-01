class_name CitySoundSpots
extends Node3D
## The city's close-up sounds, each from its own place: the buzz of neon signs, steam, nightclubs, shops
## (the cash register, the doorbell, the door) and far-off sirens. Only the nearest few of each play
## (SoundSettings), handed round between a handful of players like CitySignLights' lamps.
## Every people's buildings and shops share the same sounds (Jyve, 2026-12-25).
##
## Where the signs are comes from CityCellData.pckGlows; the rest from pckSounds, which gather() fills on
## the worker thread. Nothing plays while the camera is underground.

enum Kind { STEAM, SHOP, CLUB }
## The ones that go on and on, by name in SoundSettings.dicLoops.
const STR_LOOPS: Array[String] = ["neon", "steam", "club"]
## A place in CityCellData.pckSounds: x, y, z in the cell's frame, and its Kind.
const INT_FLOATS: int = 4
## Seconds between looks at what is near, and for a sound to fade in or out.
const FLT_WAIT: float = 0.25
const FLT_FADE: float = 0.6
## Signs at least this strong buzz (CityGlows' power).
const FLT_NEON_POWER: float = 0.3
## A shop sound comes from one of this many nearest shops.
const INT_SHOPS: int = 4
const INT_SHOP_PLAYERS: int = 2
## How often steam comes out of an alley, an industrial plot and a street's grate.
const FLT_ALLEY_STEAM: float = 0.6
const FLT_PLOT_STEAM: float = 0.35
const FLT_STREET_STEAM: float = 0.12


## One player for the loops, and the place it has now.
class Voice:
	extends RefCounted
	var nodPlayer: AudioStreamPlayer3D
	## Empty: free.
	var strKey: String = ""
	var fltWant: float = 0.0
	var fltNow: float = 0.0


var resSettings: SoundSettings
var nodCamera: Camera3D
var nodStreamer: CityStreamer
var nodSound: CitySound
var dicVoices: Dictionary[String, Array] = {}
var arrShopPlayers: Array[AudioStreamPlayer3D] = []
var nodSiren: AudioStreamPlayer3D
var vc3SirenSpeed: Vector3 = Vector3.ZERO
## The shops near the camera, nearest first, in the scene's frame.
var arrShops: Array[Vector3] = []
var fltWait: float = 0.0
var fltShopWait: float = 0.0
var fltSirenWait: float = 0.0


# ---------------------------------------------------------------- where they are (worker thread)

## The places in a district that make a sound. The same for the same district, always.
static func gather(objData: CityCellData, objGround: CityMeshBuilder) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if not CityAddresses.has_building(objLot):
				continue
			if objLot.bolNightclub:
				_add(pckOut, objGround, objLot.vc2Door, 2.0, Kind.CLUB)
			elif objLot.bolOnStreet and (objLot.bolPizza or objLot.intType == CityCellData.LotType.SHOP
					or (objLot.intType == CityCellData.LotType.KIOSK and not CityKiosks.is_one(objLot))):
				_add(pckOut, objGround, objLot.vc2Door, 1.5, Kind.SHOP)
			elif objLot.intType == CityCellData.LotType.WAREHOUSE and _roll(objData, objLot.vc2Door) < FLT_PLOT_STEAM:
				_add(pckOut, objGround, objLot.vc2Door, 3.0, Kind.STEAM)
	for objShop: CityKiosks.Shop in objData.arrKiosks:
		if objShop.intKind == CityKiosks.Kind.PLANT:
			# High enough not to be taken for a grate in the pavement (CityClutter._steam).
			_add(pckOut, objGround, CityGeom.centroid(objShop.pckWalls), 3.8, Kind.STEAM)
		elif objShop.intKind != CityKiosks.Kind.POLICE:
			_add(pckOut, objGround, objShop.before(0.0, 0.0), 1.5, Kind.SHOP)
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.length() < 12.0:
			continue
		var fltChance: float = 0.0
		match objRoad.intClass:
			CityCellData.RoadClass.ALLEY:
				fltChance = FLT_ALLEY_STEAM
			CityCellData.RoadClass.STREET:
				fltChance = FLT_STREET_STEAM
		var fltRoll: float = _roll(objData, objRoad.vc2A + objRoad.vc2B)
		if fltRoll >= fltChance:
			continue
		# By the kerb, somewhere along it.
		var vc2Side: Vector2 = objRoad.direction().orthogonal() * (objRoad.fltWidth * 0.5 - 0.3)
		_add(pckOut, objGround, objRoad.vc2A.lerp(objRoad.vc2B, lerpf(0.2, 0.8, fltRoll / fltChance)) + vc2Side, 0.3, Kind.STEAM)
	return pckOut


static func _add(pckOut: PackedFloat32Array, objGround: CityMeshBuilder, vc2At: Vector2, fltUp: float, intKind: int) -> void:
	pckOut.append_array(PackedFloat32Array([vc2At.x, objGround.ground_at(vc2At.x, vc2At.y) + fltUp, vc2At.y, float(intKind)]))


static func _roll(objData: CityCellData, vc2At: Vector2) -> float:
	return CitySettings.rand01([objData.intSeed, 907, roundi(vc2At.x * 10.0), roundi(vc2At.y * 10.0)])


# ---------------------------------------------------------------- playing them

func setup(resNewSettings: SoundSettings, nodNewCamera: Camera3D, nodNewStreamer: CityStreamer, nodNewSound: CitySound, nodOrigin: CityOrigin) -> void:
	resSettings = resNewSettings
	nodCamera = nodNewCamera
	nodStreamer = nodNewStreamer
	nodSound = nodNewSound
	for strLoop: String in STR_LOOPS:
		var arrVoices: Array[Voice] = []
		var sndLoop: AudioStream = resSettings.dicLoops.get(strLoop)
		if sndLoop != null:
			SoundSettings.loop(sndLoop)
			for intI: int in range(int(resSettings.dicLoopCount.get(strLoop, 1))):
				var objVoice: Voice = Voice.new()
				objVoice.nodPlayer = _make_player(sndLoop, float(resSettings.dicLoopReach.get(strLoop, 30.0)))
				arrVoices.append(objVoice)
		dicVoices[strLoop] = arrVoices
	for intI: int in range(INT_SHOP_PLAYERS):
		arrShopPlayers.append(_make_player(null, resSettings.fltShopReach))
		arrShopPlayers[intI].volume_db = resSettings.fltShopDb
	# A siren is heard over the whole district: how far off it is mostly turns it round you.
	nodSiren = _make_player(null, resSettings.fltSirenFar * 3.0)
	nodSiren.unit_size = resSettings.fltSirenNear
	nodSiren.volume_db = resSettings.fltSirenDb
	fltShopWait = randf_range(1.0, resSettings.fltShopWaitMin)
	fltSirenWait = randf_range(resSettings.fltSirenWaitMin * 0.3, resSettings.fltSirenWaitMin)
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


## A player heard up to fltReach metres away.
func _make_player(sndStream: AudioStream, fltReach: float) -> AudioStreamPlayer3D:
	var nodPlayer: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	nodPlayer.stream = sndStream
	nodPlayer.bus = CitySound.STR_BUS
	nodPlayer.max_distance = fltReach
	nodPlayer.unit_size = fltReach * 0.14
	nodPlayer.max_db = 3.0
	add_child(nodPlayer)
	return nodPlayer


func _process(fltDelta: float) -> void:
	if nodCamera == null or not nodSound.nodClock.bolRunning:
		return
	fltWait -= fltDelta
	if fltWait <= 0.0:
		fltWait = FLT_WAIT
		_choose()
	for strLoop: String in dicVoices:
		for objVoice: Voice in dicVoices[strLoop]:
			objVoice.fltNow = move_toward(objVoice.fltNow, objVoice.fltWant, fltDelta / FLT_FADE)
			if objVoice.fltNow > 0.0:
				objVoice.nodPlayer.volume_db = float(resSettings.dicLoopDb.get(strLoop, 0.0)) + linear_to_db(objVoice.fltNow)
			elif objVoice.nodPlayer.playing:
				objVoice.nodPlayer.stop()
	_shops(fltDelta)
	_sirens(fltDelta)


## Finds what is near and gives the nearest ones the players.
func _choose() -> void:
	var dicFound: Dictionary[String, Array] = {"neon": [], "steam": [], "club": []}
	arrShops.clear()
	if not nodSound.bolUnder:
		_look_round(dicFound)
	for strLoop: String in dicVoices:
		_hand_out(strLoop, dicFound[strLoop])


## Fills dicFound with [distance, key, place in the scene] by loop, and arrShops.
func _look_round(dicFound: Dictionary[String, Array]) -> void:
	var vc3At: Vector3 = nodCamera.global_position
	var fltNeon: float = resSettings.dicLoopReach.get("neon", 0.0)
	var fltSteam: float = resSettings.dicLoopReach.get("steam", 0.0)
	var fltClub: float = resSettings.dicLoopReach.get("club", 0.0)
	var arrNear: Array[Array] = []
	var fltCell: float = CityGen.cell_size()
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		var nodChunk: CityChunk = nodStreamer.dicChunks[vc2iCell]
		var vc3Local: Vector3 = vc3At - nodChunk.position
		# A district reaches a little past its square.
		if vc3Local.x < -fltCell or vc3Local.x > fltCell * 2.0 or vc3Local.z < -fltCell or vc3Local.z > fltCell * 2.0:
			continue
		var pckGlows: PackedFloat32Array = nodChunk.objData.pckGlows
		for intI: int in range(0, pckGlows.size(), CityGlows.INT_FLOATS):
			if absf(pckGlows[intI] - vc3Local.x) > fltNeon or absf(pckGlows[intI + 2] - vc3Local.z) > fltNeon or pckGlows[intI + 6] < FLT_NEON_POWER:
				continue
			var vc3Sign: Vector3 = Vector3(pckGlows[intI], pckGlows[intI + 1], pckGlows[intI + 2])
			var fltFar: float = vc3Sign.distance_to(vc3Local)
			# Silent once its street's neon has gone off at dawn.
			if fltFar < fltNeon and CityChunk.neon_of(int(pckGlows[intI + 7])) > 0.5:
				dicFound["neon"].append([fltFar, "%d,%d,%d" % [vc2iCell.x, vc2iCell.y, intI], nodChunk.position + vc3Sign])
		var pckSounds: PackedFloat32Array = nodChunk.objData.pckSounds
		for intI: int in range(0, pckSounds.size(), INT_FLOATS):
			var vc3Place: Vector3 = Vector3(pckSounds[intI], pckSounds[intI + 1], pckSounds[intI + 2])
			var fltFar: float = vc3Place.distance_to(vc3Local)
			var arrPlace: Array = [fltFar, "%d,%d,%d" % [vc2iCell.x, vc2iCell.y, intI], nodChunk.position + vc3Place]
			match int(pckSounds[intI + 3]):
				Kind.STEAM:
					if fltFar < fltSteam:
						dicFound["steam"].append(arrPlace)
				Kind.CLUB:
					if fltFar < fltClub:
						dicFound["club"].append(arrPlace)
				Kind.SHOP:
					if fltFar < resSettings.fltShopReach * 0.8:
						arrNear.append(arrPlace)
	arrNear.sort_custom(_nearer)
	for arrPlace: Array in arrNear.slice(0, INT_SHOPS):
		arrShops.append(arrPlace[2])


## Keeps the players that already have one of the nearest places, fades out the others, and gives the
## silent ones a new place.
func _hand_out(strLoop: String, arrFound: Array) -> void:
	var arrVoices: Array = dicVoices[strLoop]
	arrFound.sort_custom(_nearer)
	var dicWanted: Dictionary[String, Vector3] = {}
	for arrPlace: Array in arrFound.slice(0, arrVoices.size()):
		dicWanted[String(arrPlace[1])] = arrPlace[2]
	for objVoice: Voice in arrVoices:
		if objVoice.strKey != "" and dicWanted.has(objVoice.strKey):
			objVoice.fltWant = 1.0
			dicWanted.erase(objVoice.strKey)
		else:
			objVoice.fltWant = 0.0
			if objVoice.fltNow <= 0.0:
				objVoice.strKey = ""
	for strKey: String in dicWanted:
		for objVoice: Voice in arrVoices:
			if objVoice.strKey != "":
				continue
			objVoice.strKey = strKey
			objVoice.fltWant = 1.0
			objVoice.nodPlayer.position = dicWanted[strKey]
			# No two alike, and none in step.
			objVoice.nodPlayer.pitch_scale = randf_range(0.93, 1.07)
			objVoice.nodPlayer.volume_db = -80.0
			objVoice.nodPlayer.play(randf() * objVoice.nodPlayer.stream.get_length())
			break


static func _nearer(arrA: Array, arrB: Array) -> bool:
	return float(arrA[0]) < float(arrB[0])


func _shops(fltDelta: float) -> void:
	fltShopWait -= fltDelta
	if fltShopWait > 0.0 or arrShops.is_empty() or resSettings.arrShop.is_empty():
		return
	fltShopWait = randf_range(resSettings.fltShopWaitMin, maxf(resSettings.fltShopWaitMax, resSettings.fltShopWaitMin))
	for nodPlayer: AudioStreamPlayer3D in arrShopPlayers:
		if nodPlayer.playing:
			continue
		nodPlayer.stream = resSettings.arrShop.pick_random()
		nodPlayer.position = arrShops.pick_random()
		nodPlayer.pitch_scale = randf_range(0.94, 1.06)
		nodPlayer.play()
		return


func _sirens(fltDelta: float) -> void:
	if nodSiren.playing:
		nodSiren.position += vc3SirenSpeed * fltDelta
		if nodSound.bolUnder:
			nodSiren.volume_db -= fltDelta * 40.0
			if nodSiren.volume_db < -60.0:
				nodSiren.stop()
		return
	fltSirenWait -= fltDelta
	if fltSirenWait > 0.0 or resSettings.arrSirens.is_empty():
		return
	fltSirenWait = randf_range(resSettings.fltSirenWaitMin, maxf(resSettings.fltSirenWaitMax, resSettings.fltSirenWaitMin))
	# None far out in the country or under the ground.
	if nodSound.bolUnder or nodSound.fltCity < 0.2:
		return
	var vc3Way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	nodSiren.position = nodCamera.global_position + vc3Way * randf_range(resSettings.fltSirenNear, resSettings.fltSirenFar)
	vc3SirenSpeed = vc3Way.cross(Vector3.UP) * resSettings.fltSirenSpeed * (1.0 if randf() < 0.5 else -1.0)
	nodSiren.stream = resSettings.arrSirens.pick_random()
	nodSiren.volume_db = resSettings.fltSirenDb
	nodSiren.play()


## Everything playing stays where it is in the world.
func _on_origin_shifted(vc3Offset: Vector3) -> void:
	for nodChild: Node in get_children():
		(nodChild as Node3D).position -= vc3Offset
	fltWait = 0.0

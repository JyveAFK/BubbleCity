class_name CityTraffic
extends Node3D
## The other cars on the road (M10): ordinary traffic that thins out through the night, and the bands
## of special drivers (street racers and cops, drunks, criminals) that come out at their hours. All of
## it is tuned in game/traffic/traffic_settings.tres (TrafficSettings).
##
## Cars only exist round the camera: they are put on the road out of sight and taken off once they are
## far away. How they drive: TrafficDriver. The roads they drive on: TrafficGraph, made on a worker
## thread as you move from district to district. How they look, and what makes them solid: TrafficDraw.
## It also runs the traffic lights' clock (TrafficLights), with or without cars.
##
## Drop it in: call setup() once the streamer and player are.

## You and one of them have run into each other (GameJuice).
signal you_hit(objHit: VehicleHit)
## You have crushed one of them, in something that does (MissionRunner.is_wrecking), and what it costs (WreckSettings).
signal you_wrecked(vc3At: Vector3, vc3Speed: Vector3, intPrice: int)

## Every driver thinks this often, seconds; those far off half as often.
const FLT_THINK: float = 0.1
const FLT_FAR: float = 170.0
## Cars are looked up in squares this size, metres; a driver never looks further.
const FLT_BUCKET: float = 100.0
## New cars come this far away at least, ahead of the camera and behind it, metres.
const FLT_NEW_AHEAD: float = 210.0
const FLT_NEW_BEHIND: float = 90.0
## At the start, or after a jump, the roads are filled up from here on.
const FLT_NEW_FIRST: float = 28.0
## Seconds to look round for another car to put on or take off.
const FLT_ROUND: float = 0.12
const FLT_FADE: float = 0.7
## A band's driver takes this many tries to find a road for.
const INT_TRIES: int = 10
## How much each of the options card's settings leaves of the traffic: off, fewer, normal.
const ARR_AMOUNTS: Array[float] = [0.0, 0.5, 1.0]
## Closing in on each other faster than this when you touch is a hit, metres a second. Slower, the
## other car only stops.
const FLT_HIT: float = 2.5
## They touch from this far apart, metres, or if they will within this long at the speed they close, seconds.
const FLT_TOUCH: float = 0.12
const FLT_SOON: float = 0.034
## Touching this near a corner, as a share of half the car's size, may be either side of it.
const FLT_CORNER: float = 0.2
## Overlapping by less than this across the car, metres, you only clip its side, however fast you meet.
const FLT_CLIP: float = 0.45
## How much of the speed they meet at they bounce apart with.
const FLT_BOUNCE: float = 0.3
## A light touch pushes you aside by no more than this, metres a second, and the other driver stops for a
## moment only if they were driving into you faster than the second one.
const FLT_NUDGE_MOST: float = 5.0
const FLT_NUDGE_STOPS: float = 4.0
## The most a hit changes your speed, metres a second, and how fast it spins either of you, radians a second.
const FLT_KNOCK_MOST: float = 16.0
const FLT_SPIN_MOST: float = 8.0
## How much spin there is in each metre a second they meet at.
const FLT_SPIN_SHARE: float = 0.76
## Buses and lorries with their trailers are no longer than this, metres, and what buses are painted
## (TrafficModels.ARR_PAINT).
const FLT_LONGEST: float = 16.0
const INT_BUS_PAINT: int = 5
## A truck that keeps to the highways fades out this far before one ends, metres.
const FLT_HIGHWAY_ENDS: float = 90.0
## Going slower than this you crush nothing, metres a second. A crushed car is pushed on with this much of your speed, and how fast it
## can be set spinning, radians a second.
const FLT_CRUSHES: float = 0.5
const FLT_WRECK_PUSH: float = 0.45
const FLT_WRECK_SPIN: float = 1.6
## However much more damage a mission has you do, a car is knocked no harder than this many times as usual.
const FLT_FORCE_MOST: float = 3.0
## Your weight by CityPlayer.Mode, kg (theirs: TrafficModels.weight_of): the lighter one is thrown more.
const ARR_YOUR_WEIGHTS: Array[float] = [80.0, 90.0, 300.0, 1300.0, 400.0, 350.0, 1250.0, 950.0, 2300.0, 2100.0]

var resSettings: TrafficSettings
var nodOrigin: CityOrigin
var nodCamera: Camera3D
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodClock: NightClock
var nodDraw: TrafficDraw
## The news, or null: busier streets, closed roads, jams.
var nodNews: CityNews = null
var objJam: TrafficJam = TrafficJam.new()
var fltLightShare: float = GameSettings.light().fltTraffic if GameSettings.is_light() else 1.0

var objGraph: TrafficGraph = null
var arrCars: Array[TrafficCar] = []
## You, as the drivers see you. Only in the buckets while you are down on the ground.
var objYou: TrafficCar = TrafficCar.new()
var bolYouThere: bool = false
## How far each band is moved tonight, hours, and which night that was for.
var pckDrifts: PackedFloat32Array = PackedFloat32Array()
var intDriftsFor: int = -1

var _dicBuckets: Dictionary[Vector2i, Array] = {}
var _dicNear: Dictionary[Vector2i, Array] = {}
var _fltBuckets: float = 0.0
var _fltRound: float = 0.0
## The Edges near the camera and their weights added up, for finding somewhere for a new car.
var _pckNear: PackedInt32Array = PackedInt32Array()
var _pckWeights: PackedFloat32Array = PackedFloat32Array()
## The ones of them a street race goes along.
var _pckRace: PackedInt32Array = PackedInt32Array()
var _fltKilometres: float = 0.0
var _fltNearWait: float = 0.0
## Fill the roads up at once.
var _bolFirst: bool = true
var _fltYouX: float = NAN
var _fltYouZ: float = NAN
var _vc2iCell: Vector2i = Vector2i(2147483647, 0)
var _intCells: int = 0
var _intTask: int = -1
var _objNew: TrafficGraph = null
## The news about the roads that objGraph is marked with.
var _intNews: int = 0


func setup(resSettingsIn: TrafficSettings, nodOriginIn: CityOrigin, nodCameraIn: Camera3D, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer, nodClockIn: NightClock) -> void:
	resSettings = resSettingsIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodClock = nodClockIn
	process_priority = -5 # After the origin has shifted, before the camera follows the player.
	nodDraw = TrafficDraw.new()
	nodDraw.name = "Draw"
	add_child(nodDraw)
	nodDraw.setup(self)


func _process(fltDelta: float) -> void:
	TrafficLights.advance(fltDelta)
	if resSettings == null or nodStreamer == null:
		return
	_update_graph()
	if objGraph == null:
		return
	if _intNews != NewsRoads.current().intVersion:
		_take_news()
	_watch_you(fltDelta)
	_fltBuckets -= fltDelta
	if _fltBuckets <= 0.0:
		_fltBuckets = 0.1
		_fill_buckets()
	_populate(fltDelta)
	if nodNews != null:
		objJam.update(self, fltDelta)
	var vc2Camera: Vector2 = camera_at()
	for objCar: TrafficCar in arrCars:
		objCar.fltThink -= fltDelta
		if objCar.fltThink <= 0.0:
			var fltEvery: float = FLT_THINK if objCar.vc2At.distance_to(vc2Camera) < FLT_FAR else FLT_THINK * 2.0
			if objCar.bolJam:
				objJam.think(objCar, self, fltEvery - objCar.fltThink)
			else:
				TrafficDriver.think(objCar, self, fltEvery - objCar.fltThink)
				if objCar.objPath.bolJam:
					objJam.keep_to_row(objCar, self)
			objCar.fltThink += fltEvery
			if objCar.fltThink <= 0.0:
				objCar.fltThink = fltEvery
		# In a jam most of them stand quite still.
		var bolStill: bool = objCar.bolJam and objCar.fltSpeed <= 0.0 and objCar.fltAccel <= 0.0 and not objCar.bolKnocked
		if not bolStill:
			objCar.varStill = null
		var fltSideways: float = 0.0 if bolStill else objCar.move(objGraph, fltDelta)
		if bolStill:
			objCar.fltHitWait = maxf(objCar.fltHitWait - fltDelta, 0.0)
			if objCar.varStill == null:
				objCar.varStill = objCar.placed(0.0)
		objCar.fltShown = move_toward(objCar.fltShown, 0.0 if objCar.bolLeaving else 1.0, fltDelta / FLT_FADE)
		if bolYouThere:
			_check_hit(objCar)
			if objCar.objTrailer != null:
				_check_hit(objCar.objTrailer)
		nodDraw.show_car(objCar, fltSideways)
	nodDraw.finish(fltDelta)


## The camera from the graph's corner.
func camera_at() -> Vector2:
	return Vector2(nodOrigin.world_x(nodCamera.global_position.x) - objGraph.fltBaseX, nodOrigin.world_z(nodCamera.global_position.z) - objGraph.fltBaseZ)


## The game's hour, 0 to 24.
func hour() -> float:
	return nodClock.hour()


## Everyone on the road within FLT_BUCKET of a spot, and some a bit further; you too.
func near(vc2Spot: Vector2) -> Array:
	var vc2iKey: Vector2i = Vector2i((vc2Spot / FLT_BUCKET).floor())
	if _dicNear.has(vc2iKey):
		return _dicNear[vc2iKey]
	var arrOut: Array = []
	for intZ: int in range(-1, 2):
		for intX: int in range(-1, 2):
			var vc2iAt: Vector2i = vc2iKey + Vector2i(intX, intZ)
			if _dicBuckets.has(vc2iAt):
				arrOut.append_array(_dicBuckets[vc2iAt])
	_dicNear[vc2iKey] = arrOut
	return arrOut


func _fill_buckets() -> void:
	_dicBuckets.clear()
	_dicNear.clear()
	for objEdge: TrafficGraph.Edge in objGraph.arrEdges:
		objEdge.intCars = 0
	for objCar: TrafficCar in arrCars:
		if not objCar.bolLeaving:
			_put_in_bucket(objCar)
			if objCar.objTrailer != null:
				_put_in_bucket(objCar.objTrailer)
			objGraph.arrEdges[objCar.intNext if objCar.bolTurning and objCar.intNext >= 0 else objCar.intEdge].intCars += 1
	if bolYouThere:
		_put_in_bucket(objYou)


func _put_in_bucket(objCar: TrafficCar) -> void:
	var vc2iKey: Vector2i = Vector2i((objCar.vc2At / FLT_BUCKET).floor())
	if not _dicBuckets.has(vc2iKey):
		_dicBuckets[vc2iKey] = []
	_dicBuckets[vc2iKey].append(objCar)


# ---------------------------------------------------------------- you

## Keeps objYou where you are.
func _watch_you(fltDelta: float) -> void:
	bolYouThere = nodPlayer.bolPlaying and not nodPlayer.bolRiding and not nodPlayer.bolWaiting
	if not bolYouThere:
		_fltYouX = NAN
		return
	var nodBody: Node3D = nodPlayer.body()
	var fltX: float = nodOrigin.world_x(nodBody.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodBody.global_position.z)
	if not is_nan(_fltYouX) and fltDelta > 0.0:
		var vc2Step: Vector2 = Vector2(fltX - _fltYouX, fltZ - _fltYouZ) / fltDelta
		var vc2Was: Vector2 = objYou.vc2Way * objYou.fltSpeed
		if vc2Step.length() < 90.0:
			vc2Was = vc2Was.lerp(vc2Step, 1.0 - exp(-10.0 * fltDelta))
		objYou.fltSpeed = vc2Was.length()
		if objYou.fltSpeed > 1.0:
			objYou.vc2Way = vc2Was / objYou.fltSpeed
	_fltYouX = fltX
	_fltYouZ = fltZ
	objYou.vc2At = Vector2(fltX - objGraph.fltBaseX, fltZ - objGraph.fltBaseZ)
	# Bodies are measured from their middles or their feet; near enough for telling a bridge from
	# the street under it.
	objYou.fltHeight = nodBody.global_position.y - 0.5
	match nodPlayer.intMode:
		CityPlayer.Mode.CAR:
			objYou.fltHalf = 2.1
			objYou.fltHalfWide = 1.0
		CityPlayer.Mode.MICROLIGHT: # Its wing is over the cars.
			objYou.fltHalf = 1.8
			objYou.fltHalfWide = 1.0
		CityPlayer.Mode.FOOT:
			objYou.fltHalf = 0.4
			objYou.fltHalfWide = 0.5
		_:
			objYou.fltHalf = 1.1
			objYou.fltHalfWide = 0.5
	if PlayerVehicles.has(nodPlayer.intMode):
		objYou.fltHalf = PlayerVehicles.half(nodPlayer.intMode).y
		objYou.fltHalfWide = PlayerVehicles.half(nodPlayer.intMode).x
	elif CityPlayer.DIC_STRIPED.has(nodPlayer.intMode):
		var vc3Size: Vector3 = TrafficModels.size_of(CityPlayer.DIC_STRIPED[nodPlayer.intMode])
		objYou.fltHalf = vc3Size.z * 0.5
		objYou.fltHalfWide = vc3Size.x * 0.5


## Your outlines from above, in metres to your right and behind you, each with the heights over your
## origin it is solid between: [PackedVector2Array, from, to].
func _your_shapes() -> Array[Array]:
	match nodPlayer.intMode:
		CityPlayer.Mode.FOOT:
			return [[_box(0.3, 0.3), 0.0, 1.8]]
		CityPlayer.Mode.BICYCLE:
			return [[_box(0.45, 0.9), 0.0, 1.6]]
		CityPlayer.Mode.HOVERBIKE:
			return [[_box(0.4, 1.1), -0.4, 0.4]]
		CityPlayer.Mode.JETSKI:
			return []
		CityPlayer.Mode.MICROLIGHT:
			var vc3Wing: Vector3 = MicrolightController.VC3_WING_SIZE
			return [[_box(1.0, 1.7), 0.0, 2.0], [_box(vc3Wing.x * 0.5, vc3Wing.z * 0.5),
				MicrolightController.FLT_WING_HEIGHT - vc3Wing.y * 0.5, MicrolightController.FLT_WING_HEIGHT + vc3Wing.y * 0.5]]
	if PlayerVehicles.has(nodPlayer.intMode) and not CityPlayer.is_car(nodPlayer.intMode):
		var vc2Half: Vector2 = PlayerVehicles.half(nodPlayer.intMode)
		return [[_box(vc2Half.x, vc2Half.y), -0.4, 0.4]] if CityPlayer.is_hover(nodPlayer.intMode) else [[_box(vc2Half.x, vc2Half.y), 0.0, 1.6]]
	# A car or van: its body, and the ball it rides on, which is wider than that.
	var fltWide: float = 1.0
	var fltLong: float = 2.1
	if CityPlayer.DIC_STRIPED.has(nodPlayer.intMode):
		fltLong = TrafficModels.size_of(CityPlayer.DIC_STRIPED[nodPlayer.intMode]).z * 0.5
	elif PlayerVehicles.has(nodPlayer.intMode):
		fltWide = PlayerVehicles.half(nodPlayer.intMode).x
		fltLong = PlayerVehicles.half(nodPlayer.intMode).y
	var fltBall: float = (nodPlayer.body() as CarController).fltBallRadius
	return [[PackedVector2Array([Vector2(-fltWide, -fltLong), Vector2(fltWide, -fltLong), Vector2(fltBall, -0.6), Vector2(fltBall, 0.6), Vector2(fltWide, fltLong),
		Vector2(-fltWide, fltLong), Vector2(-fltBall, 0.6), Vector2(-fltBall, -0.6)]), 0.0, 1.5]]


static func _box(fltHalfX: float, fltHalfZ: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-fltHalfX, -fltHalfZ), Vector2(fltHalfX, -fltHalfZ), Vector2(fltHalfX, fltHalfZ), Vector2(-fltHalfX, fltHalfZ)])


## If you and a car run into each other hard (HitFeel.fltSpinFrom) both are knocked about: your vehicle
## spins, and so does the car, which then stands with its hazard lights on for a while. A lighter touch only
## pushes you aside. And none drives over you, or pushes you along: it stops dead instead.
func _check_hit(objCar: TrafficCar) -> void:
	var vc3Size: Vector3 = TrafficModels.size_of(objCar.intKind)
	var fltReach: float = vc3Size.z * 0.5 + 8.0
	if objCar.bolLeaving or objCar.bolWreck or (objYou.vc2At - objCar.vc2At).length_squared() > fltReach * fltReach:
		return
	var nodBody: Node3D = nodPlayer.body()
	var fltOver: float = nodBody.global_position.y - objCar.fltHeight
	var vc3Yours: Vector3 = nodPlayer.velocity()
	var vc2Yours: Vector2 = Vector2(vc3Yours.x, vc3Yours.z)
	var vc2Theirs: Vector2 = objCar.vc2Way * objCar.fltSpeed + Vector2(-objCar.vc2Way.y, objCar.vc2Way.x) * objCar.fltSlide
	var vc2Nose: Vector2 = objCar.nose()
	var trnCar: Transform2D = Transform2D(Vector2(-vc2Nose.y, vc2Nose.x), -vc2Nose, objCar.vc2At)
	var pckCar: PackedVector2Array = trnCar * _box(vc3Size.x * 0.5 + FLT_TOUCH, vc3Size.z * 0.5 + FLT_TOUCH)
	var vc2Right: Vector2 = Vector2(nodBody.global_basis.x.x, nodBody.global_basis.x.z).normalized()
	for arrShape: Array in _your_shapes():
		if fltOver + arrShape[1] > nodDraw.solid_height(objCar) - 0.1 or fltOver + arrShape[2] < 0.1:
			continue
		for fltSoon: float in [0.0, FLT_SOON]:
			var trnYou: Transform2D = Transform2D(vc2Right, Vector2(-vc2Right.y, vc2Right.x), objYou.vc2At + (vc2Yours - vc2Theirs) * fltSoon)
			var arrOver: Array[PackedVector2Array] = Geometry2D.intersect_polygons(pckCar, trnYou * (arrShape[0] as PackedVector2Array))
			if arrOver.is_empty():
				continue
			if vc2Yours.length() > FLT_CRUSHES and WreckSettings.load_shared().can_crush(objCar.intKind) and not objCar.is_long() and MissionRunner.is_wrecking():
				_wreck(objCar, vc2Yours)
				return
			var vc2Touch: Vector2 = Vector2.ZERO
			for vc2P: Vector2 in arrOver[0]:
				vc2Touch += vc2P / float(arrOver[0].size())
			var fltLeft: float = INF
			var fltRight: float = -INF
			for vc2P: Vector2 in arrOver[0]:
				var fltAcross: float = (vc2P - objCar.vc2At).dot(trnCar.x)
				fltLeft = minf(fltLeft, fltAcross)
				fltRight = maxf(fltRight, fltAcross)
			_hit(objCar, trnCar, vc2Touch, vc2Yours, vc2Theirs, fltRight - fltLeft)
			return


## You go right over it: it is flattened, shoved on a little, and lies there until it is towed away. The others wait behind it or go round.
func _wreck(objCar: TrafficCar, vc2Yours: Vector2) -> void:
	objCar.bolWreck = true
	objCar.varStill = null
	objCar.fltHurt = WreckSettings.load_shared().fltLies
	var vc2Theirs: Vector2 = objCar.vc2Way * objCar.fltSpeed
	objCar.knock(vc2Yours * FLT_WRECK_PUSH - vc2Theirs, randf_range(-FLT_WRECK_SPIN, FLT_WRECK_SPIN))
	nodPlayer.slow_to(vc2Yours.length() * (1.0 - WreckSettings.load_shared().fltSlows), INF)
	you_wrecked.emit(Vector3(nodOrigin.scene_x(objGraph.fltBaseX + objCar.vc2At.x), objCar.fltHeight + 0.6, nodOrigin.scene_z(objGraph.fltBaseZ + objCar.vc2At.y)),
		Vector3(vc2Yours.x, 0.0, vc2Yours.y), WreckSettings.load_shared().of_car(objCar.intKind))


## They touch at vc2Touch, going at these speeds, and overlap by fltAcross across the car.
func _hit(objCar: TrafficCar, trnCar: Transform2D, vc2Touch: Vector2, vc2Yours: Vector2, vc2Theirs: Vector2, fltAcross: float) -> void:
	var vc3Size: Vector3 = TrafficModels.size_of(objCar.intKind)
	var vc2On: Vector2 = trnCar.affine_inverse() * vc2Touch / Vector2(vc3Size.x * 0.5, vc3Size.z * 0.5)
	# What you did a moment ago counts too: by now the physics may have stopped you against it.
	var vc2Before: Vector2 = objYou.vc2Way * objYou.fltSpeed
	# Out of whichever of the car's sides it is; at a corner, the one you meet the harder.
	var vc2Out: Vector2 = Vector2.ZERO
	var fltMeet: float = -INF
	var vc2Used: Vector2 = vc2Yours
	for intAxis: int in range(2):
		if absf(vc2On[intAxis]) < absf(vc2On[1 - intAxis]) - FLT_CORNER:
			continue
		if intAxis == 1 and fltAcross < FLT_CLIP and absf(vc2On.x) > 0.7:
			continue
		var vc2Side: Vector2 = trnCar[intAxis] * (1.0 if vc2On[intAxis] > 0.0 else -1.0)
		var fltSide: float = vc2Theirs.dot(vc2Side) - minf(vc2Yours.dot(vc2Side), vc2Before.dot(vc2Side))
		if fltSide > fltMeet:
			fltMeet = fltSide
			vc2Out = vc2Side
			vc2Used = vc2Before if vc2Before.dot(vc2Side) < vc2Yours.dot(vc2Side) - 1.0 else vc2Yours
	if vc2Out == Vector2.ZERO: # Its side, by the last rule.
		vc2Out = trnCar.x * signf(vc2On.x)
		fltMeet = (vc2Theirs - vc2Yours).dot(vc2Out)
	var objDriver: TrafficCar = objCar.driver()
	if fltMeet > FLT_HIT and objDriver.fltHitWait <= 0.0:
		objDriver.fltHitWait = 0.6
		if nodPlayer.intMode != CityPlayer.Mode.FOOT:
			var vc2Against: Vector2 = vc2Used - vc2Theirs
			var objHit: VehicleHit = VehicleHit.make(HitFeel.current(), Vector3(vc2Against.x, 0.0, vc2Against.y), Vector3(vc2Out.x, 0.0, vc2Out.y),
				Vector3(nodOrigin.scene_x(objGraph.fltBaseX + vc2Touch.x), objCar.fltHeight + 0.6, nodOrigin.scene_z(objGraph.fltBaseZ + vc2Touch.y)))
			objHit.bolTraffic = true
			if objHit.fltHardness >= HitFeel.current().fltSpinFrom:
				objDriver.fltHurt = _hurt(4.0, 7.0)
				_knock_both(objCar, vc2Touch, vc2Out, fltMeet, vc2Yours, vc2Theirs, objHit)
				you_hit.emit(objHit)
				return
			if vc2Theirs.dot(vc2Out) > FLT_NUDGE_STOPS:
				objDriver.fltHurt = _hurt(1.5, 3.0)
			else: # You ran into it: that pushes it on, and it drives away.
				objDriver.fltSpeed += maxf(-vc2Out.dot(objCar.vc2Way), 0.0) * fltMeet * (1.0 - _your_share(objCar))
			_nudge(objCar, vc2Out, vc2Yours, vc2Used, vc2Against, objHit)
			you_hit.emit(objHit)
		else:
			objDriver.fltHurt = randf_range(4.0, 7.0)
	# Not on into you.
	var fltInto: float = vc2Out.dot(objCar.vc2Way)
	if objCar.fltSpeed * fltInto > 0.0 and absf(fltInto) > 0.2:
		objDriver.fltSpeed = clampf(objCar.fltSpeed, minf(vc2Yours.dot(objCar.vc2Way), 0.0), maxf(vc2Yours.dot(objCar.vc2Way), 0.0))


## How long a car stands after you ran into it, seconds: longer or shorter in a mission that changes the damage you do.
static func _hurt(fltLeast: float, fltMost: float) -> float:
	return randf_range(fltLeast, fltMost) * MissionRunner.caused_times()


## Your share of a knock between you and a car: the lighter has the most of it. In a mission you can count as heavier
## than you are (Mission.fltCaused).
func _your_share(objCar: TrafficCar) -> float:
	var fltTheirs: float = TrafficModels.weight_of(objCar.intKind)
	var fltYours: float = PlayerVehicles.weight(nodPlayer.intMode) if PlayerVehicles.has(nodPlayer.intMode) else ARR_YOUR_WEIGHTS[nodPlayer.intMode]
	return fltTheirs / (fltTheirs + fltYours * MissionRunner.caused_times())


## A light touch: you go on along its side, as along a wall that moves with it, or are pushed off a little.
## Going at vc2Yours now, and at vc2Used just before the physics had its say.
func _nudge(objCar: TrafficCar, vc2Out: Vector2, vc2Yours: Vector2, vc2Used: Vector2, vc2Against: Vector2, objHit: VehicleHit) -> void:
	var vc3Kept: Vector3 = HitFeel.current().slide(Vector3(vc2Against.x, 0.0, vc2Against.y), Vector3(vc2Out.x, 0.0, vc2Out.y), true)
	var vc2Push: Vector2 = (Vector2(vc3Kept.x, vc3Kept.z) - vc2Against) * _your_share(objCar)
	# Your own speed into it may all go; what it adds to yours is only a push.
	vc2Push = vc2Push.limit_length(maxf(FLT_NUDGE_MOST, -vc2Used.dot(vc2Out)))
	var vc2Change: Vector2 = vc2Used + vc2Push - vc2Yours
	nodPlayer.nudge(Vector3(vc2Change.x, 0.0, vc2Change.y), objHit)


func _knock_both(objCar: TrafficCar, vc2Touch: Vector2, vc2Out: Vector2, fltMeet: float, vc2Yours: Vector2, vc2Theirs: Vector2, objHit: VehicleHit) -> void:
	var fltShare: float = _your_share(objCar)
	# Your speed away from it afterwards, and its own towards you: less, or it would run into you again.
	var fltYours: float = vc2Yours.dot(vc2Out)
	var fltAfter: float = fltYours + minf(fltMeet * (1.0 + FLT_BOUNCE) * fltShare, FLT_KNOCK_MOST)
	var fltCarAfter: float = minf(vc2Theirs.dot(vc2Out) - fltMeet * (1.0 + FLT_BOUNCE) * (1.0 - fltShare), fltAfter - fltMeet * FLT_BOUNCE)
	var fltYourSpin: float = _spin(vc2Touch - objYou.vc2At, vc2Out, fltMeet * fltShare)
	var fltCarSpin: float = _spin(vc2Touch - objCar.vc2At, -vc2Out, fltMeet * (1.0 - fltShare))
	var vc2Knock: Vector2 = vc2Out * (fltAfter - fltYours)
	nodPlayer.knock(Vector3(vc2Knock.x, 0.0, vc2Knock.y), fltYourSpin, objHit)
	if objCar.is_long():
		# Too heavy to be thrown about: it only loses the speed.
		objCar.driver().fltSpeed = maxf(objCar.fltSpeed + (fltCarAfter - vc2Theirs.dot(vc2Out)) * vc2Out.dot(objCar.vc2Way), 0.0)
		return
	# Harder than its weight makes it, in a mission that says so.
	objCar.knock(vc2Out * (fltCarAfter - vc2Theirs.dot(vc2Out)) * clampf(MissionRunner.caused_times(), 1.0, FLT_FORCE_MOST), fltCarSpin)


## How fast a push along vc2Push at vc2At from the middle sets something spinning, radians a second,
## left is positive. One straight through the middle still does, either way.
static func _spin(vc2At: Vector2, vc2Push: Vector2, fltPush: float) -> float:
	var fltOff: float = vc2Push.cross(vc2At)
	var fltWay: float = signf(fltOff) if absf(fltOff) > 0.1 else (1.0 if randf() < 0.5 else -1.0)
	return fltWay * minf(fltPush * FLT_SPIN_SHARE * (0.6 + 0.6 * clampf(absf(fltOff), 0.0, 1.0)), FLT_SPIN_MOST)


# ---------------------------------------------------------------- how many

## How much of the traffic the options card leaves, and the light picture for web and phones.
func amount() -> float:
	return ARR_AMOUNTS[clampi(GameSettings.intTraffic, 0, ARR_AMOUNTS.size() - 1)] * fltLightShare


## How many ordinary cars there should be now, and of each band.
func wanted() -> Array[int]:
	if intDriftsFor != nodClock.intNightSeed:
		intDriftsFor = nodClock.intNightSeed
		pckDrifts = resSettings.drifts(intDriftsFor)
		for intI: int in range(resSettings.arrBands.size()):
			var resBand: TrafficBand = resSettings.arrBands[intI]
			print("[Traffic] Tonight: %s from %s to %s" % [resBand.strName.to_lower(), NightSettings.watch_text(fposmod(resBand.fltFrom + pckDrifts[intI], 24.0)),
				NightSettings.watch_text(fposmod(resBand.fltTo + pckDrifts[intI], 24.0))])
	var fltHour: float = hour()
	var fltMost: float = minf(float(resSettings.intCars), _fltKilometres * resSettings.fltPerKilometre * (resSettings.fltDesert if _in_desert() else 1.0))
	var arrOut: Array[int] = [roundi(fltMost * resSettings.volume(fltHour) * amount() * _news_times())]
	for intI: int in range(resSettings.arrBands.size()):
		var resBand: TrafficBand = resSettings.arrBands[intI]
		var fltShare: float = resSettings.band_share(resBand, fltHour, pckDrifts[intI]) * minf(amount() * 1.5, 1.0)
		arrOut.append(0 if _fltKilometres < 1.0 else roundi(float(resBand.intCount) * fltShare))
		if not _pckRace.is_empty() and resBand.strName == nodNews.resSettings.strRaceBand:
			arrOut[-1] += roundi(float(nodNews.racers()) * minf(amount() * 1.5, 1.0))
	return arrOut


## How many times the usual traffic the news brings where the camera is.
func _news_times() -> float:
	if nodNews == null:
		return 1.0
	return nodNews.traffic_times(nodOrigin.world_x(nodCamera.global_position.x), nodOrigin.world_z(nodCamera.global_position.z))


func _in_desert() -> bool:
	return CityGen.terrain_at(nodOrigin.world_x(nodCamera.global_position.x), nodOrigin.world_z(nodCamera.global_position.z)) == CityTerrainType.Type.DESERT


## Roads have been closed or jammed, or are clear again: whoever was about to turn into one thinks again.
func _take_news() -> void:
	_intNews = NewsRoads.current().intVersion
	objGraph.mark_news(NewsRoads.current())
	_fltNearWait = 0.0
	for objCar: TrafficCar in arrCars:
		if not objCar.bolTurning and not objCar.bolGoing:
			objCar.intNext = -1
			objCar.objTurn = null
		objCar.intAfter = -1


func _populate(fltDelta: float) -> void:
	_fltNearWait -= fltDelta
	if _fltNearWait <= 0.0:
		_fltNearWait = 1.0
		_find_near()
	_fltRound -= fltDelta
	if _fltRound > 0.0 and not _bolFirst:
		return
	_fltRound = FLT_ROUND
	var vc2Camera: Vector2 = camera_at()
	var arrWanted: Array[int] = wanted()
	var arrHave: Array[int] = []
	arrHave.resize(arrWanted.size())
	arrHave.fill(0)
	var arrLeft: Array[TrafficCar] = []
	for objCar: TrafficCar in arrCars:
		var fltAway: float = objCar.vc2At.distance_to(vc2Camera)
		if objCar.bolJam: # TrafficJam's.
			if objCar.bolLeaving and objCar.fltShown <= 0.0:
				objCar.bolGone = true
			else:
				arrLeft.append(objCar)
			continue
		if fltAway > (resSettings.fltReachHighway if objCar.objPath.bolHighway else resSettings.fltReach) + 40.0:
			objCar.bolLeaving = true
			if fltAway > resSettings.fltReachHighway + 200.0:
				objCar.fltShown = 0.0
		elif objCar.bolHighwayOnly and objCar.bolRoadEnds and objCar.objPath.fltLength - objCar.fltS < FLT_HIGHWAY_ENDS:
			objCar.bolLeaving = true # The highway stops here, and it won't go on in the streets.
		elif objCar.bolWreck and objCar.fltHurt <= 0.0:
			objCar.bolLeaving = true # Towed away.
		elif objCar.fltStood > 45.0 and fltAway > 40.0 and objCar.fltWaited <= 0.0:
			objCar.bolLeaving = true # Stuck.
		if objCar.bolLeaving and objCar.fltShown <= 0.0:
			objCar.bolGone = true
			continue
		arrLeft.append(objCar)
		if not objCar.bolLeaving:
			arrHave[objCar.intBand + 1] += 1
			if objCar.objChased != null and (objCar.objChased.bolGone or objCar.objChased.bolLeaving):
				objCar.objChased = null
				_set_off(objCar, 1.05)
	arrCars = arrLeft
	for intI: int in range(arrWanted.size()):
		if arrHave[intI] > arrWanted[intI] and amount() <= 0.0:
			_take_off(intI - 1, vc2Camera, 0.0)
		elif arrHave[intI] > arrWanted[intI]:
			_take_off(intI - 1, vc2Camera, 160.0)
		else:
			for intMore: int in range(arrWanted[intI] - arrHave[intI] if _bolFirst else mini(arrWanted[intI] - arrHave[intI], 1)):
				_add_car(intI - 1, vc2Camera)
	if _bolFirst and not _pckNear.is_empty():
		_bolFirst = false
		_fill_buckets()


## Takes the furthest of a band's cars off the road, if it is at least fltFrom away.
func _take_off(intBand: int, vc2Camera: Vector2, fltFrom: float) -> void:
	var objFurthest: TrafficCar = null
	var fltBest: float = fltFrom
	for objCar: TrafficCar in arrCars:
		var fltAway: float = objCar.vc2At.distance_to(vc2Camera)
		if objCar.intBand == intBand and not objCar.bolLeaving and not objCar.bolJam and fltAway > fltBest:
			fltBest = fltAway
			objFurthest = objCar
	if objFurthest != null:
		objFurthest.bolLeaving = true


## The roads within reach of the camera.
func _find_near() -> void:
	_pckNear.clear()
	_pckWeights.clear()
	_pckRace.clear()
	_fltKilometres = 0.0
	var vc2Camera: Vector2 = camera_at()
	var fltTotal: float = 0.0
	for intE: int in range(objGraph.arrEdges.size()):
		var objEdge: TrafficGraph.Edge = objGraph.arrEdges[intE]
		if objEdge.bolClosed or objEdge.bolJam:
			continue
		var fltReach: float = resSettings.fltReachHighway if objEdge.bolHighway else resSettings.fltReach
		var fltIn: float = 0.0
		for intK: int in range(objEdge.pckP.size() - 1):
			if objEdge.pckP[intK].distance_to(vc2Camera) < fltReach:
				fltIn += objEdge.pckS[intK + 1] - objEdge.pckS[intK]
		if fltIn < 12.0:
			continue
		_fltKilometres += fltIn * 0.0005 # Both ways are one road.
		fltTotal += fltIn * (float(objEdge.pckLanes.size()) if objEdge.fltSpeed > resSettings.fltStreetSpeed else 0.8)
		_pckNear.append(intE)
		if objEdge.bolRace:
			_pckRace.append(intE)
		_pckWeights.append(fltTotal)


## Puts a new car on the road where you won't see it come.
func _add_car(intBand: int, vc2Camera: Vector2) -> void:
	if _pckNear.is_empty():
		return
	var resBand: TrafficBand = resSettings.arrBands[intBand] if intBand >= 0 else null
	var objChased: TrafficCar = null
	if resBand != null and resBand.strChases != "":
		objChased = _to_chase(resBand.strChases)
		if objChased == null:
			return
	var vc3Ahead: Vector3 = -nodCamera.global_transform.basis.z
	var vc2Ahead: Vector2 = Vector2(vc3Ahead.x, vc3Ahead.z).normalized()
	var intLong: int = _long_wanted() if resBand == null else -1
	var bolRace: bool = resBand != null and not _pckRace.is_empty() and resBand.strName == nodNews.resSettings.strRaceBand and _racing() < nodNews.racers()
	for intTry: int in range(INT_TRIES):
		var intEdge: int = _pckNear[mini(_pckWeights.bsearch(randf() * _pckWeights[_pckWeights.size() - 1]), _pckNear.size() - 1)]
		if bolRace:
			intEdge = _pckRace[randi() % _pckRace.size()]
		var fltS: float = 0.0
		var objEdge: TrafficGraph.Edge = objGraph.arrEdges[intEdge]
		if objChased != null:
			# On the road behind the one it is after.
			intEdge = objChased.intEdge
			objEdge = objGraph.arrEdges[intEdge]
			fltS = objChased.fltS - randf_range(25.0, 45.0)
			if objChased.bolTurning or fltS < objEdge.fltStart:
				return
		else:
			if objEdge.fltLeave - objEdge.fltStart < 14.0:
				continue
			fltS = randf_range(objEdge.fltStart + 3.0, objEdge.fltLeave - 8.0)
		var intLane: int = randi() % objEdge.pckLanes.size()
		var intKind: int = -1
		if intLong >= 0 and objEdge.bolWide and not (intLong == TrafficModels.Kind.BUS and objEdge.bolHighway) \
				and fltS > objEdge.fltStart + FLT_LONGEST and not objEdge.pckLanes.is_empty():
			intKind = intLong
			intLane = objEdge.pckLanes.size() - 1
		var vc2Spot: Vector2 = objEdge.point(fltS, objEdge.pckLanes[intLane])
		var vc2To: Vector2 = vc2Spot - vc2Camera
		var fltAway: float = vc2To.length()
		var fltLeast: float = FLT_NEW_FIRST if _bolFirst else (FLT_NEW_AHEAD if vc2To.normalized().dot(vc2Ahead) > 0.3 else FLT_NEW_BEHIND)
		if fltAway < fltLeast or fltAway > (resSettings.fltReachHighway if objEdge.bolHighway else resSettings.fltReach) or not _is_free(vc2Spot, objEdge.height(fltS, 0.0), 18.0 if intKind < 0 else 18.0 + FLT_LONGEST * 0.5):
			continue
		if intKind == TrafficModels.Kind.LORRY and objEdge.bolHighway:
			var intTruck: int = TrafficModels.pick_highway_truck()
			intKind = intTruck if intTruck >= 0 else intKind
		elif intKind == TrafficModels.Kind.LORRY and GameSettings.intVehicleEra == VehicleRecipe.Era.FUTURISTIC + 1:
			intKind = -1 # Its big trucks are too wide for the streets.
		var objCar: TrafficCar = _make_car(intBand, resBand, intKind, _in_wilds(objGraph.fltBaseX + vc2Spot.x, objGraph.fltBaseZ + vc2Spot.y))
		if TrafficModels.has_recipe(objCar.intKind):
			objCar.intStripes = TrafficModels.stripes_of(objCar.intKind, objGraph.fltBaseX + vc2Spot.x, objGraph.fltBaseZ + vc2Spot.y)
		objCar.objChased = objChased
		objCar.bolRacing = bolRace
		objCar.intLane = intLane
		objCar.put_on(objGraph, intEdge, fltS, objEdge.pckLanes[intLane])
		objCar.fltSideTo = objCar.fltSide
		objCar.fltSpeed = objEdge.fltSpeed * minf(objCar.fltPace, 1.3) * 0.8
		objCar.fltShown = 0.0
		objCar.fltThink = randf() * FLT_THINK
		arrCars.append(objCar)
		return


func _racing() -> int:
	var intOut: int = 0
	for objCar: TrafficCar in arrCars:
		intOut += int(objCar.bolRacing and not objCar.bolLeaving)
	return intOut


## Whether no car is close by.
func _is_free(vc2Spot: Vector2, fltHeight: float, fltRoom: float) -> bool:
	for objCar: TrafficCar in arrCars:
		var fltApart: float = fltRoom + objCar.fltTail - objCar.fltHalf
		if objCar.vc2At.distance_squared_to(vc2Spot) < fltApart * fltApart and absf(objCar.fltHeight - fltHeight) < TrafficDriver.FLT_LEVEL:
			return false
	return true


## Whether a new ordinary car should be a bus or a lorry (TrafficModels.Kind), or -1.
func _long_wanted() -> int:
	var intBuses: int = 0
	var intLorries: int = 0
	for objCar: TrafficCar in arrCars:
		if not objCar.bolJam:
			intBuses += int(objCar.intKind == TrafficModels.Kind.BUS)
			intLorries += int(objCar.intKind == TrafficModels.Kind.LORRY or objCar.bolHighwayOnly)
	var fltShare: float = resSettings.volume(hour()) * amount()
	var intMore: int = 0
	if nodNews != null:
		intMore = roundi(float(nodNews.more_buses(nodOrigin.world_x(nodCamera.global_position.x), nodOrigin.world_z(nodCamera.global_position.z))) * amount())
	var bolBus: bool = intBuses < maxi(roundi(float(resSettings.intBuses) * fltShare), mini(resSettings.intBuses, 1)) + intMore
	var bolLorry: bool = intLorries < roundi(float(resSettings.intLorries) * fltShare)
	if bolBus and (not bolLorry or randf() < 0.5):
		return TrafficModels.Kind.BUS
	return TrafficModels.Kind.LORRY if bolLorry else -1


## One of the named band that nobody chases yet, or null.
func _to_chase(strBand: String) -> TrafficCar:
	var dicTaken: Dictionary[TrafficCar, bool] = {}
	for objCar: TrafficCar in arrCars:
		if objCar.objChased != null:
			dicTaken[objCar.objChased] = true
	for objCar: TrafficCar in arrCars:
		if objCar.resBand != null and objCar.resBand.strName == strBand and not objCar.bolLeaving and not dicTaken.has(objCar):
			return objCar
	return null


## Whether world x, z is out in the country, the desert or the mountains.
static func _in_wilds(fltX: float, fltZ: float) -> bool:
	var intLand: int = CityGen.terrain_at(fltX, fltZ)
	return intLand != CityTerrainType.Type.CITY and intLand != CityTerrainType.Type.WATER


## intKind: a TrafficModels.Kind, or -1 for whatever its band drives. bolWilds: outside the city.
func _make_car(intBand: int, resBand: TrafficBand, intKind: int = -1, bolWilds: bool = false) -> TrafficCar:
	var objCar: TrafficCar = TrafficCar.new()
	objCar.intBand = intBand
	objCar.resBand = resBand
	if intKind >= 0:
		objCar.intKind = intKind
	else:
		objCar.intKind = TrafficModels.pick_of(resBand.arrKinds) if resBand != null else -1
		if objCar.intKind < 0 and resBand != null and resBand.strChases != "" and not resBand.arrKinds.is_empty():
			objCar.intKind = resBand.arrKinds[0] # There is always a police car, whatever the era.
		if objCar.intKind < 0:
			objCar.intKind = maxi(TrafficModels.pick_common(bolWilds), TrafficModels.Kind.SALOON)
	var vc3Size: Vector3 = TrafficModels.size_of(objCar.intKind)
	objCar.fltHalf = vc3Size.z * 0.5
	objCar.fltHalfWide = vc3Size.x * 0.5
	objCar.fltTail = objCar.fltHalf
	var intQuiet: int = TrafficModels.ARR_PAINT.size()
	var intLoud: int = TrafficModels.ARR_LOUD.size()
	objCar.intPaint = intQuiet + randi() % intLoud if objCar.intKind == TrafficModels.Kind.SPORTS else randi() % intQuiet
	if TrafficModels.has_recipe(objCar.intKind):
		objCar.fltWheel = VehicleKit.largest_wheel(TrafficModels.recipe(objCar.intKind))
		objCar.intPaint = intQuiet + intLoud + randi() % TrafficModels.ARR_STRIPED.size()
	if objCar.intKind == TrafficModels.Kind.POLICE:
		objCar.intPaint = 1
	if objCar.intKind == TrafficModels.Kind.BUS:
		objCar.fltTrail = 3.2
		objCar.intPaint = INT_BUS_PAINT # The city's buses are all alike.
	elif objCar.intKind == TrafficModels.Kind.LORRY:
		objCar.fltTrail = TrafficModels.FLT_HITCH
		_hitch(objCar)
	elif TrafficModels.where_of(objCar.intKind) == VehicleRecipe.Where.HIGHWAYS:
		objCar.fltTrail = objCar.fltHalf * 0.6
		objCar.bolHighwayOnly = true
	objCar.fltWander = randf() * 60.0
	_set_off(objCar, randf_range(0.86, 1.14))
	return objCar


## Gives a lorry its trailer.
func _hitch(objLorry: TrafficCar) -> void:
	var vc3Size: Vector3 = TrafficModels.size_of(TrafficModels.Kind.TRAILER)
	var objTrailer: TrafficCar = TrafficCar.new()
	objTrailer.intKind = TrafficModels.Kind.TRAILER
	objTrailer.intPaint = randi() % TrafficModels.ARR_PAINT.size()
	objTrailer.fltHalf = vc3Size.z * 0.5
	objTrailer.fltTail = objTrailer.fltHalf
	objTrailer.fltHalfWide = vc3Size.x * 0.5
	objTrailer.fltTrail = TrafficModels.FLT_PIN + TrafficModels.FLT_TRAILER_WHEELS
	objTrailer.objPuller = objLorry
	objLorry.objTrailer = objTrailer
	objLorry.fltTail = TrafficModels.FLT_HITCH + TrafficModels.FLT_PIN + objTrailer.fltHalf


## Sets how a driver drives, from its band.
func _set_off(objCar: TrafficCar, fltPace: float) -> void:
	var resBand: TrafficBand = objCar.resBand
	objCar.fltPace = fltPace * (0.88 if objCar.intKind == TrafficModels.Kind.TRUCK else 1.0)
	objCar.bolOvertakes = false
	objCar.fltDaring = 1.0
	if objCar.is_long():
		objCar.fltPace = clampf(fltPace, 0.92, 1.0) * 0.86
		objCar.fltPull = 1.1
		objCar.fltBrake = 2.4
		objCar.fltHeadway = 1.7
		objCar.fltDaring = 0.8
	if resBand == null or (resBand.strChases != "" and objCar.objChased == null and objCar.intEdge >= 0):
		return # A cop with nobody left to chase drives like anyone.
	var fltFast: float = maxf(resBand.fltSpeed, 0.2)
	objCar.fltPace = fltFast * (0.95 + 0.1 * randf())
	objCar.fltPull = 1.9 * clampf(fltFast, 0.8, 2.6)
	objCar.fltBrake = 3.0 * clampf(fltFast, 1.0, 2.0) * lerpf(0.6, 1.0, resBand.fltControl)
	objCar.fltHeadway = 1.3 / clampf(fltFast, 0.8, 2.2)
	objCar.fltDaring = clampf(sqrt(fltFast), 0.8, 1.5)
	objCar.fltWeave = pow(1.0 - resBand.fltControl, 1.5)
	objCar.fltTwitch = resBand.fltTwitch
	objCar.bolOvertakes = resBand.bolOvertakes


# ---------------------------------------------------------------- the roads

## Has the graph made anew when the camera comes to another district, or more of them are built.
func _update_graph() -> void:
	if _intTask >= 0:
		if not WorkerThreadPool.is_task_completed(_intTask):
			return
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1
		if _objNew != null and _objNew.vc2iCell == _vc2iCell:
			_swap(_objNew)
		_objNew = null
	var fltX: float = nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodCamera.global_position.z)
	var vc2iCell: Vector2i = nodStreamer.objLayout.cell_at(fltX, fltZ)
	if not nodStreamer.dicChunks.has(vc2iCell):
		return
	var arrCells: Array[CityCellData] = [nodStreamer.dicChunks[vc2iCell].objData]
	var intBuilt: int = 0
	for intZ: int in range(-1, 2):
		for intX: int in range(-1, 2):
			var vc2iNear: Vector2i = vc2iCell + Vector2i(intX, intZ)
			if vc2iNear != vc2iCell and nodStreamer.dicChunks.has(vc2iNear):
				arrCells.append(nodStreamer.dicChunks[vc2iNear].objData)
				intBuilt += 1
	# Built up in one go at the start rather than once a district.
	if (vc2iCell == _vc2iCell and intBuilt <= _intCells) or (intBuilt < 8 and not nodStreamer.first_ring_ready()):
		return
	_vc2iCell = vc2iCell
	_intCells = intBuilt
	_intTask = WorkerThreadPool.add_task(_build.bind(arrCells), false, "Traffic roads")


## On a worker thread.
func _build(arrCells: Array[CityCellData]) -> void:
	var objBuilt: TrafficGraph = TrafficGraph.new()
	objBuilt.build(arrCells, resSettings)
	objBuilt.mark_news(NewsRoads.current())
	objBuilt.mark_gates(arrCells)
	_objNew = objBuilt


## Goes over to a new graph, each car to the same place on it.
func _swap(objNew: TrafficGraph) -> void:
	var objOld: TrafficGraph = objGraph
	objGraph = objNew
	_intNews = -1
	_fltNearWait = 0.0
	if objOld == null:
		return
	var vc2Shift: Vector2 = Vector2(objOld.fltBaseX - objNew.fltBaseX, objOld.fltBaseZ - objNew.fltBaseZ)
	var arrLeft: Array[TrafficCar] = []
	for objCar: TrafficCar in arrCars:
		if _carry_over(objCar, objOld, vc2Shift):
			arrLeft.append(objCar)
		else:
			objCar.bolGone = true
	if arrLeft.size() < arrCars.size():
		print("[Traffic] %d of %d cars lost their road" % [arrCars.size() - arrLeft.size(), arrCars.size()])
	arrCars = arrLeft
	objJam.sort_rows(self)
	_bolFirst = _bolFirst or vc2Shift.length() > 2000.0
	_fill_buckets()


func _carry_over(objCar: TrafficCar, objOld: TrafficGraph, vc2Shift: Vector2) -> bool:
	var bolHighway: bool = objCar.objPath.bolHighway
	objCar.shift(vc2Shift)
	objCar.pckTrail.clear()
	if objCar.bolTurning:
		# On through the junction it is in, and then onto the new graph's road.
		var objWas: TrafficGraph.Edge = objOld.arrEdges[objCar.intNext]
		var arrInto: Array = objGraph.place(objWas.point(objWas.fltStart, 0.0) + vc2Shift, objWas.way(objWas.fltStart), bolHighway, 4.0)
		var objFrom: TrafficGraph.Edge = objOld.arrEdges[objCar.intEdge]
		var arrFrom: Array = objGraph.place(objFrom.point(objFrom.fltLeave, 0.0) + vc2Shift, objFrom.way(objFrom.fltLeave), bolHighway, 4.0)
		if arrInto.is_empty() or arrFrom.is_empty():
			return false
		objCar.intNext = arrInto[0]
		objCar.intEdge = arrFrom[0]
		objCar.intAfter = -1
		objCar.intNextLane = mini(objCar.intNextLane, objGraph.arrEdges[objCar.intNext].pckLanes.size() - 1)
		for intK: int in range(objCar.objPath.pckP.size()):
			objCar.objPath.pckP[intK] += vc2Shift
		objCar.pose()
		return true
	var arrOn: Array = objGraph.place(objCar.vc2At + vc2Shift, objCar.vc2Way, bolHighway, 2.5)
	if arrOn.is_empty():
		return false
	objCar.put_on(objGraph, arrOn[0], arrOn[1], arrOn[2])
	objCar.varStill = null
	objCar.intLane = 0
	for intI: int in range(objCar.objPath.pckLanes.size()):
		if absf(objCar.objPath.pckLanes[intI] - objCar.fltSide) < absf(objCar.objPath.pckLanes[objCar.intLane] - objCar.fltSide):
			objCar.intLane = intI
	objCar.fltSideTo = objCar.objPath.pckLanes[objCar.intLane]
	objCar.bolPassing = false
	return true


func _exit_tree() -> void:
	if _intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1

class_name Blimps
extends Node3D
## The slowest things in the air. Cargo blimps drift over the city to and from docking spires on corporate towers and the masts at airports
## (DockingSpires), some of them docked. Skycranes lift containers at the yards and quays (SkyCranes). And now and then there is a massive
## blimp, ten times as large, with a runway and a control tower on its back, that follows the highways and stops over a port to load
## (MassivePlan). Numbers: bubble_city/air/blimps/blimp_settings.tres.
##
## Flights are worked out whole on worker threads (BlimpPlan) and put in AirTraffic.arrGiants, so the everyday craft go round them. They are
## drawn with FarLook, from kilometres away.
##
## Drop it in: call setup() once AirTraffic is.

## The map is made again when the camera is this far from its middle, metres, or districts have come and gone, but not sooner than this, seconds.
const FLT_MOVED: float = 350.0
const FLT_MAP_EVERY: float = 8.0
const FLT_FADE: float = 5.0
## A blimp that nears the edge of the map asks for the way on this long before, seconds.
const FLT_AHEAD: float = 25.0
## The camera has jumped if it moves this far in a frame, metres.
const FLT_JUMP: float = 500.0
## Massive blimps are looked for again when the camera has gone this far, metres.
const FLT_MASSIVE_MOVED: float = 1500.0
const INT_DESIGNS: int = 3
const ARR_PAINTS: Array[int] = [0, 2, 3, 4, 5, 6, 13, 15]
## Solid while you are this near, metres.
const FLT_SOLID: float = 160.0
const FLT_SOLID_MASSIVE: float = 700.0
## Under a massive blimp over a port: where its two trolleys are along it, metres on one ten times as large, what hangs there, the seconds
## a hook stays down, and how fast it goes, metres a second.
const ARR_TROLLEYS: Array[float] = [-52.0, 46.0]
const ARR_LOADS: Array[int] = [8, 4, 3, 5, 13]
const FLT_HOLD: float = 9.0
const FLT_HOIST: float = 7.0
## From far up the hooks go faster, so there is time for a load down and one up.
const FLT_HAUL_MOST: float = 65.0

var resSettings: BlimpSettings
var nodAir: AirTraffic
var objLayout: CityLayout
var nodCranes: SkyCranes
## The top of the massive one near you, where you can land and walk.
var nodDeck: BlimpDeck
var matFar: ShaderMaterial
var arrBlimps: Array[Blimp] = []
var arrMassive: Array[MassivePlan.Massive] = []
var objMap: SkyMap = null
var arrDocks: Array[DockingSpires.Dock] = []
var arrSites: Array[CityAirports.Site] = []
## Masts that are not in any district: those of the neighbourhood in the sky (SkyTown puts them here).
var arrMore: Array[DockingSpires.Dock] = []

var _objDice: RandomNumberGenerator = RandomNumberGenerator.new()
var _arrDesigns: Array[MultiMesh] = []
var _mmsMassive: MultiMesh
var _mmsTrolley: MultiMesh
var _mmsRope: MultiMesh
var _mmsSpreader: MultiMesh
var _mmsContainer: MultiMesh
var _intTask: int = -1
var _objNewMap: SkyMap = null
var _arrNewDocks: Array[DockingSpires.Dock] = []
var _fltMapWait: float = 0.0
var _fltMidX: float = INF
var _fltMidZ: float = INF
var _intCells: int = 0
var _intPlanTask: int = -1
var _objPlan: BlimpPlan = null
var _objPlanFor: Blimp = null
var _bolDropPlan: bool = false
var _bolFirst: bool = true
## None has been put at arrMore's masts yet since you came here.
var _bolMoreFirst: bool = false
## Plans for a new one that came to nothing, and no new try before this moment.
var _intFailed: int = 0
var _fltPlanWait: float = 0.0
var _intMassiveTask: int = -1
var _objMassivePlan: MassivePlan = null
var _objWays: CityHighways = null
var _dicKnown: Dictionary[String, MassivePlan.Massive] = {}
var _dicMassiveGiants: Dictionary[MassivePlan.Massive, AirGiant] = {}
var _fltMassiveX: float = INF
var _fltMassiveZ: float = INF
var _bolMoreMassive: bool = false
var _fltMassiveWait: float = 0.0
var _fltWasX: float = NAN
var _fltWasZ: float = NAN
## Solid ones: the nearest cargo blimp, and the nearest massive one.
var _nodSolid: AnimatableBody3D
var _nodSolidMassive: AnimatableBody3D
var _objSolidOf: RefCounted = null
var _objSolidMassiveOf: RefCounted = null
var _bolShifted: bool = false
## Which place for a container each trolley works at while its massive blimp is over a quay: [massive, Array[Vector4] x, height, z, way].
var _arrWork: Array = []


func setup(resSettingsIn: BlimpSettings, nodAirIn: AirTraffic, objLayoutIn: CityLayout) -> void:
	resSettings = resSettingsIn
	nodAir = nodAirIn
	objLayout = objLayoutIn
	_objDice.seed = nodAir.intSeed + 7
	process_priority = nodAir.process_priority
	process_physics_priority = -10 # The deck has moved before anybody on it does.
	var matCar: ShaderMaterial = nodAir.nodDraw.matCar
	matFar = FarLook.material(matCar)
	for intI: int in range(1 if ViewOptions.is_light() else INT_DESIGNS):
		_arrDesigns.append(_add_copies("Cargo%d" % intI, BlimpModels.cargo(nodAir.intSeed * 10 + intI, matFar), 12))
	_mmsMassive = _add_copies("Massive", BlimpModels.massive(resSettings.fltMassive, matFar), 8)
	_mmsTrolley = _add_copies("Trolleys", BlimpModels.trolley(matFar), 16)
	_mmsRope = _add_copies("Ropes", BlimpModels.rope(matFar), 16)
	_mmsSpreader = _add_copies("Spreaders", BlimpModels.spreader(matFar), 16)
	_mmsContainer = _add_copies("Containers", BlimpModels.container(matFar), 16)
	_nodSolid = _add_body("Solid")
	_nodSolidMassive = _add_body("SolidMassive")
	_nodSolidMassive.collision_layer = BlimpDeck.INT_LAYER
	_make_solid()
	nodDeck = BlimpDeck.new()
	nodDeck.name = "Deck"
	add_child(nodDeck)
	nodDeck.setup(self)
	nodAir.nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _bolShifted = true)
	_objWays = MassivePlan.ways(objLayout)
	nodCranes = SkyCranes.new()
	nodCranes.name = "SkyCranes"
	add_child(nodCranes)
	nodCranes.setup(self)


func _add_copies(strName: String, mshOf: Mesh, intMost: int) -> MultiMesh:
	return copies(self, strName, mshOf, intMost)


## Copies of a mesh in the cars' material or FarLook's, none shown yet, under a node.
static func copies(nodUnder: Node, strName: String, mshOf: Mesh, intMost: int) -> MultiMesh:
	var mmsOut: MultiMesh = CarLook.make_copies(mshOf, intMost)
	mmsOut.visible_instance_count = 0
	mmsOut.custom_aabb = AABB(Vector3(-12000.0, -500.0, -12000.0), Vector3(24000.0, 4000.0, 24000.0))
	var nodCopies: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodCopies.name = strName
	nodCopies.multimesh = mmsOut
	nodCopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodUnder.add_child(nodCopies)
	CopiesHider.watch(nodUnder, nodCopies)
	return mmsOut


## Shows one more copy this frame (put_away first). colAs: paint, lamps, how much of it is there, blades.
static func draw_copy(mmsOf: MultiMesh, trnAt: Transform3D, colAs: Color) -> void:
	if mmsOf.visible_instance_count >= mmsOf.instance_count:
		return
	mmsOf.visible_instance_count += 1
	mmsOf.set_instance_transform(mmsOf.visible_instance_count - 1, trnAt)
	mmsOf.set_instance_custom_data(mmsOf.visible_instance_count - 1, colAs)


func _process(fltDelta: float) -> void:
	if resSettings == null:
		return
	_watch_jumps()
	_take_map()
	_take_plan()
	_take_massive()
	if nodAir.share() > 0.0 and nodAir.nodStreamer.first_ring_ready():
		_look_for_massive()
		_update_map(fltDelta)
		if objMap != null and _intPlanTask < 0:
			_look_round()
	elif nodAir.share() <= 0.0:
		for objBlimp: Blimp in arrBlimps:
			objBlimp.bolLeaving = true
	for mmsEach: MultiMesh in _arrDesigns + [_mmsMassive, _mmsTrolley, _mmsRope, _mmsSpreader, _mmsContainer]:
		mmsEach.visible_instance_count = 0
	for intI: int in range(arrBlimps.size() - 1, -1, -1):
		_move(arrBlimps[intI], fltDelta)
		if arrBlimps[intI].bolLeaving and arrBlimps[intI].fltShown <= 0.0:
			nodAir.arrGiants.erase(arrBlimps[intI].objGiant)
			arrBlimps.remove_at(intI)
	if nodAir.share() > 0.0:
		for objMassive: MassivePlan.Massive in arrMassive:
			_show_massive(objMassive, fltDelta)


func _exit_tree() -> void:
	for intTask: int in [_intTask, _intPlanTask, _intMassiveTask]:
		if intTask >= 0:
			WorkerThreadPool.wait_for_task_completion(intTask)
	_intTask = -1
	_intPlanTask = -1
	_intMassiveTask = -1


## After a jump (a train, a save, the map) everything starts afresh there.
func _watch_jumps() -> void:
	var fltX: float = nodAir.camera_x()
	var fltZ: float = nodAir.camera_z()
	if not is_nan(_fltWasX) and absf(fltX - _fltWasX) + absf(fltZ - _fltWasZ) > FLT_JUMP:
		for objBlimp: Blimp in arrBlimps:
			nodAir.arrGiants.erase(objBlimp.objGiant)
		arrBlimps.clear()
		objMap = null
		_fltMidX = INF
		_fltMapWait = 0.0
		_bolFirst = true
		_bolMoreFirst = not arrMore.is_empty()
		_intFailed = 0
		_objPlanFor = null
		_bolDropPlan = _intPlanTask >= 0
	_fltWasX = fltX
	_fltWasZ = fltZ


func reach() -> float:
	return clampf(nodAir.nodStreamer.fltRing - 60.0, 400.0, 2300.0)


# ---------------------------------------------------------------- the map

func _update_map(fltDelta: float) -> void:
	_fltMapWait -= fltDelta
	if _intTask >= 0 or _fltMapWait > 0.0:
		return
	var bolMoved: bool = Vector2(nodAir.camera_x() - _fltMidX, nodAir.camera_z() - _fltMidZ).length() > FLT_MOVED
	if not (bolMoved or nodAir.nodStreamer.dicChunks.size() != _intCells):
		return
	_fltMapWait = FLT_MAP_EVERY
	_fltMidX = nodAir.camera_x()
	_fltMidZ = nodAir.camera_z()
	_intCells = nodAir.nodStreamer.dicChunks.size()
	var arrTops: Array[SkyTops] = []
	_arrNewDocks = []
	for vc2iCell: Vector2i in nodAir.nodStreamer.dicChunks:
		var objData: CityCellData = nodAir.nodStreamer.dicChunks[vc2iCell].objData
		if objData.objTops != null:
			arrTops.append(objData.objTops)
			_arrNewDocks.append_array(objData.arrDocks)
	_intTask = WorkerThreadPool.add_task(_make_map.bind(arrTops, _fltMidX, _fltMidZ, ceili(reach() / SkyMap.FLT_SQUARE)), false, "Blimps' map")


## On a worker thread.
func _make_map(arrTops: Array[SkyTops], fltX: float, fltZ: float, intReach: int) -> void:
	_objNewMap = SkyMap.make(arrTops, [], floori(fltX / SkyMap.FLT_SQUARE), floori(fltZ / SkyMap.FLT_SQUARE), intReach)


func _take_map() -> void:
	if _intTask < 0 or not WorkerThreadPool.is_task_completed(_intTask):
		return
	WorkerThreadPool.wait_for_task_completion(_intTask)
	_intTask = -1
	if _fltMidX == INF:
		return # You have jumped meanwhile.
	objMap = _objNewMap
	arrDocks = _arrNewDocks
	_add_more_docks()
	arrSites = objLayout.objAirports.known(CityAirports.Kind.AIRPORT)
	_objNewMap = null
	for objBlimp: Blimp in arrBlimps:
		# A district that wasn't there when its flight was planned stands in its way: it fades out.
		if objBlimp.objNext != null and objMap.is_blocked(objBlimp.objNext, 0.0):
			objBlimp.objNext = null
		if not objBlimp.bolDocked and objMap.is_blocked(objBlimp.objFlight, nodAir.fltClock - objBlimp.fltStart):
			objBlimp.bolLeaving = true


## Masts that stand on something else than the city's districts (a neighbourhood in the sky). One has a blimp at it from the start.
func add_docks(arrOf: Array[DockingSpires.Dock]) -> void:
	arrMore.append_array(arrOf)
	_bolMoreFirst = true
	if objMap != null and _fltMidX != INF:
		_add_more_docks()


func _add_more_docks() -> void:
	for objDock: DockingSpires.Dock in arrMore:
		if not arrDocks.has(objDock) and Vector2(objDock.fltX - _fltMidX, objDock.fltZ - _fltMidZ).length() < reach() - 200.0:
			arrDocks.append(objDock)


# ---------------------------------------------------------------- cargo blimps

func _wanted() -> int:
	var fltMany: float = float(resSettings.intCargo) * (0.5 if ViewOptions.is_light() else 1.0) * sqrt(nodAir.share())
	return ceili(fltMany * lerpf(0.35, 1.0, clampf(objMap.fltBuilt * 1.5, 0.0, 1.0)) - 0.2)


## Finds one thing to do: the way on for one that is due, or one more, or one less.
func _look_round() -> void:
	var intHave: int = 0
	var objDue: Blimp = null
	var objFurthest: Blimp = null
	for objBlimp: Blimp in arrBlimps:
		if objBlimp.bolLeaving:
			continue
		intHave += 1
		if objFurthest == null or distance(objBlimp) > distance(objFurthest):
			objFurthest = objBlimp
		if objBlimp.objNext == null and objBlimp.fltTryAt < nodAir.fltClock and objBlimp.ends() - nodAir.fltClock < FLT_AHEAD \
				and (objBlimp.bolDocked or objBlimp.objDock == null) and (objDue == null or objBlimp.ends() < objDue.ends()):
			objDue = objBlimp
	if objDue != null:
		_plan(objDue)
	elif _bolMoreFirst and arrDocks.any(func(objDock: DockingSpires.Dock) -> bool: return arrMore.has(objDock)):
		_bolMoreFirst = false
		if not arrBlimps.any(func(objBlimp: Blimp) -> bool: return arrMore.has(objBlimp.objDock) or arrMore.has(objBlimp.objNextDock)):
			_plan(null, true)
	elif intHave < _wanted():
		if _fltPlanWait < nodAir.fltClock:
			_plan(null)
	else:
		_bolFirst = false
		if intHave > _wanted() + 1 and distance(objFurthest) > 900.0:
			objFurthest.bolLeaving = true


## bolAtMore: one that stands at one of arrMore's masts already.
func _plan(objBlimp: Blimp, bolAtMore: bool = false) -> void:
	_objPlan = BlimpPlan.new()
	_objPlan.resSettings = resSettings
	_objPlan.objMap = objMap
	_objPlan.arrSites = arrSites
	_objPlan.intSeed = _objDice.randi()
	_objPlan.fltNow = nodAir.fltClock + 0.5
	var dicTaken: Dictionary[Vector2i, bool] = {}
	for objOther: Blimp in arrBlimps:
		for objDock: DockingSpires.Dock in [objOther.objDock, objOther.objNextDock]:
			if objDock != null and (objOther != objBlimp or objDock == objOther.objDock):
				dicTaken[objDock.key()] = true
	for objDock: DockingSpires.Dock in arrDocks:
		if not dicTaken.has(objDock.key()) and (not bolAtMore or arrMore.has(objDock)):
			_objPlan.arrDocks.append(objDock)
	for objGiant: AirGiant in nodAir.arrGiants:
		if objBlimp == null or objGiant != objBlimp.objGiant:
			_objPlan.arrGiants.append(objGiant.kept())
	if objBlimp == null:
		# Some are docked and some on their way when you get there.
		_objPlan.bolUnderWay = _bolFirst or bolAtMore
		_objPlan.bolDocked = bolAtMore or (_bolFirst and _intFailed < 3 and _objDice.randf() < 0.45 and not _objPlan.arrDocks.is_empty())
	else:
		_objPlan.fltNow = maxf(objBlimp.ends(), nodAir.fltClock + (0.5 if objBlimp.bolDocked else 0.0))
		if objBlimp.bolDocked:
			_objPlan.objFrom = objBlimp.objDock
			_objPlan.fltFacing = objBlimp.objFlight.pckTurn[-1].y
		else:
			_objPlan.objBefore = objBlimp.objFlight
	_objPlanFor = objBlimp
	_intPlanTask = WorkerThreadPool.add_task(_objPlan.run, false, "Plan a blimp's flight")


func _take_plan() -> void:
	if _intPlanTask < 0 or not WorkerThreadPool.is_task_completed(_intPlanTask):
		return
	WorkerThreadPool.wait_for_task_completion(_intPlanTask)
	_intPlanTask = -1
	var objPlan: BlimpPlan = _objPlan
	var objBlimp: Blimp = _objPlanFor
	_objPlan = null
	_objPlanFor = null
	if _bolDropPlan:
		_bolDropPlan = false
		return
	if objPlan.objFlight == null:
		if objBlimp != null:
			objBlimp.fltTryAt = nodAir.fltClock + 6.0
		else:
			_intFailed += 1
			_fltPlanWait = nodAir.fltClock + (0.2 if _intFailed < 12 else 6.0)
		return
	if objBlimp != null:
		objBlimp.objNext = objPlan.objFlight
		objBlimp.objNextDock = objPlan.objTo
		objBlimp.objGiant.objNext = objPlan.objFlight
		return
	_intFailed = 0
	var objNew: Blimp = Blimp.new()
	objNew.intDesign = _objDice.randi() % _arrDesigns.size()
	objNew.intPaint = ARR_PAINTS[_objDice.randi() % ARR_PAINTS.size()]
	objNew.fltBeat = _objDice.randf() * 10.0
	objNew.objGiant.vc3Size = BlimpModels.VC3_CARGO
	objNew.objGiant.vc3Middle = BlimpModels.VC3_CARGO_MIDDLE
	objNew.fly(objPlan.objFlight, objPlan.fltStart, objPlan.objTo, objPlan.bolDocked)
	objNew.trnAt = objNew.objFlight.placed(clampf(nodAir.fltClock - objNew.fltStart, 0.0, objNew.objFlight.seconds()))
	arrBlimps.append(objNew)
	nodAir.arrGiants.append(objNew.objGiant)


func distance(objBlimp: Blimp) -> float:
	return Vector2(objBlimp.objFlight.fltBaseX + objBlimp.trnAt.origin.x - nodAir.camera_x(), objBlimp.objFlight.fltBaseZ + objBlimp.trnAt.origin.z - nodAir.camera_z()).length()


func _move(objBlimp: Blimp, fltDelta: float) -> void:
	if nodAir.fltClock >= objBlimp.ends():
		if objBlimp.objNext != null:
			# (A plan that came late begins now: only one at a mast can wait for it.)
			var fltFrom: float = nodAir.fltClock if objBlimp.bolDocked and nodAir.fltClock - objBlimp.ends() > 0.5 else objBlimp.ends()
			objBlimp.fly(objBlimp.objNext, fltFrom, objBlimp.objNextDock, false)
		elif objBlimp.objDock != null and not objBlimp.bolDocked:
			var fltLong: float = _objDice.randf_range(resSettings.vc2Docked.x, resSettings.vc2Docked.y)
			objBlimp.fly(BlimpPlan.still(objBlimp.objDock, objBlimp.objFlight.pckTurn[-1].y, fltLong), objBlimp.ends(), objBlimp.objDock, true)
		elif objBlimp.objDock == null and distance(objBlimp) < reach() - 250.0 and not objBlimp.bolLeaving:
			objBlimp.fly(BlimpPlan.waiting(objBlimp.objFlight, 30.0), objBlimp.ends(), null, false)
		elif objBlimp.objDock == null:
			objBlimp.bolLeaving = true
	var fltTime: float = clampf(nodAir.fltClock - objBlimp.fltStart, 0.0, objBlimp.objFlight.seconds())
	objBlimp.trnAt = objBlimp.objFlight.placed(fltTime)
	if distance(objBlimp) > reach() + 900.0:
		objBlimp.bolLeaving = true
	if objBlimp.bolDocked:
		# It stirs a little in the wind, round its nose.
		var fltSway: float = sin(nodAir.fltClock * 0.21 + objBlimp.fltBeat) * 0.012 * minf(minf(fltTime, objBlimp.objFlight.seconds() - fltTime) * 0.1, 1.0)
		var trnNose: Transform3D = Transform3D(Basis.IDENTITY, objBlimp.trnAt * Vector3(0.0, BlimpModels.FLT_NOSE_HIGH, -BlimpModels.FLT_NOSE))
		objBlimp.trnAt = trnNose * Transform3D(Basis(Vector3.UP, fltSway), Vector3.ZERO) * trnNose.affine_inverse() * objBlimp.trnAt
	objBlimp.fltShown = move_toward(objBlimp.fltShown, 0.0 if objBlimp.bolLeaving else 1.0, fltDelta / FLT_FADE)
	objBlimp.fltBlades = fposmod(objBlimp.fltBlades + fltDelta * (0.25 if objBlimp.bolDocked else 1.3), 1.0)
	draw_copy(_arrDesigns[objBlimp.intDesign], scene_place(objBlimp.objFlight, objBlimp.trnAt),
		Color(float(objBlimp.intPaint), _flash(objBlimp.fltBeat), objBlimp.fltShown, -objBlimp.fltBlades))


func _flash(fltBeat: float) -> float:
	return 1.0 if fmod(nodAir.fltClock + fltBeat, 1.6) < 0.2 else 0.0


## Where a place on a flight is in the scene now.
func scene_place(objFlight: AirFlight, trnAt: Transform3D) -> Transform3D:
	var trnOut: Transform3D = trnAt
	trnOut.origin += Vector3(nodAir.nodOrigin.scene_x(objFlight.fltBaseX), 0.0, nodAir.nodOrigin.scene_z(objFlight.fltBaseZ))
	return trnOut


# ---------------------------------------------------------------- massive blimps

func _look_for_massive() -> void:
	if _intMassiveTask >= 0 or objMap == null or nodAir.fltClock < _fltMassiveWait:
		return
	if not _bolMoreMassive and Vector2(nodAir.camera_x() - _fltMassiveX, nodAir.camera_z() - _fltMassiveZ).length() < FLT_MASSIVE_MOVED:
		return
	# The city round you comes first.
	if nodAir.nodStreamer.loaded_count() < nodAir.nodStreamer.arrWanted.size() * 0.9:
		_fltMassiveWait = nodAir.fltClock + 1.0
		return
	_fltMassiveX = nodAir.camera_x()
	_fltMassiveZ = nodAir.camera_z()
	_objMassivePlan = MassivePlan.new()
	_objMassivePlan.resSettings = resSettings
	_objMassivePlan.objLayout = objLayout
	_objMassivePlan.objWays = _objWays
	_objMassivePlan.arrSites = arrSites
	_objMassivePlan.fltAtX = _fltMassiveX
	_objMassivePlan.fltAtZ = _fltMassiveZ
	_objMassivePlan.fltReach = FarLook.reach() + FLT_MASSIVE_MOVED
	_objMassivePlan.dicKnown = _dicKnown
	_intMassiveTask = WorkerThreadPool.add_task(_objMassivePlan.run, false, "Find massive blimps")


func _take_massive() -> void:
	if _intMassiveTask < 0 or not WorkerThreadPool.is_task_completed(_intMassiveTask):
		return
	WorkerThreadPool.wait_for_task_completion(_intMassiveTask)
	_intMassiveTask = -1
	arrMassive = _objMassivePlan.arrFound
	_bolMoreMassive = _objMassivePlan.bolMore
	_fltMassiveWait = nodAir.fltClock + 1.0
	_objMassivePlan = null
	for objMassive: MassivePlan.Massive in _dicMassiveGiants.keys():
		if not objMassive in arrMassive:
			nodAir.arrGiants.erase(_dicMassiveGiants[objMassive])
			_dicMassiveGiants.erase(objMassive)
	for objMassive: MassivePlan.Massive in arrMassive:
		if not _dicMassiveGiants.has(objMassive):
			var objGiant: AirGiant = AirGiant.new()
			objGiant.vc3Size = Vector3(21.0, 28.0, 61.0) * resSettings.fltMassive
			objGiant.vc3Middle = Vector3(0.0, 14.5, 0.0) * resSettings.fltMassive
			_dicMassiveGiants[objMassive] = objGiant
			nodAir.arrGiants.append(objGiant)


## Where a massive blimp is now, in the scene.
func massive_place(objMassive: MassivePlan.Massive) -> Transform3D:
	return nodDeck.shown_at(objMassive)


func _show_massive(objMassive: MassivePlan.Massive, fltDelta: float) -> void:
	var fltTime: float = objMassive.time_at(nodAir.fltClock)
	_dicMassiveGiants[objMassive].fly(objMassive.objFlight, nodAir.fltClock - fltTime, objMassive.objFlight)
	var trnAt: Transform3D = massive_place(objMassive)
	var vc3Camera: Vector3 = nodAir.nodCamera.global_position
	var fltFar: float = trnAt.origin.distance_to(vc3Camera)
	if fltFar > FarLook.reach() + 400.0:
		objMassive.fltShown = 1.0 # Out of the haze it comes by itself.
		return
	objMassive.fltShown = move_toward(objMassive.fltShown, 1.0, fltDelta / FLT_FADE)
	var fltBeat: float = float(objMassive.intPaint) * 0.3
	draw_copy(_mmsMassive, trnAt, Color(float(objMassive.intPaint), _flash(fltBeat), objMassive.fltShown, -fposmod(nodAir.fltClock * 0.22, 1.0)))
	if fltFar > 3500.0:
		return
	var fltSince: float = fltTime - objMassive.fltPause
	var bolWorks: bool = fltSince > 0.0 and fltSince < objMassive.fltPauseLong
	var fltTimes: float = resSettings.fltMassive * 0.1
	for intI: int in range(ARR_TROLLEYS.size()):
		var vc3Trolley: Vector3 = Vector3(0.0, BlimpModels.FLT_RAILS, ARR_TROLLEYS[intI]) * fltTimes
		var fltLoad: float = 1.0
		var fltDown: float = 9.0
		var fltTurn: float = PI * 0.5
		if bolWorks:
			var arrLift: Array = _lift(objMassive, intI, trnAt, fltSince)
			vc3Trolley.x = arrLift[0]
			vc3Trolley.z = arrLift[1]
			fltDown = arrLift[2]
			fltTurn = arrLift[3]
			fltLoad = arrLift[4]
		var intBox: int = ARR_LOADS[(objMassive.intPaint + intI) % 5]
		draw_copy(_mmsTrolley, trnAt * Transform3D(Basis.from_scale(Vector3.ONE * fltTimes), Vector3(0.0, vc3Trolley.y, vc3Trolley.z)), Color(0.0, 0.0, objMassive.fltShown, 0.0))
		var vc3Rope: Vector3 = trnAt * (vc3Trolley + Vector3(0.0, -2.4 * fltTimes, 0.0))
		show_rope([_mmsRope, _mmsSpreader, _mmsContainer], vc3Rope, vc3Rope + Vector3(0.0, -fltDown, 0.0), trnAt.basis.get_euler().y + fltTurn, intBox, fltLoad, objMassive.fltShown)


## Draws a rope from one place to another (that of the block at its end), with the frame and, by fltLoad, a container under it.
static func show_rope(arrOf: Array[MultiMesh], vc3From: Vector3, vc3To: Vector3, fltYaw: float, intPaint: int, fltLoad: float, fltShown: float) -> void:
	var vc3Down: Vector3 = vc3From - vc3To
	var fltLong: float = maxf(vc3Down.length(), 0.1)
	var vc3Up: Vector3 = vc3Down / fltLong
	var basTurn: Basis = Basis(Vector3.UP, fltYaw)
	var vc3Right: Vector3 = basTurn.x.slide(vc3Up).normalized()
	draw_copy(arrOf[0], Transform3D(Basis(vc3Right, vc3Up * fltLong, vc3Right.cross(vc3Up)), vc3From), Color(0.0, 0.0, fltShown, 0.0))
	draw_copy(arrOf[1], Transform3D(basTurn, vc3To), Color(0.0, 0.0, fltShown, 0.0))
	if fltLoad > 0.0:
		draw_copy(arrOf[2], Transform3D(basTurn, vc3To + Vector3(0.0, -BlimpModels.FLT_SLING - CityPlaceholders.VC3_CONTAINER.y, 0.0)), Color(float(intPaint), 0.0, fltShown * fltLoad, 0.0))


## What one trolley does over the quay: [across, along, how far its hook is down, how the container lies from the blimp's own x, 1 with a container].
## It sets one down, and the next time it lifts one from there.
func _lift(objMassive: MassivePlan.Massive, intTrolley: int, trnAt: Transform3D, fltSince: float) -> Array:
	if _arrWork.is_empty() or _arrWork[0] != objMassive or _arrWork[2] != nodAir.nodStreamer.dicChunks.size():
		_arrWork = [objMassive, [_work_spot(trnAt, 0, objMassive.fltQuay), _work_spot(trnAt, 1, objMassive.fltQuay)], nodAir.nodStreamer.dicChunks.size()]
	var arrSpot: Array = _arrWork[1][intTrolley]
	var fltTop: float = trnAt.origin.y + (BlimpModels.FLT_RAILS - 2.4) * resSettings.fltMassive * 0.1
	var fltLong: float = maxf(fltTop - (float(arrSpot[2]) + CityPlaceholders.VC3_CONTAINER.y + BlimpModels.FLT_SLING), 10.0)
	var fltHaul: float = minf(fltLong * 1.5 / FLT_HOIST, FLT_HAUL_MOST)
	var fltRound: float = (fltHaul + FLT_HOLD) * 2.0
	# It sets down and lifts in turns, as many as there is time for, and has a container again when it leaves.
	var fltAt: float = fltSince - 12.0 - float(intTrolley) * fltRound * 0.45
	var intTurns: int = floori((objMassive.fltPauseLong - 24.0 - float(intTrolley) * fltRound * 0.45) / fltRound / 2.0) * 2
	var fltAcross: float = smoothstep(0.0, 12.0, fltSince) * smoothstep(0.0, 12.0, objMassive.fltPauseLong - fltSince)
	var fltDown: float = 9.0
	var fltLoad: float = 1.0
	if fltAt >= 0.0 and fltAt < float(intTurns) * fltRound:
		var fltIn: float = fmod(fltAt, fltRound)
		fltDown = lerpf(9.0, fltLong, smoothstep(0.0, 1.0, fltIn / fltHaul) - smoothstep(0.0, 1.0, (fltIn - fltHaul - FLT_HOLD) / fltHaul))
		if (floori(fltAt / fltRound) % 2 == 0) == (fltIn > fltHaul + FLT_HOLD * 0.5):
			fltLoad = 0.0
			_left_behind(objMassive, arrSpot, trnAt, intTrolley)
	return [float(arrSpot[0]) * fltAcross, lerpf(ARR_TROLLEYS[intTrolley] * resSettings.fltMassive * 0.1, arrSpot[1], fltAcross), fltDown, arrSpot[3], fltLoad]


## The container that stands where a trolley has set it down.
func _left_behind(objMassive: MassivePlan.Massive, arrSpot: Array, trnAt: Transform3D, intTrolley: int) -> void:
	var vc3At: Vector3 = trnAt * Vector3(arrSpot[0], 0.0, arrSpot[1])
	vc3At.y = arrSpot[2]
	draw_copy(_mmsContainer, Transform3D(Basis(Vector3.UP, trnAt.basis.get_euler().y + float(arrSpot[3])), vc3At), Color(float(ARR_LOADS[(objMassive.intPaint + intTrolley) % 5]), 0.0, 1.0, 0.0))


## On which stack on the quay a trolley sets containers down: [across, along, the top's height, how it lies from the blimp's own x].
func _work_spot(trnAt: Transform3D, intTrolley: int, fltQuay: float) -> Array:
	var fltTimes: float = resSettings.fltMassive * 0.1
	var fltAlong: float = ARR_TROLLEYS[intTrolley] * fltTimes * 0.6
	var arrOut: Array = [0.0, fltAlong, fltQuay, PI * 0.5]
	var fltBest: float = INF
	for vc2iCell: Vector2i in nodAir.nodStreamer.dicChunks:
		var objData: CityCellData = nodAir.nodStreamer.dicChunks[vc2iCell].objData
		var vc3Cell: Vector3 = Vector3(nodAir.nodOrigin.scene_x(objData.fltOriginX), 0.0, nodAir.nodOrigin.scene_z(objData.fltOriginZ))
		if Vector2(vc3Cell.x - trnAt.origin.x, vc3Cell.z - trnAt.origin.z).length() > 1500.0:
			continue
		for intI: int in range(0, objData.pckStacks.size(), CityCellData.INT_STACK):
			var vc3In: Vector3 = trnAt.affine_inverse() * (vc3Cell + Vector3(objData.pckStacks[intI], trnAt.origin.y, objData.pckStacks[intI + 1]))
			if absf(vc3In.x) > (BlimpModels.FLT_RAILS_HALF - 2.0) * fltTimes or signf(vc3In.z) != signf(fltAlong) or objData.pckStacks[intI + 5] > 3.0:
				continue
			var fltOff: float = absf(vc3In.z - fltAlong) + absf(vc3In.x) - objData.pckStacks[intI + 5] * 4.0
			if fltOff < fltBest:
				fltBest = fltOff
				var fltLie: float = atan2(-objData.pckStacks[intI + 4], objData.pckStacks[intI + 3]) - trnAt.basis.get_euler().y
				arrOut = [vc3In.x, vc3In.z, objData.pckStacks[intI + 2] + objData.pckStacks[intI + 5] * CityPlaceholders.VC3_CONTAINER.y, fltLie]
	return arrOut


# ---------------------------------------------------------------- solid

func _add_body(strName: String) -> AnimatableBody3D:
	var nodBody: AnimatableBody3D = AnimatableBody3D.new()
	nodBody.name = strName
	nodBody.collision_layer = CarLook.INT_LAYER
	nodBody.collision_mask = 0
	nodBody.sync_to_physics = false
	add_child(nodBody)
	return nodBody


## The hulls, and what stands on the massive one: you can land on its runway.
func _make_solid() -> void:
	for fltTimes: float in [1.0, resSettings.fltMassive]:
		var nodBody: AnimatableBody3D = _nodSolid if fltTimes == 1.0 else _nodSolidMassive
		var pckHull: PackedVector3Array = PackedVector3Array()
		for arrRound: Array in SkyFleet.objNow.bag():
			for intI: int in range(12):
				var fltTurn: float = TAU * float(intI) / 12.0
				pckHull.append(Vector3(cos(fltTurn) * float(arrRound[1]), 13.0 + sin(fltTurn) * float(arrRound[1]), float(arrRound[0])) * fltTimes)
		var shpHull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
		shpHull.points = pckHull
		_add_shape(nodBody, shpHull, Vector3.ZERO)
		_add_box(nodBody, Vector3(0.0, 3.2, -1.5) * fltTimes, Vector3(3.6, 3.2, 15.0) * fltTimes)
	var fltScale: float = resSettings.fltMassive * 0.1
	var fltLong: float = BlimpModels.VC2_RUNWAY.y - BlimpModels.VC2_RUNWAY.x
	_add_box(_nodSolidMassive, Vector3(0.0, BlimpModels.FLT_RUNWAY - 1.5, (BlimpModels.VC2_RUNWAY.x + BlimpModels.VC2_RUNWAY.y) * 0.5) * fltScale, Vector3(BlimpModels.FLT_RUNWAY_HALF * 2.0, 3.0, fltLong) * fltScale)
	_add_box(_nodSolidMassive, Vector3(BlimpModels.FLT_RUNWAY_HALF + 18.0, BlimpModels.FLT_RUNWAY - 1.5, -12.0) * fltScale, Vector3(38.0, 3.0, 78.0) * fltScale)
	_add_box(_nodSolidMassive, Vector3(BlimpModels.FLT_RUNWAY_HALF + 26.0, BlimpModels.FLT_RUNWAY + 25.0, -30.0) * fltScale, Vector3(9.0, 50.0, 9.0) * fltScale)
	_add_box(_nodSolidMassive, (BlimpModels.VC3_TOWER + Vector3(0.0, BlimpModels.VC3_TOWER_FOOT.y * 0.5, 0.0)) * fltScale, BlimpModels.VC3_TOWER_FOOT * fltScale)
	_add_box(_nodSolidMassive, (BlimpModels.VC3_POST + Vector3(0.0, 1.1, 0.0)) * fltScale, Vector3(1.0, 2.2, 2.2) * fltScale)
	for arrCraft: Array in BlimpModels.arrStanding:
		_add_box(_nodSolidMassive, Vector3.ZERO, (arrCraft[1] as Vector3) * fltScale)
		(_nodSolidMassive.get_child(-1) as Node3D).transform = Transform3D((arrCraft[0] as Transform3D).basis, (arrCraft[0] as Transform3D) * (arrCraft[2] as Vector3) * fltScale)
	_add_box(_nodSolidMassive, Vector3(0.0, BlimpModels.FLT_RAILS + 4.0, 0.0) * fltScale, Vector3(BlimpModels.FLT_RAILS_HALF * 2.0 + 2.0, 6.0, BlimpModels.FLT_RAILS_LONG * 2.0) * fltScale)


func _add_box(nodBody: AnimatableBody3D, vc3At: Vector3, vc3Size: Vector3) -> void:
	var shpBox: BoxShape3D = BoxShape3D.new()
	shpBox.size = vc3Size
	_add_shape(nodBody, shpBox, vc3At)


func _add_shape(nodBody: AnimatableBody3D, shpOf: Shape3D, vc3At: Vector3) -> void:
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpOf
	nodShape.position = vc3At
	nodShape.disabled = true
	nodBody.add_child(nodShape)


func _physics_process(fltDelta: float) -> void:
	if resSettings == null:
		return
	var objNear: Blimp = null
	var objNearMassive: MassivePlan.Massive = null
	if nodAir.nodPlayer.bolPlaying and nodAir.share() > 0.0:
		var vc3You: Vector3 = nodAir.nodPlayer.body().global_position
		var fltBest: float = FLT_SOLID
		for objBlimp: Blimp in arrBlimps:
			var fltFar: float = scene_place(objBlimp.objFlight, objBlimp.trnAt).origin.distance_to(vc3You)
			if fltFar < fltBest and not objBlimp.bolLeaving:
				fltBest = fltFar
				objNear = objBlimp
		fltBest = FLT_SOLID_MASSIVE * resSettings.fltMassive * 0.1
		for objMassive: MassivePlan.Massive in arrMassive:
			var fltFar: float = massive_place(objMassive).origin.distance_to(vc3You)
			if fltFar < fltBest:
				fltBest = fltFar
				objNearMassive = objMassive
	nodDeck.tick(fltDelta, objNearMassive)
	if objNear != null:
		_nodSolid.transform = scene_place(objNear.objFlight, objNear.trnAt)
	if objNearMassive != null:
		_nodSolidMassive.transform = nodDeck.trnNext
	# A body moved across the map in one step would hit like a train: not solid for that one.
	_set_solid(_nodSolid, objNear != null and objNear == _objSolidOf and not _bolShifted)
	_set_solid(_nodSolidMassive, objNearMassive != null and objNearMassive == _objSolidMassiveOf and not _bolShifted)
	_objSolidOf = objNear
	_objSolidMassiveOf = objNearMassive
	_bolShifted = false


static func _set_solid(nodBody: AnimatableBody3D, bolSolid: bool) -> void:
	if (nodBody.get_child(0) as CollisionShape3D).disabled == bolSolid:
		for nodShape: Node in nodBody.get_children():
			(nodShape as CollisionShape3D).disabled = not bolSolid

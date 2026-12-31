class_name AirportDraw
extends Node3D
## Draws the planes and cargo ships of AirportTraffic: a few designs of each, made up by FlyerMaker, one MultiMesh for each, in FarLook's
## material so they show from kilometres away. The nearest are solid while they are slow. And the loaders that take containers from under a
## standing ship into the hangar behind it.

const INT_MOST: int = 16
const INT_BODIES: int = 4
const FLT_SOLID: float = 130.0
## Faster than this they are not solid, metres a second: nobody is thrown across the airport by one that lands.
const FLT_SOLID_SPEED: float = 15.0
const ARR_ROLES: Array[FlyerRoles.Role] = [FlyerRoles.Role.PLANE, FlyerRoles.Role.CARGO_PLANE, FlyerRoles.Role.CARGO_SHIP]
## Just outside the containers on a ship's deck, from its middle, metres.
const FLT_SHIP_SIDE: float = 10.6
const COL_WHITE: Color = Color(1.0, 0.95, 0.82)

## The loaders: two at each airport, this far to either side of the ship's middle, from deep in the hangar to under the ship.
const INT_LOADERS: int = 2
const FLT_LOADER_SIDE: float = 8.0
const FLT_LOADER_HOME: float = 119.0
const FLT_LOADER_SPEED: float = 5.5
const FLT_HOIST: float = 9.0
const FLT_LOADERS_TO: float = 900.0
const FLT_BED: float = 1.15
const VC3_BOX: Vector3 = Vector3(2.4, 2.5, 6.1)
const FLT_BOX_HIGH: float = 7.5


class Design:
	extends RefCounted
	var intWhat: int = 0
	var mmsAll: MultiMesh
	var intShown: int = 0
	## With wings and fans, metres.
	var vc3Size: Vector3 = Vector3.ZERO
	var aabbHull: AABB = AABB()
	## The end of its right wing or fan.
	var vc3Tip: Vector3 = Vector3.ZERO


## The loaders of one airport: how far each is on its round trip, in seconds.
class Loaders:
	extends RefCounted
	var arrTime: Array[float] = [0.0, 4.0]


var nodTraffic: AirportTraffic
var nodAir: AirTraffic
var arrDesigns: Array[Design] = []
var arrTodo: Array[Vector2i] = []
var mmsLoader: MultiMesh
var mmsBox: MultiMesh
var arrBodies: Array[AnimatableBody3D] = []
var arrBodyOf: Array[AirportCraft] = []
var arrLoaderBodies: Array[AnimatableBody3D] = []
var bolShifted: bool = false

var _dicLoaders: Dictionary[AirportTraffic.Port, Loaders] = {}
var _fltPick: float = 0.0


func setup(nodTrafficIn: AirportTraffic) -> void:
	nodTraffic = nodTrafficIn
	nodAir = nodTraffic.nodAir
	var resSettings: AirportSettings = nodTraffic.resSettings
	# Ships first: they pass over everywhere.
	for intWhat: int in [AirportPlan.Kind.SHIP, AirportPlan.Kind.PLANE, AirportPlan.Kind.CARGO_PLANE]:
		var intMany: int = [resSettings.intPlanes, resSettings.intCargoPlanes, resSettings.intShips][intWhat]
		if intWhat == AirportPlan.Kind.SHIP and not resSettings.bolShips:
			intMany = 0
		for intI: int in range(mini(intMany, 2) if GameSettings.is_light() else intMany):
			arrTodo.append(Vector2i(intWhat, intI))
	mmsLoader = _add_copies("Loaders", _loader(), INT_LOADERS * 3)
	mmsBox = _add_copies("Containers", _box(), INT_LOADERS * 3)
	for intI: int in range(INT_BODIES):
		arrBodies.append(_add_body("Solid%d" % intI, 2))
		arrBodyOf.append(null)
	for intI: int in range(INT_LOADERS):
		var nodBody: AnimatableBody3D = _add_body("SolidLoader%d" % intI, 1)
		(_shape(nodBody, 0).shape as BoxShape3D).size = Vector3(2.7, FLT_BED, 7.2)
		_shape(nodBody, 0).position.y = FLT_BED * 0.5
		arrLoaderBodies.append(nodBody)
	nodAir.nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: bolShifted = true)


func _add_body(strName: String, intShapes: int) -> AnimatableBody3D:
	var nodBody: AnimatableBody3D = AnimatableBody3D.new()
	nodBody.name = strName
	nodBody.collision_layer = TrafficDraw.INT_LAYER
	nodBody.collision_mask = 0
	nodBody.sync_to_physics = false
	for intI: int in range(intShapes):
		var nodShape: CollisionShape3D = CollisionShape3D.new()
		nodShape.name = "Shape%d" % intI
		nodShape.shape = BoxShape3D.new()
		nodShape.disabled = true
		nodBody.add_child(nodShape)
	add_child(nodBody)
	return nodBody


func _add_copies(strName: String, mshOf: Mesh, intCount: int) -> MultiMesh:
	var mmsOut: MultiMesh = TrafficDraw.make_copies(mshOf, intCount)
	mmsOut.visible_instance_count = 0
	mmsOut.custom_aabb = AABB(Vector3(-14000.0, -600.0, -14000.0), Vector3(28000.0, 3500.0, 28000.0))
	var nodCopies: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodCopies.name = strName
	nodCopies.multimesh = mmsOut
	nodCopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodCopies)
	CopiesHider.watch(self, nodCopies)
	return mmsOut


# ---------------------------------------------------------------- the designs

## Makes the next design, tens of milliseconds' work, so behind the loading cover (CityLoading). bolPlanes: the planes too, which are only
## wanted near an airport. False if there was none to make.
func make_next(bolPlanes: bool) -> bool:
	if arrTodo.is_empty() or (arrTodo[0].x != AirportPlan.Kind.SHIP and not bolPlanes):
		return false
	var vc2iNext: Vector2i = arrTodo.pop_front()
	var resRecipe: VehicleRecipe = FlyerMaker.make(ARR_ROLES[vc2iNext.x], nodAir.intSeed * 100 + vc2iNext.y)
	var matFar: ShaderMaterial = FarLook.material(nodAir.nodDraw.matCar)
	var objNew: Design = Design.new()
	objNew.intWhat = vc2iNext.x
	objNew.vc3Size = VehicleKit.measure(resRecipe)
	objNew.aabbHull = VehicleKit.part(VehicleKit.STR_BODY + resRecipe.strBody, null).get_aabb()
	objNew.aabbHull.position.y += resRecipe.fltLift
	var mshBody: ArrayMesh = VehicleKit.mesh(resRecipe, matFar)
	for vc3P: Vector3 in mshBody.get_faces():
		if vc3P.x > objNew.vc3Tip.x:
			objNew.vc3Tip = vc3P
	objNew.mmsAll = _add_copies("%s%d" % [resRecipe.strBody.to_pascal_case(), vc2iNext.y], VehicleKit.joined([mshBody, _lamps(objNew, matFar)]), INT_MOST)
	arrDesigns.append(objNew)
	return true


## Red at the left end, green at the right as on aircraft, white ahead to land by, and red ones that flash on its back and belly.
func _lamps(objDesign: Design, matFar: ShaderMaterial) -> ArrayMesh:
	var fltSize: float = 0.6 if objDesign.intWhat == AirportPlan.Kind.SHIP else 0.38
	var aabbHull: AABB = objDesign.aabbHull
	var vc3Mid: Vector3 = aabbHull.get_center()
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	FarLook.add_lamp(objTool, objDesign.vc3Tip * Vector3(-1.0, 1.0, 1.0), fltSize, AirDraw.COL_LEFT)
	FarLook.add_lamp(objTool, objDesign.vc3Tip, fltSize, AirDraw.COL_RIGHT)
	for fltSide: float in [-1.0, 1.0]:
		FarLook.add_lamp(objTool, Vector3(fltSide * aabbHull.size.x * 0.22, vc3Mid.y - aabbHull.size.y * 0.2, aabbHull.position.z - 0.3), fltSize * 1.2, COL_WHITE)
		FarLook.add_lamp(objTool, Vector3(0.0, vc3Mid.y + fltSide * (aabbHull.size.y * 0.5 + 0.3), vc3Mid.z + aabbHull.size.z * 0.1), fltSize * 1.5, TrafficModels.COL_TAIL, true)
	if objDesign.intWhat == AirportPlan.Kind.SHIP:
		# Along both sides of the load, so its shape can be read from kilometres away at night, and over the bridge.
		for intI: int in range(6):
			var fltZ: float = lerpf(aabbHull.position.z + 4.0, aabbHull.end.z - 13.0, float(intI) / 5.0)
			for fltX: float in [-FLT_SHIP_SIDE, FLT_SHIP_SIDE]:
				FarLook.add_lamp(objTool, Vector3(fltX, aabbHull.position.y + aabbHull.size.y * 0.4, fltZ), 0.5, Color(1.0, 0.62, 0.2))
		for fltX: float in [-7.0, 0.0, 7.0]:
			FarLook.add_lamp(objTool, Vector3(fltX, aabbHull.end.y + 0.5, aabbHull.end.z - 12.0), 0.5, COL_WHITE)
	var mshOut: ArrayMesh = objTool.commit()
	mshOut.surface_set_material(0, matFar)
	return mshOut


func has_kind(intWhat: int) -> bool:
	return arrDesigns.any(func(objDesign: Design) -> bool: return objDesign.intWhat == intWhat)


func has_all() -> bool:
	return arrTodo.is_empty()


func pick(intWhat: int, objDice: RandomNumberGenerator) -> int:
	var arrOf: Array[int] = []
	for intI: int in range(arrDesigns.size()):
		if arrDesigns[intI].intWhat == intWhat:
			arrOf.append(intI)
	return arrOf[objDice.randi() % arrOf.size()]


## What the everyday craft go round for one of this design.
func giant(intDesign: int) -> AirGiant:
	var objOut: AirGiant = AirGiant.new()
	objOut.vc3Size = arrDesigns[intDesign].vc3Size
	objOut.vc3Middle = Vector3(0.0, objOut.vc3Size.y * 0.5, 0.0)
	return objOut


# ---------------------------------------------------------------- the loaders

## A low platform on wheels that drives itself, the same at both ends, so it never has to turn round.
func _loader() -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1)
	KitParts.box(objTool, Vector3(0.0, 0.85, 0.0), Vector3(2.6, 0.5, 7.2), Color(0.62, 0.42, 0.05))
	for fltEnd: float in [-1.0, 1.0]:
		KitParts.box(objTool, Vector3(0.0, 0.85, fltEnd * 3.62), Vector3(2.62, 0.16, 0.06), COL_WHITE, TrafficModels.Part.UNDERGLOW)
		KitParts.box(objTool, Vector3(1.1, 1.35, fltEnd * 3.35), Vector3(0.2, 0.6, 0.2), TrafficModels.COL_AMBER, TrafficModels.Part.UNDERGLOW)
		for fltZ: float in [0.9, 2.5]:
			KitParts.bar(objTool, Vector3(-1.2, 0.42, fltEnd * fltZ), Vector3(1.2, 0.42, fltEnd * fltZ), 0.82, TrafficModels.COL_TYRE)
	return _made(objTool)


func _box() -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1)
	KitParts.box(objTool, Vector3(0.0, VC3_BOX.y * 0.5, 0.0), VC3_BOX, Color.WHITE, TrafficModels.Part.PAINT)
	for fltSide: float in [-1.0, 1.0]:
		for intI: int in range(9):
			KitParts.box(objTool, Vector3(fltSide * VC3_BOX.x * 0.5, VC3_BOX.y * 0.5, (float(intI) - 4.0) * 0.68), Vector3(0.1, VC3_BOX.y - 0.3, 0.22), Color(0.8, 0.8, 0.8), TrafficModels.Part.PAINT)
	return _made(objTool)


func _made(objTool: SurfaceTool) -> ArrayMesh:
	objTool.generate_normals()
	var mshOut: ArrayMesh = objTool.commit()
	mshOut.surface_set_material(0, nodAir.nodDraw.matCar)
	return mshOut


## They fetch containers while a ship stands there, one after the other, and wait in the hangar otherwise. They stop for you.
func _move_loaders(fltDelta: float) -> void:
	var intShown: int = 0
	var intBoxes: int = 0
	var bolSolid: bool = false
	for objPort: AirportTraffic.Port in _dicLoaders.keys():
		if not nodTraffic.arrPorts.has(objPort):
			_dicLoaders.erase(objPort)
	for objPort: AirportTraffic.Port in nodTraffic.arrPorts:
		var objSite: CityAirports.Site = objPort.objSite
		if not objPort.bolFilled or not nodTraffic.resSettings.bolShips or nodTraffic.far_from_you(objSite.fltX, objSite.fltZ) > minf(FLT_LOADERS_TO, nodAir.nodStreamer.fltRing - AirportTraffic.FLT_EDGE):
			continue
		if not _dicLoaders.has(objPort):
			_dicLoaders[objPort] = Loaders.new()
		var objLoaders: Loaders = _dicLoaders[objPort]
		var fltStays: float = 0.0
		for objCraft: AirportCraft in nodTraffic.arrCraft:
			if objCraft.objPort == objPort and objCraft.intWhat == AirportPlan.Kind.SHIP and objCraft.objMove == null and objCraft.fltUntil > 0.0 and not objCraft.bolLeaving:
				fltStays = objCraft.fltUntil - nodAir.fltClock
		var fltWay: float = (FLT_LOADER_HOME - AirportPlan.FLT_SHIP_T) / FLT_LOADER_SPEED
		var fltTrip: float = fltWay * 2.0 + FLT_HOIST + 6.0
		for intI: int in range(INT_LOADERS):
			var fltTime: float = objLoaders.arrTime[intI]
			var fltT: float = FLT_LOADER_HOME
			var fltBox: float = -1.0
			if fltTime > 6.0 and fltTime < 6.0 + fltWay:
				fltT = lerpf(FLT_LOADER_HOME, AirportPlan.FLT_SHIP_T, smoothstep(0.0, 1.0, (fltTime - 6.0) / fltWay))
			elif fltTime >= 6.0 + fltWay:
				fltT = lerpf(AirportPlan.FLT_SHIP_T, FLT_LOADER_HOME, smoothstep(0.0, 1.0, (fltTime - 6.0 - fltWay - FLT_HOIST) / fltWay))
				fltBox = lerpf(FLT_BOX_HIGH, FLT_BED, smoothstep(0.1, 0.85, (fltTime - 6.0 - fltWay) / FLT_HOIST))
			elif fltTime < 3.0:
				fltBox = FLT_BED # Being taken off, deep in the hangar.
			var vc2At: Vector2 = Vector2(objSite.pckHangars[1] + (float(intI) * 2.0 - 1.0) * FLT_LOADER_SIDE, fltT)
			var trnAt: Transform3D = Transform3D(Basis(Vector3.UP, atan2(objSite.vc2Front.x, objSite.vc2Front.y)),
				Vector3(nodAir.nodOrigin.scene_x(objSite.world_x(vc2At)), objSite.fltLevel + AirportPlan.FLT_ON_GROUND, nodAir.nodOrigin.scene_z(objSite.world_z(vc2At))))
			# Not out again if the ship is about to go, and never into you.
			var bolGoes: bool = fltTime < 5.9 and fltTime + fltDelta < 5.9 or fltTime > 6.0 or fltStays > fltTrip + 5.0
			if nodAir.nodPlayer.bolPlaying:
				var vc3You: Vector3 = trnAt.affine_inverse() * nodAir.nodPlayer.body().global_position
				bolGoes = bolGoes and not (absf(vc3You.x) < 3.0 and absf(vc3You.z) < 9.0 and absf(vc3You.y) < 4.0)
				if vc3You.length() < 60.0:
					bolSolid = true
					arrLoaderBodies[intI].transform = trnAt
			if bolGoes:
				objLoaders.arrTime[intI] = fposmod(fltTime + fltDelta, fltTrip)
			if intShown < mmsLoader.instance_count:
				mmsLoader.set_instance_transform(intShown, trnAt)
				mmsLoader.set_instance_custom_data(intShown, Color(0.0, 0.0, 1.0, 0.0))
				intShown += 1
				if fltBox > 0.0:
					mmsBox.set_instance_transform(intBoxes, trnAt.translated_local(Vector3(0.0, fltBox, 0.0)))
					mmsBox.set_instance_custom_data(intBoxes, Color(float((intI * 3 + 4) % 8), 0.0, 1.0, 0.0))
					intBoxes += 1
	mmsLoader.visible_instance_count = intShown
	mmsBox.visible_instance_count = intBoxes
	for nodBody: AnimatableBody3D in arrLoaderBodies:
		_shape(nodBody, 0).disabled = not bolSolid


# ---------------------------------------------------------------- each frame

func scene_place(objCraft: AirportCraft) -> Transform3D:
	var trnOut: Transform3D = objCraft.trnAt
	trnOut.origin += Vector3(nodAir.nodOrigin.scene_x(objCraft.fltBaseX), 0.0, nodAir.nodOrigin.scene_z(objCraft.fltBaseZ))
	return trnOut


func show_craft(objCraft: AirportCraft) -> void:
	var objDesign: Design = arrDesigns[objCraft.intDesign]
	if objDesign.intShown >= INT_MOST:
		return
	var fltLamps: float = 1.0 if fmod(nodAir.fltClock + objCraft.fltBeat, 1.3) < 0.16 else 0.0
	objDesign.mmsAll.set_instance_transform(objDesign.intShown, scene_place(objCraft))
	objDesign.mmsAll.set_instance_custom_data(objDesign.intShown, Color(0.0, fltLamps, objCraft.fltShown, -objCraft.fltBlades))
	objDesign.intShown += 1


## After the last craft of a frame.
func finish(fltDelta: float) -> void:
	for objDesign: Design in arrDesigns:
		if objDesign.mmsAll.visible_instance_count != objDesign.intShown:
			objDesign.mmsAll.visible_instance_count = objDesign.intShown
		objDesign.intShown = 0
	_move_loaders(fltDelta)
	_fltPick -= fltDelta
	if _fltPick <= 0.0:
		_fltPick = 0.25
		_pick_solid()


func _speed(objCraft: AirportCraft) -> float:
	if objCraft.objMove == null:
		return 0.0
	var fltTime: float = objCraft.move_time(nodAir.fltClock)
	return objCraft.objFlight.at(fltTime + 0.1).distance_to(objCraft.objFlight.at(fltTime)) * 10.0


func _is_solid(objCraft: AirportCraft) -> bool:
	return not objCraft.bolLeaving and objCraft.fltShown > 0.5 and (objCraft.intWhat == AirportPlan.Kind.SHIP or _speed(objCraft) < FLT_SOLID_SPEED)


func _pick_solid() -> void:
	var arrNear: Array[AirportCraft] = []
	if nodAir.nodPlayer.bolPlaying:
		var vc3You: Vector3 = nodAir.nodPlayer.body().global_position
		for objCraft: AirportCraft in nodTraffic.arrCraft:
			if _is_solid(objCraft) and scene_place(objCraft).origin.distance_to(vc3You) < FLT_SOLID:
				arrNear.append(objCraft)
		if arrNear.size() > INT_BODIES:
			arrNear.sort_custom(func(objA: AirportCraft, objB: AirportCraft) -> bool:
				return scene_place(objA).origin.distance_squared_to(vc3You) < scene_place(objB).origin.distance_squared_to(vc3You))
			arrNear.resize(INT_BODIES)
	for intI: int in range(INT_BODIES):
		if arrBodyOf[intI] != null and not arrNear.has(arrBodyOf[intI]):
			_free_body(intI)
	for objCraft: AirportCraft in arrNear:
		var intFree: int = arrBodyOf.find(null)
		if arrBodyOf.has(objCraft) or intFree < 0:
			continue
		arrBodyOf[intFree] = objCraft
		arrBodies[intFree].set_meta("of", 0)
		var objDesign: Design = arrDesigns[objCraft.intDesign]
		var bolShip: bool = objCraft.intWhat == AirportPlan.Kind.SHIP
		(_shape(arrBodies[intFree], 0).shape as BoxShape3D).size = objDesign.aabbHull.size * Vector3(0.92, 0.94 if bolShip else 0.8, 0.96)
		_shape(arrBodies[intFree], 0).position = objDesign.aabbHull.get_center()
		# The wings, or the fans' arms.
		(_shape(arrBodies[intFree], 1).shape as BoxShape3D).size = Vector3(objDesign.vc3Tip.x * 2.0, 2.0 if bolShip else 0.9, 36.0 if bolShip else 4.5)
		_shape(arrBodies[intFree], 1).position = Vector3(0.0, objDesign.vc3Tip.y, -8.0 if bolShip else objDesign.vc3Tip.z)


func _free_body(intBody: int) -> void:
	arrBodyOf[intBody] = null
	for intI: int in range(2):
		_shape(arrBodies[intBody], intI).disabled = true


func _shape(nodBody: AnimatableBody3D, intShape: int) -> CollisionShape3D:
	return nodBody.get_child(intShape) as CollisionShape3D


func _physics_process(_fltDelta: float) -> void:
	for intI: int in range(INT_BODIES):
		var objCraft: AirportCraft = arrBodyOf[intI]
		if objCraft == null:
			continue
		if objCraft.bolGone or not _is_solid(objCraft):
			_free_body(intI)
			continue
		arrBodies[intI].transform = scene_place(objCraft)
		# A body moved across the map in one step would hit like a train: not solid for that one.
		var bolOff: bool = bolShifted or arrBodies[intI].get_meta("of", 0) != objCraft.get_instance_id()
		for intK: int in range(2):
			_shape(arrBodies[intI], intK).disabled = bolOff
		arrBodies[intI].set_meta("of", objCraft.get_instance_id())
	bolShifted = false

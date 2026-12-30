class_name AirDraw
extends Node3D
## Draws the everyday flying craft (AirTraffic): a few designs of each kind, made up by FlyerMaker, one MultiMesh for each, in the cars'
## material. The nearest are solid, so you bump into them in the microlight.

const INT_MOST: int = 24
## The nearest craft, up to this far away, are solid, metres.
const INT_BODIES: int = 5
const FLT_SOLID: float = 70.0
## A courier's trail behind its engine is this long at full speed, metres.
const FLT_TRAIL: float = 34.0
const COL_TRAIL: Color = Color(1.0, 0.5, 0.16, 0.0)
const COL_LEFT: Color = Color(1.0, 0.12, 0.08, 0.0)
const COL_RIGHT: Color = Color(0.1, 1.0, 0.35, 0.0)
const COL_JACKET: Color = Color(0.09, 0.1, 0.13)
const COL_TROUSERS: Color = Color(0.05, 0.06, 0.08)
const COL_HELMET: Color = Color(0.82, 0.83, 0.8)


class Design:
	extends RefCounted
	var intKind: int = 0
	var resRecipe: VehicleRecipe
	var mmsAll: MultiMesh
	var intShown: int = 0
	## Its width with fans and blades, its height and its length, metres.
	var vc3Size: Vector3 = Vector3.ZERO
	## Where a courier's trail begins, or zero.
	var vc3Engine: Vector3 = Vector3.ZERO


var nodAir: AirTraffic
var matCar: ShaderMaterial
var arrDesigns: Array[Design] = []
## Designs still to be made: [kind, number].
var arrTodo: Array[Vector2i] = []
var mmsTrail: MultiMesh
var intTrails: int = 0
var arrBodies: Array[AnimatableBody3D] = []
var arrBodyOf: Array[AirCraft] = []
var bolShifted: bool = false

var _fltPick: float = 0.0


func setup(nodAirIn: AirTraffic, matCarIn: ShaderMaterial) -> void:
	nodAir = nodAirIn
	matCar = matCarIn
	mmsTrail = _add_copies("Trails", _trail())
	for intKind: int in range(nodAir.resSettings.arrKinds.size()):
		var resKind: AirKind = nodAir.resSettings.arrKinds[intKind]
		for intI: int in range(resKind.intDesignsLight if GameSettings.is_light() else resKind.intDesigns):
			arrTodo.append(Vector2i(intKind, intI))
	# One of each kind first, so none has to wait for another's last design.
	arrTodo.sort_custom(func(vc2iA: Vector2i, vc2iB: Vector2i) -> bool: return vc2iA.y * 100 + vc2iA.x < vc2iB.y * 100 + vc2iB.x)
	for intI: int in range(INT_BODIES):
		var nodBody: AnimatableBody3D = AnimatableBody3D.new()
		nodBody.name = "Solid%d" % intI
		nodBody.collision_layer = TrafficDraw.INT_LAYER
		nodBody.collision_mask = 0
		nodBody.sync_to_physics = false
		var nodShape: CollisionShape3D = CollisionShape3D.new()
		nodShape.name = "Shape"
		nodShape.shape = BoxShape3D.new()
		nodShape.disabled = true
		nodBody.add_child(nodShape)
		add_child(nodBody)
		arrBodies.append(nodBody)
		arrBodyOf.append(null)
	nodAir.nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: bolShifted = true)


## Makes the next design: one a frame, each takes some milliseconds. False once all are there. On the main thread, as your own models in it are.
func make_next() -> bool:
	if arrTodo.is_empty():
		return false
	var vc2iNext: Vector2i = arrTodo.pop_front()
	var resKind: AirKind = nodAir.resSettings.arrKinds[vc2iNext.x]
	var objNew: Design = Design.new()
	objNew.intKind = vc2iNext.x
	objNew.resRecipe = FlyerMaker.make(resKind.intRole, nodAir.intSeed * 100 + vc2iNext.y)
	objNew.vc3Size = VehicleKit.measure(objNew.resRecipe)
	var arrAll: Array[ArrayMesh] = [VehicleKit.mesh(objNew.resRecipe, matCar), _lamps(objNew.resRecipe)]
	var dicMounts: Dictionary[String, Transform3D] = VehicleKit.mounts(objNew.resRecipe.strBody)
	if dicMounts.has("Rider"):
		arrAll.append(_rider(dicMounts, objNew.resRecipe.fltLift))
	var mshCraft: ArrayMesh = VehicleKit.joined(arrAll)
	if dicMounts.has("Main") and resKind.intRoute == AirKind.Route.STRAIGHT:
		objNew.vc3Engine = Vector3(0.0, dicMounts["Main"].origin.y + objNew.resRecipe.fltLift, objNew.vc3Size.z * 0.5 - 0.1)
	objNew.mmsAll = _add_copies(objNew.resRecipe.strName.to_pascal_case(), mshCraft)
	arrDesigns.append(objNew)
	return true


func _add_copies(strName: String, mshOf: Mesh) -> MultiMesh:
	var mmsOut: MultiMesh = TrafficDraw.make_copies(mshOf, INT_MOST)
	mmsOut.visible_instance_count = 0
	mmsOut.custom_aabb = AABB(Vector3(-4000.0, -400.0, -4000.0), Vector3(8000.0, 3000.0, 8000.0))
	var nodCopies: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodCopies.name = strName
	nodCopies.multimesh = mmsOut
	nodCopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodCopies)
	return mmsOut


## The designs there are of a kind, by their numbers in arrDesigns.
func designs_of(intKind: int) -> Array[int]:
	var arrOut: Array[int] = []
	for intI: int in range(arrDesigns.size()):
		if arrDesigns[intI].intKind == intKind:
			arrOut.append(intI)
	return arrOut


## Lamps for the night, on the hull: a steady one on each side, red on the left and green on the right as on aircraft, and one on its back and
## one under it that flash (show_craft).
func _lamps(resRecipe: VehicleRecipe) -> ArrayMesh:
	var aabbHull: AABB = VehicleKit.part(VehicleKit.STR_BODY + resRecipe.strBody, null).get_aabb()
	var vc3Mid: Vector3 = aabbHull.get_center() + Vector3(0.0, resRecipe.fltLift, 0.0)
	var fltSize: float = clampf(aabbHull.size.z * 0.035, 0.12, 0.42)
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1)
	for fltSide: float in [-1.0, 1.0]:
		KitParts.box(objTool, vc3Mid + Vector3(fltSide * aabbHull.size.x * 0.5, 0.0, 0.0), Vector3(fltSize, fltSize, fltSize * 1.6),
			COL_LEFT if fltSide < 0.0 else COL_RIGHT, TrafficModels.Part.UNDERGLOW)
		KitParts.box(objTool, vc3Mid + Vector3(0.0, fltSide * aabbHull.size.y * 0.5, aabbHull.size.z * 0.12), Vector3(fltSize * 1.3, fltSize, fltSize * 1.3),
			TrafficModels.COL_TAIL, TrafficModels.Part.TAIL)
	objTool.generate_normals()
	var mshOut: ArrayMesh = objTool.commit()
	mshOut.surface_set_material(0, matCar)
	return mshOut


## A courier sits low on the bike in a helmet, as PlayerModels' rider does. In the car's material, so it is part of the craft.
func _rider(dicMounts: Dictionary[String, Transform3D], fltLift: float) -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1)
	var vc3Seat: Vector3 = dicMounts["Rider"].origin
	var vc3Hand: Vector3 = dicMounts["Hands_R"].origin if dicMounts.has("Hands_R") else vc3Seat + Vector3(0.28, 0.15, -0.65)
	var fltFeet: float = dicMounts["Feet"].origin.y if dicMounts.has("Feet") else vc3Seat.y - 0.55
	var vc3Neck: Vector3 = vc3Seat + Vector3(0.0, 0.46, -0.36)
	KitParts.bar(objTool, vc3Seat, vc3Neck, 0.3, COL_JACKET)
	KitParts.box(objTool, vc3Neck + Vector3(0.0, 0.16, -0.08), Vector3(0.24, 0.27, 0.3), COL_HELMET)
	KitParts.box(objTool, vc3Neck + Vector3(0.0, 0.17, -0.235), Vector3(0.2, 0.1, 0.02), COL_TROUSERS)
	for fltSide: float in [-1.0, 1.0]:
		KitParts.bar(objTool, vc3Neck + Vector3(fltSide * 0.2, -0.06, 0.0), vc3Hand * Vector3(fltSide, 1.0, 1.0), 0.1, COL_JACKET)
		var vc3Knee: Vector3 = vc3Seat + Vector3(fltSide * 0.2, -0.1, -0.42)
		KitParts.bar(objTool, vc3Seat + Vector3(fltSide * 0.1, 0.0, 0.0), vc3Knee, 0.15, COL_TROUSERS)
		KitParts.bar(objTool, vc3Knee, Vector3(fltSide * 0.2, fltFeet, vc3Seat.z - 0.15), 0.12, COL_TROUSERS)
	objTool.generate_normals()
	var mshOut: ArrayMesh = VehicleKit.moved(objTool.commit(), Transform3D(Basis.IDENTITY, Vector3(0.0, fltLift, 0.0)))
	mshOut.surface_set_material(0, matCar)
	return mshOut


## A streak of light, 1 m long behind the origin and thinner towards its end; an instance stretches it.
func _trail() -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1)
	for intI: int in range(4):
		var vc3A: Vector3 = Basis(Vector3.BACK, TAU * float(intI) / 4.0) * Vector3(0.15, 0.0, 0.0)
		var vc3B: Vector3 = Basis(Vector3.BACK, TAU * float(intI + 1) / 4.0) * Vector3(0.15, 0.0, 0.0)
		KitBodies.flat(objTool, [vc3A, vc3B, Vector3(0.0, 0.0, 1.0)], vc3A + vc3B, COL_TRAIL, TrafficModels.Part.UNDERGLOW)
	objTool.generate_normals()
	var mshOut: ArrayMesh = objTool.commit()
	mshOut.surface_set_material(0, matCar)
	return mshOut


# ---------------------------------------------------------------- each frame

## Where a craft is in the scene now.
func scene_place(objCraft: AirCraft) -> Transform3D:
	var trnOut: Transform3D = objCraft.trnAt
	trnOut.origin += Vector3(nodAir.nodOrigin.scene_x(objCraft.fltBaseX), 0.0, nodAir.nodOrigin.scene_z(objCraft.fltBaseZ))
	return trnOut


## Draws a craft this frame. fltTrail: how much of a trail it has, 0 to 1.
func show_craft(objCraft: AirCraft, fltTrail: float) -> void:
	var objDesign: Design = arrDesigns[objCraft.intDesign]
	if objDesign.intShown >= INT_MOST:
		return
	var trnAt: Transform3D = scene_place(objCraft)
	# Its red lamps flash, as an aircraft's do.
	var fltLamps: float = 1.0 if fmod(nodAir.fltClock + objCraft.fltBeat, 1.15) < 0.14 else 0.0
	objDesign.mmsAll.set_instance_transform(objDesign.intShown, trnAt)
	objDesign.mmsAll.set_instance_custom_data(objDesign.intShown, Color(0.0, fltLamps, objCraft.fltShown, -objCraft.fltBlades))
	objDesign.intShown += 1
	if fltTrail > 0.02 and objDesign.vc3Engine != Vector3.ZERO and intTrails < INT_MOST:
		var fltThick: float = 0.6 + 0.4 * fltTrail
		var fltFlicker: float = 0.94 + 0.06 * sin((nodAir.fltClock + objCraft.fltBeat) * 47.0)
		mmsTrail.set_instance_transform(intTrails, trnAt * Transform3D(Basis.from_scale(Vector3(fltThick, fltThick, FLT_TRAIL * fltTrail * fltFlicker)), objDesign.vc3Engine))
		mmsTrail.set_instance_custom_data(intTrails, Color(0.0, 0.0, objCraft.fltShown, 0.0))
		intTrails += 1


## After the last craft of a frame.
func finish(fltDelta: float) -> void:
	for objDesign: Design in arrDesigns:
		if objDesign.mmsAll.visible_instance_count != objDesign.intShown:
			objDesign.mmsAll.visible_instance_count = objDesign.intShown
		objDesign.intShown = 0
	mmsTrail.visible_instance_count = intTrails
	intTrails = 0
	_fltPick -= fltDelta
	if _fltPick <= 0.0:
		_fltPick = 0.25
		_pick()


## Chooses which are solid: the nearest to you.
func _pick() -> void:
	var arrNear: Array[AirCraft] = []
	if nodAir.nodPlayer.bolPlaying:
		var vc3You: Vector3 = nodAir.nodPlayer.body().global_position
		for objCraft: AirCraft in nodAir.arrCraft:
			if not objCraft.bolLeaving and scene_place(objCraft).origin.distance_to(vc3You) < FLT_SOLID:
				arrNear.append(objCraft)
		if arrNear.size() > INT_BODIES:
			arrNear.sort_custom(func(objA: AirCraft, objB: AirCraft) -> bool:
				return scene_place(objA).origin.distance_squared_to(vc3You) < scene_place(objB).origin.distance_squared_to(vc3You))
			arrNear.resize(INT_BODIES)
	for intI: int in range(INT_BODIES):
		if arrBodyOf[intI] != null and not arrNear.has(arrBodyOf[intI]):
			arrBodyOf[intI] = null
			_shape(intI).disabled = true
	for objCraft: AirCraft in arrNear:
		if arrBodyOf.has(objCraft):
			continue
		var intFree: int = arrBodyOf.find(null)
		if intFree < 0:
			break
		arrBodyOf[intFree] = objCraft
		_shape(intFree).disabled = true # Until it has been put in its place.
		arrBodies[intFree].set_meta("of", 0)
		var vc3Size: Vector3 = arrDesigns[objCraft.intDesign].vc3Size
		# Fans and blades stick out of the box a little.
		(_shape(intFree).shape as BoxShape3D).size = Vector3(vc3Size.x * 0.8, vc3Size.y * 0.85, vc3Size.z * 0.9)
		_shape(intFree).position = Vector3(0.0, vc3Size.y * 0.45, 0.0)


func _shape(intBody: int) -> CollisionShape3D:
	return arrBodies[intBody].get_child(0) as CollisionShape3D


func _physics_process(_fltDelta: float) -> void:
	for intI: int in range(arrBodies.size()):
		var objCraft: AirCraft = arrBodyOf[intI]
		if objCraft == null:
			continue
		if objCraft.bolGone or objCraft.bolLeaving:
			arrBodyOf[intI] = null
			_shape(intI).disabled = true
			continue
		arrBodies[intI].transform = scene_place(objCraft)
		# A body moved across the map in one step would hit like a train: not solid for that one.
		_shape(intI).disabled = bolShifted or arrBodies[intI].get_meta("of", 0) != objCraft.get_instance_id()
		arrBodies[intI].set_meta("of", objCraft.get_instance_id())
	bolShifted = false

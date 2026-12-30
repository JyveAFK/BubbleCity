class_name EditorView
extends Node3D
## The 3D side of the vehicle editor (VehicleEditor): shows the vehicle piece by piece, picks a part under the mouse, moves it by hand or
## along one of its three labelled arrows, and turns the camera round it. It changes only the chosen fitting's offset.
##
## Mouse: left on a part picks it and drags it, on an arrow moves it that way only; left elsewhere or right turns the view,
## middle slides it, the wheel comes closer.

signal picked(intWhich: int)
## While a part is dragged, and once when it is let go.
signal dragged
signal dropped

## What can be chosen, besides the number of a fitting.
const INT_BODY: int = -1
const INT_WHEELS: int = -2
const INT_NOTHING: int = -3
const VC3_AXES: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
const STR_AXES: Array[String] = ["right", "up", "back"]
const COL_MARK: Color = Color(1.0, 0.95, 0.4)
const COL_ARROW: Color = Color(1.0, 1.0, 1.0)
## The arrows are this share of the camera's distance long, and this near the mouse counts as on one, pixels.
const FLT_ARROW: float = 0.13
const FLT_ON_ARROW: float = 11.0
const FLT_TURN: float = 0.007
const FLT_CLOSEST: float = 0.6
const FLT_FURTHEST: float = 260.0
## The floor is this wide, or this many times as long as what is on it, metres.
const FLT_FLOOR: float = 60.0
const FLT_FLOOR_ROUND: float = 3.0

## One mesh on show: which part it is, and for one that can be moved, which way its mount faces.
class Piece:
	var intWhich: int = INT_BODY
	var nodMesh: MultiMeshInstance3D
	var basMount: Basis = Basis.IDENTITY
	var objSolid: TriangleMesh = null # Made when the mouse first needs it.

var resShown: VehicleRecipe = null
var intChosen: int = INT_NOTHING
## Moves go in steps of this, metres.
var fltStep: float = 0.01
var arrPieces: Array[Piece] = []
## The piece the arrows are on: the side that was clicked.
var objHeld: Piece = null
var matCar: ShaderMaterial
var matMark: StandardMaterial3D
var matArrow: StandardMaterial3D

var nodCamera: Camera3D
var nodStand: Node3D
var nodFloor: MeshInstance3D
var nodSun: DirectionalLight3D
var nodBox: MeshInstance3D
var nodName: Label3D
var nodArrows: Node3D

var fltYaw: float = 0.7
var fltPitch: float = -0.35
var fltAway: float = 7.0
var vc3Middle: Vector3 = Vector3(0.0, 0.7, 0.0)

var bolTurning: bool = false
var bolSliding: bool = false
var bolDragging: bool = false
var bolMoved: bool = false
## Dragging along this one of VC3_AXES, or -1: across the plane that faces the camera most.
var intAxis: int = -1
var vc3DragFrom: Vector3 = Vector3.ZERO
var vc3PlaneOut: Vector3 = Vector3.UP
var vc3OffsetFrom: Vector3 = Vector3.ZERO
var vc3HeldFrom: Vector3 = Vector3.ZERO


func _ready() -> void:
	matCar = TrafficDraw.make_car_material()
	matMark = _flat(COL_MARK)
	matArrow = _flat(COL_ARROW)
	_make_room()
	nodStand = Node3D.new()
	nodStand.name = "Stand"
	add_child(nodStand)
	nodBox = MeshInstance3D.new()
	nodBox.mesh = ImmediateMesh.new()
	nodBox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodBox)
	nodName = _tag("", 40)
	nodName.modulate = COL_MARK
	add_child(nodName)
	nodArrows = Node3D.new()
	add_child(nodArrows)
	for intI: int in range(VC3_AXES.size()):
		var mshArm: BoxMesh = BoxMesh.new()
		mshArm.size = Vector3(0.02, 0.02, 0.02) + VC3_AXES[intI].abs() * 0.98
		mshArm.material = matArrow
		var nodArm: MeshInstance3D = MeshInstance3D.new()
		nodArm.mesh = mshArm
		nodArm.position = VC3_AXES[intI] * 0.5
		nodArm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodArrows.add_child(nodArm)
		var mshTip: CylinderMesh = CylinderMesh.new()
		mshTip.top_radius = 0.0
		mshTip.bottom_radius = 0.06
		mshTip.height = 0.16
		mshTip.material = matArrow
		var nodTip: MeshInstance3D = MeshInstance3D.new()
		nodTip.mesh = mshTip
		nodTip.quaternion = Quaternion(Vector3.UP, VC3_AXES[intI])
		nodTip.position = VC3_AXES[intI]
		nodTip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodArrows.add_child(nodTip)
		var nodWord: Label3D = _tag(STR_AXES[intI], 32)
		nodWord.position = VC3_AXES[intI] * 1.25
		nodArrows.add_child(nodWord)
	_mark()


static func _flat(colIn: Color) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = StandardMaterial3D.new()
	matOut.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matOut.albedo_color = colIn
	matOut.no_depth_test = true
	matOut.render_priority = 10
	return matOut


## A word that keeps its size on the screen and is never hidden.
static func _tag(strText: String, intSize: int) -> Label3D:
	var nodTag: Label3D = Label3D.new()
	nodTag.text = strText
	nodTag.font_size = intSize
	nodTag.outline_size = 12
	nodTag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nodTag.no_depth_test = true
	nodTag.fixed_size = true
	nodTag.pixel_size = 0.0007
	nodTag.render_priority = 12
	nodTag.outline_render_priority = 11
	return nodTag


func _make_room() -> void:
	var resLook: Environment = Environment.new()
	resLook.background_mode = Environment.BG_COLOR
	resLook.background_color = Color(0.2, 0.22, 0.27)
	resLook.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	resLook.ambient_light_color = Color(0.8, 0.85, 0.95)
	resLook.ambient_light_energy = 0.7
	resLook.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var nodLook: WorldEnvironment = WorldEnvironment.new()
	nodLook.environment = resLook
	add_child(nodLook)
	nodSun = DirectionalLight3D.new()
	nodSun.rotation = Vector3(-0.9, 0.7, 0.0)
	nodSun.light_energy = 1.3
	nodSun.shadow_enabled = true
	add_child(nodSun)
	nodFloor = MeshInstance3D.new()
	var mshFloor: PlaneMesh = PlaneMesh.new()
	mshFloor.size = Vector2(FLT_FLOOR, FLT_FLOOR)
	var matFloor: ShaderMaterial = ShaderMaterial.new()
	matFloor.shader = load("res://game/player/test/test_grid.gdshader") as Shader
	matFloor.set_shader_parameter("base_colour", Color(0.25, 0.27, 0.31))
	matFloor.set_shader_parameter("line_colour", Color(0.36, 0.38, 0.43))
	mshFloor.material = matFloor
	nodFloor.mesh = mshFloor
	add_child(nodFloor)
	nodCamera = Camera3D.new()
	nodCamera.fov = 45.0
	add_child(nodCamera)
	nodCamera.make_current()
	_aim()


# ---------------------------------------------------------------- what is on show

## Shows a vehicle as it is now. Its parts are made afresh: for a move, place() is enough.
func show_recipe(resRecipe: VehicleRecipe) -> void:
	resShown = resRecipe
	for nodOld: Node in nodStand.get_children():
		nodOld.free()
	arrPieces.clear()
	objHeld = null
	var dicSeen: Dictionary[int, int] = {}
	for arrPiece: Array in VehicleKit.pieces(resRecipe, matCar):
		var objPiece: Piece = _add(arrPiece[0], arrPiece[1], arrPiece[2])
		if objPiece.intWhich >= 0:
			var intNth: int = dicSeen.get(objPiece.intWhich, 0)
			dicSeen[objPiece.intWhich] = intNth + 1
			objPiece.basMount = _mount_of(resRecipe.arrFittings[objPiece.intWhich], intNth)
	for arrWheel: Array in VehicleKit.wheels(resRecipe, matCar):
		_add(INT_WHEELS, arrWheel[2], Transform3D(Basis.IDENTITY, arrWheel[1]))
	# The floor is where the ground (or the water) is under it.
	var fltUnder: float = 0.0
	var resHandling: VehicleHandling = resRecipe.handling()
	if resRecipe.intDrive == VehicleRecipe.Drive.HOVERBIKE:
		fltUnder = -float(resHandling.get("fltHoverHeight")) if "fltHoverHeight" in resHandling else -1.1
	nodFloor.position.y = fltUnder
	(nodFloor.mesh as PlaneMesh).size = Vector2.ONE * maxf(FLT_FLOOR, _bounds().size.length() * FLT_FLOOR_ROUND)
	choose(intChosen)


func _add(intWhich: int, mshOf: ArrayMesh, trnAt: Transform3D) -> Piece:
	var objPiece: Piece = Piece.new()
	objPiece.intWhich = intWhich
	objPiece.nodMesh = MultiMeshInstance3D.new()
	objPiece.nodMesh.multimesh = TrafficDraw.make_copies(mshOf, 1)
	objPiece.nodMesh.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	# White, no lamps flashing but a flying craft's beacons, all of it there, and its stripes.
	var fltLamps: float = 8.0 if resShown.intDrive == VehicleRecipe.Drive.FLYING else 0.0
	objPiece.nodMesh.multimesh.set_instance_custom_data(0, Color(float(TrafficModels.ARR_PAINT.size() + TrafficModels.ARR_LOUD.size()), fltLamps, 1.0, float(maxi(resShown.intStripes, 0))))
	objPiece.nodMesh.transform = trnAt
	nodStand.add_child(objPiece.nodMesh)
	arrPieces.append(objPiece)
	return objPiece


## Which way the nth part of a fitting faces before it is turned: sideways offsets go the other way on the left.
func _mount_of(resFitting: KitFitting, intNth: int) -> Basis:
	var arrSpots: Array[Transform3D] = VehicleKit.spots(VehicleKit.mounts(resShown.strBody), resFitting.strMount)
	var basAt: Basis = arrSpots[mini(intNth, arrSpots.size() - 1)].basis
	basAt = Basis(basAt.x.normalized(), basAt.y.normalized(), basAt.z.normalized())
	return basAt if intNth < arrSpots.size() else VehicleKit.TRN_MIRROR.basis * basAt


## Puts the chosen fitting's parts where it says now.
func place() -> void:
	if intChosen < 0 or intChosen >= resShown.arrFittings.size():
		return
	var resFitting: KitFitting = resShown.arrFittings[intChosen]
	var arrPlaces: Array[Transform3D] = VehicleKit.places(resFitting, VehicleKit.spots(VehicleKit.mounts(resShown.strBody), resFitting.strMount))
	var intNth: int = 0
	for objPiece: Piece in arrPieces:
		if objPiece.intWhich == intChosen and intNth < arrPlaces.size():
			objPiece.nodMesh.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, resShown.fltLift, 0.0)) * arrPlaces[intNth]
			intNth += 1
	_mark()


## Marks a part as the one being worked on.
func choose(intWhich: int) -> void:
	intChosen = intWhich
	if objHeld == null or objHeld.intWhich != intWhich:
		objHeld = null
		for objPiece: Piece in arrPieces:
			if objPiece.intWhich == intWhich:
				objHeld = objPiece
				break
	_mark()


## A box round every piece of it, its name over it, and the arrows if it can be moved.
func _mark() -> void:
	var mshBox: ImmediateMesh = nodBox.mesh as ImmediateMesh
	mshBox.clear_surfaces()
	nodName.visible = objHeld != null
	nodArrows.visible = objHeld != null and intChosen >= 0
	if objHeld == null:
		return
	mshBox.surface_begin(Mesh.PRIMITIVE_LINES, matMark)
	for objPiece: Piece in arrPieces:
		if objPiece.intWhich != intChosen:
			continue
		var aabbOf: AABB = objPiece.nodMesh.multimesh.mesh.get_aabb().grow(0.01)
		for intA: int in range(8):
			for intBit: int in [1, 2, 4]:
				if intA & intBit == 0:
					mshBox.surface_add_vertex(objPiece.nodMesh.transform * aabbOf.get_endpoint(intA))
					mshBox.surface_add_vertex(objPiece.nodMesh.transform * aabbOf.get_endpoint(intA | intBit))
	mshBox.surface_end()
	var aabbHeld: AABB = objHeld.nodMesh.transform * objHeld.nodMesh.multimesh.mesh.get_aabb()
	nodArrows.position = objHeld.nodMesh.position
	nodName.position = Vector3(aabbHeld.get_center().x, aabbHeld.end.y + 0.12, aabbHeld.get_center().z)
	nodName.text = "Body" if intChosen == INT_BODY else "Wheels" if intChosen == INT_WHEELS else KitLibrary.title_of(resShown.arrFittings[intChosen].strPart)


# ---------------------------------------------------------------- the camera

## Looks at all of it, from one side: yaw and pitch in degrees.
func look_from(fltYawDeg: float, fltPitchDeg: float) -> void:
	fltYaw = deg_to_rad(fltYawDeg)
	fltPitch = deg_to_rad(fltPitchDeg)
	var aabbAll: AABB = _bounds()
	vc3Middle = aabbAll.get_center()
	fltAway = clampf(aabbAll.size.length() * 1.5, 2.5, FLT_FURTHEST)
	_aim()


## What everything on show takes up.
func _bounds() -> AABB:
	var aabbAll: AABB = AABB()
	for intI: int in range(arrPieces.size()):
		var aabbOne: AABB = arrPieces[intI].nodMesh.transform * arrPieces[intI].nodMesh.multimesh.mesh.get_aabb()
		aabbAll = aabbOne if intI == 0 else aabbAll.merge(aabbOne)
	return aabbAll


func _aim() -> void:
	var basView: Basis = Basis.from_euler(Vector3(fltPitch, fltYaw, 0.0))
	nodCamera.transform = Transform3D(basView, vc3Middle + basView.z * fltAway)
	nodSun.directional_shadow_max_distance = maxf(100.0, fltAway * 2.0)


func _process(_fltDelta: float) -> void:
	# Always as big on the screen.
	nodArrows.scale = Vector3.ONE * maxf(nodCamera.position.distance_to(nodArrows.position) * FLT_ARROW, 0.01)


# ---------------------------------------------------------------- the mouse

func _unhandled_input(evInput: InputEvent) -> void:
	var evButton: InputEventMouseButton = evInput as InputEventMouseButton
	var evMove: InputEventMouseMotion = evInput as InputEventMouseMotion
	if evButton != null:
		match evButton.button_index:
			MOUSE_BUTTON_LEFT:
				if evButton.pressed:
					_press(evButton.position)
				else:
					release()
			MOUSE_BUTTON_RIGHT:
				bolTurning = evButton.pressed
			MOUSE_BUTTON_MIDDLE:
				bolSliding = evButton.pressed
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if evButton.pressed:
					fltAway = clampf(fltAway * (0.9 if evButton.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), FLT_CLOSEST, FLT_FURTHEST)
					_aim()
	elif evMove != null:
		if bolDragging:
			_drag(evMove.position)
		elif bolTurning:
			fltYaw -= evMove.relative.x * FLT_TURN
			fltPitch = clampf(fltPitch - evMove.relative.y * FLT_TURN, -PI * 0.5, PI * 0.5)
			_aim()
		elif bolSliding:
			vc3Middle += nodCamera.basis * Vector3(-evMove.relative.x, evMove.relative.y, 0.0) * fltAway * 0.001
			_aim()


func _press(vc2At: Vector2) -> void:
	bolMoved = false
	intAxis = _arrow_at(vc2At)
	if intAxis >= 0:
		_start_drag(vc2At, nodArrows.position)
		return
	var arrHit: Array = _hit(vc2At)
	if arrHit.is_empty():
		bolTurning = true
		return
	objHeld = arrHit[0]
	choose(objHeld.intWhich)
	picked.emit(intChosen)
	if intChosen >= 0:
		_start_drag(vc2At, arrHit[1])


## Lets go of a part or the view, wherever the mouse is.
func release() -> void:
	bolTurning = false
	if bolDragging:
		bolDragging = false
		if bolMoved:
			dropped.emit()


## Which arrow is under the mouse, or -1.
func _arrow_at(vc2At: Vector2) -> int:
	if not nodArrows.visible:
		return -1
	var vc2Foot: Vector2 = nodCamera.unproject_position(nodArrows.position)
	var intBest: int = -1
	var fltBest: float = FLT_ON_ARROW
	for intI: int in range(VC3_AXES.size()):
		var vc2Tip: Vector2 = nodCamera.unproject_position(nodArrows.position + VC3_AXES[intI] * nodArrows.scale.x * 1.1)
		# Not the foot of it, where all three meet, nor one that points at you.
		if vc2Tip.distance_to(vc2Foot) < FLT_ON_ARROW * 2.0:
			continue
		var vc2Near: Vector2 = Geometry2D.get_closest_point_to_segment(vc2At, vc2Foot.lerp(vc2Tip, 0.25), vc2Tip)
		if vc2Near.distance_to(vc2At) < fltBest:
			fltBest = vc2Near.distance_to(vc2At)
			intBest = intI
	return intBest


## The nearest piece under the mouse and where: [Piece, spot], or nothing.
func _hit(vc2At: Vector2) -> Array:
	var vc3From: Vector3 = nodCamera.project_ray_origin(vc2At)
	var vc3Way: Vector3 = nodCamera.project_ray_normal(vc2At)
	var arrOut: Array = []
	var fltBest: float = INF
	for objPiece: Piece in arrPieces:
		if objPiece.objSolid == null:
			objPiece.objSolid = objPiece.nodMesh.multimesh.mesh.generate_triangle_mesh()
		if objPiece.objSolid == null:
			continue
		var trnBack: Transform3D = objPiece.nodMesh.transform.affine_inverse()
		var dicHit: Dictionary = objPiece.objSolid.intersect_ray(trnBack * vc3From, (trnBack.basis * vc3Way).normalized())
		if dicHit.is_empty():
			continue
		var vc3At: Vector3 = objPiece.nodMesh.transform * (dicHit["position"] as Vector3)
		if vc3From.distance_to(vc3At) < fltBest:
			fltBest = vc3From.distance_to(vc3At)
			arrOut = [objPiece, vc3At]
	return arrOut


func _start_drag(vc2At: Vector2, vc3At: Vector3) -> void:
	bolDragging = true
	vc3HeldFrom = vc3At
	vc3OffsetFrom = resShown.arrFittings[intChosen].vc3Offset
	# Seen from the side it moves back and up, from above right and back, from the front right and up.
	var vc3Way: Vector3 = nodCamera.basis.z.abs()
	vc3PlaneOut = VC3_AXES[vc3Way.max_axis_index()]
	vc3DragFrom = _spot_under(vc2At)


## Where the mouse is on the arrow's line or the plane being dragged across.
func _spot_under(vc2At: Vector2) -> Vector3:
	var vc3From: Vector3 = nodCamera.project_ray_origin(vc2At)
	var vc3Way: Vector3 = nodCamera.project_ray_normal(vc2At)
	if intAxis >= 0:
		var vc3Reach: Vector3 = vc3Way * (FLT_FURTHEST * 4.0)
		return Geometry3D.get_closest_points_between_segments(vc3HeldFrom - VC3_AXES[intAxis] * 200.0, vc3HeldFrom + VC3_AXES[intAxis] * 200.0, vc3From, vc3From + vc3Reach)[0]
	var varSpot: Variant = Plane(vc3PlaneOut, vc3HeldFrom).intersects_ray(vc3From, vc3Way)
	return varSpot if varSpot != null else vc3DragFrom


func _drag(vc2At: Vector2) -> void:
	var resFitting: KitFitting = resShown.arrFittings[intChosen]
	var vc3By: Vector3 = (_spot_under(vc2At) - vc3DragFrom).snappedf(fltStep)
	var vc3New: Vector3 = vc3OffsetFrom + objHeld.basMount.inverse() * vc3By
	if vc3New.is_equal_approx(resFitting.vc3Offset):
		return
	bolMoved = true
	resFitting.vc3Offset = vc3New.snappedf(0.001)
	place()
	dragged.emit()

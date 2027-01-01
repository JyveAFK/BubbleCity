class_name LandMarks
extends Node3D
## The names and rims of the pits, mounds, canyons and mesas over the bare land in the terrain editor: a dashed line along each rim, whole
## and bold for the one picked.

const COL_MARK: Color = Color(0.97, 0.97, 1.0)
const FLT_PIECE: float = 24.0
const FLT_LIFT: float = 4.0

var nodLand: LandPreview
var objOrigin: CityOrigin
var arrForms: Array[CityLandform] = []
var intPicked: int = -1
var nodRims: MeshInstance3D = MeshInstance3D.new()
var arrNames: Array[Label3D] = []


func setup(nodLandIn: LandPreview, objOriginIn: CityOrigin) -> void:
	nodLand = nodLandIn
	objOrigin = objOriginIn
	var matRim: StandardMaterial3D = StandardMaterial3D.new()
	matRim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matRim.albedo_color = COL_MARK
	matRim.no_depth_test = true
	matRim.cull_mode = BaseMaterial3D.CULL_DISABLED
	nodRims.material_override = matRim
	nodRims.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodRims)


## After every change of them, and of the land under them.
func show_forms(arrNow: Array[CityLandform], intNow: int) -> void:
	arrForms = arrNow
	intPicked = intNow
	while arrNames.size() < arrForms.size():
		var nodName: Label3D = Label3D.new()
		nodName.outline_size = 14
		nodName.fixed_size = true
		nodName.pixel_size = 0.0008
		nodName.no_depth_test = true
		nodName.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(nodName)
		arrNames.append(nodName)
	while arrNames.size() > arrForms.size():
		(arrNames.pop_back() as Label3D).queue_free()
	var pckVerts: PackedVector3Array = PackedVector3Array()
	for intI: int in arrForms.size():
		arrNames[intI].text = ("> %s <" if intI == intPicked else "%s") % ShapesPanel.name_of(arrForms, intI)
		arrNames[intI].font_size = 44 if intI == intPicked else 32
		_rim(pckVerts, arrForms[intI], intI == intPicked)
	var mshRims: ArrayMesh = ArrayMesh.new()
	if not pckVerts.is_empty():
		var arrArrays: Array = []
		arrArrays.resize(Mesh.ARRAY_MAX)
		arrArrays[Mesh.ARRAY_VERTEX] = pckVerts
		mshRims.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrArrays)
	nodRims.mesh = mshRims
	_process(0.0)


func _process(_fltDelta: float) -> void:
	if objOrigin == null:
		return
	nodRims.position = Vector3(objOrigin.scene_x(0.0), 0.0, objOrigin.scene_z(0.0))
	for intI: int in mini(arrNames.size(), arrForms.size()):
		var resForm: CityLandform = arrForms[intI]
		arrNames[intI].position = Vector3(objOrigin.scene_x(resForm.fltX), nodLand.height_at(resForm.fltX, resForm.fltZ) + 25.0, objOrigin.scene_z(resForm.fltZ))


## Its even outline, as a flat line on the land.
func _rim(pckVerts: PackedVector3Array, resForm: CityLandform, bolPicked: bool) -> void:
	var fltRound: float = minf(resForm.fltLong, resForm.fltWide) * 0.5
	var vc2Straight: Vector2 = Vector2(resForm.fltLong, resForm.fltWide) * 0.5 - Vector2(fltRound, fltRound)
	var pckLine: PackedVector2Array = PackedVector2Array()
	for intCorner: int in 4:
		var vc2Mid: Vector2 = vc2Straight * ([Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)] as Array[Vector2])[intCorner]
		for intK: int in 17:
			pckLine.append(vc2Mid + Vector2.from_angle((float(intCorner) + float(intK) / 16.0) * PI * 0.5) * fltRound)
	pckLine.append(pckLine[0])
	var fltHalf: float = 5.0 if bolPicked else 2.5
	var intPiece: int = 0
	for intI: int in pckLine.size() - 1:
		var fltFar: float = pckLine[intI].distance_to(pckLine[intI + 1])
		if fltFar < 0.01:
			continue
		var intPieces: int = maxi(ceili(fltFar / FLT_PIECE), 1)
		for intP: int in intPieces:
			intPiece += 1
			if not bolPicked and intPiece % 2 == 0:
				continue
			var vc2A: Vector2 = pckLine[intI].lerp(pckLine[intI + 1], float(intP) / float(intPieces))
			var vc2B: Vector2 = pckLine[intI].lerp(pckLine[intI + 1], float(intP + 1) / float(intPieces))
			var vc2Side: Vector2 = (vc2B - vc2A).normalized().orthogonal() * fltHalf
			var arrCorners: Array[Vector3] = []
			for vc2C: Vector2 in [vc2A - vc2Side, vc2A + vc2Side, vc2B + vc2Side, vc2B - vc2Side] as Array[Vector2]:
				var vc2W: Vector2 = vc2C.rotated(deg_to_rad(resForm.fltTurn)) + Vector2(resForm.fltX, resForm.fltZ)
				arrCorners.append(Vector3(vc2W.x, nodLand.height_at(vc2W.x, vc2W.y) + FLT_LIFT, vc2W.y))
			for intC: int in [0, 1, 2, 0, 2, 3] as Array[int]:
				pckVerts.append(arrCorners[intC])

class_name ScorchMarks
extends Node3D
## The black patches that wrecked cars burn into the ground (burn(), by GameJuice). Each is a sheet laid over what is really there,
## road, kerb and pavement, felt out with rays once; it darkens while the car burns. A few are made at the start and used in
## turn, so the oldest goes when they are all in use.

## Squares along each side of the sheet.
const INT_SQUARES: int = 14
const FLT_OVER: float = 0.03
## It doesn't reach over anything higher or lower than this, metres.
const FLT_STEP: float = 0.6
## Seconds until it is as dark as it gets.
const FLT_DARKENS: float = 7.0
const FLT_DARK: float = 0.92


class Scorch:
	extends RefCounted
	var nodSheet: MultiMeshInstance3D
	var intTile: MarkTiles.Tile = MarkTiles.Tile.SCORCH_A
	var fltDark: float = FLT_DARK


var resSettings: JuiceSettings
var nodPlayer: CityPlayer
var arrScorches: Array[Scorch] = []
var intNext: int = 0
## Still to be laid: rays only work in a physics step, and the wreck's own body is gone by the next one.
var arrWaiting: Array[Vector3] = []


## fltShare: how many there can be (fewer on the web and phones).
func setup(resNewSettings: JuiceSettings, fltShare: float, nodPlayerIn: CityPlayer) -> void:
	resSettings = resNewSettings
	nodPlayer = nodPlayerIn
	for intI: int in range(ceili(float(resSettings.intScorches) * fltShare)):
		var objNew: Scorch = Scorch.new()
		objNew.nodSheet = MultiMeshInstance3D.new()
		objNew.nodSheet.name = "Scorch%d" % (intI + 1)
		objNew.nodSheet.multimesh = MarkTiles.copies(MarkTiles.flat_mesh(), 1)
		objNew.nodSheet.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
		objNew.nodSheet.material_override = MarkTiles.mark_material()
		objNew.nodSheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		objNew.nodSheet.visible = false
		add_child(objNew.nodSheet)
		arrScorches.append(objNew)


## vc3At: in the scene, a little over the ground.
func burn(vc3At: Vector3) -> void:
	if not arrScorches.is_empty():
		arrWaiting.append(vc3At)


func shift(vc3Offset: Vector3) -> void:
	for intI: int in range(arrWaiting.size()):
		arrWaiting[intI] -= vc3Offset
	for objOne: Scorch in arrScorches:
		objOne.nodSheet.position -= vc3Offset


func _process(fltDelta: float) -> void:
	for objOne: Scorch in arrScorches:
		if objOne.fltDark < FLT_DARK:
			objOne.fltDark = minf(objOne.fltDark + fltDelta * FLT_DARK / FLT_DARKENS, FLT_DARK)
			objOne.nodSheet.multimesh.set_instance_color(0, MarkTiles.colour(objOne.intTile, objOne.fltDark))


func _physics_process(_fltDelta: float) -> void:
	if not arrWaiting.is_empty():
		_lay(arrWaiting.pop_front())


func _lay(vc3At: Vector3) -> void:
	var dicMiddle: Dictionary = _feel(vc3At, 1.0)
	if dicMiddle.is_empty():
		return
	var objOne: Scorch = arrScorches[intNext]
	intNext = (intNext + 1) % arrScorches.size()
	var vc3Mid: Vector3 = dicMiddle["position"]
	objOne.intTile = MarkTiles.Tile.SCORCH_A if randf() < 0.5 else MarkTiles.Tile.SCORCH_B
	objOne.fltDark = 0.0
	objOne.nodSheet.multimesh.mesh = _sheet(vc3Mid, resSettings.fltScorchWide)
	objOne.nodSheet.multimesh.set_instance_color(0, MarkTiles.colour(objOne.intTile, 0.0))
	objOne.nodSheet.position = vc3Mid
	objOne.nodSheet.visible = true


## The ground under a spot, looked for from and to fltFar over and under it.
func _feel(vc3At: Vector3, fltFar: float) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(vc3At + Vector3.UP * fltFar, vc3At + Vector3.DOWN * fltFar, 1, nodPlayer._own_rids()))


func _sheet(vc3Mid: Vector3, fltWide: float) -> ArrayMesh:
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckUvs: PackedVector2Array = PackedVector2Array()
	var pckFound: PackedByteArray = PackedByteArray()
	# A turn of its own, so that two don't look alike.
	var fltTurn: float = randf() * TAU
	for intY: int in range(INT_SQUARES + 1):
		for intX: int in range(INT_SQUARES + 1):
			var vc2Uv: Vector2 = Vector2(float(intX), float(intY)) / float(INT_SQUARES)
			var vc2Out: Vector2 = ((vc2Uv - Vector2.ONE * 0.5) * fltWide).rotated(fltTurn)
			var dicHit: Dictionary = _feel(vc3Mid + Vector3(vc2Out.x, 0.0, vc2Out.y), FLT_STEP)
			pckFound.append(0 if dicHit.is_empty() else 1)
			pckVerts.append(Vector3(vc2Out.x, 0.0 if dicHit.is_empty() else (dicHit["position"] as Vector3).y - vc3Mid.y + FLT_OVER, vc2Out.y))
			pckUvs.append(vc2Uv)
	var pckIndices: PackedInt32Array = PackedInt32Array()
	for intY: int in range(INT_SQUARES):
		for intX: int in range(INT_SQUARES):
			var intA: int = intY * (INT_SQUARES + 1) + intX
			var arrCorners: Array[int] = [intA, intA + 1, intA + INT_SQUARES + 2, intA + INT_SQUARES + 1]
			# Nothing hangs in the air past an edge or a wall.
			if arrCorners.all(func(intCorner: int) -> bool: return pckFound[intCorner] == 1):
				pckIndices.append_array(PackedInt32Array([arrCorners[0], arrCorners[1], arrCorners[2], arrCorners[0], arrCorners[2], arrCorners[3]]))
	if pckIndices.is_empty():
		return MarkTiles.flat_mesh()
	return MarkTiles.surface(pckVerts, pckUvs, Vector3.UP, pckIndices)

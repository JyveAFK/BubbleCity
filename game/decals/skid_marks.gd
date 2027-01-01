class_name SkidMarks
extends Node3D
## The black marks your back wheels leave when they slide or brake hard (CarController.bolSkidding): cars, vans, motorbikes and the
## bicycle. They are short pieces end to end in one MultiMesh, all made at the start; once they are all used the
## oldest go, fading first. They stay where they are however far you go.

## The oldest pieces fade over this many.
const INT_FADE: int = 48
## A step over this between two pieces starts a new mark, metres.
const FLT_JUMP: float = 2.5
## Over the road and its painted lines, metres.
const FLT_OVER: float = 0.05
## A tyre's width, as a share of how far its wheel is from the middle, and what one in the middle has, metres.
const FLT_TYRE: float = 0.26
const FLT_ONE_TYRE: float = 0.09
const FLT_LAP: float = 1.04

var resSettings: JuiceSettings
var nodPlayer: CityPlayer
var nodCopies: MultiMeshInstance3D
## Where each piece is, and how dark.
var arrPieces: Array[Transform3D] = []
var pckDark: PackedFloat32Array = PackedFloat32Array()
var intNext: int = 0
## Where each back wheel's mark has got to (INF: it isn't making one).
var arrLast: Array[Vector3] = [Vector3.INF, Vector3.INF]


## fltShare: how many of the pieces there are (fewer on the web and phones).
func setup(resNewSettings: JuiceSettings, fltShare: float, nodPlayerIn: CityPlayer) -> void:
	resSettings = resNewSettings
	nodPlayer = nodPlayerIn
	var intCount: int = roundi(float(resSettings.intSkidPieces) * fltShare)
	nodCopies = MultiMeshInstance3D.new()
	nodCopies.name = "Pieces"
	nodCopies.multimesh = MarkTiles.copies(MarkTiles.flat_mesh(), intCount)
	nodCopies.material_override = MarkTiles.mark_material()
	nodCopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Or it would be worked out again for every piece.
	nodCopies.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	nodCopies.visible = false
	add_child(nodCopies)
	arrPieces.resize(intCount)
	arrPieces.fill(Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
	pckDark.resize(intCount)
	for intI: int in range(intCount):
		_show(intI, 0.0)
	set_physics_process(intCount > 0)


func _show(intI: int, fltDark: float) -> void:
	pckDark[intI] = fltDark
	nodCopies.multimesh.set_instance_transform(intI, arrPieces[intI])
	nodCopies.multimesh.set_instance_color(intI, MarkTiles.colour(MarkTiles.Tile.TYRE, fltDark))


func _physics_process(_fltDelta: float) -> void:
	var nodCar: CarController = nodPlayer.body() as CarController if nodPlayer.bolPlaying and nodPlayer.nodWalker != null else null
	if nodCar == null or not nodCar.bolSkidding or nodPlayer.bolWaiting or nodPlayer.bolRiding:
		lift()
		return
	var arrWheels: Array = RideTrail.back_wheels(nodPlayer.intMode)
	var trnCar: Transform3D = nodCar.global_transform.orthonormalized()
	for intI: int in range(mini(arrWheels.size(), arrLast.size())):
		var vc3Wheel: Vector3 = arrWheels[intI]
		_roll(intI, trnCar, Vector3(vc3Wheel.x, 0.0, vc3Wheel.z), maxf(absf(vc3Wheel.x) * FLT_TYRE, FLT_ONE_TYRE))


## The marks end here.
func lift() -> void:
	arrLast.fill(Vector3.INF)


## Goes on with one wheel's mark, if it has come far enough.
func _roll(intWheel: int, trnCar: Transform3D, vc3Wheel: Vector3, fltWide: float) -> void:
	var vc3Over: Vector3 = trnCar * vc3Wheel
	if arrLast[intWheel] != Vector3.INF and vc3Over.distance_squared_to(arrLast[intWheel]) < resSettings.fltSkidPiece * resSettings.fltSkidPiece:
		return
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3Over + trnCar.basis.y * 0.7, vc3Over - trnCar.basis.y * 0.6, 1, nodPlayer._own_rids())
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
	if dicHit.is_empty():
		arrLast[intWheel] = Vector3.INF
		return
	var vc3At: Vector3 = dicHit["position"]
	var vc3From: Vector3 = arrLast[intWheel]
	arrLast[intWheel] = vc3At
	if vc3From != Vector3.INF and vc3From.distance_to(vc3At) < FLT_JUMP:
		add_piece(vc3From, vc3At, dicHit["normal"], fltWide, resSettings.fltSkidDark)


## One piece from one spot on the ground to the next.
func add_piece(vc3From: Vector3, vc3To: Vector3, vc3Up: Vector3, fltWide: float, fltDark: float) -> void:
	var vc3Along: Vector3 = vc3To - vc3From
	var vc3Side: Vector3 = vc3Up.cross(vc3Along)
	if vc3Side.length_squared() < 0.0001:
		return
	vc3Side = vc3Side.normalized()
	# Square to the way it goes, so a mark over a slope or a kerb lies on it.
	arrPieces[intNext] = Transform3D(Basis(vc3Side * fltWide, vc3Along.cross(vc3Side).normalized(), vc3Along * FLT_LAP), (vc3From + vc3To) * 0.5 + vc3Up * FLT_OVER)
	nodCopies.visible = true
	_show(intNext, fltDark)
	intNext = (intNext + 1) % arrPieces.size()
	for intI: int in range(mini(INT_FADE, arrPieces.size() - 1)):
		var intOld: int = (intNext + intI) % arrPieces.size()
		var fltMost: float = resSettings.fltSkidDark * float(intI) / float(INT_FADE)
		if pckDark[intOld] > fltMost:
			_show(intOld, fltMost)


func shift(vc3Offset: Vector3) -> void:
	for intI: int in range(arrLast.size()):
		if arrLast[intI] != Vector3.INF:
			arrLast[intI] -= vc3Offset
	if not nodCopies.visible:
		return
	for intI: int in range(arrPieces.size()):
		arrPieces[intI].origin -= vc3Offset
		nodCopies.multimesh.set_instance_transform(intI, arrPieces[intI])

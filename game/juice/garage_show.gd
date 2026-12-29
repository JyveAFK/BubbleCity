class_name GarageShow
extends Node3D
## A garage at work on your vehicle, to look at: glowing drops of fuel fly from the pump into the tank
## until it is full, and repairs send little spanners and sparks whirling round the vehicle, faster and
## faster, with a flash when it is done. GarageService does the real work; this only watches its job.

const INT_DROPS: int = 22
const INT_SPANNERS: int = 12
## Seconds a drop takes from the pump to the tank, and how high its way arches, metres.
const FLT_DROP_SECONDS: float = 1.1
const FLT_ARCH: float = 1.1
const COL_FUEL: Color = Color(1.0, 0.72, 0.15)
const COL_SPANNER: Color = Color(0.86, 0.9, 1.0)
## By CityPlayer.Mode, in the vehicle's own frame, metres: where the tank's cap is (on the side the pump is
## on), how far out the spanners go round, and how high up. The rest are in PlayerVehicles.
const ARR_TANK: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3(0.22, 0.25, 0.0), Vector3(0.92, 0.72, 1.3), Vector3(0.3, 0.5, -0.4), Vector3(0.25, 1.05, 0.47),
	Vector3(0.92, 0.72, 1.55), Vector3(0.98, 0.66, 1.0), Vector3(1.04, 1.0, 1.0), Vector3(0.96, 1.25, 1.0)]
const ARR_ROUND: Array[Vector2] = [Vector2.ONE, Vector2(0.95, 1.2), Vector2(1.3, 1.6), Vector2(1.7, 2.7), Vector2(1.3, 1.8), Vector2(1.7, 2.1),
	Vector2(1.7, 2.8), Vector2(1.8, 2.8), Vector2(1.85, 3.2), Vector2(1.8, 3.0)]
const ARR_MIDDLE: Array[float] = [0.9, 0.6, 0.15, 0.85, 0.5, 1.0, 0.8, 0.7, 1.2, 1.4]
## How fast they go round, radians a second, at the start and when it is nearly done.
const FLT_ROUND_SLOW: float = 1.8
const FLT_ROUND_FAST: float = 5.0

var nodPlayer: CityPlayer
var nodGarages: GarageService
var nodBursts: JuiceBursts
var nodDrops: MultiMeshInstance3D
var nodSpanners: MultiMeshInstance3D
## How far each drop is on its way, 0 to 1; below 0 it has not set off, and at 1 it is in.
var pckDrops: PackedFloat32Array = PackedFloat32Array()
var fltTurned: float = 0.0
## How far the spanners have come out, 0 to 1.
var fltOut: float = 0.0
var fltSpark: float = 0.0
## The job as it was a frame ago, on which vehicle, how far it is, and where its fuel comes from.
var intJobWas: int = GarageService.Job.NONE
var intVehicle: int = CityPlayer.Mode.FOOT
var fltProgress: float = 0.0
var vc3Pump: Vector3 = Vector3.ZERO


func setup(fltShare: float, nodPlayerIn: CityPlayer, nodGaragesIn: GarageService, nodBurstsIn: JuiceBursts) -> void:
	nodPlayer = nodPlayerIn
	nodGarages = nodGaragesIn
	nodBursts = nodBurstsIn
	var mshDrop: SphereMesh = SphereMesh.new()
	mshDrop.radius = 0.095
	mshDrop.height = 0.26
	mshDrop.radial_segments = 10
	mshDrop.rings = 5
	var matDrop: StandardMaterial3D = StandardMaterial3D.new()
	matDrop.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matDrop.albedo_color = COL_FUEL * 1.7
	matDrop.albedo_color.a = 1.0
	mshDrop.material = WebLooks.plain(matDrop)
	nodDrops = _many("Drops", mshDrop, maxi(roundi(float(INT_DROPS) * fltShare), 8), COL_FUEL)
	nodSpanners = _many("Spanners", _spanner(), maxi(roundi(float(INT_SPANNERS) * fltShare), 6), COL_SPANNER)
	pckDrops.resize(nodDrops.multimesh.instance_count)
	pckDrops.fill(1.0)


func _many(strName: String, mshOne: Mesh, intCount: int, colAll: Color) -> MultiMeshInstance3D:
	var mmsAll: MultiMesh = MultiMesh.new()
	mmsAll.transform_format = MultiMesh.TRANSFORM_3D
	mmsAll.use_colors = true
	mmsAll.mesh = mshOne
	mmsAll.instance_count = intCount
	for intI: int in range(intCount):
		mmsAll.set_instance_color(intI, colAll)
	# They are placed in the scene's frame.
	mmsAll.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	var nodOut: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodOut.name = strName
	nodOut.multimesh = mmsAll
	nodOut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodOut.visible = false
	add_child(nodOut)
	return nodOut


## An open spanner lying along y, jaws at both ends.
static func _spanner() -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	var arrParts: Array[Array] = [[Vector3.ZERO, Vector3(0.06, 0.3, 0.03), 0.0]]
	for fltEnd: float in [-1.0, 1.0]:
		arrParts.append([Vector3(0.0, fltEnd * 0.165, 0.0), Vector3(0.13, 0.06, 0.035), 0.0])
		for fltSide: float in [-1.0, 1.0]:
			arrParts.append([Vector3(fltSide * 0.055, fltEnd * 0.225, 0.0), Vector3(0.04, 0.09, 0.035), -fltSide * fltEnd * 0.2])
	for arrPart: Array in arrParts:
		var mshPart: BoxMesh = BoxMesh.new()
		mshPart.size = arrPart[1]
		objTool.append_from(mshPart, 0, Transform3D(Basis(Vector3.BACK, arrPart[2]), arrPart[0]))
	var matSteel: StandardMaterial3D = StandardMaterial3D.new()
	matSteel.vertex_color_use_as_albedo = true
	matSteel.roughness = 0.35
	matSteel.metallic = 0.3
	# So they are seen at night outside the bay's light.
	matSteel.emission_enabled = true
	matSteel.emission = Color(0.42, 0.48, 0.6)
	var mshOut: ArrayMesh = objTool.commit()
	mshOut.surface_set_material(0, WebLooks.solid(matSteel))
	return mshOut


func shift(vc3Offset: Vector3) -> void:
	vc3Pump -= vc3Offset


func _process(fltDelta: float) -> void:
	if nodPlayer == null or nodPlayer.nodWalker == null:
		return
	var intJob: int = nodGarages.intJob
	if intJob != GarageService.Job.NONE:
		intVehicle = nodGarages.vehicle()
		fltProgress = nodGarages.progress()
	if intVehicle == CityPlayer.Mode.FOOT:
		return
	var trnBody: Transform3D = nodPlayer._body(intVehicle).get_global_transform_interpolated().orthonormalized()
	if intJob == GarageService.Job.FUEL and nodGarages.objHere != null:
		vc3Pump = nodGarages.pump_near(trnBody.origin)
	if intJob == GarageService.Job.NONE and intJobWas != GarageService.Job.NONE and nodGarages.fltJobLeft <= 0.00001:
		_done(intJobWas, trnBody)
	intJobWas = intJob
	_move_drops(fltDelta, intJob == GarageService.Job.FUEL, trnBody)
	_move_spanners(fltDelta, intJob == GarageService.Job.REPAIR, trnBody)


## How high up its middle is.
func _middle() -> float:
	return PlayerVehicles.middle(intVehicle) if PlayerVehicles.has(intVehicle) else ARR_MIDDLE[intVehicle]


## The fuel cap, on the side of the vehicle that the pump is on.
func _tank(trnBody: Transform3D) -> Vector3:
	var vc3Cap: Vector3 = PlayerVehicles.tank_at(intVehicle) if PlayerVehicles.has(intVehicle) else ARR_TANK[intVehicle]
	if (trnBody.affine_inverse() * vc3Pump).x < 0.0:
		vc3Cap.x = -vc3Cap.x
	return trnBody * vc3Cap


func _move_drops(fltDelta: float, bolFlowing: bool, trnBody: Transform3D) -> void:
	if bolFlowing and not nodDrops.visible:
		# One after another.
		for intI: int in range(pckDrops.size()):
			pckDrops[intI] = -float(intI) / float(pckDrops.size())
		nodDrops.visible = true
	if not nodDrops.visible:
		return
	var vc3Tank: Vector3 = _tank(trnBody)
	var vc3Over: Vector3 = (vc3Pump + vc3Tank) * 0.5
	vc3Over.y = maxf(vc3Pump.y, vc3Tank.y) + FLT_ARCH
	var bolAny: bool = false
	for intI: int in range(pckDrops.size()):
		var fltT: float = pckDrops[intI] + fltDelta / FLT_DROP_SECONDS
		if bolFlowing and fltT >= 1.0:
			fltT -= 1.0
		elif not bolFlowing and pckDrops[intI] <= 0.0:
			fltT = 1.0 # It never sets off.
		pckDrops[intI] = minf(fltT, 1.0)
		var trnDrop: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), vc3Tank)
		if fltT > 0.0 and fltT < 1.0:
			bolAny = true
			var vc3Way: Vector3 = (vc3Over - vc3Pump).lerp(vc3Tank - vc3Over, fltT)
			# Long the way it goes, and gone into the tank at the end.
			var basDrop: Basis = Basis(Quaternion(Vector3.UP, vc3Way.normalized())) if vc3Way.length_squared() > 0.0001 else Basis.IDENTITY
			var fltSize: float = smoothstep(0.0, 0.12, fltT) * (1.0 - smoothstep(0.93, 1.0, fltT)) * (1.0 + 0.35 * sin(float(intI) * 2.4))
			trnDrop = Transform3D(basDrop.scaled(Vector3.ONE * maxf(fltSize, 0.0001)), vc3Pump.lerp(vc3Over, fltT).lerp(vc3Over.lerp(vc3Tank, fltT), fltT))
		nodDrops.multimesh.set_instance_transform(intI, trnDrop)
	nodDrops.visible = bolFlowing or bolAny


func _move_spanners(fltDelta: float, bolWorking: bool, trnBody: Transform3D) -> void:
	fltOut = move_toward(fltOut, 1.0 if bolWorking else 0.0, fltDelta * (1.6 if bolWorking else 4.0))
	nodSpanners.visible = fltOut > 0.0
	if fltOut <= 0.0:
		return
	fltTurned = fmod(fltTurned + fltDelta * lerpf(FLT_ROUND_SLOW, FLT_ROUND_FAST, fltProgress * fltProgress), TAU * 100.0)
	var intCount: int = nodSpanners.multimesh.instance_count
	var vc2Round: Vector2 = PlayerVehicles.round_at(intVehicle) if PlayerVehicles.has(intVehicle) else ARR_ROUND[intVehicle]
	for intI: int in range(intCount):
		nodSpanners.multimesh.set_instance_transform(intI, trnBody * _spanner_at(intI, intCount, vc2Round))
	fltSpark -= fltDelta
	if bolWorking and fltSpark <= 0.0:
		# Welding, somewhere on it.
		fltSpark = randf_range(0.25, 0.55)
		var vc3Side: Vector3 = Vector3(randf_range(-0.45, 0.45) * vc2Round.x, _middle() * randf_range(0.6, 1.2), randf_range(-0.6, 0.6) * vc2Round.y)
		nodBursts.play(JuiceBursts.Kind.SPARKS, trnBody * vc3Side, trnBody.basis * Vector3(signf(vc3Side.x), 0.0, 0.0), 0.3)


## In the vehicle's frame: round it in two rings that go up and down, turning over on the way.
func _spanner_at(intI: int, intCount: int, vc2Round: Vector2) -> Transform3D:
	var fltPhase: float = TAU * float(intI) / float(intCount)
	var fltAngle: float = fltPhase + fltTurned
	var fltUp: float = _middle() + (0.45 if intI % 2 == 0 else -0.2) + 0.3 * sin(fltTurned * 1.3 + fltPhase * 3.0)
	var fltFar: float = lerpf(0.5, 1.0, fltOut)
	var vc3At: Vector3 = Vector3(cos(fltAngle) * vc2Round.x * fltFar, fltUp, sin(fltAngle) * vc2Round.y * fltFar)
	var basTurn: Basis = Basis.from_euler(Vector3(fltTurned * 1.7 + fltPhase, -fltAngle, fltTurned * 2.3 + fltPhase * 2.0))
	return Transform3D(basTurn.scaled(Vector3.ONE * maxf(fltOut, 0.0001) * 1.15), vc3At)


func _done(intJob: int, trnBody: Transform3D) -> void:
	if intJob == GarageService.Job.FUEL:
		nodBursts.play(JuiceBursts.Kind.SPARKS, _tank(trnBody), (vc3Pump - trnBody.origin) * Vector3(1.0, 0.0, 1.0), 0.5)
		return
	var vc3Middle: Vector3 = trnBody * Vector3(0.0, _middle(), 0.0)
	# In front of the vehicle, or it would hide most of it.
	nodBursts.play(JuiceBursts.Kind.FLASH, vc3Middle.move_toward(nodPlayer.nodCamera.global_position, 2.6))
	nodBursts.play(JuiceBursts.Kind.FIREWORK, vc3Middle, Vector3.BACK, 0.7)

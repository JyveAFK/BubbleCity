class_name AirSearch
extends Node3D
## The searchlights of police and private security craft: a beam that sweeps the streets under one that hovers, and the way ahead of one that
## flies, and the patch of light where it falls on a street, a roof or a wall. All of them are drawn that way (searchlight.gdshader);
## the nearest are real lights as well, but on phones and the web. Off by day.

const INT_MOST: int = 24
## Real lights, for the nearest beams up to this far away, metres.
const INT_LIGHTS: int = 2
const FLT_LIT: float = 260.0
## A beam ends here if it falls on nothing, metres.
const FLT_LONGEST: float = 240.0
## Half as wide as it is at its end: this much and this much a metre.
const FLT_END: float = 1.0
const FLT_SPREAD: float = 0.055
## Radians from straight down: hovering, and flying.
const VC2_DOWN: Vector2 = Vector2(0.38, 0.8)
const COL_LIGHT: Color = Color(0.8, 0.91, 1.0)
const FLT_BEAM: float = 0.1
const FLT_PATCH: float = 0.3
const FLT_ENERGY: float = 5.0
## On between these hours, the first in the evening.
const VC2_HOURS: Vector2 = Vector2(18.5, 6.5)

var nodAir: AirTraffic
var matLight: ShaderMaterial
var mmsBeams: MultiMesh
var mmsPatches: MultiMesh
var arrLights: Array[SpotLight3D] = []

var _intShown: int = 0
## Those of this frame: [how far from the camera, where it is and points (-Z), how long, how much of it there is].
var _arrBeams: Array[Array] = []


func setup(nodAirIn: AirTraffic) -> void:
	nodAir = nodAirIn
	matLight = make_material()
	mmsBeams = _add_copies("Beams", beam())
	mmsPatches = _add_copies("Patches", patch())
	for intI: int in range(0 if GameSettings.is_light() or WebLooks.is_on() else INT_LIGHTS):
		var nodLight: SpotLight3D = SpotLight3D.new()
		nodLight.name = "Light%d" % intI
		nodLight.light_color = COL_LIGHT
		nodLight.spot_attenuation = 0.3
		nodLight.spot_angle_attenuation = 0.5
		nodLight.light_specular = 0.3
		nodLight.light_volumetric_fog_energy = 0.0
		nodLight.shadow_enabled = false
		nodLight.visible = false
		add_child(nodLight)
		arrLights.append(nodLight)


static func make_material() -> ShaderMaterial:
	var matOut: ShaderMaterial = ShaderMaterial.new()
	matOut.shader = load("res://game/air/searchlight.gdshader") as Shader
	return matOut


func _add_copies(strName: String, mshOf: Mesh) -> MultiMesh:
	var mmsOut: MultiMesh = TrafficDraw.make_copies(mshOf, INT_MOST)
	mmsOut.visible_instance_count = 0
	mmsOut.custom_aabb = AABB(Vector3(-4000.0, -400.0, -4000.0), Vector3(8000.0, 3000.0, 8000.0))
	var nodCopies: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodCopies.name = strName
	nodCopies.multimesh = mmsOut
	nodCopies.material_override = matLight
	nodCopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodCopies)
	return mmsOut


## A cone of light a metre long down -Z and a metre in radius at its end, of a few skins one in another, and the lamp's bright glass.
static func beam() -> ArrayMesh:
	const INT_ROUND: int = 20
	const INT_LONG: int = 6
	const FLT_LAMP: float = 0.07
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fltSkin: float in [1.0, 0.72, 0.42]:
		for intL: int in range(INT_LONG):
			for intI: int in range(INT_ROUND):
				for vc2iCorner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var fltAlong: float = float(intL + vc2iCorner.y) / float(INT_LONG)
					var fltTurn: float = TAU * float(intI + vc2iCorner.x) / float(INT_ROUND)
					var fltWide: float = lerpf(FLT_LAMP, 1.0, fltAlong) * fltSkin
					var fltBright: float = lerpf(1.0, 0.2, pow(fltAlong, 0.6))
					objTool.set_color(Color(fltBright, fltBright, fltBright))
					objTool.set_uv(Vector2(1.0, 0.0))
					objTool.add_vertex(Vector3(cos(fltTurn) * fltWide, sin(fltTurn) * fltWide, -fltAlong))
	return objTool.commit()


## A round patch of light a metre in radius, facing up, brightest in the middle.
static func patch() -> ArrayMesh:
	const INT_ROUND: int = 24
	const ARR_RINGS: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(0.55, 0.85), Vector2(0.8, 0.5), Vector2(1.0, 0.0)]
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for intR: int in range(ARR_RINGS.size() - 1):
		for intI: int in range(INT_ROUND):
			for vc2iCorner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var vc2Ring: Vector2 = ARR_RINGS[intR + vc2iCorner.y]
				var fltTurn: float = TAU * float(intI + vc2iCorner.x) / float(INT_ROUND)
				objTool.set_color(Color(vc2Ring.y, vc2Ring.y, vc2Ring.y))
				objTool.set_uv(Vector2.ZERO)
				objTool.add_vertex(Vector3(cos(fltTurn), 0.0, sin(fltTurn)) * vc2Ring.x)
	return objTool.commit()


func is_dark() -> bool:
	var fltHour: float = nodAir.nodTraffic.hour()
	return fltHour >= VC2_HOURS.x or fltHour < VC2_HOURS.y


## Where a craft's searchlight is in the scene and points (-Z). Its base is no matter how the craft leans.
func _aim(objCraft: AirCraft) -> Transform3D:
	var trnCraft: Transform3D = nodAir.nodDraw.scene_place(objCraft)
	var fltTime: float = nodAir.fltClock + objCraft.fltBeat * 100.0
	var fltRound: float = lerpf(sin(fltTime * 0.4) * 0.55, sin(fltTime * 0.21) * 2.1 + sin(fltTime * 0.47) * 0.5, objCraft.fltSway)
	var fltDown: float = lerpf(VC2_DOWN.y + sin(fltTime * 0.33) * 0.12, VC2_DOWN.x + sin(fltTime * 0.31) * 0.3, objCraft.fltSway)
	return Transform3D(Basis(Vector3.UP, trnCraft.basis.get_euler().y + fltRound) * Basis(Vector3.RIGHT, fltDown - PI * 0.5),
		trnCraft * nodAir.nodDraw.arrDesigns[objCraft.intDesign].vc3Lamp)


func _physics_process(_fltDelta: float) -> void:
	if nodAir == null or not is_dark():
		return
	for objCraft: AirCraft in nodAir.arrCraft:
		if nodAir.nodDraw.arrDesigns[objCraft.intDesign].vc3Lamp != Vector3.ZERO:
			_find_end(objCraft)


## How far a beam gets.
func _find_end(objCraft: AirCraft) -> void:
	var trnLamp: Transform3D = _aim(objCraft)
	var vc3Way: Vector3 = -trnLamp.basis.z
	var objAsk: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(trnLamp.origin, trnLamp.origin + vc3Way * FLT_LONGEST, 1)
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(objAsk)
	if not dicHit.is_empty():
		objCraft.fltBeam = trnLamp.origin.distance_to(dicHit["position"])
		objCraft.vc3Falls = dicHit["normal"]
		if objCraft.vc3Falls.dot(vc3Way) > 0.0:
			objCraft.vc3Falls = -objCraft.vc3Falls
		return
	# Further away than the city is solid, the map of how high things stand will do.
	objCraft.fltBeam = 0.0
	objCraft.vc3Falls = Vector3.UP
	if nodAir.objMap == null:
		return
	var vc2From: Vector2 = nodAir.objMap.spot(nodAir.nodOrigin.world_x(trnLamp.origin.x), nodAir.nodOrigin.world_z(trnLamp.origin.z))
	var fltAt: float = 0.0
	while fltAt < FLT_LONGEST:
		fltAt += 4.0
		var fltTop: float = nodAir.objMap.top(vc2From + Vector2(vc3Way.x, vc3Way.z) * fltAt)
		if fltTop < INF and trnLamp.origin.y + vc3Way.y * fltAt <= fltTop:
			objCraft.fltBeam = fltAt
			return


## Draws a craft's beam this frame, if it has one.
func show_craft(objCraft: AirCraft) -> void:
	if nodAir.nodDraw.arrDesigns[objCraft.intDesign].vc3Lamp == Vector3.ZERO or objCraft.fltBeam <= 0.0 or _intShown >= INT_MOST or not is_dark():
		return
	var trnLamp: Transform3D = _aim(objCraft)
	var fltWide: float = FLT_END + objCraft.fltBeam * FLT_SPREAD
	mmsBeams.set_instance_transform(_intShown, trnLamp * Transform3D(Basis.from_scale(Vector3(fltWide, fltWide, objCraft.fltBeam)), Vector3.ZERO))
	mmsBeams.set_instance_custom_data(_intShown, Color(COL_LIGHT, FLT_BEAM * objCraft.fltShown))
	# The patch is longer the flatter the beam comes in.
	var vc3Way: Vector3 = -trnLamp.basis.z
	var vc3Side: Vector3 = objCraft.vc3Falls.cross(vc3Way)
	vc3Side = vc3Side.normalized() if vc3Side.length() > 0.01 else objCraft.vc3Falls.cross(trnLamp.basis.x).normalized()
	var fltLong: float = minf(1.0 / maxf(absf(vc3Way.dot(objCraft.vc3Falls)), 0.3), 2.2)
	mmsPatches.set_instance_transform(_intShown, Transform3D(Basis(vc3Side * fltWide, objCraft.vc3Falls, vc3Side.cross(objCraft.vc3Falls) * fltWide * fltLong),
		trnLamp.origin + vc3Way * objCraft.fltBeam + objCraft.vc3Falls * 0.12))
	mmsPatches.set_instance_custom_data(_intShown, Color(COL_LIGHT, FLT_PATCH * objCraft.fltShown))
	_intShown += 1
	_arrBeams.append([trnLamp.origin.distance_to(nodAir.nodCamera.global_position), trnLamp, objCraft.fltBeam, objCraft.fltShown])


## After the last craft of a frame.
func finish() -> void:
	mmsBeams.visible_instance_count = _intShown
	mmsPatches.visible_instance_count = _intShown
	_intShown = 0
	_arrBeams.sort_custom(func(arrA: Array, arrB: Array) -> bool: return arrA[0] < arrB[0])
	for intI: int in range(arrLights.size()):
		var nodLight: SpotLight3D = arrLights[intI]
		nodLight.visible = intI < _arrBeams.size() and float(_arrBeams[intI][0]) < FLT_LIT
		if nodLight.visible:
			var fltLong: float = _arrBeams[intI][2]
			nodLight.transform = _arrBeams[intI][1]
			nodLight.spot_range = fltLong + 25.0
			nodLight.spot_angle = rad_to_deg(atan(FLT_END / maxf(fltLong, 1.0) + FLT_SPREAD))
			nodLight.light_energy = FLT_ENERGY * float(_arrBeams[intI][3]) * (1.0 - smoothstep(FLT_LIT * 0.7, FLT_LIT, float(_arrBeams[intI][0])))
	_arrBeams.clear()

class_name AirSearch
extends Node3D
## The searchlights of police and private security craft: a beam that sweeps the streets under one that hovers, and the way ahead of one that
## flies (searchlight.gdshader), and whatever is in the beam brightly lit: streets, roofs, walls and cars (searchlight_lit.gdshader, from the depth
## picture, so it bends round corners). The nearest are real lights as well, but on phones and the web: with CityOptions.bolSearchShadows they
## throw shadows and do most of the lighting there, as what the shader lights has none. Off by day.

const INT_MOST: int = 24
## Real lights, for the nearest beams up to this far away, metres.
const INT_LIGHTS: int = 2
const FLT_LIT: float = 260.0
## A beam ends here if it falls on nothing, metres.
const FLT_LONGEST: float = 240.0
## Half as wide as it is at its end: this much and this much a metre.
const FLT_END: float = 1.0
const FLT_SPREAD: float = 0.055
## How wide the lamp is, as a part of the beam's end.
const FLT_LAMP: float = 0.07
## Radians from straight down: hovering, and flying.
const VC2_DOWN: Vector2 = Vector2(0.38, 0.8)
const COL_LIGHT: Color = Color(0.8, 0.91, 1.0)
const FLT_BEAM: float = 0.1
## How much what is in a beam is lit up.
const FLT_LIT_UP: float = 1.0
## Things are lit up to this much past where the middle of the beam ends, and this much more for each metre it is wide there (half), as
## the ground slopes away under it. From this part of that on it fades.
const FLT_PAST: float = 4.0
const FLT_PAST_WIDE: float = 2.5
const FLT_PAST_FADE: float = 0.6
## Beams, and what they light, are not drawn from further away than this, metres: gone_at in both shaders.
const FLT_GONE: float = 1300.0
## How quickly a beam grows and shrinks to where it falls when it crosses an edge, the share of the way left in a second.
const FLT_LONGER: float = 10.0
const FLT_SHORTER: float = 18.0
const FLT_ENERGY: float = 5.0
const FLT_FALL_OFF: float = 0.3
## How brightly a light that throws shadows lights what its beam falls on, however far away that is, and how much the shader still does there: some,
## so that dark things light up as they do without shadows, but not so much that it fills the shadows in.
const FLT_BRIGHT_ALONE: float = 5.0
const FLT_FILL: float = 0.35
## A light hands over to the shader over this much, metres, as another beam gets nearer than its own.
const FLT_HAND_OVER: float = 30.0
## On between these hours, the first in the evening.
const VC2_HOURS: Vector2 = Vector2(18.5, 6.5)

var nodAir: AirTraffic
var matLight: ShaderMaterial
var mmsBeams: MultiMesh
var mmsLit: MultiMesh
var arrCopies: Array[MultiMeshInstance3D] = []
var arrLights: Array[SpotLight3D] = []

var _intShown: int = 0
## Those of this frame: [how far from the camera, where it is and points (-Z), how long, how much of it there is, its number in mmsLit, its custom data there].
var _arrBeams: Array[Array] = []


func setup(nodAirIn: AirTraffic) -> void:
	nodAir = nodAirIn
	matLight = make_material()
	var matLit: ShaderMaterial = ShaderMaterial.new()
	matLit.shader = load("res://bubble_city/air/searchlight_lit.gdshader") as Shader
	mmsBeams = _add_copies("Beams", beam(), matLight)
	mmsLit = _add_copies("Lit", hull(), matLit)
	for intI: int in range(INT_LIGHTS if has_lights() else 0):
		var nodLight: SpotLight3D = SpotLight3D.new()
		nodLight.name = "Light%d" % intI
		nodLight.light_color = COL_LIGHT
		nodLight.spot_attenuation = FLT_FALL_OFF
		nodLight.spot_angle_attenuation = 0.5
		nodLight.light_specular = 0.3
		nodLight.light_volumetric_fog_energy = 0.0
		nodLight.shadow_enabled = false
		# In so narrow a cone the usual ones leave a gap between a thing and its shadow.
		nodLight.shadow_bias = 0.01
		nodLight.shadow_normal_bias = 0.5
		nodLight.visible = false
		add_child(nodLight)
		arrLights.append(nodLight)


## Whether the nearest are real lights here.
static func has_lights() -> bool:
	return not ViewOptions.is_light() and not WebLooks.is_on()


static func make_material() -> ShaderMaterial:
	var matOut: ShaderMaterial = ShaderMaterial.new()
	matOut.shader = load("res://bubble_city/air/searchlight.gdshader") as Shader
	return matOut


func _add_copies(strName: String, mshOf: Mesh, matOf: ShaderMaterial) -> MultiMesh:
	var mmsOut: MultiMesh = CarLook.make_copies(mshOf, INT_MOST)
	mmsOut.visible_instance_count = 0
	mmsOut.custom_aabb = AABB(Vector3(-4000.0, -400.0, -4000.0), Vector3(8000.0, 3000.0, 8000.0))
	var nodCopies: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodCopies.name = strName
	nodCopies.multimesh = mmsOut
	nodCopies.material_override = matOf
	nodCopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodCopies.visible = false
	add_child(nodCopies)
	arrCopies.append(nodCopies)
	return mmsOut


## A cone of light a metre long down -Z and a metre in radius at its end, of a few skins one in another, and the lamp's bright glass.
static func beam() -> ArrayMesh:
	const INT_ROUND: int = 20
	const INT_LONG: int = 6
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


## A closed hull round a beam, as long and as wide as beam(): searchlight_lit.gdshader looks at what is seen through it.
static func hull() -> ArrayMesh:
	const INT_ROUND: int = 16
	# Its flat sides stay outside the round beam.
	var fltOut: float = 1.0 / cos(PI / float(INT_ROUND))
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for intI: int in range(INT_ROUND):
		var fltA: float = TAU * float(intI) / float(INT_ROUND)
		var fltB: float = TAU * float(intI + 1) / float(INT_ROUND)
		var vc3A: Vector3 = Vector3(cos(fltA), sin(fltA), 0.0) * fltOut
		var vc3B: Vector3 = Vector3(cos(fltB), sin(fltB), 0.0) * fltOut
		var vc3EndA: Vector3 = vc3A + Vector3.FORWARD
		var vc3EndB: Vector3 = vc3B + Vector3.FORWARD
		for vc3Corner: Vector3 in [vc3A, vc3EndA, vc3EndB, vc3A, vc3EndB, vc3B, Vector3.ZERO, vc3A, vc3B, Vector3.FORWARD, vc3EndB, vc3EndA]:
			objTool.add_vertex(vc3Corner)
	return objTool.commit()


## A round patch of light a metre in radius, facing up, brightest in the middle, for an open hatch (AirDraw).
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


func _physics_process(fltDelta: float) -> void:
	if nodAir == null or not is_dark():
		return
	for objCraft: AirCraft in nodAir.arrCraft:
		if nodAir.nodDraw.arrDesigns[objCraft.intDesign].vc3Lamp != Vector3.ZERO:
			var fltEnd: float = _find_end(objCraft)
			if fltEnd <= 0.0 or objCraft.fltBeam <= 0.0:
				objCraft.fltBeam = fltEnd
			else:
				# Over an edge it slides there, and does not jump.
				objCraft.fltBeam = lerpf(fltEnd, objCraft.fltBeam, exp(-fltDelta * (FLT_LONGER if fltEnd > objCraft.fltBeam else FLT_SHORTER)))


## How far a beam gets, metres. 0: it falls on nothing.
func _find_end(objCraft: AirCraft) -> float:
	var trnLamp: Transform3D = _aim(objCraft)
	var vc3Way: Vector3 = -trnLamp.basis.z
	var objAsk: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(trnLamp.origin, trnLamp.origin + vc3Way * FLT_LONGEST, 1)
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(objAsk)
	if not dicHit.is_empty():
		return trnLamp.origin.distance_to(dicHit["position"])
	# Further away than the city is solid, the map of how high things stand will do.
	if nodAir.objMap == null:
		return 0.0
	var vc2From: Vector2 = nodAir.objMap.spot(nodAir.nodOrigin.world_x(trnLamp.origin.x), nodAir.nodOrigin.world_z(trnLamp.origin.z))
	var fltAt: float = 0.0
	while fltAt < FLT_LONGEST:
		fltAt += 4.0
		var fltTop: float = nodAir.objMap.top(vc2From + Vector2(vc3Way.x, vc3Way.z) * fltAt)
		if fltTop < INF and trnLamp.origin.y + vc3Way.y * fltAt <= fltTop:
			return fltAt
	return 0.0


## Draws a craft's beam this frame, if it has one.
func show_craft(objCraft: AirCraft) -> void:
	if nodAir.nodDraw.arrDesigns[objCraft.intDesign].vc3Lamp == Vector3.ZERO or objCraft.fltBeam <= 0.0 or _intShown >= INT_MOST or not is_dark():
		return
	var trnLamp: Transform3D = _aim(objCraft)
	var fltFar: float = trnLamp.origin.distance_to(nodAir.nodCamera.global_position)
	if fltFar > FLT_GONE + FLT_LONGEST:
		return
	var fltWide: float = FLT_END + objCraft.fltBeam * FLT_SPREAD
	mmsBeams.set_instance_transform(_intShown, trnLamp * Transform3D(Basis.from_scale(Vector3(fltWide, fltWide, objCraft.fltBeam)), Vector3.ZERO))
	mmsBeams.set_instance_custom_data(_intShown, Color(COL_LIGHT, FLT_BEAM * objCraft.fltShown))
	# The same cone goes on a little past its end.
	var fltPast: float = FLT_PAST + fltWide * FLT_PAST_WIDE
	var fltLong: float = objCraft.fltBeam + fltPast
	var fltLitWide: float = fltWide * lerpf(FLT_LAMP, 1.0, fltLong / objCraft.fltBeam)
	mmsLit.set_instance_transform(_intShown, trnLamp * Transform3D(Basis.from_scale(Vector3(fltLitWide, fltLitWide, fltLong)), Vector3.ZERO))
	var colLit: Color = Color(FLT_LIT_UP * objCraft.fltShown, 1.0 - fltPast * (1.0 - FLT_PAST_FADE) / fltLong, FLT_LAMP * fltWide / fltLitWide)
	mmsLit.set_instance_custom_data(_intShown, colLit)
	_arrBeams.append([fltFar, trnLamp, objCraft.fltBeam, objCraft.fltShown, _intShown, colLit])
	_intShown += 1


## After the last craft of a frame.
func finish() -> void:
	mmsBeams.visible_instance_count = _intShown
	mmsLit.visible_instance_count = _intShown
	# With none about, the depth picture need not be made.
	for nodCopies: MultiMeshInstance3D in arrCopies:
		nodCopies.visible = _intShown > 0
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
			var fltNear: float = 1.0 - smoothstep(FLT_LIT * 0.7, FLT_LIT, float(_arrBeams[intI][0]))
			if nodLight.shadow_enabled != CityOptions.bolSearchShadows:
				nodLight.shadow_enabled = CityOptions.bolSearchShadows
				# Godot's usual 16 bits are too coarse for a beam this long: a wall it grazes would shadow itself, in bands.
				get_viewport().positional_shadow_atlas_16_bits = not nodLight.shadow_enabled
			if not nodLight.shadow_enabled:
				nodLight.light_energy = FLT_ENERGY * float(_arrBeams[intI][3]) * fltNear
				continue
			# The shader would fill in the shadows, so it does as much less as the light does more.
			if _arrBeams.size() > arrLights.size():
				fltNear *= clampf((float(_arrBeams[arrLights.size()][0]) - float(_arrBeams[intI][0])) / FLT_HAND_OVER, 0.0, 1.0)
			nodLight.spot_range = fltLong * 1.35 + 25.0 # Else the end of a long beam is much darker than what is just before it.
			nodLight.light_energy = FLT_BRIGHT_ALONE / _left_at(fltLong, nodLight.spot_range) * float(_arrBeams[intI][3]) * fltNear
			var colLit: Color = _arrBeams[intI][5]
			colLit.r *= lerpf(1.0, FLT_FILL, fltNear)
			mmsLit.set_instance_custom_data(int(_arrBeams[intI][4]), colLit)
	_arrBeams.clear()


## How much of a light's energy is left this far from it, as Godot reckons it.
static func _left_at(fltFar: float, fltRange: float) -> float:
	return pow(1.0 - pow(fltFar / fltRange, 4.0), 2.0) * pow(maxf(fltFar, 1.0), -FLT_FALL_OFF)

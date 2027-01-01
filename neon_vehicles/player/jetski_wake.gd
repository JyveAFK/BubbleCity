class_name JetskiWake
extends MeshInstance3D
## The wake behind the jetski: a strip of foam where it went and two arms spreading out from it,
## lying on the water and fading in a few seconds. Made again each physics tick from the last
## spots passed. Also makes the spray at the stern.

const SHD_WAKE: Shader = preload("res://neon_vehicles/player/wake.gdshader")
## How long the foam lasts, seconds, and the least distance between spots, metres.
const FLT_LIFE: float = 4.0
const FLT_SPACING: float = 1.0
## Over the water, so the two never fight.
const FLT_OVER: float = 0.05


class Spot:
	extends RefCounted
	var vc3At: Vector3
	var vc3Right: Vector3
	var fltAge: float = 0.0
	## How strong the foam was there, 0 to 1 (0: a gap).
	var fltFoam: float = 0.0
	## Metres travelled, for the foam's pattern.
	var fltAlong: float = 0.0


var arrSpots: Array[Spot] = []
var mshWake: ArrayMesh = ArrayMesh.new()
var fltTravelled: float = 0.0


static func _static_init() -> void:
	WebLooks.add_swaps({"res://neon_vehicles/player/wake.gdshader": [WebLooks.SHD_EFFECTS, "look", 1]})


func _ready() -> void:
	# In the scene's own space, not the jetski's: the foam stays where it was made.
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	mesh = mshWake
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var matWake: ShaderMaterial = ShaderMaterial.new()
	matWake.shader = SHD_WAKE
	material_override = matWake


func clear() -> void:
	arrSpots.clear()
	mshWake.clear_surfaces()


func shift(vc3Offset: Vector3) -> void:
	for objSpot: Spot in arrSpots:
		objSpot.vc3At -= vc3Offset
	_rebuild()


## Each tick: where the stern is now, and how fast it goes (share of top speed).
func track(fltDelta: float, bolOn: bool, vc3Stern: Vector3, vc3Right: Vector3, fltShare: float) -> void:
	if arrSpots.is_empty() and not bolOn:
		return
	for objSpot: Spot in arrSpots:
		objSpot.fltAge += fltDelta
	while not arrSpots.is_empty() and arrSpots[0].fltAge > FLT_LIFE:
		arrSpots.pop_front()
	var fltFoam: float = clampf(fltShare * 1.6, 0.15, 1.0) if bolOn else 0.0
	# The last spot rides along with the stern; once it is far enough on, it stays and a new one does.
	if arrSpots.size() >= 2:
		var objLast: Spot = arrSpots[-1]
		var fltGone: float = arrSpots[-2].vc3At.distance_to(vc3Stern)
		_set_spot(objLast, vc3Stern, vc3Right, fltFoam, arrSpots[-2].fltAlong + fltGone)
		if bolOn and fltGone > maxf(FLT_SPACING, fltShare * 1.8):
			_add_spot(vc3Stern, vc3Right, fltFoam, objLast.fltAlong)
	elif bolOn:
		while arrSpots.size() < 2:
			_add_spot(vc3Stern, vc3Right, fltFoam, fltTravelled)
	_rebuild()


func _set_spot(objSpot: Spot, vc3At: Vector3, vc3Right: Vector3, fltFoam: float, fltAlong: float) -> void:
	if fltFoam <= 0.0: # Stopped, or up on land: what is there just fades.
		return
	objSpot.vc3At = vc3At
	objSpot.vc3Right = vc3Right
	objSpot.fltFoam = fltFoam
	objSpot.fltAlong = fltAlong
	objSpot.fltAge = 0.0
	fltTravelled = fmod(fltAlong, 4096.0)


func _add_spot(vc3At: Vector3, vc3Right: Vector3, fltFoam: float, fltAlong: float) -> void:
	var objSpot: Spot = Spot.new()
	arrSpots.append(objSpot)
	_set_spot(objSpot, vc3At, vc3Right, fltFoam, fltAlong)


func _rebuild() -> void:
	mshWake.clear_surfaces()
	if arrSpots.size() < 2:
		return
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckColors: PackedColorArray = PackedColorArray()
	var pckUvs: PackedVector2Array = PackedVector2Array()
	var pckIndices: PackedInt32Array = PackedInt32Array()
	for intStrip: int in range(3):
		var fltSide: float = float(intStrip - 1)
		var intBase: int = pckVerts.size()
		for intI: int in range(arrSpots.size()):
			var objSpot: Spot = arrSpots[intI]
			var fltLeft: float = clampf(1.0 - objSpot.fltAge / FLT_LIFE, 0.0, 1.0)
			var fltMid: float = fltSide * (0.45 + objSpot.fltAge * 1.5)
			var fltHalf: float = 0.4 + objSpot.fltAge * 0.3 if intStrip == 1 else 0.16 + objSpot.fltAge * 0.14
			var fltFoam: float = objSpot.fltFoam * fltLeft * fltLeft * (0.75 if intStrip == 1 else 0.6)
			var vc3Mid: Vector3 = objSpot.vc3At + Vector3.UP * FLT_OVER
			for fltEdge: float in [-1.0, 1.0]:
				pckVerts.append(vc3Mid + objSpot.vc3Right * (fltMid + fltEdge * fltHalf))
				pckColors.append(Color(1.0, 1.0, 1.0, fltFoam))
				pckUvs.append(Vector2(fltEdge, objSpot.fltAlong))
			if intI > 0:
				var intV: int = intBase + intI * 2
				pckIndices.append_array(PackedInt32Array([intV - 2, intV - 1, intV, intV, intV - 1, intV + 1]))
	var arrMesh: Array = []
	arrMesh.resize(Mesh.ARRAY_MAX)
	arrMesh[Mesh.ARRAY_VERTEX] = pckVerts
	arrMesh[Mesh.ARRAY_COLOR] = pckColors
	arrMesh[Mesh.ARRAY_TEX_UV] = pckUvs
	arrMesh[Mesh.ARRAY_INDEX] = pckIndices
	mshWake.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrMesh)


## The spray thrown up behind the stern.
static func make_spray() -> GPUParticles3D:
	var resProcess: ParticleProcessMaterial = ParticleProcessMaterial.new()
	resProcess.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	resProcess.emission_box_extents = Vector3(0.3, 0.02, 0.1)
	resProcess.direction = Vector3(0.0, 1.0, 0.7)
	resProcess.spread = 28.0
	resProcess.initial_velocity_min = 2.0
	resProcess.initial_velocity_max = 5.0
	resProcess.gravity = Vector3(0.0, -9.8, 0.0)
	resProcess.scale_min = 0.5
	resProcess.scale_max = 1.3
	var resFade: Gradient = Gradient.new()
	resFade.set_color(0, Color(1.0, 1.0, 1.0, 0.45))
	resFade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texFade: GradientTexture1D = GradientTexture1D.new()
	texFade.gradient = resFade
	resProcess.color_ramp = texFade
	var resDot: Gradient = Gradient.new()
	resDot.set_color(0, Color.WHITE)
	resDot.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texDot: GradientTexture2D = GradientTexture2D.new()
	texDot.gradient = resDot
	texDot.width = 32
	texDot.height = 32
	texDot.fill = GradientTexture2D.FILL_RADIAL
	texDot.fill_from = Vector2(0.5, 0.5)
	texDot.fill_to = Vector2(1.0, 0.5)
	var matDot: StandardMaterial3D = StandardMaterial3D.new()
	matDot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matDot.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	matDot.billboard_keep_scale = true
	matDot.vertex_color_use_as_albedo = true
	matDot.albedo_color = Color(0.8, 0.88, 0.95)
	matDot.albedo_texture = texDot
	matDot.roughness = 1.0
	var mshDot: QuadMesh = QuadMesh.new()
	mshDot.size = Vector2(0.28, 0.28)
	mshDot.material = matDot
	var nodOut: GPUParticles3D = GPUParticles3D.new()
	nodOut.name = "Spray"
	nodOut.amount = 90
	nodOut.lifetime = 0.7
	nodOut.emitting = false
	nodOut.process_material = resProcess
	nodOut.draw_pass_1 = mshDot
	nodOut.visibility_aabb = AABB(Vector3(-25.0, -4.0, -25.0), Vector3(50.0, 10.0, 60.0))
	nodOut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return nodOut

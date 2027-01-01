class_name JuiceBursts
extends Node3D
## Particles that go off once, at a spot: play() takes the kind, where, which way they fly and how
## strong, 0 to 1. A few of each kind are made at the start and used in turn, so nothing is made in play and
## CityWarmup finds them all. Also makes the steam and the wheel spray that RideTrail carries along.
##
## They fly in their own node's frame, so the floating origin can move them in mid air.

enum Kind { SPARKS, BITS, SPLASH, CONFETTI, FIREWORK, FLASH }

## How many can be in the air at once, and how many particles each has, by Kind.
const ARR_POOL: Array[int] = [4, 4, 2, 1, 3, 2]
const ARR_AMOUNT: Array[int] = [40, 16, 60, 60, 36, 1]
## Bright confetti, one colour a piece.
const ARR_CONFETTI: Array[Color] = [Color(1.0, 0.25, 0.7), Color(0.25, 0.9, 1.0), Color(1.0, 0.82, 0.2), Color(1.0, 1.0, 1.0), Color(0.55, 1.0, 0.45)]

static var matStreak: StandardMaterial3D = null
static var matPlain: StandardMaterial3D = null
static var matPuff: StandardMaterial3D = null

var arrPools: Array[Array] = []
var pckNext: PackedInt32Array = PackedInt32Array()


## fltShare: how many of the particles there are (fewer on the web and phones).
func setup(fltShare: float) -> void:
	for intKind: int in Kind.values():
		var arrPool: Array[GPUParticles3D] = []
		var nodFirst: GPUParticles3D = _make(intKind)
		nodFirst.amount = maxi(roundi(float(ARR_AMOUNT[intKind]) * fltShare), 1)
		nodFirst.one_shot = true
		nodFirst.emitting = false
		nodFirst.local_coords = true
		nodFirst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodFirst.visibility_aabb = AABB(Vector3(-15.0, -15.0, -15.0), Vector3(30.0, 30.0, 30.0))
		for intI: int in range(ARR_POOL[intKind]):
			# The copies share its materials.
			var nodOne: GPUParticles3D = nodFirst if intI == 0 else nodFirst.duplicate() as GPUParticles3D
			nodOne.name = "%s%d" % [String(Kind.keys()[intKind]).capitalize(), intI + 1]
			add_child(nodOne)
			arrPool.append(nodOne)
		arrPools.append(arrPool)
		pckNext.append(0)


## vc3Out: the way they fly, along the ground. fltStrength: how many of them, 0 to 1.
func play(intKind: int, vc3At: Vector3, vc3Out: Vector3 = Vector3.BACK, fltStrength: float = 1.0) -> void:
	var arrPool: Array = arrPools[intKind]
	var nodOne: GPUParticles3D = arrPool[pckNext[intKind]]
	pckNext[intKind] = (pckNext[intKind] + 1) % arrPool.size()
	nodOne.transform = Transform3D(Basis(Vector3.UP, atan2(vc3Out.x, vc3Out.z)), vc3At)
	nodOne.amount_ratio = clampf(fltStrength, 0.05, 1.0)
	nodOne.restart()
	nodOne.emitting = true


func shift(vc3Offset: Vector3) -> void:
	for arrPool: Array in arrPools:
		for nodOne: GPUParticles3D in arrPool:
			nodOne.position -= vc3Offset


# ---------------------------------------------------------------- the kinds (+z is the way they fly)

static func _make(intKind: int) -> GPUParticles3D:
	match intKind:
		Kind.BITS:
			return _make_bits()
		Kind.SPLASH:
			return _make_splash()
		Kind.CONFETTI:
			return _make_confetti()
		Kind.FIREWORK:
			return _make_sparks(180.0, Vector2(4.0, 10.0), 1.3, 3.0, 0.045)
		Kind.FLASH:
			return _make_flash()
	return _make_sparks(62.0, Vector2(2.0, 11.0), 0.6, 14.0, 0.035)


## Streaks that point the way they fly, white hot to orange to nothing.
static func _make_sparks(fltSpread: float, vc2Speed: Vector2, fltLife: float, fltFall: float, fltThick: float) -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = _flow(Vector3(0.0, 0.45, 1.0), fltSpread, vc2Speed, fltFall)
	matFlow.particle_flag_align_y = true
	matFlow.damping_min = 1.0
	matFlow.damping_max = 4.0
	matFlow.color_ramp = _ramp([Color(1.0, 0.95, 0.75), Color(1.0, 0.6, 0.15), Color(0.6, 0.1, 0.0, 0.0)])
	matFlow.scale_min = 0.5
	matFlow.scale_max = 1.2
	var mshStreak: BoxMesh = BoxMesh.new()
	mshStreak.size = Vector3(fltThick, fltThick * 10.0, fltThick)
	return _particles(matFlow, mshStreak, _streak_look(), fltLife, 0.95)


## Broken bits, tumbling as they fall.
static func _make_bits() -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = _flow(Vector3(0.0, 0.9, 1.0), 55.0, Vector2(1.5, 6.0), 9.8)
	matFlow.angle_max = 360.0
	matFlow.angular_velocity_min = -700.0
	matFlow.angular_velocity_max = 700.0
	matFlow.color_initial_ramp = _ramp([Color(0.16, 0.16, 0.18), Color(0.5, 0.5, 0.54), Color(0.75, 0.75, 0.78)])
	matFlow.scale_min = 0.4
	matFlow.scale_max = 1.5
	return _particles(matFlow, _quad(Vector2(0.1, 0.07)), _plain_look(), 1.1, 0.95)


## Water thrown up.
static func _make_splash() -> GPUParticles3D:
	var nodOut: GPUParticles3D = _water(0.8)
	var matFlow: ParticleProcessMaterial = nodOut.process_material as ParticleProcessMaterial
	matFlow.emission_box_extents = Vector3(0.9, 0.05, 0.4)
	matFlow.direction = Vector3(0.0, 1.0, 0.35)
	matFlow.spread = 38.0
	matFlow.initial_velocity_min = 2.5
	matFlow.initial_velocity_max = 7.5
	matFlow.scale_min = 0.5
	matFlow.scale_max = 1.6
	nodOut.lifetime = 1.1
	nodOut.explosiveness = 0.92
	return nodOut


static func _make_confetti() -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = _flow(Vector3.UP, 50.0, Vector2(4.0, 9.5), 4.5)
	matFlow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	matFlow.emission_sphere_radius = 0.5
	matFlow.damping_min = 2.0
	matFlow.damping_max = 4.5
	matFlow.angle_max = 360.0
	matFlow.angular_velocity_min = -420.0
	matFlow.angular_velocity_max = 420.0
	matFlow.color_initial_ramp = _ramp(ARR_CONFETTI, true)
	matFlow.alpha_curve = CarController._curve_texture([Vector2(0.0, 1.0), Vector2(0.75, 1.0), Vector2(1.0, 0.0)])
	matFlow.scale_min = 0.6
	matFlow.scale_max = 1.3
	return _particles(matFlow, _quad(Vector2(0.16, 0.1)), _plain_look(), 3.2, 0.9)


## One big soft flare that is gone at once.
static func _make_flash() -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = _flow(Vector3.UP, 0.0, Vector2.ZERO, 0.0)
	matFlow.color = Color(0.85, 0.95, 1.0)
	matFlow.scale_curve = CarController._curve_texture([Vector2(0.0, 0.3), Vector2(0.25, 1.0), Vector2(1.0, 0.6)])
	matFlow.color_ramp = _ramp([Color(1.0, 1.0, 1.0, 0.8), Color(1.0, 1.0, 1.0, 0.4), Color(1.0, 1.0, 1.0, 0.0)])
	return _particles(matFlow, _quad(Vector2(4.0, 4.0)), _puff_look(), 0.45, 1.0)


# ---------------------------------------------------------------- the ones that go on (RideTrail)

## The steam off a pizza box. RideTrail sets how much and which way the wind takes it.
static func make_steam(fltShare: float) -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = _flow(Vector3.UP, 9.0, Vector2(0.35, 0.8), 0.0)
	matFlow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	matFlow.emission_box_extents = Vector3(0.14, 0.02, 0.14)
	matFlow.angle_max = 360.0
	matFlow.angular_velocity_min = -40.0
	matFlow.angular_velocity_max = 40.0
	matFlow.scale_curve = CarController._curve_texture([Vector2(0.0, 0.45), Vector2(1.0, 1.7)])
	matFlow.alpha_curve = CarController._curve_texture([Vector2(0.0, 0.0), Vector2(0.2, 1.0), Vector2(1.0, 0.0)])
	matFlow.color = Color(0.9, 0.92, 0.96, 0.2)
	var nodOut: GPUParticles3D = _particles(matFlow, _quad(Vector2(0.42, 0.42)), _puff_look(), 2.0, 0.0)
	nodOut.name = "Steam"
	nodOut.amount = maxi(roundi(56.0 * fltShare), 26)
	nodOut.local_coords = true
	nodOut.emitting = false
	nodOut.visibility_aabb = AABB(Vector3(-16.0, -4.0, -16.0), Vector3(32.0, 12.0, 32.0))
	return nodOut


## The water a wheel throws up behind it. It stays where it was thrown.
static func make_wheel_spray(fltShare: float) -> GPUParticles3D:
	var nodOut: GPUParticles3D = _water(0.32)
	nodOut.name = "WheelSpray"
	nodOut.amount = maxi(roundi(130.0 * fltShare), 40)
	nodOut.lifetime = 0.6
	var matFlow: ParticleProcessMaterial = nodOut.process_material as ParticleProcessMaterial
	matFlow.emission_box_extents = Vector3(0.12, 0.03, 0.15)
	matFlow.direction = Vector3(0.0, 1.0, -0.5)
	matFlow.spread = 24.0
	matFlow.initial_velocity_min = 1.0
	matFlow.initial_velocity_max = 3.6
	matFlow.scale_min = 0.2
	matFlow.scale_max = 0.95
	return nodOut


## The dust a wheel raises on the sand: it hangs behind you and grows as it thins out.
static func make_dust(fltShare: float) -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = _flow(Vector3(0.0, 0.8, 1.0), 26.0, Vector2(0.6, 2.4), -0.35)
	matFlow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	matFlow.emission_box_extents = Vector3(0.18, 0.05, 0.5)
	matFlow.scale_min = 0.9
	matFlow.scale_max = 2.2
	var curGrow: Curve = Curve.new()
	curGrow.add_point(Vector2(0.0, 0.3))
	curGrow.add_point(Vector2(1.0, 1.0))
	var texGrow: CurveTexture = CurveTexture.new()
	texGrow.curve = curGrow
	matFlow.scale_curve = texGrow
	matFlow.color_ramp = _ramp([Color(0.42, 0.34, 0.22, 0.0), Color(0.42, 0.34, 0.22, 0.34), Color(0.4, 0.33, 0.22, 0.18), Color(0.4, 0.33, 0.22, 0.0)])
	var nodOut: GPUParticles3D = _particles(matFlow, _quad(Vector2(1.6, 1.6)), _puff_look(), 1.9, 0.0)
	nodOut.name = "WheelDust"
	nodOut.amount = maxi(roundi(90.0 * fltShare), 24)
	nodOut.emitting = false
	nodOut.visibility_aabb = AABB(Vector3(-20.0, -4.0, -20.0), Vector3(40.0, 14.0, 90.0))
	return nodOut


# ---------------------------------------------------------------- parts

## The jetski's own spray (JetskiWake), but seen at night away from its lights, as strong as fltAlpha.
static func _water(fltAlpha: float) -> GPUParticles3D:
	var nodOut: GPUParticles3D = JetskiWake.make_spray()
	(nodOut.process_material as ParticleProcessMaterial).color = Color(0.72, 0.82, 0.92, fltAlpha)
	(nodOut.draw_pass_1 as PrimitiveMesh).material = _puff_look()
	return nodOut


static func _flow(vc3Way: Vector3, fltSpread: float, vc2Speed: Vector2, fltFall: float) -> ParticleProcessMaterial:
	var matOut: ParticleProcessMaterial = ParticleProcessMaterial.new()
	matOut.direction = vc3Way
	matOut.spread = fltSpread
	matOut.initial_velocity_min = vc2Speed.x
	matOut.initial_velocity_max = vc2Speed.y
	matOut.gravity = Vector3(0.0, -fltFall, 0.0)
	return matOut


## The three looks they all share, so that the web has few shaders to make: glowing streaks, plain bits of colour
## and soft puffs (the last two are one shader). Their colours are in how each kind flies.
static func _streak_look() -> StandardMaterial3D:
	if matStreak == null:
		matStreak = _look(null)
		matStreak.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		matStreak.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		matStreak.albedo_color = Color(2.5, 2.5, 2.5)
		# One that comes right up to the camera would be a glowing bar across the screen.
		matStreak.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		matStreak.distance_fade_min_distance = 1.5
		matStreak.distance_fade_max_distance = 5.0
	return matStreak


static func _plain_look() -> StandardMaterial3D:
	if matPlain == null:
		matPlain = _look(null)
	return matPlain


static func _puff_look() -> StandardMaterial3D:
	if matPuff == null:
		matPuff = _look(CarController._puff_texture())
	return matPuff


static func _look(texLook: Texture2D) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = StandardMaterial3D.new()
	matOut.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matOut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matOut.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	matOut.billboard_keep_scale = true
	matOut.vertex_color_use_as_albedo = true
	matOut.albedo_texture = texLook
	return matOut


static func _quad(vc2Size: Vector2) -> QuadMesh:
	var mshOut: QuadMesh = QuadMesh.new()
	mshOut.size = vc2Size
	return mshOut


static func _particles(matFlow: ParticleProcessMaterial, mshOne: PrimitiveMesh, matLook: Material, fltLife: float, fltAtOnce: float) -> GPUParticles3D:
	mshOne.material = matLook
	var nodOut: GPUParticles3D = GPUParticles3D.new()
	nodOut.process_material = matFlow
	nodOut.draw_pass_1 = mshOne
	nodOut.lifetime = fltLife
	nodOut.explosiveness = fltAtOnce
	nodOut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return nodOut


## Colours evenly along a ramp; bolSteps: with no blending between them.
static func _ramp(arrColors: Array[Color], bolSteps: bool = false) -> GradientTexture1D:
	var resGradient: Gradient = Gradient.new()
	var pckOffsets: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(arrColors.size()):
		pckOffsets.append(float(intI) / float(arrColors.size() if bolSteps else arrColors.size() - 1))
	resGradient.offsets = pckOffsets
	resGradient.colors = PackedColorArray(arrColors)
	if bolSteps:
		resGradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var texOut: GradientTexture1D = GradientTexture1D.new()
	texOut.gradient = resGradient
	return texOut

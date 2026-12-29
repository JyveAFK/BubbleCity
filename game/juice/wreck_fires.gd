class_name WreckFires
extends Node3D
## The flames and the smoke over cars you have just crushed. burn() lights one at a spot; a few are made at the start and used in turn, so
## nothing is made in play and CityWarmup finds their materials.

const INT_FIRES: int = 6
## How long one burns, and how long its smoke goes on after it, seconds.
const FLT_BURNS: float = 16.0
const FLT_SMOKES: float = 6.0
const COL_FLAME: Color = Color(1.0, 0.42, 0.06)


class Fire:
	extends RefCounted
	var nodAt: Node3D
	var nodFlames: Node3D
	var nodSmoke: GPUParticles3D
	## Seconds it has burnt.
	var fltAge: float = INF


var arrFires: Array[Fire] = []
var intNext: int = 0


## fltShare: how much smoke there is (less on the web and phones).
func setup(fltShare: float) -> void:
	var matFlame: StandardMaterial3D = StandardMaterial3D.new()
	matFlame.albedo_color = COL_FLAME
	matFlame.emission_enabled = true
	matFlame.emission = COL_FLAME
	matFlame.emission_energy_multiplier = 2.2
	WebLooks.solid(matFlame)
	var mshPuff: QuadMesh = _puff()
	var matFlow: ParticleProcessMaterial = _flow()
	for intI: int in range(INT_FIRES):
		var objFire: Fire = Fire.new()
		objFire.nodAt = Node3D.new()
		objFire.nodAt.name = "Fire%d" % (intI + 1)
		objFire.nodAt.visible = false
		objFire.nodFlames = Node3D.new()
		objFire.nodAt.add_child(objFire.nodFlames)
		for intK: int in range(5):
			var mshFlame: PrismMesh = PrismMesh.new()
			mshFlame.size = Vector3(0.55, 1.15 - 0.15 * float(intK), 0.14)
			mshFlame.material = matFlame
			var nodFlame: MeshInstance3D = MeshInstance3D.new()
			nodFlame.mesh = mshFlame
			nodFlame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var fltTurn: float = TAU * float(intK) / 5.0
			nodFlame.position = Vector3(cos(fltTurn) * 0.45, mshFlame.size.y * 0.5, sin(fltTurn) * 0.45)
			nodFlame.rotation.y = fltTurn * 1.7
			objFire.nodFlames.add_child(nodFlame)
		objFire.nodSmoke = GPUParticles3D.new()
		objFire.nodSmoke.amount = maxi(roundi(26.0 * fltShare), 4)
		objFire.nodSmoke.lifetime = 3.2
		objFire.nodSmoke.emitting = false
		objFire.nodSmoke.local_coords = true # It moves with the floating origin.
		objFire.nodSmoke.process_material = matFlow
		objFire.nodSmoke.draw_pass_1 = mshPuff
		objFire.nodSmoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		objFire.nodSmoke.position.y = 0.7
		objFire.nodSmoke.visibility_aabb = AABB(Vector3(-6.0, -2.0, -6.0), Vector3(12.0, 16.0, 12.0))
		objFire.nodAt.add_child(objFire.nodSmoke)
		add_child(objFire.nodAt)
		arrFires.append(objFire)


## Lights one at a spot in the scene; the oldest goes out if all of them burn.
func burn(vc3At: Vector3) -> void:
	var objFire: Fire = arrFires[intNext]
	intNext = (intNext + 1) % arrFires.size()
	objFire.fltAge = 0.0
	objFire.nodAt.position = vc3At
	objFire.nodAt.visible = true
	objFire.nodFlames.visible = true
	objFire.nodSmoke.restart()
	objFire.nodSmoke.emitting = true


func shift(vc3Offset: Vector3) -> void:
	for objFire: Fire in arrFires:
		objFire.nodAt.position -= vc3Offset


func _process(fltDelta: float) -> void:
	for objFire: Fire in arrFires:
		if not objFire.nodAt.visible:
			continue
		objFire.fltAge += fltDelta
		if objFire.fltAge > FLT_BURNS + FLT_SMOKES:
			objFire.nodAt.visible = false
			continue
		objFire.nodSmoke.emitting = objFire.fltAge < FLT_BURNS
		# They leap up, flicker, and die down at the end.
		var fltTall: float = minf(objFire.fltAge * 4.0, 1.0) * clampf((FLT_BURNS - objFire.fltAge) / 4.0, 0.0, 1.0)
		objFire.nodFlames.visible = fltTall > 0.01
		for intK: int in range(objFire.nodFlames.get_child_count()):
			var nodFlame: MeshInstance3D = objFire.nodFlames.get_child(intK) as MeshInstance3D
			var fltHigh: float = maxf(fltTall * (0.8 + 0.35 * sin(objFire.fltAge * (9.0 + 2.3 * float(intK)) + float(intK))), 0.01)
			nodFlame.scale.y = fltHigh
			nodFlame.position.y = (nodFlame.mesh as PrismMesh).size.y * 0.5 * fltHigh


static func _puff() -> QuadMesh:
	var matPuff: StandardMaterial3D = StandardMaterial3D.new()
	matPuff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matPuff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matPuff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	matPuff.billboard_keep_scale = true
	matPuff.vertex_color_use_as_albedo = true
	matPuff.albedo_texture = CarController._puff_texture()
	var mshOut: QuadMesh = QuadMesh.new()
	mshOut.size = Vector2(1.3, 1.3)
	mshOut.material = matPuff
	return mshOut


static func _flow() -> ParticleProcessMaterial:
	var matOut: ParticleProcessMaterial = ParticleProcessMaterial.new()
	matOut.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	matOut.emission_sphere_radius = 0.6
	matOut.direction = Vector3.UP
	matOut.spread = 14.0
	matOut.gravity = Vector3(0.35, 0.5, 0.0)
	matOut.initial_velocity_min = 1.4
	matOut.initial_velocity_max = 2.4
	matOut.scale_min = 0.8
	matOut.scale_max = 1.5
	matOut.scale_curve = CarController._curve_texture([Vector2(0.0, 0.4), Vector2(1.0, 2.3)])
	matOut.alpha_curve = CarController._curve_texture([Vector2(0.0, 0.0), Vector2(0.12, 1.0), Vector2(1.0, 0.0)])
	matOut.color = Color(0.2, 0.19, 0.2, 0.55)
	return matOut

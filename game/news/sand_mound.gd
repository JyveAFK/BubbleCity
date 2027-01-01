class_name SandMound
extends Node3D
## Something big under the sand, while the news has it (NewsKind.bolSandThings): now and then a long mound comes up some way off, runs
## past you through the sand in a plume of dust, with a rumble and a tremor as it goes by, and sinks again. It touches nothing and
## keeps its distance: it is only there to be seen. Only out on the desert's sand, and it dives under roads and houses.

enum State { GONE, RUNNING }

## Seconds between two, at least and at most, and until the first.
const VC2_WAIT: Vector2 = Vector2(22.0, 55.0)
const FLT_FIRST: float = 6.0
## How fast it goes, metres a second, and how far, metres.
const FLT_SPEED: float = 21.0
const FLT_FAR: float = 420.0
## It comes up this far off to the side and ahead of you, and goes by this far in front of you, metres.
const FLT_ASIDE: float = 190.0
const VC2_AHEAD: Vector2 = Vector2(34.0, 80.0)
## Never nearer you than this, metres.
const FLT_KEEPS: float = 20.0
## The tremor and the rumble reach this far, metres, and the tremor is at most this strong (ViewFeel.shake).
const FLT_TREMOR: float = 85.0
const FLT_SHAKE: float = 0.5
const FLT_HEARD: float = 260.0
const FLT_LOUD_DB: float = 4.0
## It rises and sinks over this long, seconds.
const FLT_RISES: float = 1.8
## The mound: how long, wide and high, metres.
const VC3_SIZE: Vector3 = Vector3(6.4, 1.7, 19.0)
const COL_MOUND: Color = Color(0.86, 0.72, 0.36)
const SND_RUMBLE: AudioStream = preload("res://bubble_city/sound/beds/subway.ogg")

var nodNews: CityNews
## The tremor of the view, or null.
var nodFeel: ViewFeel = null
var intState: State = State.GONE
var fltWait: float = FLT_FIRST
## How far up it is, 0 to 1, how far it has gone, metres, and which way it goes along the ground.
var fltUp: float = 0.0
var fltGone: float = 0.0
var vc2Way: Vector2 = Vector2.RIGHT
var fltLook: float = 0.0
var bolClear: bool = true
var bolTold: bool = false
var nodMesh: MeshInstance3D
var nodDust: GPUParticles3D
var nodRumble: AudioStreamPlayer3D


func setup(nodNewsIn: CityNews) -> void:
	nodNews = nodNewsIn
	nodMesh = MeshInstance3D.new()
	nodMesh.name = "Mesh"
	nodMesh.mesh = _make_mesh()
	nodMesh.visible = false
	add_child(nodMesh)
	nodDust = _make_plume(GameSettings.light().fltRain if GameSettings.is_light() else 1.0)
	nodMesh.add_child(nodDust)
	nodRumble = AudioStreamPlayer3D.new()
	nodRumble.name = "Rumble"
	nodRumble.stream = SND_RUMBLE
	nodRumble.pitch_scale = 0.55
	nodRumble.bus = CitySound.STR_BUS
	nodRumble.max_distance = FLT_HEARD
	nodRumble.unit_size = FLT_HEARD * 0.14
	nodMesh.add_child(nodRumble)
	nodNews.started.connect(func(objNew: NewsEvent) -> void:
		if objNew.resKind.bolSandThings:
			fltWait = FLT_FIRST
			bolTold = false)
	nodNews.nodOrigin.origin_shifted.connect(func(vc3Offset: Vector3) -> void:
		nodMesh.position -= vc3Offset
		nodMesh.reset_physics_interpolation())


func is_on() -> bool:
	return nodNews.going_on().any(func(objEvent: NewsEvent) -> bool: return objEvent.resKind.bolSandThings)


func _physics_process(fltDelta: float) -> void:
	if nodNews == null:
		return
	if intState == State.RUNNING:
		_run(fltDelta)
		return
	if nodNews.arrEvents.is_empty() or not is_on():
		return
	fltWait -= fltDelta
	if fltWait <= 0.0:
		fltWait = 3.0
		_come_up()


func _is_sand(vc3At: Vector3) -> bool:
	return CityGen.terrain_at(nodNews.nodOrigin.world_x(vc3At.x), nodNews.nodOrigin.world_z(vc3At.z)) == CityTerrainType.Type.DESERT


func _ground(vc3At: Vector3) -> float:
	return CityGen.ground_height(nodNews.nodOrigin.world_x(vc3At.x), nodNews.nodOrigin.world_z(vc3At.z))


## Starts one off to the side, to cross the way you are going.
func _come_up() -> void:
	var nodPlayer: CityPlayer = nodNews.nodPlayer
	if not nodPlayer.bolPlaying or nodPlayer.bolRiding or nodPlayer.bolWaiting:
		return
	var vc3You: Vector3 = nodPlayer.body().global_position
	var vc3Speed: Vector3 = nodPlayer.velocity() if nodPlayer.is_driving() else Vector3.ZERO
	var vc2Ahead: Vector2 = Vector2(vc3Speed.x, vc3Speed.z)
	if vc2Ahead.length() < 3.0:
		var vc3Look: Vector3 = -nodNews.nodCamera.global_basis.z
		vc2Ahead = Vector2(vc3Look.x, vc3Look.z)
	var vc2To: Vector2 = vc2Ahead.normalized()
	var vc2Side: Vector2 = vc2To.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
	var vc2You: Vector2 = Vector2(vc3You.x, vc3You.z)
	# Where you will be once it gets there, and a little further on.
	var vc2Cross: Vector2 = vc2You + Vector2(vc3Speed.x, vc3Speed.z) * (FLT_ASIDE / FLT_SPEED) + vc2To * randf_range(VC2_AHEAD.x, VC2_AHEAD.y)
	var vc2From: Vector2 = vc2Cross + vc2Side * FLT_ASIDE + vc2To * randf_range(-30.0, 60.0)
	var vc3From: Vector3 = Vector3(vc2From.x, 0.0, vc2From.y)
	if not _is_sand(vc3You) or not _is_sand(vc3From) or not _is_sand(Vector3(vc2Cross.x, 0.0, vc2Cross.y)):
		return
	vc2Way = (vc2Cross - vc2From).normalized()
	vc3From.y = _ground(vc3From)
	nodMesh.position = vc3From
	intState = State.RUNNING
	fltUp = 0.0
	fltGone = 0.0
	fltLook = 0.0
	nodMesh.visible = true
	_pose()
	nodMesh.reset_physics_interpolation()
	nodDust.restart()
	nodDust.emitting = true
	nodRumble.play(randf() * SND_RUMBLE.get_length() * 0.5)


func _run(fltDelta: float) -> void:
	var nodPlayer: CityPlayer = nodNews.nodPlayer
	var vc3You: Vector3 = nodPlayer.where()
	var vc2Off: Vector2 = Vector2(nodMesh.position.x - vc3You.x, nodMesh.position.z - vc3You.z)
	var fltAway: float = vc2Off.length()
	# Round you rather than under you.
	if fltAway < FLT_KEEPS * 2.5 and vc2Way.dot(vc2Off) < 0.0:
		var vc2Round: Vector2 = vc2Off.orthogonal() if vc2Off.orthogonal().dot(vc2Way) > 0.0 else -vc2Off.orthogonal()
		vc2Way = vc2Way.slerp(vc2Round.normalized(), minf(fltDelta * 2.6, 1.0)).normalized()
	nodMesh.position += Vector3(vc2Way.x, 0.0, vc2Way.y) * FLT_SPEED * fltDelta
	fltGone += FLT_SPEED * fltDelta
	fltLook -= fltDelta
	if fltLook <= 0.0:
		fltLook = 0.15
		bolClear = _is_sand(nodMesh.position) and not _is_built(nodMesh.position + Vector3(vc2Way.x, 0.0, vc2Way.y) * 14.0) and not _is_built(nodMesh.position)
	var bolDown: bool = fltGone > FLT_FAR or not bolClear or fltAway < FLT_KEEPS
	fltUp = move_toward(fltUp, 0.0 if bolDown else 1.0, fltDelta / (FLT_RISES if fltAway > FLT_KEEPS else 0.5))
	_pose()
	nodDust.emitting = fltUp > 0.15
	nodRumble.volume_db = FLT_LOUD_DB + linear_to_db(maxf(0.25 + 0.75 * fltUp, 0.01)) if fltGone < FLT_FAR else lerpf(-50.0, FLT_LOUD_DB, fltUp)
	var fltNear: float = clampf(1.0 - fltAway / FLT_TREMOR, 0.0, 1.0)
	if fltNear > 0.0 and absf(vc3You.y - nodMesh.position.y) < 12.0:
		if nodFeel != null:
			nodFeel.shake(FLT_SHAKE * sqrt(fltNear) * (0.4 + 0.6 * fltUp))
		if not bolTold:
			bolTold = true
			nodPlayer.say("Something big goes by under the sand. It doesn't seem to mind you", 6.0)
	if fltGone > FLT_FAR and fltUp <= 0.0:
		intState = State.GONE
		fltWait = randf_range(VC2_WAIT.x, VC2_WAIT.y)
		nodMesh.visible = false
		nodDust.emitting = false
		nodRumble.stop()


## Up out of the ground as far as it is, along its way.
func _pose() -> void:
	nodMesh.position.y = _ground(nodMesh.position) - (1.0 - smoothstep(0.0, 1.0, fltUp)) * (VC3_SIZE.y + 0.3)
	nodMesh.rotation = Vector3(0.0, atan2(vc2Way.x, vc2Way.y), sin(fltGone * 0.25) * 0.05)


## Whether anything stands there: a road's deck, a house, a rock.
func _is_built(vc3At: Vector3) -> bool:
	var fltGround: float = _ground(vc3At)
	var qryRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(vc3At.x, fltGround + 9.0, vc3At.z), Vector3(vc3At.x, fltGround + 0.9, vc3At.z))
	return not get_world_3d().direct_space_state.intersect_ray(qryRay).is_empty()


# ---------------------------------------------------------------- how it looks (+z is the way it goes)

## A ridge of sand: steep in front, drawn out to a furrow behind.
static func _make_mesh() -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(0)
	var intLong: int = 22
	var intWide: int = 12
	for intZ: int in range(intLong + 1):
		for intX: int in range(intWide + 1):
			var fltV: float = float(intZ) / float(intLong)
			var fltU: float = float(intX) / float(intWide) * 2.0 - 1.0
			# 0 at the tail to 1 at the nose.
			var fltAlong: float = pow(fltV, 1.5) * (1.0 - smoothstep(0.84, 1.0, fltV))
			var fltWide: float = lerpf(0.45, 1.0, smoothstep(0.0, 0.75, fltV))
			var fltRidge: float = pow(maxf(1.0 - fltU * fltU, 0.0), 1.3)
			var fltLump: float = 1.0 + 0.16 * sin(fltV * 31.0 + fltU * 5.0) * (1.0 - fltV * 0.5)
			var fltY: float = VC3_SIZE.y * 1.45 * fltAlong * fltRidge * fltLump
			objTool.set_color(COL_MOUND * (0.82 + 0.3 * clampf(fltY / VC3_SIZE.y, 0.0, 1.0)))
			objTool.add_vertex(Vector3(fltU * fltWide * VC3_SIZE.x * 0.5, fltY - 0.06, (fltV - 0.5) * VC3_SIZE.z))
	for intZ: int in range(intLong):
		for intX: int in range(intWide):
			var intA: int = intZ * (intWide + 1) + intX
			for intIndex: int in [intA, intA + 1, intA + intWide + 1, intA + 1, intA + intWide + 2, intA + intWide + 1]:
				objTool.add_index(intIndex)
	objTool.generate_normals()
	var matSand: StandardMaterial3D = StandardMaterial3D.new()
	matSand.vertex_color_use_as_albedo = true
	matSand.roughness = 1.0
	matSand.cull_mode = BaseMaterial3D.CULL_DISABLED
	objTool.set_material(matSand)
	return objTool.commit()


## The sand it throws up behind its nose.
static func _make_plume(fltMany: float) -> GPUParticles3D:
	var nodOut: GPUParticles3D = JuiceBursts.make_dust(1.0)
	nodOut.name = "Plume"
	nodOut.amount = maxi(roundi(110.0 * fltMany), 30)
	nodOut.lifetime = 2.8
	nodOut.position = Vector3(0.0, 0.5, VC3_SIZE.z * 0.3)
	var matFlow: ParticleProcessMaterial = nodOut.process_material as ParticleProcessMaterial
	matFlow.direction = Vector3(0.0, 1.0, 0.25)
	matFlow.spread = 48.0
	matFlow.emission_box_extents = Vector3(VC3_SIZE.x * 0.4, 0.3, 3.0)
	matFlow.scale_min = 2.2
	matFlow.scale_max = 4.6
	matFlow.initial_velocity_min = 1.5
	matFlow.initial_velocity_max = 5.0
	nodOut.visibility_aabb = AABB(Vector3(-25.0, -6.0, -90.0), Vector3(50.0, 30.0, 110.0))
	return nodOut

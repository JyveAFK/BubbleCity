class_name CarController
extends Node3D
## An arcade car: a hidden ball rolls along the ground and the car you see rides on it, turning,
## leaning, spinning and steering its wheels. Loose, drifty handling that copes well with rough
## ground. It holds no health, fuel or other game rules; it reports what happens through signals.
##
## Drop it in:
##   1. Make a CarController node on the ground and give it a model (scnModel, or a model scene as a
##      child). The model should face -Z (else tick bolModelFacesPlusZ), with its origin level with
##      the bottom of the wheels (else set fltModelHeight). Every node with "wheel" in its name
##      (but not "steering") spins, and the front ones steer.
##   2. The ground needs collision on intGroundMask: the ball really rolls on it.
##   3. Leave bolPlayerControlled on for the player: it reads the keys below (added to the InputMap
##      if missing) and makes its own chase camera (turn bolMakeCamera off to use yours). AI drives
##      it through bolUseOverride and the overrides.
##   4. Optional: sounds (sndEngine and sndSkid must be imported with Loop on) and texSmoke.
##   5. For smooth motion on any monitor, turn on Project Settings > Physics > Common > Physics
##      Interpolation. Nothing here depends on the physics tick rate, so you can change that too.
##
## Keys (the default actions; a gamepad's left stick and A button work too):
##   W / S       forward / reverse (each brakes first when rolling the other way)
##   A / D       steer
##   Shift       boost
##
## The node itself follows the car, so global_position is always where the car is. To move the car,
## call teleport(): the ball drives the node, so setting its position, or moving its parent, does
## nothing. The ball (nodBall) is what areas and rays detect: it joins every group this node is in,
## and its parent is this node.

signal landed(fltFallSpeed: float)
signal impact(fltHitSpeed: float)
signal boost_changed(bolOn: bool)
## It ran into something solid (once a wall, not for every tick it leans on it). What that does to its
## speed is in HitFeel. (Not in VehicleControllers.)
signal hit_wall(objHit: VehicleHit)

const DIC_DEFAULT_KEYS: Dictionary = {
	"car_forward": [KEY_W, KEY_UP],
	"car_back": [KEY_S, KEY_DOWN],
	"car_left": [KEY_A, KEY_LEFT],
	"car_right": [KEY_D, KEY_RIGHT],
	"car_boost": [KEY_SHIFT],
}
## Gamepad stick: action -> [axis, direction].
const DIC_DEFAULT_STICKS: Dictionary = {
	"car_forward": [JOY_AXIS_LEFT_Y, -1.0],
	"car_back": [JOY_AXIS_LEFT_Y, 1.0],
	"car_left": [JOY_AXIS_LEFT_X, -1.0],
	"car_right": [JOY_AXIS_LEFT_X, 1.0],
}
const DIC_DEFAULT_PAD_BUTTONS: Dictionary = {
	"car_boost": JOY_BUTTON_A,
}
const FLT_DEADZONE: float = 0.2
## Below this speed (m/s) the car counts as stopped, for steering direction and braking.
const FLT_STOPPED_SPEED: float = 0.5
## Straightening up out of a turn is this many times as quick as going into it. (Not in VehicleControllers.)
const FLT_UNWIND: float = 2.0
## Below this speed (m/s), with no throttle, the car holds still on a slope instead of rolling off.
const FLT_HOLD_SPEED: float = 3.0
## A solid ball's moment of inertia is this times mass times radius squared.
const FLT_BALL_INERTIA: float = 0.4
## Pushing against a wall, the engine asks for no more than this over the speed it really goes (m/s).
const FLT_WALL_PUSH: float = 2.0
## A kerb is met this much into the ball's way at least, as a share of its speed: less is the ball
## leaving the top of a ramp, which may throw it.
const FLT_KERB_MEET: float = 0.05
## Knocked (knock()): how fast its spin and its slide die away, radians and metres a second squared.
const FLT_SPIN_SLOWS: float = 5.0
const FLT_SLIDE_SLOWS: float = 8.0
## A nose, tail or side in a wall is pushed out this fast for every metre it is in, and at most this fast (m/s).
const FLT_END_PUSH: float = 6.0
const FLT_END_MOST: float = 3.0
## They feel for walls this high over the ground, metres.
const FLT_END_HEIGHT: float = 1.3
## It is up on the kerb within this long, seconds.
const FLT_KERB_TIME: float = 0.2
## Wheels are drawn turning at most this much of a turn a frame: with eight spokes, an eighth would look like standing still, and a little less like
## going backwards.
const FLT_WHEEL_STEP: float = 0.04

@export_group("Model")
## The car's model (left empty: the first Node3D child that isn't a camera or collision is used).
@export var scnModel: PackedScene
@export var bolModelFacesPlusZ: bool = false
## Raises the model, for one whose origin is above the bottom of its wheels.
@export var fltModelHeight: float = 0.0
## 0 = measure each wheel.
@export var fltWheelRadius: float = 0.0
@export var fltWheelSteerDeg: float = 38.0      # how far the front wheels turn (looks only)
@export var fltRollDeg: float = 9.5             # lean into a turn at top speed (negative: lean out)
@export var fltPitchDeg: float = 5.0            # most the nose lifts or dips
@export var fltLandingDip: float = 0.15         # most the body drops on landing (m)

@export_group("Driving")
@export var fltMaxSpeed: float = 28.0           # m/s (about 100 km/h)
@export var fltMaxReverseSpeed: float = 28.0
## Top speed while boosting, times fltMaxSpeed. Set it from your game (fuel, pickups). Jolt stops
## the ball spinning faster than 47 rad/s, which is about 70 m/s for a 1.5 m ball.
@export var fltBoostMultiplier: float = 1.5
@export var fltThrottleResponse: float = 1.0    # higher = reaches top speed sooner
@export var fltBraking: float = 12.0            # m/s², on top of the ball's own slowing
@export var fltSteerDeg: float = 190.0          # deg/s at top speed
@export_range(0.0, 1.0) var fltStoppedSteer: float = 0.24   # share left when stopped (0 = can't turn on the spot)
@export_range(0.0, 1.0) var fltAirSteer: float = 0.3        # share left in the air
@export var fltSteerResponse: float = 4.0
@export var fltGrip: float = 4.0                # lower = slower to change speed
## How quickly the tyres stop a sideways slide (per second). Lower = longer drifts, 0 = like ice.
@export var fltSideGrip: float = 5.0
@export var fltTiltSmoothing: float = 13.0      # how quickly the car settles to the ground's slope

@export_group("Ball")
@export var fltBallRadius: float = 1.5
@export var fltBallMass: float = 200.0
@export var fltGravityScale: float = 1.5
@export var fltAirDrag: float = 0.2
@export var fltGroundReach: float = 1.0         # still counts as on the ground this far up (m)
@export var fltKerbHeight: float = 0.35         # rolls up onto steps this high without being thrown up (m)
## Half the length and width of a long vehicle, which sticks out far past the ball: its nose, tail and sides meet walls too.
## 0: only the ball does. (Not in VehicleControllers.)
@export var fltHalfLength: float = 0.0
@export var fltHalfWidth: float = 1.0
@export_flags_3d_physics var intGroundMask: int = 1
@export_flags_3d_physics var intBallLayer: int = 1 | 2
@export_flags_3d_physics var intBallMask: int = 1

@export_group("Effects")
@export var sndEngine: AudioStream
@export var sndSkid: AudioStream
@export var sndImpact: AudioStream
@export var bolSmoke: bool = true
@export var texSmoke: Texture2D                 # left empty: a soft round puff
@export var fltSkidSpeed: float = 6.0           # sliding sideways this fast (m/s) smokes and screeches
@export var fltImpactSpeed: float = 6.0         # losing this much speed at once (m/s) is a hit

@export_group("Player")
@export var bolPlayerControlled: bool = true
@export var bolInputEnabled: bool = true
@export var bolMakeCamera: bool = true
@export var fltCameraDistance: float = 10.0
@export var fltCameraFastDistance: float = 14.0 # at top speed
@export var fltCameraHeight: float = 4.0
@export var fltCameraTurn: float = 4.0          # how quickly it swings round behind the car

# --- state -----------------------------------------------------------------
var nodBall: RigidBody3D
var nodModel: Node3D
var nodCamera: Camera3D
var fltThrottle: float = 0.0                    # -1 reverse .. 1 forward
var fltSteer: float = 0.0                       # -1 left .. 1 right
var bolBoosting: bool = false
var bolBraking: bool = false
var bolGrounded: bool = false
var bolSkidding: bool = false
var fltSpeed: float = 0.0                       # real speed along the car, m/s (negative = reversing)
var fltSideSpeed: float = 0.0                   # real speed sideways, m/s (the drift)
var fltDrive: float = 0.0                       # the speed the engine is asking for, m/s
var fltHeading: float = 0.0                     # radians about Y
var fltYawSpeed: float = 0.0
var vc3Up: Vector3 = Vector3.UP
# overrides (AI and tests)
var bolUseOverride: bool = false
var fltThrottleOverride: float = 0.0
var fltSteerOverride: float = 0.0
var bolBoostOverride: bool = false

var _vc3Wall: Vector3 = Vector3.ZERO            # see _find_wall()
var _vc3WallAt: Vector3 = Vector3.ZERO
var _vc3WallMoving: Vector3 = Vector3.ZERO
var _bolWallTraffic: bool = false
var _bolWallEdge: bool = false                  # it touches the ball well below its middle
var _objWall: WallTouch = WallTouch.new()
var _vc3LastGround: Vector3 = Vector3.ZERO      # below the ball, last tick
var _bolKnocked: bool = false                   # see knock()
var _fltKnockSpin: float = 0.0
var _vc3KerbTop: Vector3 = Vector3.ZERO         # see _stop_kerb_hop()
var _vc3KerbNormal: Vector3 = Vector3.UP
var _fltKerbLeft: float = 0.0
var _arrWheels: Array[CarWheel] = []
var _arrSmoke: Array[GPUParticles3D] = []
var _nodEngineSound: AudioStreamPlayer3D
var _nodSkidSound: AudioStreamPlayer3D
var _nodImpactSound: AudioStreamPlayer3D
var _prmGroundRay: PhysicsRayQueryParameters3D
var _prmEndRay: PhysicsRayQueryParameters3D
var _trnModelRest: Transform3D = Transform3D.IDENTITY
var _vc3LastVelocity: Vector3 = Vector3.ZERO
var _fltPitch: float = 0.0
var _fltRoll: float = 0.0
var _fltDip: float = 0.0
var _fltWheelSteer: float = 0.0
var _fltCamHeading: float = 0.0
var _fltCamDistance: float = 10.0


class CarWheel:
	var nodWheel: Node3D
	var bscRest: Basis
	var vc3Axle: Vector3                        # in the wheel's parent's frame, as is vc3Up
	var vc3Up: Vector3
	var vc3Place: Vector3                       # in the controller's frame
	var fltRadius: float = 0.4
	var fltTurn: float = 0.0
	var bolFront: bool = false


func _ready() -> void:
	# the ball owns pitch, roll and scale from here on: only the heading carries over
	fltHeading = _heading_of(global_transform)
	global_transform = Transform3D(_basis_for(fltHeading, Vector3.UP), global_position)
	_find_model()
	_find_wheels()
	_make_ball()
	_make_sounds()
	if bolSmoke:
		_make_smoke()
	if bolPlayerControlled:
		ensure_actions()
		if bolMakeCamera:
			_make_camera()


static func ensure_actions() -> void:
	for strAction: String in DIC_DEFAULT_KEYS:
		if InputMap.has_action(strAction):
			continue
		InputMap.add_action(strAction, FLT_DEADZONE)
		for intKey: Key in DIC_DEFAULT_KEYS[strAction]:
			var evKey: InputEventKey = InputEventKey.new()
			evKey.physical_keycode = intKey
			InputMap.action_add_event(strAction, evKey)
		if DIC_DEFAULT_STICKS.has(strAction):
			var evStick: InputEventJoypadMotion = InputEventJoypadMotion.new()
			evStick.axis = DIC_DEFAULT_STICKS[strAction][0]
			evStick.axis_value = DIC_DEFAULT_STICKS[strAction][1]
			InputMap.action_add_event(strAction, evStick)
		if DIC_DEFAULT_PAD_BUTTONS.has(strAction):
			var evButton: InputEventJoypadButton = InputEventJoypadButton.new()
			evButton.button_index = DIC_DEFAULT_PAD_BUTTONS[strAction]
			InputMap.action_add_event(strAction, evButton)


## Puts the car somewhere else, stopped. The position is on the ground; only the heading is used.
func teleport(trnTo: Transform3D) -> void:
	fltHeading = _heading_of(trnTo)
	vc3Up = Vector3.UP
	fltDrive = 0.0
	fltYawSpeed = 0.0
	fltSpeed = 0.0
	fltSideSpeed = 0.0
	_vc3LastVelocity = Vector3.ZERO
	_fltKerbLeft = 0.0
	_bolKnocked = false
	_objWall.forget()
	global_transform = Transform3D(_basis_for(fltHeading, vc3Up), trnTo.origin)
	nodBall.global_position = trnTo.origin + Vector3.UP * fltBallRadius
	nodBall.linear_velocity = Vector3.ZERO
	nodBall.angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	nodBall.reset_physics_interpolation()
	if nodCamera != null:
		_fltCamHeading = fltHeading
		_place_camera(0.0)
		nodCamera.reset_physics_interpolation()


## Hit by something: changes its speed by vc3Change (m/s) and sets it spinning (radians a second, left
## is positive). It slides and spins with nobody steering until both have died away.
func knock(vc3Change: Vector3, fltSpin: float) -> void:
	_bolKnocked = true
	_fltKnockSpin = fltSpin
	nodBall.linear_velocity += Vector3(vc3Change.x, 0.0, vc3Change.z)


## Pushed aside by something, but not out of control: changes its speed by vc3Change (m/s).
func nudge(vc3Change: Vector3) -> void:
	_go(nodBall.linear_velocity + Vector3(vc3Change.x, 0.0, vc3Change.z))


func is_knocked() -> bool:
	return _bolKnocked


# ---------------------------------------------------------------- setup

func _find_model() -> void:
	if scnModel != null:
		nodModel = scnModel.instantiate() as Node3D
		add_child(nodModel)
	else:
		for nodChild: Node in get_children():
			if nodChild is Node3D and not (nodChild is Camera3D or nodChild is CollisionShape3D or nodChild is CollisionObject3D):
				nodModel = nodChild
				break
	if nodModel == null:
		push_warning("[CarController] %s has no model" % name)
		nodModel = Node3D.new()
		add_child(nodModel)
	_trnModelRest = nodModel.transform
	if bolModelFacesPlusZ:
		_trnModelRest = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * _trnModelRest
	_pose_model()


func _find_wheels() -> void:
	var trnInto: Transform3D = global_transform.affine_inverse()
	var fltNose: float = -INF
	var fltTail: float = INF
	for nodFound: Node in nodModel.find_children("*", "Node3D", true, false):
		var strLower: String = String(nodFound.name).to_lower()
		if not strLower.contains("wheel") or strLower.contains("steering") or _is_in_wheel(nodFound):
			continue
		var clsWheel: CarWheel = CarWheel.new()
		clsWheel.nodWheel = nodFound as Node3D
		clsWheel.bscRest = clsWheel.nodWheel.basis
		# the car's sideways and up directions, as the wheel's parent sees them
		var bscToParent: Basis = clsWheel.nodWheel.get_parent_node_3d().global_basis.inverse() * global_basis
		clsWheel.vc3Axle = bscToParent.x.normalized()
		clsWheel.vc3Up = bscToParent.y.normalized()
		clsWheel.vc3Place = trnInto * clsWheel.nodWheel.global_position
		var fltMeasured: float = _aabb_in(clsWheel.nodWheel, trnInto).size.y * 0.5
		if fltWheelRadius > 0.0:
			clsWheel.fltRadius = fltWheelRadius
		elif fltMeasured > 0.01:
			clsWheel.fltRadius = fltMeasured
		fltNose = maxf(fltNose, -clsWheel.vc3Place.z)
		fltTail = minf(fltTail, -clsWheel.vc3Place.z)
		_arrWheels.append(clsWheel)
	for clsWheel: CarWheel in _arrWheels:
		clsWheel.bolFront = -clsWheel.vc3Place.z > (fltNose + fltTail) * 0.5


func _is_in_wheel(nodAt: Node) -> bool:
	for clsWheel: CarWheel in _arrWheels:
		if clsWheel.nodWheel.is_ancestor_of(nodAt):
			return true
	return false


## The combined mesh bounds of a node's subtree, in the frame given.
static func _aabb_in(nodRoot: Node3D, trnInto: Transform3D) -> AABB:
	var aabbOut: AABB = AABB()
	var arrNodes: Array[Node] = [nodRoot]
	arrNodes.append_array(nodRoot.find_children("*", "MeshInstance3D", true, false))
	for nodAt: Node in arrNodes:
		if not (nodAt is MeshInstance3D):
			continue
		var nodMesh: MeshInstance3D = nodAt as MeshInstance3D
		var aabbMesh: AABB = (trnInto * nodMesh.global_transform) * nodMesh.get_aabb()
		aabbOut = aabbMesh if aabbOut.size == Vector3.ZERO else aabbOut.merge(aabbMesh)
	return aabbOut


func _make_ball() -> void:
	nodBall = RigidBody3D.new()
	nodBall.name = "Ball"
	nodBall.top_level = true                    # this node follows the ball, not the other way round
	nodBall.mass = fltBallMass
	nodBall.gravity_scale = fltGravityScale
	nodBall.continuous_cd = true
	nodBall.can_sleep = false
	nodBall.max_contacts_reported = 8           # _find_wall() reads them
	nodBall.collision_layer = intBallLayer
	nodBall.collision_mask = intBallMask
	nodBall.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	nodBall.linear_damp = fltAirDrag
	nodBall.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	nodBall.angular_damp = 0.0                  # _drive() does this, the same at any tick rate
	var resSurface: PhysicsMaterial = PhysicsMaterial.new()
	resSurface.friction = 5.0
	resSurface.rough = true
	nodBall.physics_material_override = resSurface
	var resSphere: SphereShape3D = SphereShape3D.new()
	resSphere.radius = fltBallRadius
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = resSphere
	nodBall.add_child(nodShape)
	for strGroup: StringName in get_groups():
		if not String(strGroup).begins_with("_"):
			nodBall.add_to_group(strGroup)
	nodBall.position = global_position + Vector3.UP * fltBallRadius
	add_child(nodBall)
	# neither the ball nor the ground ray may hit collision that came with the model
	var arrOwnRids: Array[RID] = [nodBall.get_rid()]
	var arrBodies: Array[Node] = nodModel.find_children("*", "CollisionObject3D", true, false)
	if nodModel is CollisionObject3D:
		arrBodies.append(nodModel)
	for nodBody: Node in arrBodies:
		arrOwnRids.append((nodBody as CollisionObject3D).get_rid())
		if nodBody is PhysicsBody3D:
			nodBall.add_collision_exception_with(nodBody)
	_prmGroundRay = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.DOWN, intGroundMask, arrOwnRids)
	_prmEndRay = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.FORWARD, intBallMask, arrOwnRids)


func _make_sounds() -> void:
	_nodEngineSound = _make_sound(sndEngine, "EngineSound", -15.0)
	_nodSkidSound = _make_sound(sndSkid, "SkidSound", -40.0)
	_nodImpactSound = _make_sound(sndImpact, "ImpactSound", 0.0)
	if _nodEngineSound != null:
		_nodEngineSound.play()


func _make_sound(sndStream: AudioStream, strName: String, fltVolume: float) -> AudioStreamPlayer3D:
	if sndStream == null:
		return null
	var nodSound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	nodSound.name = strName
	nodSound.stream = sndStream
	nodSound.volume_db = fltVolume
	add_child(nodSound)
	return nodSound


func _make_smoke() -> void:
	var arrPlaces: Array[Vector3] = []
	for clsWheel: CarWheel in _arrWheels:
		if not clsWheel.bolFront:
			arrPlaces.append(Vector3(clsWheel.vc3Place.x, 0.35, clsWheel.vc3Place.z))
	if arrPlaces.is_empty():
		arrPlaces = [Vector3(-1.2, 0.35, 1.8), Vector3(1.2, 0.35, 1.8)]
	# one set of resources, shared by every puff
	var resProcess: ParticleProcessMaterial = ParticleProcessMaterial.new()
	resProcess.gravity = Vector3.ZERO
	resProcess.angle_min = -90.0
	resProcess.angle_max = 90.0
	resProcess.scale_min = 0.5
	resProcess.scale_max = 1.0
	resProcess.scale_curve = _curve_texture([Vector2(0.0, 0.5), Vector2(0.5, 1.0), Vector2(1.0, 0.0)])
	resProcess.alpha_curve = _curve_texture([Vector2(0.0, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.0)])
	resProcess.color = Color(0.6, 0.6, 0.6)
	var resLook: StandardMaterial3D = StandardMaterial3D.new()
	resLook.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	resLook.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	resLook.vertex_color_use_as_albedo = true
	resLook.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	resLook.billboard_keep_scale = true
	resLook.albedo_texture = texSmoke if texSmoke != null else _puff_texture()
	var resQuad: QuadMesh = QuadMesh.new()
	resQuad.material = resLook
	for vc3Place: Vector3 in arrPlaces:
		var nodSmoke: GPUParticles3D = GPUParticles3D.new()
		nodSmoke.amount = 32
		nodSmoke.lifetime = 0.5
		nodSmoke.emitting = false
		nodSmoke.process_material = resProcess
		nodSmoke.draw_pass_1 = resQuad
		nodSmoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodSmoke.position = vc3Place
		add_child(nodSmoke)
		_arrSmoke.append(nodSmoke)


static func _curve_texture(arrPoints: Array[Vector2]) -> CurveTexture:
	var resCurve: Curve = Curve.new()
	for vc2Point: Vector2 in arrPoints:
		resCurve.add_point(vc2Point)
	var texCurve: CurveTexture = CurveTexture.new()
	texCurve.curve = resCurve
	return texCurve


static func _puff_texture() -> GradientTexture2D:
	var resGradient: Gradient = Gradient.new()
	resGradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	resGradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texPuff: GradientTexture2D = GradientTexture2D.new()
	texPuff.gradient = resGradient
	texPuff.fill = GradientTexture2D.FILL_RADIAL
	texPuff.fill_from = Vector2(0.5, 0.5)
	texPuff.fill_to = Vector2(1.0, 0.5)
	return texPuff


func _make_camera() -> void:
	nodCamera = Camera3D.new()
	nodCamera.name = "CarCamera"
	nodCamera.top_level = true
	add_child(nodCamera)
	nodCamera.current = true
	_fltCamHeading = fltHeading
	_fltCamDistance = fltCameraDistance
	_place_camera(0.0)


# ---------------------------------------------------------------- per tick

func _physics_process(fltDelta: float) -> void:
	_find_wall()
	if fltHalfLength > fltBallRadius:
		_feel_ends()
	_stop_wall_climb()
	_stop_kerb_hop(fltDelta)
	_run_into_wall(fltDelta)
	var vc3Velocity: Vector3 = nodBall.linear_velocity
	fltSpeed = -vc3Velocity.dot(global_basis.z)
	fltSideSpeed = vc3Velocity.dot(global_basis.x)
	_check_impact(vc3Velocity)
	_read_controls()
	_update_ground(fltDelta, vc3Velocity)
	_turn(fltDelta)
	# ride on the ball: this node sits where the ball meets the ground
	global_transform = Transform3D(_basis_for(fltHeading, vc3Up), nodBall.global_position - vc3Up * fltBallRadius)
	_drive(fltDelta)
	_vc3LastVelocity = vc3Velocity
	_animate(fltDelta)
	_update_skid(fltDelta)
	_update_engine_sound(fltDelta)
	if nodCamera != null:
		_place_camera(fltDelta)


## Which way the wall the ball touches faces, level, or ZERO: of several, the one most in the way.
func _find_wall() -> void:
	_vc3Wall = Vector3.ZERO
	var objState: PhysicsDirectBodyState3D = PhysicsServer3D.body_get_direct_state(nodBall.get_rid())
	if objState == null:
		return
	var fltMost: float = INF
	for intI: int in range(objState.get_contact_count()):
		# The normal as it hit: by now the ball has moved on along the wall.
		var vc3Out: Vector3 = objState.get_contact_local_normal(intI)
		if absf(vc3Out.y) > 0.5:
			continue
		var bolEdge: bool = vc3Out.y >= 0.3
		vc3Out = Vector3(vc3Out.x, 0.0, vc3Out.z).normalized()
		var fltAway: float = vc3Out.dot(_vc3LastVelocity - global_basis.z * fltDrive)
		if fltAway < fltMost:
			fltMost = fltAway
			_vc3Wall = vc3Out
			_bolWallEdge = bolEdge
			_vc3WallAt = objState.get_contact_collider_position(intI)
			_bolWallTraffic = WallTouch.is_traffic(objState.get_contact_collider_object(intI))
			_vc3WallMoving = WallTouch.level(objState.get_contact_collider_velocity_at_position(intI)) if _bolWallTraffic else Vector3.ZERO


## A long vehicle's nose, tail and sides in a wall or a car: pushes them out, and if the ball touches none itself, the
## first of them that does is the wall it has run into.
func _feel_ends() -> void:
	var vc3Ahead: Vector3 = -global_basis.z
	var vc3Right: Vector3 = global_basis.x
	for fltWay: float in [1.0, -1.0]:
		var arrFrom: Array[Vector3] = []
		for fltSide: float in [-1.0, 0.0, 1.0]:
			arrFrom.append(vc3Right * fltSide * (fltHalfWidth - 0.15))
		_feel(arrFrom, vc3Ahead * fltWay, fltHalfLength)
		arrFrom.clear()
		for fltAlong: float in [0.55, 0.75, 0.95]:
			for fltEnd: float in [1.0, -1.0]:
				arrFrom.append(vc3Ahead * fltHalfLength * fltAlong * fltEnd)
		_feel(arrFrom, vc3Right * fltWay, fltHalfWidth)


## One side of it: how deep it is in a wall, looking vc3Way for fltFar metres from each of these places (from its middle).
func _feel(arrFrom: Array[Vector3], vc3Way: Vector3, fltFar: float) -> void:
	var vc3Middle: Vector3 = nodBall.global_position + vc3Up * (FLT_END_HEIGHT - fltBallRadius)
	var fltDeepest: float = 0.0
	var dicDeepest: Dictionary = {}
	for vc3From: Vector3 in arrFrom:
		_prmEndRay.from = vc3Middle + vc3From
		_prmEndRay.to = _prmEndRay.from + vc3Way * fltFar
		var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_prmEndRay)
		if dicHit.is_empty() or absf((dicHit["normal"] as Vector3).y) > 0.5:
			continue
		var fltDeep: float = fltFar - _prmEndRay.from.distance_to(dicHit["position"])
		if fltDeep > fltDeepest:
			fltDeepest = fltDeep
			dicDeepest = dicHit
	if dicDeepest.is_empty():
		return
	var vc3Out: Vector3 = WallTouch.level(dicDeepest["normal"]).normalized()
	var bolCar: bool = WallTouch.is_traffic(dicDeepest["collider"])
	var vc3Moving: Vector3 = WallTouch.level(PhysicsServer3D.body_get_direct_state(dicDeepest["rid"]).linear_velocity) if bolCar else Vector3.ZERO
	if _vc3Wall == Vector3.ZERO:
		_vc3Wall = vc3Out
		_vc3WallAt = dicDeepest["position"]
		_vc3WallMoving = vc3Moving
		_bolWallTraffic = bolCar
		_bolWallEdge = false
	var fltPush: float = minf(fltDeepest * FLT_END_PUSH, FLT_END_MOST) - (nodBall.linear_velocity - vc3Moving).dot(vc3Out)
	if fltPush > 0.0:
		nodBall.linear_velocity += vc3Out * fltPush
		nodBall.angular_velocity += Vector3.UP.cross(vc3Out) * fltPush / fltBallRadius # Rolling along with it.


## The ball's spin grips a wall as well as it does the road, and would roll the car up it. This takes
## off the climb, and the spin that goes into the wall.
func _stop_wall_climb() -> void:
	if _vc3Wall == Vector3.ZERO:
		return
	var vc3Velocity: Vector3 = nodBall.linear_velocity
	# What the ground's own slope lifts it by is no climb.
	var fltSlope: float = -(vc3Up.x * vc3Velocity.x + vc3Up.z * vc3Velocity.z) / maxf(vc3Up.y, 0.3) if bolGrounded else 0.0
	vc3Velocity.y = minf(vc3Velocity.y, maxf(_vc3LastVelocity.y, fltSlope))
	nodBall.linear_velocity = vc3Velocity
	var fltInto: float = -nodBall.angular_velocity.cross(Vector3.UP).dot(_vc3Wall)
	if fltInto > 0.0:
		nodBall.angular_velocity += Vector3.UP.cross(_vc3Wall) * fltInto


## The first touch of a wall: goes on along it with the speed HitFeel leaves, whatever the ball's rough
## surface, which grips a wall like the road, has done to that already.
func _run_into_wall(fltDelta: float) -> void:
	_objWall.age(fltDelta)
	if _vc3Wall == Vector3.ZERO or (_bolWallEdge and _fltKerbLeft > 0.0): # A high kerb: it rolls up that.
		return
	var vc3Before: Vector3 = Vector3(_vc3LastVelocity.x, 0.0, _vc3LastVelocity.z) - _vc3WallMoving
	if vc3Before.dot(_vc3Wall) >= 0.0:
		_objWall.lean(_vc3Wall)
		return
	var objHit: VehicleHit = _objWall.meet_at(HitFeel.current(), vc3Before, _vc3Wall, _vc3WallAt, _bolWallTraffic)
	if objHit == null:
		return
	var vc3After: Vector3 = HitFeel.current().slide(vc3Before, _vc3Wall, true) + _vc3WallMoving
	_go(Vector3(vc3After.x, nodBall.linear_velocity.y, vc3After.z))
	hit_wall.emit(objHit)


## Rolls on at this speed at once, engine and all.
func _go(vc3Velocity: Vector3) -> void:
	var vc3Flat: Vector3 = Vector3(vc3Velocity.x, 0.0, vc3Velocity.z)
	nodBall.linear_velocity = vc3Velocity
	nodBall.angular_velocity = Vector3.UP.cross(vc3Flat) / fltBallRadius
	fltDrive = signf(fltDrive) * minf(absf(fltDrive), vc3Flat.length())


## To the ball a kerb's edge is a steep little ramp, and at speed that throws the car metres up. This
## lets it rise just as far as the top of the kerb.
func _stop_kerb_hop(fltDelta: float) -> void:
	_fltKerbLeft = maxf(_fltKerbLeft - fltDelta, 0.0)
	if bolGrounded:
		_find_kerb()
	if _fltKerbLeft <= 0.0:
		return
	# Where the ball rests on the top, and how fast it rises along it.
	var vc3Ball: Vector3 = nodBall.global_position - _vc3KerbTop
	var fltRest: float = (fltBallRadius - _vc3KerbNormal.x * vc3Ball.x - _vc3KerbNormal.z * vc3Ball.z) / _vc3KerbNormal.y
	var vc3Velocity: Vector3 = nodBall.linear_velocity
	var fltAlong: float = -(_vc3KerbNormal.x * vc3Velocity.x + _vc3KerbNormal.z * vc3Velocity.z) / _vc3KerbNormal.y
	vc3Velocity.y = minf(vc3Velocity.y, fltAlong + maxf(fltRest - vc3Ball.y, 0.0) / fltDelta)
	nodBall.linear_velocity = vc3Velocity


## Whether the ball has just run into a kerb, and what its top is like.
func _find_kerb() -> void:
	var objState: PhysicsDirectBodyState3D = PhysicsServer3D.body_get_direct_state(nodBall.get_rid())
	if objState == null:
		return
	for intI: int in range(objState.get_contact_count()):
		# The normal as it hit: by now the ball has moved on, at speed right over the edge.
		var vc3Out: Vector3 = objState.get_contact_local_normal(intI)
		if vc3Out.y < 0.3 or vc3Out.dot(_vc3LastVelocity) > -FLT_KERB_MEET * _vc3LastVelocity.length():
			continue
		# What lies on top, just past the edge.
		var vc3Past: Vector3 = objState.get_contact_collider_position(intI) - Vector3(vc3Out.x, 0.0, vc3Out.z).normalized() * 0.1
		_prmGroundRay.from = vc3Past + Vector3.UP * fltKerbHeight
		_prmGroundRay.to = vc3Past + Vector3.DOWN * fltKerbHeight
		var dicTop: Dictionary = get_world_3d().direct_space_state.intersect_ray(_prmGroundRay)
		if dicTop.is_empty():
			continue
		var vc3Normal: Vector3 = dicTop["normal"]
		# Not if it touches a face, a ramp's or a slope's, rather than an edge; or if the top leans
		# another way than the road.
		if vc3Normal.dot(vc3Out) > 0.995 or vc3Normal.dot(vc3Up) < 0.9 or ((dicTop["position"] as Vector3) - _vc3LastGround).dot(vc3Up) > fltKerbHeight:
			continue
		_vc3KerbTop = dicTop["position"]
		_vc3KerbNormal = vc3Normal
		_fltKerbLeft = FLT_KERB_TIME


func _read_controls() -> void:
	var bolBoost: bool = false
	if bolUseOverride:
		fltThrottle = clampf(fltThrottleOverride, -1.0, 1.0)
		fltSteer = clampf(fltSteerOverride, -1.0, 1.0)
		bolBoost = bolBoostOverride
	elif bolPlayerControlled and bolInputEnabled:
		fltThrottle = Input.get_axis("car_back", "car_forward")
		fltSteer = Input.get_axis("car_left", "car_right")
		bolBoost = Input.is_action_pressed("car_boost")
	else:
		fltThrottle = 0.0
		fltSteer = 0.0
	bolBoost = bolBoost and fltThrottle > 0.0
	if bolBoost != bolBoosting:
		bolBoosting = bolBoost
		boost_changed.emit(bolBoosting)


func _update_ground(fltDelta: float, vc3Velocity: Vector3) -> void:
	var vc3From: Vector3 = nodBall.global_position
	_prmGroundRay.from = vc3From
	_prmGroundRay.to = vc3From + Vector3.DOWN * (fltBallRadius + fltGroundReach)
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_prmGroundRay)
	var bolWasGrounded: bool = bolGrounded
	bolGrounded = not dicHit.is_empty()
	if not bolGrounded:
		return
	if not bolWasGrounded:
		var fltFall: float = maxf(-vc3Velocity.y, 0.0)
		if fltFall > FLT_STOPPED_SPEED:         # not for being set down on the ground
			_fltDip = -minf(fltFall * 0.02, fltLandingDip)
			landed.emit(fltFall)
	_vc3LastGround = dicHit["position"]
	var vc3Normal: Vector3 = dicHit["normal"]
	if vc3Normal.y > 0.3:                       # don't stand the car up against a cliff
		vc3Up = vc3Up.lerp(vc3Normal, _ease(fltTiltSmoothing, fltDelta)).normalized()


func _turn(fltDelta: float) -> void:
	if _bolKnocked:
		fltYawSpeed = _fltKnockSpin
		_fltKnockSpin = move_toward(_fltKnockSpin, 0.0, FLT_SPIN_SLOWS * fltDelta)
		fltHeading = wrapf(fltHeading + fltYawSpeed * fltDelta, -PI, PI)
		return
	# reversing swaps which way the nose goes; when stopped, the pedal decides
	var fltWay: float = 1.0
	if fltSpeed < -FLT_STOPPED_SPEED or (fltSpeed < FLT_STOPPED_SPEED and fltThrottle < -0.1):
		fltWay = -1.0
	var fltShare: float = clampf(absf(fltSpeed) / fltMaxSpeed, fltStoppedSteer, 1.0)
	if not bolGrounded:
		fltShare *= fltAirSteer
	var fltWanted: float = -fltSteer * fltWay * fltShare * deg_to_rad(fltSteerDeg)
	var bolUnwinding: bool = absf(fltWanted) < absf(fltYawSpeed) or fltWanted * fltYawSpeed < 0.0
	fltYawSpeed = lerpf(fltYawSpeed, fltWanted, _ease(fltSteerResponse * (FLT_UNWIND if bolUnwinding else 1.0), fltDelta))
	fltHeading = wrapf(fltHeading + fltYawSpeed * fltDelta, -PI, PI)
	if fltThrottle >= 0.0:
		var vc3Nose: Vector3 = Vector3(-sin(fltHeading), 0.0, -cos(fltHeading))
		fltHeading = wrapf(fltHeading + HitFeel.current().swing(vc3Nose, _objWall.vc3Facing, nodBall.linear_velocity.length(), fltSteer, fltDelta), -PI, PI)


func _drive(fltDelta: float) -> void:
	if _bolKnocked:
		_slide(fltDelta)
		return
	bolBraking = bolGrounded and absf(fltSpeed) > FLT_STOPPED_SPEED and absf(fltThrottle) > 0.1 and signf(fltThrottle) != signf(fltSpeed)
	if bolBraking:
		fltDrive = lerpf(fltDrive, 0.0, _ease(8.0, fltDelta))
		# the ball's spin has to slow as well, so it takes more than mass x deceleration
		var fltForce: float = fltBraking * fltBallMass * (1.0 + FLT_BALL_INERTIA)
		nodBall.apply_central_force(global_basis.z * signf(fltSpeed) * fltForce)
	else:
		var fltTop: float = fltMaxSpeed if fltThrottle >= 0.0 else fltMaxReverseSpeed
		if bolBoosting:
			fltTop *= maxf(fltBoostMultiplier, 0.0)
		fltDrive = lerpf(fltDrive, fltThrottle * fltTop, _ease(fltThrottleResponse, fltDelta))
	# Against a wall it goes along that instead of where it points, and slower the more it points into it.
	var fltGear: float = -1.0 if fltDrive < 0.0 else 1.0
	var vc3Way: Vector3 = -global_basis.z * fltGear
	var bolIntoWall: bool = _objWall.vc3Facing != Vector3.ZERO and vc3Way.dot(_objWall.vc3Facing) < 0.0
	if bolIntoWall:
		vc3Way = HitFeel.current().way_along(vc3Way, _objWall.vc3Facing)
		# Or it would push on at full power, and take as long to stop pushing when you reverse.
		var fltMost: float = nodBall.linear_velocity.length() + FLT_WALL_PUSH + vc3Way.length() * absf(fltDrive)
		fltDrive = clampf(fltDrive, -fltMost, fltMost)
	if bolGrounded and absf(fltThrottle) < 0.05 and nodBall.linear_velocity.length() < FLT_HOLD_SPEED:
		# cancel the part of gravity that pulls it downhill
		nodBall.apply_central_force(-nodBall.get_gravity().slide(vc3Up) * fltBallMass)
	if bolGrounded:
		# a ball rolls as happily sideways as forward: tyres don't, so push against the slide
		var vc3Slide: Vector3 = global_basis.x * fltSideSpeed
		if bolIntoWall:
			vc3Slide = Vector3.ZERO # The wall sees to that.
		nodBall.apply_central_force(-vc3Slide * fltSideGrip * fltBallMass * (1.0 + FLT_BALL_INERTIA))
	# Spin the ball toward the speed asked for, plus what air drag takes, so fltMaxSpeed is the speed
	# you get. In the air too: a ball that stopped spinning would act as a brake on landing.
	var fltSpin: float = fltDrive * (1.0 + fltAirDrag / (FLT_BALL_INERTIA * fltGrip)) / fltBallRadius
	var vc3Spin: Vector3 = -global_basis.x * fltSpin
	if bolIntoWall:
		vc3Spin = Vector3.UP.cross(vc3Way * absf(fltSpin)) # Only along the wall.
	nodBall.angular_velocity = nodBall.angular_velocity.lerp(vc3Spin, _ease(fltGrip, fltDelta))


## Knocked: the tyres scrub its speed off, whichever way it points.
func _slide(fltDelta: float) -> void:
	bolBraking = false
	var vc3Velocity: Vector3 = nodBall.linear_velocity
	var vc3Flat: Vector3 = Vector3(vc3Velocity.x, 0.0, vc3Velocity.z)
	if bolGrounded:
		vc3Flat = vc3Flat.move_toward(Vector3.ZERO, FLT_SLIDE_SLOWS * fltDelta)
	nodBall.linear_velocity = Vector3(vc3Flat.x, vc3Velocity.y, vc3Flat.z)
	nodBall.angular_velocity = Vector3.UP.cross(vc3Flat) / fltBallRadius # Rolling along with it.
	fltDrive = -vc3Flat.dot(global_basis.z)
	_bolKnocked = not is_zero_approx(_fltKnockSpin) or (bolGrounded and vc3Flat.length() > FLT_STOPPED_SPEED)


## A sudden change of speed is a hit, whatever it was against: no contact reports needed.
func _check_impact(vc3Velocity: Vector3) -> void:
	var fltHit: float = (vc3Velocity - _vc3LastVelocity).length()
	if fltHit < fltImpactSpeed:
		return
	impact.emit(fltHit)
	if _nodImpactSound != null and not _nodImpactSound.playing:
		_nodImpactSound.volume_db = clampf(remap(fltHit, fltImpactSpeed, 20.0, -20.0, 0.0), -20.0, 0.0)
		_nodImpactSound.play()


# ---------------------------------------------------------------- looks and sound

func _animate(fltDelta: float) -> void:
	var fltShare: float = clampf(fltSpeed / fltMaxSpeed, -1.0, 1.0)
	_fltRoll = lerpf(_fltRoll, -fltSteer * fltShare * deg_to_rad(fltRollDeg), _ease(5.0, fltDelta))
	# nose up when the engine asks for more speed than it has, down when it asks for less
	var fltPull: float = clampf((fltDrive - fltSpeed) / fltMaxSpeed * 2.0, -1.0, 1.0)
	_fltPitch = lerpf(_fltPitch, fltPull * deg_to_rad(fltPitchDeg), _ease(10.0, fltDelta))
	_fltDip = lerpf(_fltDip, 0.0, _ease(5.0, fltDelta))
	_pose_model()
	_fltWheelSteer = lerpf(_fltWheelSteer, -fltSteer * deg_to_rad(fltWheelSteerDeg), _ease(10.0, fltDelta))
	# the wheels roll at the ball's surface speed
	var fltRolling: float = -nodBall.angular_velocity.dot(global_basis.x) * fltBallRadius
	for clsWheel: CarWheel in _arrWheels:
		clsWheel.fltTurn = wrapf(clsWheel.fltTurn - clampf(fltRolling / clsWheel.fltRadius * fltDelta, -TAU * FLT_WHEEL_STEP, TAU * FLT_WHEEL_STEP), -PI, PI)
		var bscWheel: Basis = Basis(clsWheel.vc3Axle, clsWheel.fltTurn) * clsWheel.bscRest
		if clsWheel.bolFront:
			bscWheel = Basis(clsWheel.vc3Up, _fltWheelSteer) * bscWheel
		clsWheel.nodWheel.basis = bscWheel


func _pose_model() -> void:
	var bscLean: Basis = Basis.from_euler(Vector3(_fltPitch, 0.0, _fltRoll))
	nodModel.transform = Transform3D(bscLean, Vector3(0.0, fltModelHeight + _fltDip, 0.0)) * _trnModelRest


func _update_skid(fltDelta: float) -> void:
	bolSkidding = bolGrounded and (absf(fltSideSpeed) > fltSkidSpeed or (bolBraking and absf(fltSpeed) > fltSkidSpeed * 2.0))
	for nodSmoke: GPUParticles3D in _arrSmoke:
		if nodSmoke.emitting != bolSkidding:
			nodSmoke.emitting = bolSkidding
	if _nodSkidSound == null:
		return
	var fltVolume: float = -40.0
	if bolSkidding:
		fltVolume = clampf(remap(absf(fltSideSpeed), fltSkidSpeed, fltSkidSpeed * 2.0, -10.0, 0.0), -10.0, 0.0)
		if not _nodSkidSound.playing:
			_nodSkidSound.play()
	if not _nodSkidSound.playing:
		return
	_nodSkidSound.volume_db = lerpf(_nodSkidSound.volume_db, fltVolume, _ease(10.0, fltDelta))
	_nodSkidSound.pitch_scale = clampf(absf(fltSpeed) / fltMaxSpeed, 0.8, 1.5)
	if not bolSkidding and _nodSkidSound.volume_db < -38.0:
		_nodSkidSound.stop()                    # faded out: don't keep mixing silence


func _update_engine_sound(fltDelta: float) -> void:
	if _nodEngineSound == null:
		return
	var fltShare: float = clampf(absf(fltSpeed) / fltMaxSpeed, 0.0, 1.0)
	var fltVolume: float = remap(fltShare + absf(fltThrottle) * 0.5, 0.0, 1.5, -15.0, -5.0)
	var fltPitch: float = lerpf(0.5, 3.0, fltShare) + absf(fltThrottle) * 0.2
	_nodEngineSound.volume_db = lerpf(_nodEngineSound.volume_db, fltVolume, _ease(5.0, fltDelta))
	_nodEngineSound.pitch_scale = lerpf(_nodEngineSound.pitch_scale, fltPitch, _ease(2.0, fltDelta))


func _place_camera(fltDelta: float) -> void:
	var fltShare: float = clampf(absf(fltSpeed) / fltMaxSpeed, 0.0, 1.0)
	_fltCamHeading = lerp_angle(_fltCamHeading, fltHeading, _ease(fltCameraTurn, fltDelta))
	_fltCamDistance = lerpf(_fltCamDistance, lerpf(fltCameraDistance, fltCameraFastDistance, fltShare), _ease(1.0, fltDelta))
	var vc3Behind: Vector3 = Vector3(sin(_fltCamHeading), 0.0, cos(_fltCamHeading))
	var vc3Place: Vector3 = global_position + vc3Behind * _fltCamDistance + Vector3.UP * fltCameraHeight
	nodCamera.look_at_from_position(vc3Place, global_position + Vector3.UP * 1.5)


# ---------------------------------------------------------------- helpers

## How far to move toward a target this tick, for the same motion at any tick rate.
static func _ease(fltRate: float, fltDelta: float) -> float:
	return 1.0 - exp(-fltRate * fltDelta)


static func _heading_of(trnAt: Transform3D) -> float:
	return atan2(trnAt.basis.z.x, trnAt.basis.z.z)


## Faces a heading while standing square to the ground.
static func _basis_for(fltAngle: float, vc3Stand: Vector3) -> Basis:
	var vc3Side: Vector3 = vc3Stand.cross(Vector3(sin(fltAngle), 0.0, cos(fltAngle))).normalized()
	return Basis(vc3Side, vc3Stand, vc3Side.cross(vc3Stand))

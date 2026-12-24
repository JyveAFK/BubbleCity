class_name WalkController
extends CharacterBody3D
## Walking (M5): a person on foot. Walks, runs, jumps, and steps up kerbs and low steps.
## CityPlayer sets the inputs. The body's origin is at the feet, and it faces -Z.
##
## Drop it in: add the model as a child (nodes named "LegL", "LegR", "ArmL" and "ArmR", if there
## are any, swing as it walks). It makes its own collision shape.

@export var fltWalkSpeed: float = 2.6
@export var fltRunSpeed: float = 6.5
@export var fltAcceleration: float = 28.0
@export var fltAirAcceleration: float = 6.0
@export var fltJumpSpeed: float = 5.0
@export var fltGravity: float = 14.0
@export var fltTurnRate: float = 12.0
## The highest step it walks straight up, metres.
@export var fltStepHeight: float = 0.4
@export var fltHeight: float = 1.8
@export var fltRadius: float = 0.3

# --- inputs ---
## Where to go, in the world (length up to 1).
var vc3Move: Vector3 = Vector3.ZERO
var bolRun: bool = false
var bolJump: bool = false

var nodShape: CollisionShape3D
var fltHeading: float = 0.0
var fltSpeed: float = 0.0
var _fltStride: float = 0.0
var _arrLimbs: Array[Node3D] = []


func _ready() -> void:
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	var resCapsule: CapsuleShape3D = CapsuleShape3D.new()
	resCapsule.radius = fltRadius
	resCapsule.height = fltHeight
	nodShape = CollisionShape3D.new()
	nodShape.shape = resCapsule
	nodShape.position = Vector3(0.0, fltHeight * 0.5, 0.0)
	add_child(nodShape)
	for strLimb: String in ["LegL", "LegR", "ArmR", "ArmL"]:
		_arrLimbs.append(find_child(strLimb, true, false) as Node3D)


## Puts the feet at trnTo's origin, standing still, facing the same way.
func teleport(trnTo: Transform3D) -> void:
	fltHeading = atan2(trnTo.basis.z.x, trnTo.basis.z.z)
	global_transform = Transform3D(Basis(Vector3.UP, fltHeading), trnTo.origin + Vector3.UP * 0.05)
	velocity = Vector3.ZERO
	fltSpeed = 0.0
	reset_physics_interpolation()


func _physics_process(fltDelta: float) -> void:
	var bolFloor: bool = is_on_floor()
	var vc3Flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var vc3Want: Vector3 = vc3Move.limit_length(1.0) * (fltRunSpeed if bolRun else fltWalkSpeed)
	vc3Flat = vc3Flat.move_toward(vc3Want, (fltAcceleration if bolFloor else fltAirAcceleration) * fltDelta)
	var fltUp: float = velocity.y
	if not bolFloor:
		fltUp -= fltGravity * fltDelta
	elif bolJump:
		fltUp = fltJumpSpeed
	velocity = Vector3(vc3Flat.x, fltUp, vc3Flat.z)
	if vc3Want.length() > 0.3 and is_on_wall() and fltUp <= 0.0:
		_step_up(vc3Want.normalized())
	move_and_slide()
	fltSpeed = Vector2(velocity.x, velocity.z).length()
	if vc3Move.length() > 0.1:
		fltHeading = lerp_angle(fltHeading, atan2(-vc3Move.x, -vc3Move.z), 1.0 - exp(-fltTurnRate * fltDelta))
		rotation = Vector3(0.0, fltHeading, 0.0)
	_swing(fltDelta)


## Something low in the way (a kerb, a step): lifts the body just over it, if there is room and
## somewhere to stand on top.
func _step_up(vc3Way: Vector3) -> void:
	var vc3Lift: Vector3 = Vector3.UP * fltStepHeight
	var vc3Ahead: Vector3 = vc3Way * (fltRadius + 0.05)
	if test_move(global_transform, vc3Lift):
		return
	var trnUp: Transform3D = global_transform.translated(vc3Lift)
	if test_move(trnUp, vc3Ahead):
		return
	var objHit: KinematicCollision3D = KinematicCollision3D.new()
	if not test_move(trnUp.translated(vc3Ahead), -vc3Lift, objHit) or objHit.get_normal().y < cos(floor_max_angle):
		return
	var fltRise: float = fltStepHeight + objHit.get_travel().y
	if fltRise > 0.02:
		global_position.y += fltRise + 0.01


## Swings the legs and arms with the distance walked.
func _swing(fltDelta: float) -> void:
	_fltStride = wrapf(_fltStride + fltSpeed * 2.6 * fltDelta, 0.0, TAU)
	var fltReach: float = clampf(fltSpeed / fltRunSpeed, 0.0, 1.0) * 0.9
	for intI: int in range(_arrLimbs.size()):
		if _arrLimbs[intI] != null:
			_arrLimbs[intI].rotation.x = sin(_fltStride) * fltReach * (1.0 if intI % 2 == 0 else -1.0)

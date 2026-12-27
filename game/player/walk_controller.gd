class_name WalkController
extends CharacterBody3D
## Walking (M5): a person on foot. Walks, runs, jumps, and steps up kerbs and low steps.
## CityPlayer sets the inputs. The body's origin is at the feet, and it faces -Z.
##
## In deep water (cbWaterHeight) it swims, head out, the same way: vc3Move and bolRun. Out again by
## walking up a beach, boat ramp or stairs, or by swimming against a pier or bank no higher than fltClimbReach; anything
## higher (a parapet, the giant sea wall) keeps it in.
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

@export_group("Swimming")
@export var fltSwimSpeed: float = 1.8
@export var fltSwimFastSpeed: float = 3.4
@export var fltSwimAcceleration: float = 5.0
## How far the feet are below the surface when afloat, metres.
@export var fltSwimDepth: float = 1.45
## The highest edge over the water it can climb out onto, metres. Piers, quays and country banks
## are about 1.7; the parapet along the city's waterfront is about 2.6.
@export var fltClimbReach: float = 1.95
@export var fltClimbTime: float = 0.9

# --- inputs ---
## Where to go, in the world (length up to 1).
var vc3Move: Vector3 = Vector3.ZERO
var bolRun: bool = false
var bolJump: bool = false
## func(vc3At: Vector3) -> float: the water's height at a spot, or NAN. Unset: no water.
var cbWaterHeight: Callable = Callable()

## Water deeper than this over the feet is swum in, and shallower than the second walked, metres.
const FLT_SWIM_FROM: float = 0.9
const FLT_SWIM_TO: float = 0.7

var bolSwimming: bool = false
var bolClimbing: bool = false
## True while swimming against something too high to climb.
var bolBankTooHigh: bool = false
var fltWaterY: float = NAN
var nodModel: Node3D
var nodShape: CollisionShape3D
var fltHeading: float = 0.0
var fltSpeed: float = 0.0
var _fltStride: float = 0.0
var _arrLimbs: Array[Node3D] = []
var _trnModel: Transform3D = Transform3D.IDENTITY
var _fltTime: float = 0.0
## 0 treading water, upright, to 1 stretched out.
var _fltProne: float = 0.0
var _fltClimb: float = 0.0
var _vc3ClimbFrom: Vector3 = Vector3.ZERO
var _vc3ClimbTo: Vector3 = Vector3.ZERO


func _ready() -> void:
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	for nodChild: Node in get_children():
		if nodChild is Node3D and not nodChild is CollisionShape3D:
			nodModel = nodChild as Node3D
			_trnModel = nodModel.transform
			break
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
	bolClimbing = false
	_set_swimming(false)
	reset_physics_interpolation()


## The floating origin moved everything by -vc3Offset.
func shift(vc3Offset: Vector3) -> void:
	_vc3ClimbFrom -= vc3Offset
	_vc3ClimbTo -= vc3Offset


func _physics_process(fltDelta: float) -> void:
	if bolClimbing:
		_climb(fltDelta)
		return
	_find_water()
	if bolSwimming:
		_swim(fltDelta)
		return
	var bolFloor: bool = is_on_floor()
	var vc3Flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var vc3Want: Vector3 = vc3Move.limit_length(1.0) * (fltRunSpeed if bolRun else fltWalkSpeed)
	if bolFloor and not is_nan(fltWaterY):
		vc3Want *= remap(clampf(fltWaterY - global_position.y, 0.2, FLT_SWIM_FROM), 0.2, FLT_SWIM_FROM, 1.0, 0.45) # Wading.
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


# ---------------------------------------------------------------- swimming

## Whether it is in water deep enough to swim in.
func _find_water() -> void:
	fltWaterY = cbWaterHeight.call(global_position) if cbWaterHeight.is_valid() else NAN
	var fltDeep: float = 0.0 if is_nan(fltWaterY) else fltWaterY - global_position.y
	if bolSwimming:
		if fltDeep < FLT_SWIM_TO:
			_set_swimming(false)
	elif fltDeep > FLT_SWIM_FROM and _open_above(fltWaterY):
		_set_swimming(true)


## False in a tunnel under the water: something solid between the body and the surface.
func _open_above(fltSurface: float) -> bool:
	var vc3From: Vector3 = Vector3(global_position.x, minf(global_position.y + 1.0, fltSurface), global_position.z)
	return _ray(vc3From, Vector3(vc3From.x, fltSurface + 0.3, vc3From.z)).is_empty()


func _ray(vc3From: Vector3, vc3To: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, collision_mask, [get_rid()]))


func _set_swimming(bolOn: bool) -> void:
	bolBankTooHigh = false
	if bolOn == bolSwimming:
		return
	bolSwimming = bolOn
	if bolOn:
		motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		# The water breaks the fall.
		velocity = Vector3(velocity.x * 0.5, maxf(velocity.y, -6.0), velocity.z * 0.5)
		_fltProne = 0.0
		return
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	if nodModel != null:
		nodModel.transform = _trnModel


func _swim(fltDelta: float) -> void:
	_fltTime = fmod(_fltTime + fltDelta, 1000.0)
	var vc3Want: Vector3 = vc3Move.limit_length(1.0) * (fltSwimFastSpeed if bolRun else fltSwimSpeed)
	var vc3Flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(vc3Want, fltSwimAcceleration * fltDelta)
	var fltTo: float = fltWaterY - fltSwimDepth + sin(_fltTime * 1.7) * 0.04
	var fltUp: float = velocity.y + ((fltTo - global_position.y) * 14.0 - velocity.y * 7.0) * fltDelta
	velocity = Vector3(vc3Flat.x, fltUp, vc3Flat.z)
	move_and_slide()
	fltSpeed = Vector2(velocity.x, velocity.z).length()
	if vc3Move.length() > 0.1:
		fltHeading = lerp_angle(fltHeading, atan2(-vc3Move.x, -vc3Move.z), 1.0 - exp(-5.0 * fltDelta))
		rotation = Vector3(0.0, fltHeading, 0.0)
	_try_climb()
	if bolClimbing:
		return
	_swim_pose(fltDelta)


## Swimming against something, or up to the edge of a deck overhead (a pier): up onto it if its top
## is within reach and there is room there.
func _try_climb() -> void:
	bolBankTooHigh = false
	if vc3Move.length() < 0.3:
		return
	var vc3Way: Vector3 = Vector3.ZERO
	for intI: int in range(get_slide_collision_count()):
		if get_slide_collision(intI).get_collider() is CharacterBody3D:
			return # The jetski: that is got on, not climbed onto.
		var vc3Normal: Vector3 = get_slide_collision(intI).get_normal()
		var vc3Into: Vector3 = Vector3(-vc3Normal.x, 0.0, -vc3Normal.z).normalized()
		if absf(vc3Normal.y) < 0.5 and vc3Into.dot(vc3Move.normalized()) > 0.4:
			vc3Way = vc3Into
	bolBankTooHigh = vc3Way != Vector3.ZERO
	if not bolBankTooHigh:
		vc3Way = Vector3(vc3Move.x, 0.0, vc3Move.z).normalized()
	# A little back from the wall, so touching it doesn't count as being in the way.
	var trnFrom: Transform3D = global_transform.translated(-vc3Way * 0.05)
	for fltIn: float in [fltRadius + 0.35, fltRadius + 0.75]:
		var vc3Over: Vector3 = trnFrom.origin + vc3Way * fltIn
		var dicTop: Dictionary = _ray(Vector3(vc3Over.x, fltWaterY + fltClimbReach, vc3Over.z), Vector3(vc3Over.x, fltWaterY + 0.3, vc3Over.z))
		if dicTop.is_empty() or dicTop["collider"] is CharacterBody3D or (dicTop["normal"] as Vector3).y < cos(floor_max_angle):
			continue
		var vc3Rise: Vector3 = Vector3.UP * ((dicTop["position"] as Vector3).y + 0.05 - trnFrom.origin.y)
		if test_move(trnFrom, vc3Rise) or test_move(trnFrom.translated(vc3Rise), vc3Way * fltIn):
			continue
		bolBankTooHigh = false
		bolClimbing = true
		_fltClimb = 0.0
		_vc3ClimbFrom = trnFrom.origin
		_vc3ClimbTo = trnFrom.origin + vc3Rise + vc3Way * fltIn
		fltHeading = atan2(-vc3Way.x, -vc3Way.z)
		rotation = Vector3(0.0, fltHeading, 0.0)
		velocity = Vector3.ZERO
		fltSpeed = 0.0
		return


## Hauls itself out: up the side, then onto the top.
func _climb(fltDelta: float) -> void:
	_fltClimb = minf(_fltClimb + fltDelta / maxf(fltClimbTime, 0.05), 1.0)
	var fltUp: float = smoothstep(0.0, 0.7, _fltClimb)
	var fltOn: float = smoothstep(0.6, 1.0, _fltClimb)
	global_position = Vector3(lerpf(_vc3ClimbFrom.x, _vc3ClimbTo.x, fltOn), lerpf(_vc3ClimbFrom.y, _vc3ClimbTo.y, fltUp),
		lerpf(_vc3ClimbFrom.z, _vc3ClimbTo.z, fltOn))
	if nodModel != null:
		nodModel.transform = nodModel.transform.interpolate_with(_trnModel, 1.0 - exp(-10.0 * fltDelta))
	for intI: int in range(_arrLimbs.size()):
		if _arrLimbs[intI] != null: # Arms up on the edge, then down; the legs hang.
			_arrLimbs[intI].rotation.x = 0.0 if intI < 2 else lerpf(2.6, 0.0, fltUp)
	if _fltClimb >= 1.0:
		bolClimbing = false
		_set_swimming(false)


## Stretched out on the surface when moving, nearly upright when not; a front crawl.
func _swim_pose(fltDelta: float) -> void:
	_fltProne = lerpf(_fltProne, clampf(fltSpeed / fltSwimSpeed, 0.0, 1.0), 1.0 - exp(-4.0 * fltDelta))
	if nodModel != null:
		var basLean: Basis = Basis(Vector3.RIGHT, -lerpf(0.15, 1.45, _fltProne))
		nodModel.transform = Transform3D(basLean, Vector3(0.0, (fltSwimDepth - 0.12) * _fltProne, 0.8 * _fltProne)) * _trnModel
	_fltStride = wrapf(_fltStride + (2.0 + fltSpeed * 1.6) * fltDelta, 0.0, TAU)
	for intI: int in range(_arrLimbs.size()):
		if _arrLimbs[intI] == null:
			continue
		var fltHalf: float = 0.0 if intI % 2 == 0 else PI
		if intI < 2:
			_arrLimbs[intI].rotation.x = sin(_fltStride * 3.0 + fltHalf) * 0.3
		else:
			# Treading: sculling in front. Crawl: round and round.
			var fltRound: float = wrapf(_fltStride + fltHalf, 0.0, TAU)
			_arrLimbs[intI].rotation.x = lerpf(0.9 + sin(_fltStride * 2.0 + fltHalf) * 0.35, fltRound, _fltProne)

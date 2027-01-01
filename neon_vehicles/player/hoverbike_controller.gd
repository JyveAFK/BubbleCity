class_name HoverBikeController
extends CharacterBody3D
## The hoverbike (M5): a body floating on a spring over whatever is below it. Drifts with the
## clutch held, and has an upward thruster that runs for a set time (fltAllowThrust). From VehicleControllers'
## hoverbike.gd, in this project's coding rules, with these changes for the city: it is driven
## through its inputs (CityPlayer sets them), it finds the ground itself (no RayCast3D child),
## the spring follows slopes so it can float low enough for the drains, it floats over water,
## and only the model banks, so its shape never digs into a tunnel wall. However fast it comes down
## on water it stops at the surface, as there may be nothing solid below that. What running into things does
## to its speed is in HitFeel.
##
## Drop it in: set scnModel or add the model as a child (facing -Z, origin where the bike's
## middle is). It makes its own collision shape. Move it with teleport().

## It ran into something solid (once a wall, not for every tick it leans on it).
signal hit_wall(objHit: VehicleHit)

# In the game, handling/hoverbike.tres wins over the driving values below: change them there.
@export_group("Movement")
@export var fltMaxSpeed: float = 45.0
@export var fltBoostMultiplier: float = 1.6
@export_range(0.0, 1.0) var fltReverseShare: float = 0.3    # of top speed, backwards
@export var fltAcceleration: float = 20.0
@export var fltDeceleration: float = 10.0
@export var fltBraking: float = 32.0            # throttle against the way it moves
@export var fltGravity: float = 25.0
@export var fltAirGravityMultiplier: float = 1.5

@export_group("Hover")
@export var fltHoverHeight: float = 1.1         # the body's middle over the ground, metres
@export var fltHoverReach: float = 2.6          # the spring works up to this far from the ground
@export var fltSpring: float = 45.0
@export var fltDamper: float = 11.0
@export var fltMaxLift: float = 140.0           # m/s², so a hard landing doesn't fling it

@export_group("Steering")
@export var fltTurnSpeed: float = 3.0           # rad/s when slow
@export var fltTurnShareFast: float = 0.3       # share left at top speed
@export var fltClutchTurn: float = 2.5
@export var fltAirControl: float = 0.4
@export var fltBankDeg: float = 25.0
@export var fltClutchBlend: float = 4.0         # how fast the slide turns into the new heading

@export_group("Thruster")
@export var fltThrustSpeed: float = 18.0
## -1: Space does nothing. 0: Space jumps. Above 0: how long the thruster can be held, seconds.
@export var fltAllowThrust: float = 100.0
@export var fltThrustRefill: float = 3.0        # seconds from empty to full, once landed
@export var fltJumpSpeed: float = 12.0          # m/s, when fltAllowThrust is 0

@export_group("Setup")
@export var scnModel: PackedScene
@export var vc3Size: Vector3 = Vector3(0.8, 0.8, 2.2)
@export_flags_3d_physics var intGroundMask: int = 1
## func(vc3At: Vector3) -> float: the water's height under a spot, or NAN. Unset: no water.
var cbWaterHeight: Callable = Callable()

## Falling onto water it goes no lower than this over the surface, metres.
const FLT_OVER_WATER: float = 0.3
## Knocked (knock()): how fast its spin and its slide die away, radians and metres a second squared.
const FLT_SPIN_SLOWS: float = 5.0
const FLT_SLIDE_SLOWS: float = 8.0

# --- inputs ---
var fltThrottle: float = 0.0                    # -1 .. 1
var fltSteer: float = 0.0                       # -1 left .. 1 right
var bolBoost: bool = false
var bolClutch: bool = false
var bolThrust: bool = false

# --- state ---
var nodShape: CollisionShape3D
var nodModel: Node3D
var bolGrounded: bool = false
var fltSpeed: float = 0.0                       # along the bike, m/s
var fltHeading: float = 0.0                     # radians about Y
var fltThrustLeft: float = 0.0                  # seconds
var _bolJumping: bool = false                   # on the way up from a jump
var _bolThrustHeld: bool = false                # Space was down last tick, so it is no new jump
var _fltWaterY: float = NAN                     # NAN: none here, or it is in a tunnel under it
var _fltSteerSmooth: float = 0.0
var _fltBank: float = 0.0
var _fltPitch: float = 0.0
var _bolSliding: bool = false
var _vc3Slide: Vector3 = Vector3.ZERO
var _fltGroundY: float = 0.0
var _bolKnocked: bool = false
var _fltKnockSpin: float = 0.0
var _vc3Normal: Vector3 = Vector3.UP
var _objWall: WallTouch = WallTouch.new()


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	fltHeading = rotation.y
	fltThrustLeft = maxf(fltAllowThrust, 0.0)
	if scnModel != null:
		nodModel = scnModel.instantiate() as Node3D
		add_child(nodModel)
	else:
		for nodChild: Node in get_children():
			if nodChild is Node3D and not nodChild is CollisionShape3D:
				nodModel = nodChild as Node3D
				break
	nodShape = CollisionShape3D.new()
	var resBox: BoxShape3D = BoxShape3D.new()
	resBox.size = vc3Size
	nodShape.shape = resBox
	add_child(nodShape)


## Puts the bike on the ground at trnTo's origin, stopped, facing the same way.
func teleport(trnTo: Transform3D) -> void:
	fltHeading = atan2(trnTo.basis.z.x, trnTo.basis.z.z)
	global_transform = Transform3D(Basis(Vector3.UP, fltHeading), trnTo.origin + Vector3.UP * fltHoverHeight)
	velocity = Vector3.ZERO
	fltSpeed = 0.0
	_fltSteerSmooth = 0.0
	_bolSliding = false
	_bolJumping = false
	_bolKnocked = false
	_objWall.forget()
	reset_physics_interpolation()


## What it stands on or is close over has moved: goes along by vc3By and turns fltTurn (radians), without that being speed of its own (BlimpDeck).
func carry(vc3By: Vector3, fltTurn: float) -> void:
	global_position += vc3By
	if is_zero_approx(fltTurn):
		return
	fltHeading = wrapf(fltHeading + fltTurn, -PI, PI)
	rotation = Vector3(0.0, fltHeading, 0.0)
	velocity = velocity.rotated(Vector3.UP, fltTurn)
	_vc3Slide = _vc3Slide.rotated(Vector3.UP, fltTurn)


## Hit by something: changes its speed by vc3Change (m/s) and sets it spinning (radians a second, left
## is positive). It slides and spins with nobody steering until both have died away.
func knock(vc3Change: Vector3, fltSpin: float) -> void:
	_bolKnocked = true
	_fltKnockSpin = fltSpin
	_bolSliding = false
	velocity += Vector3(vc3Change.x, 0.0, vc3Change.z)


## Pushed aside by something, but not out of control: changes its speed by vc3Change (m/s).
func nudge(vc3Change: Vector3) -> void:
	velocity += Vector3(vc3Change.x, 0.0, vc3Change.z)


func is_knocked() -> bool:
	return _bolKnocked


func _physics_process(fltDelta: float) -> void:
	_find_ground()
	if _bolKnocked:
		_spin_out(fltDelta)
	else:
		_thrust(fltDelta)
		_turn(fltDelta)
		_move(fltDelta)
	_hover(fltDelta)
	_stop_at_water(fltDelta)
	move_and_slide()
	_run_into_walls(fltDelta)
	fltSpeed = -velocity.dot(global_basis.z)
	_pose(fltDelta)


func _find_ground() -> void:
	bolGrounded = false
	_vc3Normal = Vector3.UP
	var vc3From: Vector3 = global_position
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3From, vc3From + Vector3.DOWN * fltHoverReach,
		intGroundMask, [get_rid()])
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
	if not dicHit.is_empty() and (dicHit["normal"] as Vector3).y > 0.3:
		bolGrounded = true
		_fltGroundY = (dicHit["position"] as Vector3).y
		_vc3Normal = dicHit["normal"]
	_fltWaterY = cbWaterHeight.call(vc3From) if cbWaterHeight.is_valid() else NAN
	if not is_nan(_fltWaterY) and vc3From.y < _fltWaterY and not _open_above(_fltWaterY):
		_fltWaterY = NAN
	if not is_nan(_fltWaterY) and vc3From.y - _fltWaterY < fltHoverReach and (not bolGrounded or _fltWaterY > _fltGroundY):
		bolGrounded = true
		_fltGroundY = _fltWaterY
		_vc3Normal = Vector3.UP


## False in a tunnel under the water: something solid between the bike and the surface.
func _open_above(fltSurface: float) -> bool:
	var vc3From: Vector3 = global_position
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3From, Vector3(vc3From.x, fltSurface + 0.1, vc3From.z),
		intGroundMask, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(prmRay).is_empty()


## The spring alone can't stop a long fall before the bike is deep under water, where there may be no
## bed to land on. This does, at the surface.
func _stop_at_water(fltDelta: float) -> void:
	if is_nan(_fltWaterY):
		return
	if global_position.y < _fltWaterY:
		# It came in over the bank, from beside the water to under its surface in one tick.
		global_position.y = _fltWaterY + FLT_OVER_WATER
		velocity.y = maxf(velocity.y, 0.0)
		return
	var fltOver: float = global_position.y - _fltWaterY
	velocity.y = maxf(velocity.y, (minf(fltOver, FLT_OVER_WATER) - fltOver) / fltDelta)


## move_and_slide leaves a floating body's velocity as it was, so against a wall the bike would keep
## its whole speed and stay pinned there until that ran down. This turns it along whatever it hit, and
## takes off what HitFeel says.
func _run_into_walls(fltDelta: float) -> void:
	_objWall.age(fltDelta)
	var bolHit: bool = false
	for intI: int in range(get_slide_collision_count()):
		var objTouch: KinematicCollision3D = get_slide_collision(intI)
		var vc3Normal: Vector3 = objTouch.get_normal()
		if absf(vc3Normal.y) >= 0.7: # The ground, not a wall.
			velocity += vc3Normal * maxf(-velocity.dot(vc3Normal), 0.0)
			bolHit = true
			continue
		var vc3Moving: Vector3 = WallTouch.moving(objTouch)
		if (velocity - vc3Moving).dot(vc3Normal) >= 0.0:
			continue
		bolHit = true
		var objHit: VehicleHit = _objWall.meet(HitFeel.current(), velocity - vc3Moving, objTouch)
		velocity = HitFeel.current().slide(velocity - vc3Moving, vc3Normal, objHit != null) + vc3Moving
		if objHit != null:
			hit_wall.emit(objHit)
	if bolHit and _bolSliding:
		_vc3Slide = Vector3(velocity.x, 0.0, velocity.z)


## Space: nothing, a jump, or the thruster and the time it has left (fltAllowThrust).
func _thrust(fltDelta: float) -> void:
	if bolThrust and fltThrustLeft > 0.0:
		fltThrustLeft = maxf(0.0, fltThrustLeft - fltDelta)
	elif not bolThrust and bolGrounded: # Only once landed, or tapping Space would keep it up for good.
		fltThrustLeft += fltAllowThrust * fltDelta / maxf(fltThrustRefill, 0.01)
	fltThrustLeft = clampf(fltThrustLeft, 0.0, maxf(fltAllowThrust, 0.0))
	if is_zero_approx(fltAllowThrust) and bolThrust and not _bolThrustHeld and bolGrounded:
		_bolJumping = true
		velocity.y = maxf(velocity.y, 0.0) + fltJumpSpeed
	_bolThrustHeld = bolThrust
	_bolJumping = _bolJumping and velocity.y > 0.0
	if _bolJumping:
		bolGrounded = false # Or the spring would hold it down.


func _turn(fltDelta: float) -> void:
	var fltTop: float = fltMaxSpeed * (fltBoostMultiplier if bolBoost else 1.0)
	_fltSteerSmooth = lerpf(_fltSteerSmooth, fltSteer, _ease(10.0, fltDelta))
	var fltRate: float = fltTurnSpeed * lerpf(1.0, fltTurnShareFast, clampf(velocity.length() / fltTop, 0.0, 1.0))
	if not bolGrounded:
		fltRate *= fltAirControl
	elif bolClutch:
		fltRate *= fltClutchTurn
	fltHeading = wrapf(fltHeading - _fltSteerSmooth * fltRate * fltDelta, -PI, PI)
	if not bolClutch and fltThrottle >= 0.0:
		fltHeading = wrapf(fltHeading + HitFeel.current().swing(-Basis(Vector3.UP, fltHeading).z, _objWall.vc3Facing, velocity.length(), fltSteer, fltDelta), -PI, PI)
	rotation = Vector3(0.0, fltHeading, 0.0)


func _move(fltDelta: float) -> void:
	var fltBoosted: float = fltBoostMultiplier if bolBoost else 1.0
	var fltTop: float = fltMaxSpeed * (fltBoosted if fltThrottle >= 0.0 else fltReverseShare)
	# Against a wall it goes along that instead of where it points, and slower the more it points into it.
	var fltGear: float = -1.0 if fltThrottle < 0.0 else 1.0
	var vc3Way: Vector3 = HitFeel.current().way_along(-global_basis.z * fltGear, _objWall.vc3Facing) * fltGear
	fltTop *= vc3Way.length()
	var vc3Forward: Vector3 = vc3Way.normalized() if vc3Way.length() > 0.01 else -global_basis.z
	var vc3Flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if not bolGrounded or is_thrusting():
		_bolSliding = false
		# With no throttle it keeps its speed through the air.
		if absf(fltThrottle) > 0.05:
			vc3Flat = vc3Flat.move_toward(vc3Forward * fltThrottle * fltTop, fltAcceleration * fltBoosted * fltAirControl * fltDelta)
	elif bolClutch:
		# Zero friction: it coasts the way it was going while the nose turns.
		if not _bolSliding:
			_bolSliding = true
			_vc3Slide = vc3Flat
		vc3Flat = _vc3Slide
	elif _bolSliding:
		# Clutch out: the old momentum bends round to the new heading.
		var fltKept: float = _vc3Slide.length()
		vc3Flat = vc3Flat.lerp(vc3Forward * fltKept, _ease(fltClutchBlend, fltDelta))
		if fltKept < 0.5 or vc3Flat.length() < 0.5 or vc3Flat.angle_to(vc3Forward) < 0.05:
			_bolSliding = false
	else:
		var fltAlong: float = vc3Flat.dot(vc3Forward)
		if absf(fltThrottle) > 0.05:
			var fltRate: float = fltAcceleration * fltBoosted
			if absf(fltAlong) > 0.5 and signf(fltThrottle) != signf(fltAlong):
				fltRate = fltBraking
			fltAlong = move_toward(fltAlong, fltThrottle * fltTop, fltRate * fltDelta)
		else:
			fltAlong = move_toward(fltAlong, 0.0, fltDeceleration * fltDelta)
		vc3Flat = vc3Flat.lerp(vc3Forward * fltAlong, _ease(15.0, fltDelta))
	velocity = Vector3(vc3Flat.x, velocity.y, vc3Flat.z)


func _spin_out(fltDelta: float) -> void:
	bolThrust = false
	_fltSteerSmooth = 0.0
	fltHeading = wrapf(fltHeading + _fltKnockSpin * fltDelta, -PI, PI)
	rotation = Vector3(0.0, fltHeading, 0.0)
	_fltKnockSpin = move_toward(_fltKnockSpin, 0.0, FLT_SPIN_SLOWS * fltDelta)
	var vc3Flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if bolGrounded:
		vc3Flat = vc3Flat.move_toward(Vector3.ZERO, FLT_SLIDE_SLOWS * fltDelta)
	velocity = Vector3(vc3Flat.x, velocity.y, vc3Flat.z)
	_bolKnocked = not is_zero_approx(_fltKnockSpin) or (bolGrounded and vc3Flat.length() > 0.5)


func is_thrusting() -> bool:
	return bolThrust and fltThrustLeft > 0.0


func _hover(fltDelta: float) -> void:
	if is_thrusting():
		velocity.y = move_toward(velocity.y, fltThrustSpeed, fltAcceleration * 2.0 * fltDelta)
		return
	if not bolGrounded:
		velocity.y -= (fltGravity if velocity.y > 0.0 else fltGravity * fltAirGravityMultiplier) * fltDelta
		return
	# The ground's own rise or fall under the bike at this speed, so slopes don't drag it down.
	var fltSlope: float = -(_vc3Normal.x * velocity.x + _vc3Normal.z * velocity.z) / _vc3Normal.y
	var fltGap: float = fltHoverHeight - (global_position.y - _fltGroundY)
	var fltLift: float = clampf(fltGap * fltSpring - (velocity.y - fltSlope) * fltDamper, -fltGravity * fltAirGravityMultiplier, fltMaxLift)
	velocity.y += fltLift * fltDelta


## Banks the model into the turn and tips it with the slope (the shape stays level).
func _pose(fltDelta: float) -> void:
	if nodModel == null:
		return
	_fltBank = lerpf(_fltBank, -_fltSteerSmooth * deg_to_rad(fltBankDeg), _ease(8.0, fltDelta))
	var fltTip: float = asin(clampf(-_vc3Normal.dot(-global_basis.z), -1.0, 1.0)) if bolGrounded else 0.0
	_fltPitch = lerpf(_fltPitch, fltTip, _ease(8.0, fltDelta))
	nodModel.rotation = Vector3(_fltPitch, 0.0, _fltBank)


static func _ease(fltRate: float, fltDelta: float) -> float:
	return 1.0 - exp(-fltRate * fltDelta)

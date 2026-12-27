class_name HoverBikeController
extends CharacterBody3D
## The hoverbike (M5): a body floating on a spring over whatever is below it. Drifts with the
## clutch held, and has an upward thruster with a little fuel. From VehicleControllers'
## hoverbike.gd, in this project's coding rules, with these changes for the city: it is driven
## through its inputs (CityPlayer sets them), it finds the ground itself (no RayCast3D child),
## the spring follows slopes so it can float low enough for the drains, it floats over water,
## and only the model banks, so its shape never digs into a tunnel wall.
##
## Drop it in: set scnModel or add the model as a child (facing -Z, origin where the bike's
## middle is). It makes its own collision shape. Move it with teleport().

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
@export var fltMaxFuel: float = 2.0             # seconds
@export var fltFuelRecharge: float = 0.8

@export_group("Setup")
@export var scnModel: PackedScene
@export var vc3Size: Vector3 = Vector3(0.8, 0.8, 2.2)
@export_flags_3d_physics var intGroundMask: int = 1
## func(vc3At: Vector3) -> float: the water's height under a spot, or NAN. Unset: no water.
var cbWaterHeight: Callable = Callable()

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
var fltFuel: float = 2.0
var _fltSteerSmooth: float = 0.0
var _fltBank: float = 0.0
var _fltPitch: float = 0.0
var _bolSliding: bool = false
var _vc3Slide: Vector3 = Vector3.ZERO
var _fltGroundY: float = 0.0
var _vc3Normal: Vector3 = Vector3.UP


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	fltHeading = rotation.y
	fltFuel = fltMaxFuel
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
	reset_physics_interpolation()


func _physics_process(fltDelta: float) -> void:
	_find_ground()
	_turn(fltDelta)
	_move(fltDelta)
	_hover(fltDelta)
	move_and_slide()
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
	if cbWaterHeight.is_valid():
		var fltWater: float = cbWaterHeight.call(vc3From)
		if not is_nan(fltWater) and vc3From.y - fltWater < fltHoverReach and (not bolGrounded or fltWater > _fltGroundY):
			bolGrounded = true
			_fltGroundY = fltWater
			_vc3Normal = Vector3.UP


func _turn(fltDelta: float) -> void:
	var fltTop: float = fltMaxSpeed * (fltBoostMultiplier if bolBoost else 1.0)
	_fltSteerSmooth = lerpf(_fltSteerSmooth, fltSteer, _ease(10.0, fltDelta))
	var fltRate: float = fltTurnSpeed * lerpf(1.0, fltTurnShareFast, clampf(velocity.length() / fltTop, 0.0, 1.0))
	if not bolGrounded:
		fltRate *= fltAirControl
	elif bolClutch:
		fltRate *= fltClutchTurn
	fltHeading = wrapf(fltHeading - _fltSteerSmooth * fltRate * fltDelta, -PI, PI)
	rotation = Vector3(0.0, fltHeading, 0.0)


func _move(fltDelta: float) -> void:
	if bolThrust and fltFuel > 0.0:
		fltFuel = maxf(0.0, fltFuel - fltDelta)
	elif not bolThrust:
		fltFuel = minf(fltMaxFuel, fltFuel + fltFuelRecharge * fltDelta)
	var vc3Forward: Vector3 = -global_basis.z
	var fltBoosted: float = fltBoostMultiplier if bolBoost else 1.0
	var fltTop: float = fltMaxSpeed * (fltBoosted if fltThrottle >= 0.0 else fltReverseShare)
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


func is_thrusting() -> bool:
	return bolThrust and fltFuel > 0.0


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

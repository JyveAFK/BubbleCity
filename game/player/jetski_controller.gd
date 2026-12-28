class_name JetskiController
extends CharacterBody3D
## The jetski: floats on the water, slides a little wide in turns, leans into them, lifts its nose
## at speed and leaves a wake (JetskiWake) and spray. CityPlayer sets the inputs. It only goes on
## water: run up a beach it grinds to a stop, and can back off again.
##
## Drop it in: set scnModel or add the model as a child (facing -Z, origin in the middle at the
## waterline). It makes its own collision shape. Set cbWaterHeight. Move it with teleport().

## Run aground, it can push itself off towards water no further away than this, metres.
const FLT_BACK_OFF: float = 8.0

## It ran into something solid (once a wall, not for every tick it leans on it). What that does to its
## speed is in HitFeel.
signal hit_wall(objHit: VehicleHit)

# In the game, handling/jetski.tres wins over the driving values below: change them there.
@export_group("Movement")
@export var fltMaxSpeed: float = 26.0
@export var fltBoostMultiplier: float = 1.45
@export_range(0.0, 1.0) var fltReverseShare: float = 0.2    # of top speed, backwards
@export var fltAcceleration: float = 11.0
@export var fltDrag: float = 4.5                # slowing with no throttle
@export var fltBraking: float = 14.0            # throttle against the way it moves
@export var fltAgroundDrag: float = 40.0        # slowing on a beach
@export var fltGrip: float = 2.2                # how fast a slide turns into the new heading
@export var fltGravity: float = 14.0

@export_group("Steering")
@export var fltTurnSpeed: float = 1.7           # rad/s
@export var fltTurnShareFast: float = 0.55      # share left at top speed
@export var fltBankDeg: float = 26.0

@export_group("Floating")
@export var fltSpring: float = 40.0
@export var fltDamper: float = 9.0
@export var fltBob: float = 0.11                # metres up and down when still
@export var fltBounce: float = 0.16             # metres it skips up off the waves at top speed
@export var fltNoseUpDeg: float = 7.0           # at top speed

@export_group("Setup")
@export var scnModel: PackedScene
## With the rider, so it doesn't fit under a pier; and how tall it is without.
@export var vc3Size: Vector3 = Vector3(1.0, 1.4, 2.8)
@export var fltEmptyHeight: float = 0.8
## How far the hull goes under the water, metres.
@export var fltDraught: float = 0.15
## func(vc3At: Vector3) -> float: the water's height under a spot, or NAN.
var cbWaterHeight: Callable = Callable()

# --- inputs ---
var fltThrottle: float = 0.0                    # -1 .. 1
var fltSteer: float = 0.0                       # -1 left .. 1 right
var bolBoost: bool = false
## Off: it stays where it is and only bobs. Change it with set_live().
var bolLive: bool = false

# --- state ---
var nodShape: CollisionShape3D
var nodModel: Node3D
var nodWake: JetskiWake
var nodSpray: GPUParticles3D
var bolAfloat: bool = false
var fltSpeed: float = 0.0                       # along the jetski, m/s
var fltHeading: float = 0.0                     # radians about Y
var _fltSteerSmooth: float = 0.0
var _fltBank: float = 0.0
var _fltNose: float = 0.0
var _fltTime: float = 0.0
var _objWall: WallTouch = WallTouch.new()


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0 # Or, resting on a gentle beach, it sticks there and can't back off.
	fltHeading = rotation.y
	if scnModel != null:
		nodModel = scnModel.instantiate() as Node3D
		add_child(nodModel)
	else:
		for nodChild: Node in get_children():
			if nodChild is Node3D and not nodChild is CollisionShape3D:
				nodModel = nodChild as Node3D
				break
	nodShape = CollisionShape3D.new()
	nodShape.shape = BoxShape3D.new()
	add_child(nodShape)
	set_live(bolLive)
	nodSpray = JetskiWake.make_spray()
	nodSpray.position = Vector3(0.0, 0.05, vc3Size.z * 0.5)
	add_child(nodSpray)
	nodWake = JetskiWake.new()
	nodWake.name = "Wake"
	add_child(nodWake)


## Puts the jetski on the water: its waterline at trnTo's origin, stopped, facing the same way.
func teleport(trnTo: Transform3D) -> void:
	fltHeading = atan2(trnTo.basis.z.x, trnTo.basis.z.z)
	global_transform = Transform3D(Basis(Vector3.UP, fltHeading), trnTo.origin)
	stop()
	nodWake.clear()
	reset_physics_interpolation()


## Someone gets on, or off.
func set_live(bolOn: bool) -> void:
	bolLive = bolOn
	if not bolOn:
		stop()
	var fltHeight: float = vc3Size.y if bolOn else fltEmptyHeight
	(nodShape.shape as BoxShape3D).size = Vector3(vc3Size.x, fltHeight, vc3Size.z)
	nodShape.position = Vector3(0.0, fltHeight * 0.5 - fltDraught, 0.0)


func stop() -> void:
	velocity = Vector3.ZERO
	fltThrottle = 0.0
	fltSteer = 0.0
	fltSpeed = 0.0
	_fltSteerSmooth = 0.0
	_objWall.forget()


## The floating origin moved everything by -vc3Offset: the wake too.
func shift(vc3Offset: Vector3) -> void:
	nodWake.shift(vc3Offset)
	nodSpray.restart()


func _physics_process(fltDelta: float) -> void:
	if not visible:
		return
	_fltTime = fmod(_fltTime + fltDelta, 1000.0)
	if bolLive:
		_move(fltDelta)
	_pose(fltDelta)
	var bolWash: bool = bolLive and bolAfloat and absf(fltSpeed) > 2.0
	nodSpray.emitting = bolWash and fltSpeed > 5.0
	nodSpray.amount_ratio = clampf(fltSpeed / fltMaxSpeed, 0.1, 1.0)
	nodWake.track(fltDelta, bolWash, global_position + global_basis.z * (vc3Size.z * 0.4), global_basis.x, absf(fltSpeed) / fltMaxSpeed)


func _move(fltDelta: float) -> void:
	var fltWater: float = cbWaterHeight.call(global_position) if cbWaterHeight.is_valid() else NAN
	bolAfloat = not is_nan(fltWater) and global_position.y < fltWater + 0.4
	var fltBoosted: float = fltBoostMultiplier if bolBoost and fltThrottle > 0.0 else 1.0
	var fltTop: float = fltMaxSpeed * (fltBoosted if fltThrottle >= 0.0 else fltReverseShare)
	var vc3Flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	# It steers with its jet: hardly at all when still with no throttle.
	_fltSteerSmooth = lerpf(_fltSteerSmooth, fltSteer, _ease(5.0, fltDelta))
	var fltWay: float = clampf(maxf(vc3Flat.length() / 6.0, absf(fltThrottle) * 0.6), 0.2, 1.0)
	var fltRate: float = fltTurnSpeed * fltWay * lerpf(1.0, fltTurnShareFast, clampf(vc3Flat.length() / fltMaxSpeed, 0.0, 1.0))
	fltHeading = wrapf(fltHeading - _fltSteerSmooth * fltRate * fltDelta, -PI, PI)
	if fltThrottle >= 0.0:
		fltHeading = wrapf(fltHeading + HitFeel.current().swing(-Basis(Vector3.UP, fltHeading).z, _objWall.vc3Facing, vc3Flat.length(), fltSteer, fltDelta), -PI, PI)
	rotation = Vector3(0.0, fltHeading, 0.0)
	# Against a wall it goes along that instead of where it points, and slower the more it points into it.
	var fltGear: float = -1.0 if fltThrottle < 0.0 else 1.0
	var vc3Way: Vector3 = HitFeel.current().way_along(-global_basis.z * fltGear, _objWall.vc3Facing) * fltGear
	fltTop *= vc3Way.length()
	var vc3Forward: Vector3 = vc3Way.normalized() if vc3Way.length() > 0.01 else -global_basis.z
	var fltAlong: float = vc3Flat.dot(vc3Forward)
	var fltPower: float = fltThrottle
	if not bolAfloat:
		# Aground, or in the air: only enough push to get back to water close by that way.
		fltTop = minf(fltTop, 2.0)
		if not cbWaterHeight.is_valid() or is_nan(cbWaterHeight.call(global_position + vc3Forward * signf(fltThrottle) * FLT_BACK_OFF)):
			fltPower = 0.0
	if absf(fltPower) > 0.05:
		var fltPush: float = fltAcceleration * fltBoosted
		if absf(fltAlong) > 0.5 and signf(fltPower) != signf(fltAlong):
			fltPush = fltBraking
		elif absf(fltAlong) > fltTop:
			fltPush = fltDrag if bolAfloat else fltAgroundDrag
		fltAlong = move_toward(fltAlong, fltPower * fltTop, fltPush * fltDelta)
	else:
		fltAlong = move_toward(fltAlong, 0.0, (fltDrag if bolAfloat else fltAgroundDrag) * fltDelta)
	vc3Flat = vc3Flat.lerp(vc3Forward * fltAlong, _ease(fltGrip, fltDelta)) if bolAfloat else vc3Forward * fltAlong
	# The slide dies away, but the push along the hull is felt at once.
	vc3Flat += vc3Forward * (fltAlong - vc3Flat.dot(vc3Forward))
	var fltUp: float = velocity.y
	if bolAfloat:
		fltUp += ((fltWater - global_position.y) * fltSpring - fltUp * fltDamper) * fltDelta
	elif get_slide_collision_count() > 0:
		fltUp = -1.0 # Resting on the ground: just held down on it.
	else:
		fltUp -= fltGravity * fltDelta
	velocity = Vector3(vc3Flat.x, fltUp, vc3Flat.z)
	move_and_slide()
	_run_into_walls(fltDelta)
	fltSpeed = -velocity.dot(global_basis.z)


## move_and_slide leaves a floating body's velocity as it was. This turns it along the wall it hit, and
## takes off what HitFeel says. Beaches and ramps are no walls: it runs up those.
func _run_into_walls(fltDelta: float) -> void:
	_objWall.age(fltDelta)
	for intI: int in range(get_slide_collision_count()):
		var objTouch: KinematicCollision3D = get_slide_collision(intI)
		var vc3Normal: Vector3 = objTouch.get_normal()
		var vc3Moving: Vector3 = WallTouch.moving(objTouch)
		if absf(vc3Normal.y) >= 0.7 or (velocity - vc3Moving).dot(vc3Normal) >= 0.0:
			continue
		var objHit: VehicleHit = _objWall.meet(HitFeel.current(), velocity - vc3Moving, objTouch)
		velocity = HitFeel.current().slide(velocity - vc3Moving, vc3Normal, objHit != null) + vc3Moving
		if objHit != null:
			hit_wall.emit(objHit)


## Bobs, leans and tips the model (the shape stays level).
func _pose(fltDelta: float) -> void:
	if nodModel == null:
		return
	var fltShare: float = clampf(absf(fltSpeed) / fltMaxSpeed, 0.0, 1.0)
	_fltBank = lerpf(_fltBank, -_fltSteerSmooth * deg_to_rad(fltBankDeg) * lerpf(0.25, 1.0, fltShare), _ease(6.0, fltDelta))
	_fltNose = lerpf(_fltNose, deg_to_rad(fltNoseUpDeg) * (fltShare + 0.4 * maxf(fltThrottle, 0.0) * (1.0 - fltShare)), _ease(3.0, fltDelta))
	# Slow swell when still: two waves that never quite meet, so it doesn't look like a machine.
	var fltSwell: float = sin(_fltTime * 1.7) * 0.7 + sin(_fltTime * 1.07 + 0.8) * 0.3
	# At speed it skips over the waves: up and slapped down again, nose first up, with a quick chop on top.
	var fltSkip: float = absf(sin(_fltTime * 4.6)) * (0.75 + 0.25 * sin(_fltTime * 1.9))
	var fltChop: float = sin(_fltTime * 13.0) * 0.6 + sin(_fltTime * 19.7) * 0.4
	var fltHop: float = fltBounce * fltShare * fltShare if bolAfloat else 0.0
	nodModel.position.y = fltSwell * fltBob * (1.0 - fltShare * 0.7) + (0.06 + fltChop * 0.03) * fltShare + fltSkip * fltHop
	nodModel.rotation = Vector3(_fltNose + sin(_fltTime * 1.3) * 0.045 * (1.0 - fltShare) + fltChop * 0.012 * fltShare + cos(_fltTime * 4.6) * signf(sin(_fltTime * 4.6)) * fltHop * 0.3,
		0.0, _fltBank + sin(_fltTime * 1.05) * 0.055 * (1.0 - fltShare * 0.6))


static func _ease(fltRate: float, fltDelta: float) -> float:
	return 1.0 - exp(-fltRate * fltDelta)

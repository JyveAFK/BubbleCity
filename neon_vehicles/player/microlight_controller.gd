class_name MicrolightController
extends CharacterBody3D
## The microlight: a hang glider's wing over a three-wheeled pod with an engine and a propeller. It
## rolls along the ground, takes off, flies, flares and lands again as often as you like. From
## VehicleControllers' glider_controller.gd (its microlight only), with the same way of flying: the
## airspeed follows the nose, it sinks along a glide polar, it turns by banking, and it trades speed
## for height. Changed for the city: it is a solid body that bumps along walls instead of only
## feeling the ground, it goes on after landing, it refuels standing on the ground, it brakes and
## backs up, and it is driven through its inputs (CityPlayer sets them). Its winds, thermals,
## launches on a cable and aerobatics are left out.
##
## Only the model banks and pitches; the shape stays level, so a wing tip never digs into a wall.
##
## Drop it in: set scnModel or add the model as a child (facing -Z, origin on the ground under the
## wheels). It makes its own collision shapes. Move it with teleport().

enum Phase { ROLLING, FLYING, IN_WATER }

const FLT_G: float = 9.81
## The nose's resting pitch with the bar left alone, radians.
const FLT_TRIM_PITCH: float = -0.04
## The solid parts: the pod with its wheels, the pilot and engine, and the wing. The round pod
## rolls over kerbs. Height is of its middle over the ground.
const FLT_POD_RADIUS: float = 0.45
const FLT_POD_LENGTH: float = 2.9
const VC3_PILOT_SIZE: Vector3 = Vector3(0.8, 1.2, 1.7)
const FLT_PILOT_HEIGHT: float = 1.4
const VC3_WING_SIZE: Vector3 = Vector3(9.6, 0.6, 3.0)
const FLT_WING_HEIGHT: float = 2.75
## The slowest it is left with after running into a wall in the air, so it can turn away, m/s.
const FLT_BUMP_SPEED: float = 5.0
## How far down it looks for the ground, for the wing's cushion of air, metres.
const FLT_CUSHION: float = 6.0
## How fast it slips sideways off a roof or ledge that only its wing has caught on, m/s.
const FLT_SLIP: float = 3.0
## Off its wheels and hardly moved in this long (seconds), the wing stops being solid for at least as
## long again, and until it is clear.
const FLT_WEDGED: float = 1.0
## Knocked (knock()): how fast its spin and its slide die away, radians and metres a second squared.
const FLT_SPIN_SLOWS: float = 5.0
const FLT_SLIDE_SLOWS: float = 8.0

## It ran into something solid (once a wall, not for every tick it leans on it). What that does to its
## speed is in HitFeel.
signal hit_wall(objHit: VehicleHit)

# In the game, handling/microlight.tres wins over the values below: change them there.
@export_group("Speeds and glide")
@export var fltStallSpeed: float = 9.0
@export var fltTrimSpeed: float = 13.0
@export var fltMaxSpeed: float = 26.0
@export var fltMinSink: float = 1.2
@export var fltBestSpeed: float = 12.0
@export var fltSinkGrowth: float = 0.02
@export var fltSpeedResponse: float = 1.0
@export var fltSpeedBleed: float = 4.0
@export var fltBankSinkPower: float = 1.5

@export_group("Engine")
@export var fltEngineClimb: float = 6.0
@export var fltEngineSpeed: float = 2.0
@export var fltFuelSeconds: float = 300.0
@export var fltRefuelSeconds: float = 10.0      # standing on the ground; 0: only when something fills it

@export_group("Handling")
@export var fltMaxBankDeg: float = 40.0
@export var fltBankRateDeg: float = 45.0
@export var fltMaxPitchDownDeg: float = 28.0
@export var fltMaxPitchUpDeg: float = 26.0
@export var fltDiveSpeedAngleDeg: float = 45.0
@export var fltPitchRateDeg: float = 40.0
@export var fltBuildUp: float = 6.0
@export var fltSettle: float = 1.5
@export var fltPitchReturnRateDeg: float = 9.0
@export var fltPitchReturnSettle: float = 0.45
@export var fltPitchReturnBuildUp: float = 1.5

@export_group("On the ground")
@export var fltTakeoffSpeed: float = 10.5
@export var fltRunAcceleration: float = 3.0
@export var fltRollDrag: float = 4.0
@export var fltBraking: float = 9.0
@export var fltReverseSpeed: float = 1.5
@export var fltGroundTurnSlow: float = 1.1
@export var fltGroundTurnRate: float = 0.4
@export var fltLaunchLift: float = 3.0
@export var fltLaunchGrace: float = 3.0

@export_group("Setup")
@export var scnModel: PackedScene
## How far it settles into the water, metres.
@export var fltFloatDepth: float = 0.6
## What counts as ground under it, for the wing's cushion of air.
@export_flags_3d_physics var intGroundMask: int = 1
## func(vc3At: Vector3) -> float: the water's height under a spot, or NAN. Unset: no water.
var cbWaterHeight: Callable = Callable()

# --- inputs ---
var fltBar: float = 0.0                         # -1 nose up, slower (brakes on the ground) .. 1 nose down, faster (rolls)
var fltSteer: float = 0.0                       # -1 left .. 1 right
var bolEngine: bool = false
var bolRun: bool = false                        # rolls on the ground, like the bar forward

## The wind (NewsWind): how it carries the microlight along, metres a second, and how fast it tips the wing, radians a second.
var vc3Wind: Vector3 = Vector3.ZERO
var fltGustRoll: float = 0.0

# --- state ---
var nodModel: Node3D
var nodWingShape: CollisionShape3D
var nodTrike: Node3D                            # the pod, which swings under the wing
var nodPropeller: Node3D
var matBlur: StandardMaterial3D
var enmPhase: Phase = Phase.ROLLING
var fltAirspeed: float = 0.0                    # m/s; below 0 rolling backwards
var fltHeading: float = 0.0                     # radians about Y
var fltBank: float = 0.0                        # positive leans right
var fltPitch: float = 0.0
var fltFuel: float = 0.0                        # seconds of engine left
var bolEngineOn: bool = false
var _fltRollRate: float = 0.0
var _fltPitchRate: float = 0.0
var _fltEnergyRate: float = 0.0                 # height gained a second by slowing down, eased
var _fltAirborne: float = 0.0                   # seconds since take-off
## The bar is still held from the run-up or from the air: ignored until let go.
var _bolBarHeld: bool = false
var _fltPropeller: float = 0.0
var _fltWedged: float = 0.0
var _vc3WedgedAt: Vector3 = Vector3.ZERO
var _bolKnocked: bool = false
var _fltKnockSpin: float = 0.0
var _vc3KnockSlide: Vector3 = Vector3.ZERO
var _objWall: WallTouch = WallTouch.new()


func _ready() -> void:
	floor_max_angle = deg_to_rad(55.0) # The round pod meets a kerb's edge at about 48 degrees.
	fltHeading = rotation.y
	fltFuel = fltFuelSeconds
	if scnModel != null:
		nodModel = scnModel.instantiate() as Node3D
		add_child(nodModel)
	else:
		for nodChild: Node in get_children():
			if nodChild is Node3D and not nodChild is CollisionShape3D:
				nodModel = nodChild as Node3D
				break
	if nodModel != null:
		nodTrike = nodModel.find_child("Trike", true, false) as Node3D
		nodPropeller = nodModel.find_child("Propeller", true, false) as Node3D
		var nodBlur: MeshInstance3D = nodModel.find_child("PropellerBlur", true, false) as MeshInstance3D
		if nodBlur != null:
			matBlur = nodBlur.get_active_material(0) as StandardMaterial3D
	var resPod: CapsuleShape3D = CapsuleShape3D.new()
	resPod.radius = FLT_POD_RADIUS
	resPod.height = FLT_POD_LENGTH
	var nodPod: CollisionShape3D = _add_shape(resPod, FLT_POD_RADIUS)
	nodPod.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	var resPilot: BoxShape3D = BoxShape3D.new()
	resPilot.size = VC3_PILOT_SIZE
	_add_shape(resPilot, FLT_PILOT_HEIGHT)
	var resWing: BoxShape3D = BoxShape3D.new()
	resWing.size = VC3_WING_SIZE
	nodWingShape = _add_shape(resWing, FLT_WING_HEIGHT)


func _add_shape(resShape: Shape3D, fltUp: float) -> CollisionShape3D:
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = resShape
	nodShape.position = Vector3(0.0, fltUp, 0.0)
	add_child(nodShape)
	return nodShape


## Puts it on its wheels at trnTo's origin, stopped and with a full tank, facing the same way.
func teleport(trnTo: Transform3D) -> void:
	fltHeading = atan2(trnTo.basis.z.x, trnTo.basis.z.z)
	global_transform = Transform3D(Basis(Vector3.UP, fltHeading), trnTo.origin + Vector3.UP * 0.05)
	if fltRefuelSeconds > 0.0:
		fltFuel = fltFuelSeconds
	stop()
	reset_physics_interpolation()


## Standing still on its wheels.
func stop() -> void:
	enmPhase = Phase.ROLLING
	velocity = Vector3.ZERO
	fltAirspeed = 0.0
	fltBank = 0.0
	fltPitch = 0.0
	fltBar = 0.0
	fltSteer = 0.0
	bolEngine = false
	bolRun = false
	bolEngineOn = false
	_fltRollRate = 0.0
	_fltPitchRate = 0.0
	_fltEnergyRate = 0.0
	_bolBarHeld = false
	_fltWedged = 0.0
	_bolKnocked = false
	_objWall.forget()
	if nodWingShape != null:
		nodWingShape.disabled = false
	_pose()


func is_flying() -> bool:
	return enmPhase == Phase.FLYING


## What it stands on or is close over has moved: goes along by vc3By and turns fltTurn (radians), without that being speed of its own (BlimpDeck).
func carry(vc3By: Vector3, fltTurn: float) -> void:
	global_position += vc3By
	if is_zero_approx(fltTurn):
		return
	fltHeading = wrapf(fltHeading + fltTurn, -PI, PI)
	rotation = Vector3(0.0, fltHeading, 0.0)
	velocity = velocity.rotated(Vector3.UP, fltTurn)
	_vc3WedgedAt += vc3By
	_vc3KnockSlide = _vc3KnockSlide.rotated(Vector3.UP, fltTurn)


## Hit by something: changes its speed by vc3Change (m/s) and sets it spinning (radians a second, left
## is positive). It slides and spins with nobody steering until both have died away.
func knock(vc3Change: Vector3, fltSpin: float) -> void:
	if enmPhase == Phase.IN_WATER:
		return
	_bolKnocked = true
	_fltKnockSpin = fltSpin
	_vc3KnockSlide = forward() * fltAirspeed + Vector3(vc3Change.x, 0.0, vc3Change.z)


## Pushed aside by something, but not out of control: changes its speed by vc3Change (m/s). It can only go
## the way it points, so the rest is just a shove.
func nudge(vc3Change: Vector3) -> void:
	if enmPhase != Phase.IN_WATER:
		fltAirspeed += vc3Change.dot(forward())
		move_and_collide(Vector3(vc3Change.x, 0.0, vc3Change.z) * 0.05)


func is_knocked() -> bool:
	return _bolKnocked


func _physics_process(fltDelta: float) -> void:
	_objWall.age(fltDelta)
	bolEngineOn = bolEngine and fltFuel > 0.0 and enmPhase != Phase.IN_WATER
	if bolEngineOn:
		fltFuel = maxf(fltFuel - fltDelta, 0.0)
	if absf(fltBar) < 0.05:
		_bolBarHeld = false
	match enmPhase:
		Phase.ROLLING when not _bolKnocked:
			_roll(fltDelta)
		Phase.FLYING when not _bolKnocked:
			_fly(fltDelta)
		Phase.ROLLING, Phase.FLYING:
			_spin_out(fltDelta)
		Phase.IN_WATER:
			_float(fltDelta)
	if enmPhase != Phase.IN_WATER:
		_free_wing(fltDelta)
		_look_for_water()
	_pose()


func _process(fltDelta: float) -> void:
	if nodPropeller == null or not visible:
		return
	var bolTurning: bool = bolEngineOn or (enmPhase == Phase.ROLLING and _wants_to_roll())
	_fltPropeller = lerpf(_fltPropeller, 70.0 if bolTurning and is_physics_processing() else 0.0, _ease(2.0 if bolTurning else 0.7, fltDelta))
	nodPropeller.rotate_object_local(Vector3.BACK, _fltPropeller * fltDelta)
	if matBlur != null:
		matBlur.albedo_color.a = clampf(_fltPropeller / 70.0, 0.0, 1.0) * 0.22


# ---------------------------------------------------------------- on the ground

## Knocked, on the ground or low in the air.
func _spin_out(fltDelta: float) -> void:
	_turn(_fltKnockSpin * fltDelta)
	_fltKnockSpin = move_toward(_fltKnockSpin, 0.0, FLT_SPIN_SLOWS * fltDelta)
	fltBank = lerpf(fltBank, 0.0, _ease(3.0, fltDelta))
	fltPitch = lerpf(fltPitch, _slope() if is_on_floor() else 0.0, _ease(6.0, fltDelta))
	if is_on_floor():
		_vc3KnockSlide = _vc3KnockSlide.move_toward(Vector3.ZERO, FLT_SLIDE_SLOWS * fltDelta)
	floor_snap_length = 0.35
	velocity = Vector3(_vc3KnockSlide.x, velocity.y - 2.0 * FLT_G * fltDelta if not is_on_floor() else -0.5, _vc3KnockSlide.z)
	move_and_slide()
	# What a wall or a barrier stops is gone.
	var vc3Real: Vector3 = get_real_velocity()
	_vc3KnockSlide = Vector3(vc3Real.x, 0.0, vc3Real.z).limit_length(_vc3KnockSlide.length())
	if not is_zero_approx(_fltKnockSpin) or (is_on_floor() and _vc3KnockSlide.length() > 0.5):
		return
	_bolKnocked = false
	fltAirspeed = maxf(_vc3KnockSlide.dot(forward()), 0.0)
	if is_on_floor():
		enmPhase = Phase.ROLLING


## Pushed along the ground: by the engine, or by the bar or the run key, which need no fuel.
func _wants_to_roll() -> bool:
	return bolEngineOn or bolRun or (fltBar > 0.05 and not _bolBarHeld)


func _roll(fltDelta: float) -> void:
	var bolPushed: bool = _wants_to_roll()
	if bolPushed:
		var fltTop: float = fltTakeoffSpeed + 0.5
		var fltPush: float = fltRunAcceleration * (1.5 if bolEngineOn else 1.0)
		if fltAirspeed < 0.0:
			fltPush = fltBraking
		elif fltAirspeed > fltTop:
			fltPush = fltRollDrag
		fltAirspeed = move_toward(fltAirspeed, fltTop, fltPush * fltDelta)
	elif fltBar < -0.05 and (fltAirspeed > 0.0 or not _bolBarHeld):
		# Brakes, and once it has stopped and S is pressed again, slowly backwards.
		if fltAirspeed > 0.0:
			fltAirspeed = move_toward(fltAirspeed, 0.0, fltBraking * fltDelta)
			_bolBarHeld = true
		else:
			fltAirspeed = move_toward(fltAirspeed, fltReverseSpeed * fltBar, fltRunAcceleration * fltDelta)
	else:
		fltAirspeed = move_toward(fltAirspeed, 0.0, fltRollDrag * fltDelta)
		if fltBar > 0.0 and is_zero_approx(fltAirspeed):
			_bolBarHeld = false # Landed with it held, and now stopped: it rolls again.
	var fltRate: float = lerpf(fltGroundTurnSlow, fltGroundTurnRate, clampf(absf(fltAirspeed) / fltTakeoffSpeed, 0.0, 1.0))
	_turn(-fltSteer * fltRate * clampf(fltAirspeed / 1.5, -1.0, 1.0) * fltDelta)
	fltBank = lerpf(fltBank, 0.0, _ease(3.0, fltDelta))
	fltPitch = lerpf(fltPitch, _slope(), _ease(6.0, fltDelta))
	var vc3Flat: Vector3 = forward() * fltAirspeed
	floor_snap_length = 0.35
	velocity = Vector3(vc3Flat.x, velocity.y - 2.0 * FLT_G * fltDelta if not is_on_floor() else -0.5, vc3Flat.z)
	move_and_slide()
	var vc3Wall: Vector3 = _in_the_way()
	if vc3Wall != Vector3.ZERO:
		var vc3Left: Vector3 = _run_into(vc3Wall, forward() * fltAirspeed)
		fltAirspeed = vc3Left.length() * signf(fltAirspeed)
		if fltAirspeed > 0.0:
			_turn(HitFeel.current().swing(forward(), vc3Wall, fltAirspeed, fltSteer, fltDelta))
	if bolPushed and fltAirspeed >= fltTakeoffSpeed and is_on_floor():
		_leave_ground(fltBar > 0.05)
		_fltAirborne = 0.0
	elif (not is_on_floor() and velocity.y < -3.0) or _wing_caught() != 0.0:
		# Off the edge of a roof or a quay: it glides away.
		_leave_ground(false)
		_fltAirborne = fltLaunchGrace
	elif is_on_floor() and absf(fltAirspeed) < 0.5 and not bolEngineOn and fltRefuelSeconds > 0.0:
		fltFuel = minf(fltFuel + fltFuelSeconds / maxf(fltRefuelSeconds, 0.1) * fltDelta, fltFuelSeconds)


func _leave_ground(bolHeld: bool) -> void:
	enmPhase = Phase.FLYING
	fltAirspeed = maxf(fltAirspeed, 0.0)
	_bolBarHeld = bolHeld
	_fltRollRate = 0.0
	_fltPitchRate = 0.0
	_fltEnergyRate = 0.0


## The floor's slope along the way it faces, radians.
func _slope() -> float:
	return asin(clampf(-get_floor_normal().dot(forward()), -1.0, 1.0)) if is_on_floor() else fltPitch


# ---------------------------------------------------------------- in the air

func _fly(fltDelta: float) -> void:
	_fltAirborne += fltDelta
	# Forward rolls you down the runway; still held as you lift off it would dip the nose at once.
	if _fltAirborne > fltLaunchGrace:
		_bolBarHeld = false
	var fltPush: float = 0.0 if _bolBarHeld else fltBar
	# The bank follows the bar, and levels off again when it is let go.
	var fltMaxRoll: float = deg_to_rad(fltBankRateDeg)
	var fltWantRoll: float = clampf((deg_to_rad(fltMaxBankDeg) * fltSteer - fltBank) * fltSettle, -fltMaxRoll, fltMaxRoll)
	_fltRollRate = lerpf(_fltRollRate, fltWantRoll, _ease(fltBuildUp, fltDelta))
	fltBank += (_fltRollRate + fltGustRoll) * fltDelta
	# So does the nose, drifting back to trim much more softly.
	var bolReturning: bool = absf(fltPush) < 0.05
	var fltWantPitch: float = FLT_TRIM_PITCH - deg_to_rad(fltMaxPitchDownDeg) * maxf(fltPush, 0.0) + deg_to_rad(fltMaxPitchUpDeg) * maxf(-fltPush, 0.0)
	var fltMaxRate: float = deg_to_rad(fltPitchReturnRateDeg if bolReturning else fltPitchRateDeg)
	var fltWantRate: float = clampf((fltWantPitch - fltPitch) * (fltPitchReturnSettle if bolReturning else fltSettle), -fltMaxRate, fltMaxRate)
	_fltPitchRate = lerpf(_fltPitchRate, fltWantRate, _ease(fltPitchReturnBuildUp if bolReturning else fltBuildUp, fltDelta))
	fltPitch += _fltPitchRate * fltDelta
	# The airspeed follows the nose: down along it in a dive, or slower with it up.
	var fltDive: float = maxf(FLT_TRIM_PITCH - fltPitch, 0.0)
	var fltTarget: float = fltTrimSpeed
	if fltDive > 0.0:
		var fltSteep: float = clampf(sin(fltDive) / sin(deg_to_rad(fltDiveSpeedAngleDeg)), 0.0, 1.0)
		fltTarget = sqrt(lerpf(fltTrimSpeed * fltTrimSpeed, fltMaxSpeed * fltMaxSpeed, fltSteep))
	else:
		fltTarget -= (fltTrimSpeed - (fltStallSpeed - 0.8)) * clampf((fltPitch - FLT_TRIM_PITCH) / deg_to_rad(fltMaxPitchUpDeg), 0.0, 1.0)
	if bolEngineOn:
		fltTarget += fltEngineSpeed
	var fltOld: float = fltAirspeed
	var fltResponse: float = fltSpeedResponse
	if fltTarget < fltAirspeed: # Out of a dive it keeps its speed a while.
		fltResponse = lerpf(fltSpeedResponse, fltSpeedBleed, smoothstep(0.0, 3.0, fltAirspeed - fltTrimSpeed))
	fltAirspeed = lerpf(fltAirspeed, fltTarget, _ease(1.0 / maxf(fltResponse, 0.05), fltDelta))
	var fltEnergy: float = (fltOld * fltOld - fltAirspeed * fltAirspeed) / (2.0 * FLT_G)
	if fltEnergy < 0.0 and fltDive > 0.0:
		fltEnergy = 0.0 # A dive's speed is paid for by the dive itself.
	_fltEnergyRate = lerpf(_fltEnergyRate, fltEnergy / fltDelta, _ease(1.0 / 0.35, fltDelta))
	# How fast it sinks: least at one speed, more in a bank, much more once it stalls, less close
	# over the ground.
	var fltSink: float = fltMinSink + fltSinkGrowth * pow(fltAirspeed - fltBestSpeed, 2.0)
	if fltAirspeed < fltStallSpeed:
		fltSink += (fltStallSpeed - fltAirspeed) * 1.2
	fltSink /= pow(maxf(cos(fltBank), 0.3), fltBankSinkPower)
	fltSink *= lerpf(0.55, 1.0, _height_share())
	fltSink = _smooth_max(fltSink, fltAirspeed * sin(fltDive), 1.0)
	var fltLift: float = fltEngineClimb if bolEngineOn else 0.0
	if _fltAirborne < fltLaunchGrace:
		fltLift += fltLaunchLift * (1.0 - _fltAirborne / fltLaunchGrace)
	_turn(-FLT_G * tan(fltBank) / maxf(fltAirspeed, 4.0) * fltDelta)
	var vc3Flat: Vector3 = forward() * fltAirspeed * cos(fltDive)
	floor_snap_length = 0.0
	vc3Flat -= global_basis.x * _wing_caught() * FLT_SLIP
	velocity = Vector3(vc3Flat.x, fltLift - fltSink + _fltEnergyRate, vc3Flat.z) + vc3Wind
	move_and_slide()
	_bump(fltDelta)
	# Just after take-off it may still skim the ground, if nothing stops it.
	if is_on_floor() and _wing_caught() == 0.0 and (_fltAirborne >= fltLaunchGrace or fltAirspeed < fltTakeoffSpeed - 1.0):
		enmPhase = Phase.ROLLING
		_bolBarHeld = absf(fltBar) > 0.05


## Against a wall: it loses the speed it can't use and its nose swings round along the wall.
func _bump(fltDelta: float) -> void:
	var vc3Normal: Vector3 = _in_the_way()
	if vc3Normal == Vector3.ZERO:
		return
	var fltInto: float = -forward().dot(vc3Normal)
	fltAirspeed = clampf(_run_into(vc3Normal, forward() * fltAirspeed).length(), minf(fltAirspeed, FLT_BUMP_SPEED), fltAirspeed)
	# Round the way it already leans off the wall; dead on, the way you steer (or right).
	var fltSide: float = signf(forward().cross(vc3Normal).y)
	if fltInto > 0.97:
		fltSide = -signf(fltSteer) if absf(fltSteer) > 0.05 else -1.0
	_turn(fltSide * (0.6 + 2.0 * fltInto) * fltDelta)


## What is left of its level speed after running into something that faces vc3Normal; reports it too.
func _run_into(vc3Normal: Vector3, vc3Flat: Vector3) -> Vector3:
	for intI: int in range(get_slide_collision_count()):
		var objTouch: KinematicCollision3D = get_slide_collision(intI)
		if Vector3(objTouch.get_normal().x, 0.0, objTouch.get_normal().z).normalized().dot(vc3Normal) < 0.99:
			continue
		var vc3Moving: Vector3 = WallTouch.moving(objTouch)
		var objHit: VehicleHit = _objWall.meet(HitFeel.current(), vc3Flat - vc3Moving, objTouch)
		if objHit != null:
			hit_wall.emit(objHit)
		return HitFeel.current().slide(vc3Flat - vc3Moving, vc3Normal, objHit != null) + vc3Moving
	return vc3Flat


## If only the wing rests on something, with the wheels in the air: which side, -1 left or 1 right.
## Otherwise 0.
func _wing_caught() -> float:
	var fltSide: float = 0.0
	for intI: int in range(get_slide_collision_count()):
		var objTouch: KinematicCollision3D = get_slide_collision(intI)
		if objTouch.get_normal().y < cos(floor_max_angle):
			continue
		if objTouch.get_local_shape() != nodWingShape:
			return 0.0
		fltSide = 1.0 if to_local(objTouch.get_position()).x > 0.0 else -1.0
	return fltSide


## Between buildings the wide wing can jam where neither slipping off nor turning away gets it out.
func _free_wing(fltDelta: float) -> void:
	_fltWedged += fltDelta
	if nodWingShape.disabled:
		if _fltWedged < FLT_WEDGED:
			return
		var prmWing: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		prmWing.shape = nodWingShape.shape
		prmWing.transform = nodWingShape.global_transform
		prmWing.collision_mask = collision_mask
		prmWing.exclude = [get_rid()]
		nodWingShape.disabled = not get_world_3d().direct_space_state.intersect_shape(prmWing, 1).is_empty()
		return
	var bolOnWheels: bool = enmPhase == Phase.ROLLING and is_on_floor() and _wing_caught() == 0.0
	if bolOnWheels or global_position.distance_to(_vc3WedgedAt) > 1.0:
		_vc3WedgedAt = global_position
		_fltWedged = 0.0
	elif _fltWedged > FLT_WEDGED:
		_fltWedged = 0.0
		nodWingShape.disabled = true


## Which way what it has just run into faces, level, or ZERO if it only touches the floor. Godot calls
## something low it catches with its belly neither wall nor floor, so this looks at every touch.
func _in_the_way() -> Vector3:
	var vc3Way: Vector3 = forward() * (-1.0 if fltAirspeed < 0.0 else 1.0)
	var vc3Out: Vector3 = Vector3.ZERO
	var fltMost: float = 0.05
	for intI: int in range(get_slide_collision_count()):
		var vc3Normal: Vector3 = get_slide_collision(intI).get_normal()
		if vc3Normal.y > cos(floor_max_angle) or vc3Normal.y < -0.95:
			continue
		vc3Normal = Vector3(vc3Normal.x, 0.0, vc3Normal.z).normalized()
		if -vc3Normal.dot(vc3Way) > fltMost:
			fltMost = -vc3Normal.dot(vc3Way)
			vc3Out = vc3Normal
	return vc3Out


## 0 on the ground to 1 at FLT_CUSHION over it (or over the water) and higher.
func _height_share() -> float:
	var vc3From: Vector3 = global_position + Vector3.UP
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3From, vc3From + Vector3.DOWN * (FLT_CUSHION + 1.0),
		intGroundMask, [get_rid()])
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
	var fltFar: float = FLT_CUSHION if dicHit.is_empty() else vc3From.y - 1.0 - (dicHit["position"] as Vector3).y
	var fltWater: float = _water()
	if not is_nan(fltWater):
		fltFar = minf(fltFar, global_position.y - fltWater)
	return clampf(fltFar / FLT_CUSHION, 0.0, 1.0)


# ---------------------------------------------------------------- in the water

func _water() -> float:
	return cbWaterHeight.call(global_position) if cbWaterHeight.is_valid() else NAN


func _look_for_water() -> void:
	var fltWater: float = _water()
	if is_nan(fltWater) or global_position.y > fltWater - (0.7 if is_on_floor() else 0.0):
		return
	enmPhase = Phase.IN_WATER
	bolEngineOn = false


## Comes to a stop and floats: it can't get going again by itself.
func _float(fltDelta: float) -> void:
	fltAirspeed = lerpf(fltAirspeed, 0.0, _ease(2.0, fltDelta))
	fltBank = lerpf(fltBank, 0.0, _ease(3.0, fltDelta))
	fltPitch = lerpf(fltPitch, 0.0, _ease(3.0, fltDelta))
	var vc3Flat: Vector3 = forward() * fltAirspeed
	var fltWater: float = _water()
	var fltUp: float = 0.0 if is_nan(fltWater) else clampf((fltWater - fltFloatDepth - global_position.y) * 3.0, -3.0, 3.0)
	velocity = Vector3(vc3Flat.x, lerpf(velocity.y, fltUp, _ease(6.0, fltDelta)), vc3Flat.z)
	move_and_slide()


# ---------------------------------------------------------------- shared

func forward() -> Vector3:
	return Vector3(-sin(fltHeading), 0.0, -cos(fltHeading))


func _turn(fltBy: float) -> void:
	fltHeading = wrapf(fltHeading + fltBy, -PI, PI)
	rotation = Vector3(0.0, fltHeading, 0.0)


## Banks and pitches the model (the shape stays level); the pod hangs back a little from the bank.
func _pose() -> void:
	if nodModel == null:
		return
	nodModel.rotation = Vector3(fltPitch, 0.0, -fltBank)
	if nodTrike != null:
		nodTrike.rotation.z = fltBank * 0.35 if enmPhase == Phase.FLYING else 0.0


## The larger of the two, rounded off where they come within fltSoft of each other.
static func _smooth_max(fltA: float, fltB: float, fltSoft: float) -> float:
	var fltGap: float = absf(fltA - fltB)
	if fltGap >= fltSoft:
		return maxf(fltA, fltB)
	return maxf(fltA, fltB) + (fltSoft - fltGap) * (fltSoft - fltGap) / (4.0 * fltSoft)


static func _ease(fltRate: float, fltDelta: float) -> float:
	return 1.0 - exp(-fltRate * fltDelta)

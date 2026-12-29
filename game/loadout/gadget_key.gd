class_name GadgetKey
extends CanvasLayer
## What the gadget key does (X, D-pad right), with the gadget fitted to what you ride (CourierKit.gadget): the dark elves'
## night sight, which turns the city ultraviolet (night_sight.gdshader over the picture, under everything written on the
## screen), and the otherworlders' side step, which takes you a little way along your route, once a shift.

## Seconds to turn on or off.
const FLT_FADE: float = 0.35

var objKit: CourierKit
var nodPlayer: CityPlayer
var nodWaypoint: CityWaypoint
var nodOrigin: CityOrigin
var nodView: ColorRect
var bolSight: bool = false
var fltSight: float = 0.0
## The side step has been used this shift.
var bolStepped: bool = false


func setup(objNewKit: CourierKit, nodPlayerIn: CityPlayer, nodWaypointIn: CityWaypoint, nodOriginIn: CityOrigin, nodClock: NightClock) -> void:
	objKit = objNewKit
	nodPlayer = nodPlayerIn
	nodWaypoint = nodWaypointIn
	nodOrigin = nodOriginIn
	nodClock.shift_started.connect(func(_intShift: int) -> void: bolStepped = false)


func _ready() -> void:
	layer = 0
	var matView: ShaderMaterial = ShaderMaterial.new()
	matView.shader = load("res://game/loadout/night_sight.gdshader") as Shader
	nodView = ColorRect.new()
	nodView.name = "View"
	nodView.material = matView
	nodView.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodView.visible = false
	add_child(nodView)
	nodView.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Whether the key does anything now: the touch screen shows its button then.
func is_useful() -> bool:
	return nodPlayer.bolPlaying and objKit.gadget() != null and objKit.gadget().has_key()


func use() -> void:
	if not is_useful():
		return
	var resGadget: VehicleUpgrade = objKit.gadget()
	if resGadget.bolNightSight:
		bolSight = not bolSight
		nodPlayer.say("Night sight on" if bolSight else "Night sight off", 2.0)
	if resGadget.fltJump > 0.0:
		_step(resGadget.fltJump)


func _step(fltFar: float) -> void:
	var strWhy: String = "Once a shift: it is used up" if bolStepped else nodPlayer.why_no_jump()
	if strWhy != "":
		nodPlayer.say("Side step: %s" % strWhy.left(1).to_lower() + strWhy.substr(1), 3.0)
		return
	bolStepped = true
	var vc3At: Vector3 = nodPlayer.where()
	var vc2To: Vector2 = along(nodWaypoint.route_points(), Vector2(vc3At.x, vc3At.z), fltFar)
	if is_nan(vc2To.x):
		var vc3Ahead: Vector3 = -nodPlayer.body().global_basis.z
		vc2To = Vector2(vc3At.x, vc3At.z) + Vector2(vc3Ahead.x, vc3Ahead.z).normalized() * fltFar
	nodPlayer.say("One step to the side", 3.0)
	nodPlayer.jump_to(nodOrigin.world_x(vc2To.x), nodOrigin.world_z(vc2To.y))


## The spot fltFar metres on along a route from where it comes nearest vc2At, or its end; NAN without a route.
static func along(pckRoute: PackedVector2Array, vc2At: Vector2, fltFar: float) -> Vector2:
	var intNearest: int = -1
	var fltBest: float = INF
	var vc2From: Vector2 = Vector2.ZERO
	for intI: int in range(pckRoute.size() - 1):
		var vc2On: Vector2 = CityGeom.closest_on_segment(vc2At, pckRoute[intI], pckRoute[intI + 1])
		if vc2On.distance_to(vc2At) < fltBest:
			fltBest = vc2On.distance_to(vc2At)
			intNearest = intI
			vc2From = vc2On
	if intNearest < 0:
		return Vector2(NAN, NAN)
	var fltLeft: float = fltFar
	for intI: int in range(intNearest + 1, pckRoute.size()):
		var fltPiece: float = vc2From.distance_to(pckRoute[intI])
		if fltPiece >= fltLeft:
			return vc2From.lerp(pckRoute[intI], fltLeft / fltPiece)
		fltLeft -= fltPiece
		vc2From = pckRoute[intI]
	return vc2From


func _process(fltDelta: float) -> void:
	if objKit == null:
		return
	if bolSight and (not is_useful() or not objKit.gadget().bolNightSight):
		bolSight = false
	fltSight = move_toward(fltSight, 1.0 if bolSight else 0.0, fltDelta / FLT_FADE)
	nodView.visible = fltSight > 0.0
	(nodView.material as ShaderMaterial).set_shader_parameter("amount", fltSight)

class_name NewsWind
extends Node
## High winds from the news: a wind across the city with gusts. It carries the microlight off its course, tips its wing and
## throws it up and down; the rain slants and the wind is heard. It blows from one side all through an event, builds up
## over a few seconds and dies down the same way. Low between the houses there is less of it.

## It takes this long to build up, seconds.
const FLT_BUILDS: float = 12.0
## Over the ground, metres: this low the wind has FLT_SHELTER of its strength, this high all of it.
const FLT_LOW: float = 5.0
const FLT_HIGH: float = 45.0
const FLT_SHELTER: float = 0.35
## The rain takes on this share of it.
const FLT_RAIN: float = 0.45

var nodNews: CityNews
var nodRain: CityRain = null
var nodSound: CitySound = null
## 0 still to 1 blowing, and the event's wind when it does, metres a second.
var fltShare: float = 0.0
var vc2Full: Vector2 = Vector2.ZERO
var objEvent: NewsEvent = null
var fltTime: float = 0.0
var bolTold: bool = false
## Slow and quick changes: 0 is still, for gust() too.
var objNoise: FastNoiseLite = FastNoiseLite.new()


func setup(nodNewsIn: CityNews) -> void:
	nodNews = nodNewsIn
	objNoise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	objNoise.frequency = 1.0
	objNoise.fractal_type = FastNoiseLite.FRACTAL_NONE
	nodNews.started.connect(_on_started)
	nodNews.ended.connect(func(objOld: NewsEvent) -> void:
		if objOld == objEvent:
			objEvent = null)


func _on_started(objNew: NewsEvent) -> void:
	if objNew.resKind.fltWind <= 0.0:
		return
	objEvent = objNew
	bolTold = false
	vc2Full = Vector2.from_angle(CitySettings.rand01([objNew.intRoll, 77]) * TAU) * objNew.resKind.fltWind


## About -1 to 1, changing about fltPace times a second. Each intWhich goes its own way.
func gust(fltPace: float, intWhich: int) -> float:
	return clampf(objNoise.get_noise_2d(fltTime * fltPace, float(intWhich) * 57.0) * 1.4, -1.0, 1.0)


## The wind high up now, metres a second: never quite still, and up to half as hard again in a gust.
func wind() -> Vector2:
	return vc2Full * fltShare * (1.0 + 0.5 * gust(0.22, 1)) if fltShare > 0.0 else Vector2.ZERO


func _physics_process(fltDelta: float) -> void:
	if fltShare <= 0.0 and objEvent == null:
		return
	fltTime += fltDelta
	fltShare = move_toward(fltShare, 1.0 if objEvent != null else 0.0, fltDelta / FLT_BUILDS)
	var vc2Now: Vector2 = wind()
	if nodRain != null:
		nodRain.vc2Wind = CityRain.VC2_WIND + vc2Now * FLT_RAIN
	if nodSound != null:
		nodSound.fltNewsWind = fltShare * clampf(0.7 + 0.3 * gust(0.22, 1), 0.0, 1.0)
	var nodPlayer: CityPlayer = nodNews.nodPlayer
	var nodMicrolight: MicrolightController = nodPlayer.nodMicrolight
	if nodMicrolight == null:
		return
	var vc3At: Vector3 = nodMicrolight.global_position
	var fltOver: float = vc3At.y - CityGen.ground_height(nodNews.nodOrigin.world_x(vc3At.x), nodNews.nodOrigin.world_z(vc3At.z))
	var fltHere: float = lerpf(FLT_SHELTER, 1.0, smoothstep(FLT_LOW, FLT_HIGH, fltOver))
	var resEngine: VehicleUpgrade = nodPlayer.engine_on(CityPlayer.Mode.MICROLIGHT)
	if resEngine != null:
		fltHere *= resEngine.fltWind
	nodMicrolight.vc3Wind = Vector3(vc2Now.x, vc2Full.length() * fltShare * 0.3 * gust(0.45, 2), vc2Now.y) * fltHere
	nodMicrolight.fltGustRoll = deg_to_rad(nodNews.resSettings.fltWindRollDeg) * fltShare * fltHere * gust(0.6, 3)
	if not bolTold and nodPlayer.bolPlaying and nodPlayer.intMode == CityPlayer.Mode.MICROLIGHT and nodMicrolight.is_flying():
		bolTold = true
		nodPlayer.say("High winds: it drifts and tips. Steer against it, and stay low between the houses", 6.0)

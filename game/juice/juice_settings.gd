class_name JuiceSettings
extends Resource
## How much the game reacts to what you do (GameJuice): sparks and shaking when you hit something, the
## view at speed, spray, steam, garages, near misses and deliveries. The values in use are in
## game/juice/juice_settings.tres: open it in the inspector to change them. How much screen shake a player
## wants is on the options card (GameSettings.intShake) and multiplies the shake here.

const STR_PATH: String = "res://game/juice/juice_settings.tres"

@export_group("Hits")
## Sparks and bits fly from this knock up, metres a second of speed going into what you hit, and are at
## their most at the second one.
@export var fltHitLeast: float = 2.5
@export var fltHitMost: float = 22.0
## How much of the shake the lightest crash gives (HitFeel says how hard one is; anything less doesn't shake).
@export_range(0.0, 1.0, 0.05) var fltShakeLeast: float = 0.35
## The furthest a shake turns the view, degrees, how fast it trembles, and how long the hardest one
## lasts, seconds.
@export_range(0.0, 8.0, 0.1) var fltShakeDeg: float = 2.2
@export var fltShakeSpeed: float = 17.0
@export_range(0.1, 3.0, 0.05) var fltShakeSeconds: float = 0.7
## Driving right over a car shakes the view this much, 0 to 1.
@export_range(0.0, 1.0, 0.05) var fltCrushShake: float = 0.45

@export_group("Speed")
## The view widens by this much, degrees, between these two speeds, metres a second (0 degrees: never).
@export_range(0.0, 30.0, 0.5) var fltWiden: float = 11.0
@export var fltWidenFrom: float = 7.0
@export var fltWidenFull: float = 42.0

@export_group("Wheel spray")
## From this speed, metres a second, and at its most at the second one.
@export var fltSprayFrom: float = 4.0
@export var fltSprayFull: float = 24.0
## How much there is on roads that are only damp, as a share of after a downpour (0: only once it has rained).
@export_range(0.0, 1.0, 0.05) var fltSprayDamp: float = 0.12

@export_group("Desert dust")
## The same for the dust your wheels raise on the sand.
@export var fltDustFrom: float = 3.0
@export var fltDustFull: float = 20.0

@export_group("Skid marks and scorches")
## How many pieces of skid mark there can be before the oldest go (0: none), and how long one is, metres.
@export_range(0, 3000, 10) var intSkidPieces: int = 900
@export_range(0.2, 2.0, 0.05) var fltSkidPiece: float = 0.45
## How dark they are, 0 to 1.
@export_range(0.0, 1.0, 0.05) var fltSkidDark: float = 0.7
## How many burnt patches from wrecked cars there can be before the oldest goes (0: none), and how wide one is, metres.
@export_range(0, 40) var intScorches: int = 12
@export_range(1.0, 10.0, 0.1) var fltScorchWide: float = 6.0

@export_group("Pizza steam")
## A pizza this good, percent, steams its most, and at the second one no more.
@export_range(0.0, 100.0, 1.0) var fltSteamFull: float = 95.0
@export_range(0.0, 100.0, 1.0) var fltSteamNone: float = 35.0

@export_group("Near misses")
## Passing a car with less than this between you, metres, at this much speed between you, metres a second.
@export var fltMissGap: float = 1.3
@export var fltMissSpeed: float = 10.0
@export var sndNearMiss: AudioStream
@export_range(-60.0, 12.0, 0.5) var fltNearMissDb: float = 2.0

@export_group("Deliveries")
## Seconds the card stays up.
@export var fltCardSeconds: float = 4.5
## Fireworks over the door for one in time, and how many more if the pizza is still hot (fltHot, percent).
@export var intFireworks: int = 1
@export var intHotFireworks: int = 2
@export_range(0.0, 100.0, 1.0) var fltHot: float = 80.0
@export var sndDelivered: AudioStream
@export_range(-60.0, 12.0, 0.5) var fltDeliveredDb: float = 4.0


static func load_shared() -> JuiceSettings:
	var resOut: JuiceSettings = load(STR_PATH) as JuiceSettings
	return resOut if resOut != null else JuiceSettings.new()


## How hard a knock is, 0 to 1, for what flies off.
func hit_share(fltHit: float) -> float:
	return clampf(inverse_lerp(fltHitLeast, fltHitMost, fltHit), 0.0, 1.0)


## How much a knock shakes the view, 0 (not at all) to 1.
func shake_share(fltHardness: float) -> float:
	return 0.0 if fltHardness < HitFeel.FLT_CRASH else lerpf(fltShakeLeast, 1.0, fltHardness)


## How much a pizza steams, 0 to 1.
func steam_share(fltQuality: float) -> float:
	return clampf(inverse_lerp(fltSteamNone, fltSteamFull, fltQuality), 0.0, 1.0)

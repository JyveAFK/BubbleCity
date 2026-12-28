class_name QualitySettings
extends Resource
## The lighter picture for web and phones: a much smaller city round you, fog to hide its edge, and less
## of everything that costs a phone time or memory. The values are in game/settings/light_quality.tres, to
## edit in the Inspector. GameSettings.intQuality says when it is used (by itself on web and phones, or as
## picked on the options card); the desktop look never reads any of this.

const STR_SHARED: String = "res://game/settings/light_quality.tres"

@export_group("How far")
## The ring of districts kept built round the camera: those whose centre is this near, metres (as
## CitySettings.fltRingRadius). It grows with height, to at most fltRingMax.
@export var fltRingRadius: float = 800.0
@export var fltRingPerHeight: float = 0.4
@export var fltRingMax: float = 1000.0
## The districts that must be there before the loading cover clears, metres.
@export var fltFirstRing: float = 450.0
## Where the fog starts and where it hides everything, metres. Districts reach about 200 m past their
## centre, or fall that much short of the ring, so keep the end about 200 m inside fltRingRadius.
@export var fltFogBegin: float = 180.0
@export var fltFogEnd: float = 600.0
## The camera's far plane and the coarse ground past the city, metres.
@export var fltViewDistance: float = 2000.0
## Doors, signs, markings, street furniture and other small things stop being drawn at this share of
## their usual distance.
@export_range(0.2, 1.0, 0.05) var fltDetailRange: float = 0.6
## Trees are models out to this far, then cards, metres.
@export var fltTreeModelDistance: float = 80.0

@export_group("Memory and work")
## Memory for districts kept after you leave them, MB (as CitySettings.fltCacheMemoryMb).
@export var fltCacheMemoryMb: float = 60.0
## Districts being made at once.
@export var intWorkers: int = 2
## Milliseconds a frame may spend adding finished districts.
@export var fltAddBudgetMs: float = 2.0
## Districts whose centre is this near are solid, metres.
@export var fltCollisionRadius: float = 500.0
## Pixels per view of the trees' cards.
@export var intTreeTileSize: int = 64

@export_group("Picture")
## The 3D picture has at most this many lines, whatever the screen has, and is stretched to fit.
@export var intMostLines: int = 800
## The Sun's and the moon's shadows. Off, their light is this share as strong, as nothing stops it.
@export var bolShadows: bool = false
@export_range(0.0, 1.0, 0.05) var fltUnshadowedLight: float = 0.4
## Extra light in the air at night, on top of the look's ambient (1: none).
@export var fltAmbient: float = 1.25
## Signs near you that throw their glow on the street.
@export var intSignLamps: int = 6
## The share of the rain's streaks, and of the other cars.
@export_range(0.0, 1.0, 0.05) var fltRain: float = 0.5
@export_range(0.0, 1.0, 0.05) var fltTraffic: float = 0.5
## The share of the sparks, steam, spray, confetti and the like (GameJuice).
@export_range(0.1, 1.0, 0.05) var fltEffects: float = 0.4

@export_group("Holding the frame rate")
## Frames a second to hold while playing, by drawing less than the above when frames are slow, and more when there is
## room (LiveQuality; 0: off).
@export var intHoldFps: int = 60
## The least it goes down to: lines of 3D picture, the share of the other cars and of the rain, and the share
## of their usual distance that small things are drawn to.
@export var intLeastLines: int = 400
@export_range(0.0, 1.0, 0.05) var fltLeastTraffic: float = 0.2
@export_range(0.0, 1.0, 0.05) var fltLeastRain: float = 0.2
@export_range(0.1, 1.0, 0.05) var fltLeastDetail: float = 0.35
## The most it goes up to on a computer that has room, the same four. Phones stay at the values above.
@export var intTopLines: int = 1400
@export_range(0.0, 1.0, 0.05) var fltTopTraffic: float = 1.0
@export_range(0.0, 1.0, 0.05) var fltTopRain: float = 1.0
@export_range(0.1, 1.0, 0.05) var fltTopDetail: float = 1.0


static func load_shared() -> QualitySettings:
	var resOut: QualitySettings = load(STR_SHARED) as QualitySettings
	return resOut if resOut != null else QualitySettings.new()


## Puts these values into the world's copy of the city settings, before the city is made.
func apply_to_city(resCity: CitySettings) -> void:
	resCity.fltRingRadius = fltRingRadius
	resCity.fltRingPerHeight = fltRingPerHeight
	resCity.fltRingMax = fltRingMax
	resCity.fltFirstRing = fltFirstRing
	resCity.fltCacheMemoryMb = fltCacheMemoryMb
	resCity.bolCacheFromRam = false
	resCity.intWorkers = intWorkers
	resCity.fltAddBudgetMs = fltAddBudgetMs
	resCity.fltCollisionRadius = fltCollisionRadius
	resCity.fltTreeModelDistance = fltTreeModelDistance
	resCity.fltTreeFadeDistance = minf(resCity.fltTreeFadeDistance, fltTreeModelDistance * 0.4)
	resCity.intImpostorTileSize = intTreeTileSize
	resCity.bolImpostorNormalMap = false
	# Each worker with its own copy of the ground, so the main thread, which must never wait in a
	# browser, does not queue behind them for the shared one.
	resCity.bolTaskTerrainCopy = true


## The environment and the light, before the time of night is first set.
func apply_to_look(resEnv: Environment, nodSun: DirectionalLight3D) -> void:
	if resEnv != null:
		resEnv.fog_depth_begin = fltFogBegin
		resEnv.fog_depth_end = fltFogEnd
	if nodSun != null and not bolShadows:
		nodSun.shadow_enabled = false
		# Its highlight would shine through the buildings, as a white blaze on the wet streets.
		nodSun.light_specular = 0.0


## After CityNight.apply_time, which sets both from the look.
func dim(resEnv: Environment, nodSun: DirectionalLight3D) -> void:
	if resEnv != null:
		resEnv.ambient_light_energy *= fltAmbient
	if nodSun != null and not bolShadows:
		nodSun.light_energy *= fltUnshadowedLight


## How the 3D picture is drawn in this window, with at most intLines lines (intMostLines, or fewer: LiveQuality).
func apply_to_view(nodView: Viewport, intLines: int) -> void:
	nodView.msaa_3d = Viewport.MSAA_DISABLED
	nodView.scaling_3d_scale = clampf(float(intLines) / maxf(float(lines(nodView)), 1.0), 0.25, 1.0)


## The window's short side in real pixels (a phone may be held upright).
static func lines(nodView: Viewport) -> int:
	var vc2iSize: Vector2i = (nodView as Window).size if nodView is Window else Vector2i(nodView.get_visible_rect().size)
	return mini(vc2iSize.x, vc2iSize.y)

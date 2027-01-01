class_name TrafficSettings
extends Resource
## The traffic: how much there is through the night, how it drives, and the bands of special
## drivers. The values in use are in game/traffic/traffic_settings.tres: open it in the inspector.

const STR_PATH: String = "res://game/traffic/traffic_settings.tres"

@export_group("How much")
## Ordinary cars near you at the busiest hour. The options card's "Traffic" scales it.
@export_range(0, 120) var intCars: int = 60
## At most this many for each kilometre of road near you, so a few country roads don't fill up.
@export var fltPerKilometre: float = 10.0
## Out on the desert's highways there are this many times as many as that, so that there is always somebody to overtake.
@export_range(0.0, 10.0, 0.1) var fltDesert: float = 3.5
## Of those, how many are city buses and articulated lorries at the busiest hour. They thin out with the rest, but
## one night bus always runs. Buses keep to the arterials and avenues, lorries to those and the highways.
@export_range(0, 20) var intBuses: int = 5
@export_range(0, 20) var intLorries: int = 5
## How busy it is through the night: (hour on the game's clock, share of intCars), in order from the
## evening on, blended between.
@export var pckVolume: PackedVector2Array = PackedVector2Array([Vector2(21.0, 1.0), Vector2(23.0, 0.8), Vector2(0.0, 0.62),
	Vector2(1.0, 0.36), Vector2(2.0, 0.24), Vector2(3.0, 0.16), Vector2(4.0, 0.08), Vector2(6.0, 0.06)])
## Cars are kept this far round you in the streets, and on the highway, metres.
@export var fltReach: float = 330.0
@export var fltReachHighway: float = 520.0

@export_group("Ordinary driving")
## Metres a second: streets, arterials, avenues, and highways.
@export var fltStreetSpeed: float = 10.0
@export var fltArterialSpeed: float = 14.0
@export var fltAvenueSpeed: float = 15.0
@export var fltHighwaySpeed: float = 23.0

## A bus stands at a stop this long, from and to, seconds.
@export var vc2StopSeconds: Vector2 = Vector2(6.0, 12.0)

@export_group("Bands")
## Each night every band starts and ends up to this much earlier or later, minutes on the game's clock.
@export_range(0.0, 60.0, 1.0) var fltDriftMinutes: float = 20.0
## It takes this long for a band to come out, and to thin out again, minutes on the game's clock.
@export_range(1.0, 60.0, 1.0) var fltFadeMinutes: float = 10.0
@export var arrBands: Array[TrafficBand] = []

## More kinds of ordinary car and van, made from the vehicle kit (VehicleRecipe). The ones you make in the vehicle editor
## don't need to be here: tick "In the city's traffic" there.
@export var arrMoreVehicles: Array[VehicleRecipe] = []

@export_group("Looks")
## Used when the Models dock (OwnModels) has none of yours, by TrafficModels.Kind: facing -Z with the
## origin on the ground, keeping their own materials. Left empty: the placeholder.
@export var arrMeshes: Array[Mesh] = []
## The nearest cars to have real headlights that light the road; the others only look as if.
@export_range(0, 16) var intHeadlights: int = 4


static func load_shared() -> TrafficSettings:
	var resOut: TrafficSettings = load(STR_PATH) as TrafficSettings
	return resOut if resOut != null else TrafficSettings.new()


## Hours since noon, so the night is one stretch: 21 is 9, 1 is 13.
static func since_noon(fltHour: float) -> float:
	return fposmod(fltHour - 12.0, 24.0)


## How busy it is at an hour (0 to 24), as a share of intCars.
func volume(fltHour: float) -> float:
	if pckVolume.is_empty():
		return 1.0
	var fltAt: float = since_noon(fltHour)
	for intI: int in range(pckVolume.size()):
		var fltThis: float = since_noon(pckVolume[intI].x)
		if fltAt < fltThis:
			if intI == 0:
				return pckVolume[0].y
			return remap(fltAt, since_noon(pckVolume[intI - 1].x), fltThis, pckVolume[intI - 1].y, pckVolume[intI].y)
	return pckVolume[pckVolume.size() - 1].y


## How far each band is moved on one night, hours. The same night's seed always gives the same.
func drifts(intNightSeed: int) -> PackedFloat32Array:
	var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
	objRandom.seed = intNightSeed + 7
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	for resBand: TrafficBand in arrBands:
		pckOut.append(objRandom.randf_range(-fltDriftMinutes, fltDriftMinutes) / 60.0)
	return pckOut


## How much of a band is out at an hour, 0 to 1, on a night when it is moved by fltDrift hours.
func band_share(resBand: TrafficBand, fltHour: float, fltDrift: float) -> float:
	var fltLasts: float = fposmod(resBand.fltTo - resBand.fltFrom, 24.0)
	var fltSince: float = fposmod(fltHour - resBand.fltFrom - fltDrift + 12.0, 24.0) - 12.0
	var fltFade: float = fltFadeMinutes / 60.0
	return clampf(minf(fltSince, fltLasts - fltSince) / fltFade + 0.5, 0.0, 1.0)

class_name CityOptions
extends ViewOptions
## What the city reads: its options, and the choices for the next city (seed, map, time of night, weather, roads and walls), which it takes as it
## loads. GameSettings extends this, and saves and loads them; on its own the city runs with the values here.

## What the wet roads show: OFF only the sky and the shine; LOW and HIGH the streets round them as well, and the
## glow of the signs nearby (CityNight.set_reflections, CitySignLights).
enum Reflections { OFF, LOW, HIGH }
## What everything is painted with (SharedSheet): the plain look, your texture sheet if it is installed, with your own metallic and roughness
## maps or the clean ones, or the sheet that comes with the game.
enum Sheet { OFF, MINE, CLEAN, DEFAULT }
## The seed until the player picks another.
const INT_FIRST_SEED: int = 1
## Puddles on the roads (CityChunk.set_puddles); the options card turns them off.
static var bolPuddles: bool = true
static var intReflections: int = Reflections.LOW
static var intSheet: int = Sheet.DEFAULT
## The nearest searchlights throw shadows (AirSearch). Not on phones and the web, whatever this says.
static var bolSearchShadows: bool = false
## The other cars on the road (CityTraffic.ARR_AMOUNTS): 0 off, 1 fewer, 2 as in the traffic settings.
static var intTraffic: int = 2
## The player has picked the row on the options card, so LiveQuality leaves it alone. Picking the Picture row's
## Automatic hands both back to it.
static var bolTrafficPicked: bool = false
static var bolDetailPicked: bool = false
## The fly camera's speed (m/s) when the last session ended; the mouse wheel changes it.
static var fltFlySpeed: float = 20.0

# --- The next session ---
## The city's master seed (CitySettings.intMasterSeed), set on the title screen. It is saved,
## and stays the same from launch to launch until the player changes it.
static var intCitySeed: int = INT_FIRST_SEED
## The time of night (CityNight.TimeOfNight), set on the title screen: a full night,
## the machine's own time (CLOCK), or frozen.
static var intTimeOfNight: int = CityNight.TimeOfNight.FULL_NIGHT
## The weather (CityWeather.Choice), set on the title screen: as it comes, or one kind all night.
static var intWeather: int = CityWeather.Choice.ANY
## The region preset picked on the title screen (CityRegionPreset.STR_PRESET_PATHS): 0 keeps
## the one in the city settings.
static var intRegionPreset: int = 0
## The big highway loops and the giant walls, on or off, from the title screen.
static var bolHighways: bool = true
static var bolWalls: bool = false
## A walled city saved before the two were set apart (CitySettings.bolOldWalls). Never for a new game.
static var bolOldWalls: bool = false
## The subway (stations, tunnels) on or off, from the title screen.
static var bolSubway: bool = false
## The sewers (drains and their trench entrances) on or off, from the title screen.
static var bolSewers: bool = false

## Keeps the options for next time, when something in the city changes one (the fly camera's speed). Set by the game (GameSettings.setup).
static var cbSave: Callable = Callable()


static func save() -> void:
	if cbSave.is_valid():
		cbSave.call()

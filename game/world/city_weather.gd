class_name CityWeather
extends Node
## The night's weather (WeatherSettings): what falls, how hard it rains now, and how wet the roads
## are. It rolls a night's plan when the world starts, follows it as NightClock goes, and hands the
## wet to the road's material (CityChunk.set_wet). CityRain draws the rain; the haze is CityWorld's.
## The title screen can fix one kind for the whole session instead (GameSettings.intWeather).
##
## For the game: rain() is 0 (dry) to 1 (a full downpour), wet() how far the puddles have grown.

## What falls. New ones (snow...) go last.
enum Kind { DRY, DRIZZLE, DOWNPOUR }
## The title's choice: ANY rolls the night's weather, the others fix a Kind (one more than it).
enum Choice { ANY, DRY, DRIZZLE, DOWNPOUR }

## The weather's names, for any time of day. This is the only place they are written: the title, the
## overlay and the log all read them here, so a new name or a translation shows everywhere.
## By Kind.
const STR_KIND_NAMES: Array[String] = ["Dry", "Drizzle", "Rain"]
## Choice.ANY: the weather changes by itself.
const STR_ANY_NAME: String = "Showers"
## By Choice.
const STR_CHOICE_NAMES: Array[String] = [STR_ANY_NAME, STR_KIND_NAMES[Kind.DRY], STR_KIND_NAMES[Kind.DRIZZLE], STR_KIND_NAMES[Kind.DOWNPOUR]]
## A kind on its way in or out, whole phrases so that a translation can put the words in its own order.
const STR_COMING_ON: String = "%s, coming on"
const STR_EASING_OFF: String = "%s, easing off"
## The road's roughness between puddles: damp after a dry spell, and in the rain.
const FLT_ROUGH_DAMP: float = 0.36
const FLT_ROUGH_RAIN: float = 0.24


## A stretch of weather, from and to as shares of the night (0 to 1).
class Spell:
	extends RefCounted
	var intKind: int = Kind.DRY
	var fltFrom: float = 0.0
	var fltTo: float = 1.0


var resSettings: WeatherSettings
var nodClock: NightClock
var intChoice: int = Choice.ANY
## The night's plan. Between and after its spells it is dry.
var arrSpells: Array[Spell] = []
var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
## How hard it rains now, before the gusts, and what fell last.
var fltRain: float = 0.0
var intKindNow: int = Kind.DRY
## How much of a level road is under puddles now.
var fltPuddles: float = 0.0
## Seconds played, for the gusts and for nights that are frozen, whose weather still moves on.
var fltPlayed: float = 0.0
var fltFrozenShare: float = 0.0
## The news wants at least this much rain (a flood), unless the title fixed the weather.
var fltNewsRain: float = 0.0


func setup(resNewSettings: WeatherSettings, nodNewClock: NightClock, intNewChoice: int) -> void:
	resSettings = resNewSettings
	nodClock = nodNewClock
	intChoice = intNewChoice
	new_night()


## Rolls this night's weather and starts it. The same night (NightClock.intNightSeed) always gets the same.
func new_night() -> void:
	objRandom.seed = nodClock.intNightSeed
	_plan()
	intKindNow = _kind_at(_share())
	# As if it had been like this for a while already.
	fltRain = _strength(intKindNow)
	fltPuddles = resSettings.puddles_at(fltRain)
	_apply()
	print("[Weather] %s" % plan_text())


func _process(fltDelta: float) -> void:
	if not nodClock.bolRunning:
		return
	fltPlayed += fltDelta
	if not nodClock.ends():
		fltFrozenShare += fltDelta / maxf(nodClock.resSettings.night_minutes() * 60.0, 1.0)
		if fltFrozenShare >= 1.0:
			fltFrozenShare = 0.0
			_plan()
	var intKind: int = _kind_at(_share())
	if intKind != Kind.DRY:
		intKindNow = intKind
	var fltStrength: float = _strength(intKind)
	if intChoice == Choice.ANY and fltNewsRain > fltStrength:
		fltStrength = fltNewsRain
		intKindNow = Kind.DOWNPOUR
	fltRain = move_toward(fltRain, fltStrength, fltDelta / (resSettings.fltFadeMinutes * 60.0))
	if fltRain <= 0.0:
		intKindNow = Kind.DRY
	var fltWant: float = resSettings.puddles_at(fltRain)
	var fltMinutes: float = resSettings.fltFillMinutes if fltWant > fltPuddles else resSettings.fltDrainMinutes
	fltPuddles = lerpf(fltPuddles, fltWant, 1.0 - exp(-fltDelta * 2.0 / (fltMinutes * 60.0)))
	_apply()


## How hard it rains now, 0 to 1, with the gusts.
func rain() -> float:
	return fltRain * (0.86 + 0.14 * sin(fltPlayed * 0.31) * sin(fltPlayed * 0.113 + 1.0))


## How far the puddles have grown, 0 (as small as they get) to 1 (as after a long downpour).
func wet() -> float:
	return clampf(inverse_lerp(resSettings.fltPuddlesDry, maxf(resSettings.fltPuddlesDownpour, resSettings.fltPuddlesDry + 0.001), fltPuddles), 0.0, 1.0)


## The haze as a multiple of what the time of night gives.
func haze() -> float:
	return 1.0 + resSettings.fltHaze * fltRain


## For the overlay, translated: "Drizzle", "Drizzle, easing off"...
func text() -> String:
	var strOut: String = tr(STR_KIND_NAMES[intKindNow])
	if absf(_strength(_kind_at(_share())) - fltRain) > 0.01:
		strOut = tr(STR_COMING_ON if _strength(_kind_at(_share())) > fltRain else STR_EASING_OFF) % strOut
	return strOut


## The whole night's plan in words, for the log.
func plan_text() -> String:
	if intChoice != Choice.ANY:
		return STR_CHOICE_NAMES[intChoice]
	var arrText: Array[String] = []
	for objSpell: Spell in arrSpells:
		arrText.append("%s from %.0f%% to %.0f%% of the night" % [STR_KIND_NAMES[objSpell.intKind], objSpell.fltFrom * 100.0, objSpell.fltTo * 100.0])
	return "; ".join(arrText)


func _apply() -> void:
	CityChunk.set_wet(fltPuddles, lerpf(FLT_ROUGH_DAMP, FLT_ROUGH_RAIN, clampf(fltRain / maxf(resSettings.fltDrizzleStrength, 0.001), 0.0, 1.0)), rain())


## Rolls a night: the kind it starts with and how long that lasts, and rarely another late on.
func _plan() -> void:
	arrSpells.clear()
	var objFirst: Spell = Spell.new()
	objFirst.intKind = _roll(-1)
	objFirst.fltTo = objRandom.randf_range(resSettings.fltLastsMin, maxf(resSettings.fltLastsMax, resSettings.fltLastsMin))
	arrSpells.append(objFirst)
	if objRandom.randf() >= resSettings.fltSecondChance:
		return
	var objSecond: Spell = Spell.new()
	objSecond.intKind = _roll(objFirst.intKind)
	objSecond.fltFrom = objRandom.randf_range(maxf(resSettings.fltSecondFrom, objFirst.fltTo), 1.0)
	objSecond.fltTo = minf(objSecond.fltFrom + resSettings.fltSecondLasts * objRandom.randf_range(0.5, 1.0), 1.0)
	arrSpells.append(objSecond)


## A kind by how likely each is, but not intNot.
func _roll(intNot: int) -> int:
	var arrWeights: Array[float] = [resSettings.fltDry, resSettings.fltDrizzle, resSettings.fltDownpour]
	if intNot >= 0:
		arrWeights[intNot] = 0.0
	var fltTotal: float = arrWeights[0] + arrWeights[1] + arrWeights[2]
	var fltAt: float = objRandom.randf() * fltTotal
	for intKind: int in range(arrWeights.size()):
		if arrWeights[intKind] > 0.0 and fltAt <= arrWeights[intKind]:
			return intKind
		fltAt -= arrWeights[intKind]
	return Kind.DRY


## What falls when this share of the night has gone (Kind), going by the plan.
func kind_at(fltShare: float) -> int:
	return _kind_at(fltShare)


func _kind_at(fltShare: float) -> int:
	if intChoice != Choice.ANY:
		return intChoice - 1
	for objSpell: Spell in arrSpells:
		if fltShare >= objSpell.fltFrom and fltShare < objSpell.fltTo:
			return objSpell.intKind
	return Kind.DRY


func _strength(intKind: int) -> float:
	return [0.0, resSettings.fltDrizzleStrength, resSettings.fltDownpourStrength][intKind]


## How much of the night has gone (0 to 1, more after sunrise).
func _share() -> float:
	return nodClock.share() if nodClock.ends() else fltFrozenShare

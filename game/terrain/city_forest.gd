class_name CityForest
extends RefCounted
## Where trees may grow out past the city (M4b, used by CityFlora): NoisyTerrain's forest rules, converted to the
## coding rules. Forest needs wet enough ground (moisture over FLT_MOISTURE_MIN), above the water,
## below the tree line, and not too steep. cover() gives 0 to 1; a tree at a spot is kept when
## its dice roll (0 to 1, from a hash of the spot) is at most keep_limit(cover).
##
## Cheap tests come first, so a caller works out moisture, then the roll, then the height and
## slope lookups (the slow part) only for spots that are still in the running:
##   var fltMoist: float = objS.tree_moisture(fltX, fltZ)
##   if fltMoist <= CityForest.FLT_MOISTURE_MIN: skip
##   if fltRoll > CityForest.keep_limit(CityForest.moisture_cover(fltMoist)): skip
##   then cover_at(objS, fltX, fltZ) and keep_limit again.
## Pass a CityTerrainSettings (CityGen.objTerrain, or a thread_copy() of it).

## Moisture below this grows no forest (NoisyTerrain: 0.46); full forest from FLT_MOISTURE_FULL.
const FLT_MOISTURE_MIN: float = 0.46
const FLT_MOISTURE_FULL: float = 0.6
## Cover from the height: none until this far above the water, full by FLT_ABOVE_WATER_FULL.
const FLT_ABOVE_WATER_MIN: float = 2.0
const FLT_ABOVE_WATER_FULL: float = 10.0
## Trees fade out over this many metres either side of the settings' fltTreeLine.
const FLT_TREE_LINE_BAND: float = 150.0
## Cover from the steepness (the ground normal's y): none at or below MIN, full from FULL.
const FLT_NORMAL_Y_MIN: float = 0.74
const FLT_NORMAL_Y_FULL: float = 0.88
## The slope is read across this many metres, so small bumps don't stop trees.
const FLT_SLOPE_SPAN: float = 15.0
## A tree is kept when its roll is at most cover to this power (below 1: thins the edge softly).
const FLT_KEEP_POWER: float = 0.6


## Forest cover from 0 to 1 from the moisture, the ground height and the ground normal's y.
static func cover(objS: NoiseTerrainSettings, fltMoist: float, fltHeight: float, fltNormalY: float) -> float:
	return smoothstep(FLT_MOISTURE_MIN, FLT_MOISTURE_FULL, fltMoist) \
			* smoothstep(objS.fltSeaLevel + FLT_ABOVE_WATER_MIN, objS.fltSeaLevel + FLT_ABOVE_WATER_FULL, fltHeight) \
			* smoothstep(objS.fltTreeLine + FLT_TREE_LINE_BAND, objS.fltTreeLine - FLT_TREE_LINE_BAND, fltHeight) \
			* smoothstep(FLT_NORMAL_Y_MIN, FLT_NORMAL_Y_FULL, fltNormalY)


## What the moisture alone allows (the cheap first test, as if height and slope were perfect).
static func moisture_cover(fltMoist: float) -> float:
	return smoothstep(FLT_MOISTURE_MIN, FLT_MOISTURE_FULL, fltMoist)


## The roll limit for a cover: a tree with a roll above it is not planted.
static func keep_limit(fltCover: float) -> float:
	return pow(fltCover, FLT_KEEP_POWER)


## The full cover at a world spot (moisture, true ground height, slope over FLT_SLOPE_SPAN).
static func cover_at(objS: NoiseTerrainSettings, fltX: float, fltZ: float) -> float:
	var fltMoist: float = objS.tree_moisture(fltX, fltZ)
	if fltMoist <= FLT_MOISTURE_MIN:
		return 0.0
	var fltH: float = objS.height(fltX, fltZ)
	var fltDx: float = objS.height(fltX + FLT_SLOPE_SPAN, fltZ) - fltH
	var fltDz: float = objS.height(fltX, fltZ + FLT_SLOPE_SPAN) - fltH
	var fltNormalY: float = FLT_SLOPE_SPAN / sqrt(fltDx * fltDx + fltDz * fltDz + FLT_SLOPE_SPAN * FLT_SLOPE_SPAN)
	return cover(objS, fltMoist, fltH, fltNormalY)

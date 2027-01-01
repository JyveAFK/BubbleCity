class_name CityDrawnLand
extends RefCounted
## Works out any spot of land drawn as a line (CityLandCurve): up() is its height on the line's own scale, below 0 for sea, and
## rise() that in metres of hill and mountain. Made by CityRegion for a preset that has a line; nothing in it changes after that,
## so any thread may ask.
##
## The player always starts at world 0, 0, so the line is slid along until flat city land lies there. Mountains are made less steep
## than drawn where they have to be, or no highway could climb them.

## The steepest that drawn mountains rise, as a share.
const FLT_STEEPEST: float = 0.09
## The same for what the wobble adds up there.
const FLT_WOBBLE_STEEPEST: float = 0.05
const INT_STEPS: int = 512
## Flat land is made sure of this near the start, fading out to the second, metres.
const FLT_SURE: float = 1000.0
const FLT_SURE_FADE: float = 2600.0
## The start is about this far from the sea, if the city lies on it, metres.
const FLT_FROM_SEA: float = 2500.0
## How much further than the wobble's height the coasts are pushed about, metres for each point of it.
const FLT_PUSH: float = 120.0
const INT_TRIES: int = 400

var resCurve: CityLandCurve
## The line, with its mountains eased, in INT_STEPS steps.
var pckLine: PackedFloat32Array = PackedFloat32Array()
var pckAlongLine: PackedFloat32Array = PackedFloat32Array()
var noiWobble: FastNoiseLite
var noiPushX: FastNoiseLite
var noiPushZ: FastNoiseLite
var noiLand: FastNoiseLite
## Where on the two lines the start is (0 to 1).
var vc2Start: Vector2 = Vector2(0.5, 0.5)
## NOISE: added to every position, so that the start is on flat land.
var vc2Slide: Vector2 = Vector2.ZERO
## There is flat land, or a place where the wobble lifts some out of the sea.
var bolFlat: bool = true


func _init(resCurveIn: CityLandCurve, intSeed: int) -> void:
	resCurve = resCurveIn
	noiWobble = CityRegion._noise(intSeed, 21, 3)
	noiPushX = CityRegion._noise(intSeed, 22, 2)
	noiPushZ = CityRegion._noise(intSeed, 23, 2)
	noiLand = CityRegion._noise(intSeed, 24, 3)
	_make_lines()
	_find_start()
	if resCurve.intShape == CityLandCurve.Shape.NOISE:
		_find_slide(intSeed)


## Metres of land for the whole of a line.
func _long() -> float:
	match resCurve.intShape:
		CityLandCurve.Shape.MIDDLE:
			return maxf(resCurve.fltSize * 0.5, 100.0)
		CityLandCurve.Shape.NOISE:
			return maxf(resCurve.fltSize * 0.4, 100.0)
	return maxf(resCurve.fltSize, 100.0)


func _make_lines() -> void:
	pckLine.resize(INT_STEPS + 1)
	pckAlongLine.resize(INT_STEPS + 1)
	var pckRise: PackedFloat32Array = PackedFloat32Array()
	for intI: int in INT_STEPS + 1:
		var fltAt: float = float(intI) / float(INT_STEPS)
		pckLine[intI] = CityLandCurve.height_of(resCurve.pckAcross, fltAt)
		pckAlongLine[intI] = CityLandCurve.height_of(resCurve.pckAlong, fltAt) if resCurve.intShape == CityLandCurve.Shape.LINE else 0.0
		pckRise.append(rise_of(pckLine[intI]))
	var fltStep: float = _long() / float(INT_STEPS)
	# Never higher than the way from any lower ground allows: one sweep each way.
	_ease(pckRise, fltStep * FLT_STEEPEST)
	for intI: int in INT_STEPS + 1:
		if pckLine[intI] > CityLandCurve.FLT_CITY:
			pckLine[intI] = minf(pckLine[intI], _up_of(pckRise[intI]))
	_ease(pckAlongLine, fltStep * FLT_STEEPEST / _steepness(CityLandCurve.FLT_TOP))


static func _ease(pckOf: PackedFloat32Array, fltPerStep: float) -> void:
	for intI: int in range(1, pckOf.size()):
		pckOf[intI] = minf(pckOf[intI], pckOf[intI - 1] + fltPerStep)
	for intI: int in range(pckOf.size() - 2, -1, -1):
		pckOf[intI] = minf(pckOf[intI], pckOf[intI + 1] + fltPerStep)


## A height on the line as metres above the flat land.
func rise_of(fltUp: float) -> float:
	var fltT: float = clampf((fltUp - CityLandCurve.FLT_CITY) / (CityLandCurve.FLT_TOP - CityLandCurve.FLT_CITY), 0.0, 1.0)
	return resCurve.fltMountainHeight * fltT * sqrt(fltT)


func _up_of(fltRise: float) -> float:
	return CityLandCurve.FLT_CITY + (CityLandCurve.FLT_TOP - CityLandCurve.FLT_CITY) * pow(clampf(fltRise / maxf(resCurve.fltMountainHeight, 1.0), 0.0, 1.0), 2.0 / 3.0)


## Metres of rise for one more point at this height.
func _steepness(fltUp: float) -> float:
	var fltT: float = clampf((fltUp - CityLandCurve.FLT_CITY) / (CityLandCurve.FLT_TOP - CityLandCurve.FLT_CITY), 0.0, 1.0)
	return maxf(resCurve.fltMountainHeight * 1.5 * sqrt(fltT) / (CityLandCurve.FLT_TOP - CityLandCurve.FLT_CITY), 0.001)


static func _on(pckOf: PackedFloat32Array, fltAt: float) -> float:
	var fltStep: float = clampf(fltAt, 0.0, 1.0) * float(INT_STEPS)
	var intI: int = mini(int(fltStep), INT_STEPS - 1)
	return lerpf(pckOf[intI], pckOf[intI + 1], fltStep - float(intI))


## The height as drawn, without the wobble.
func drawn(fltX: float, fltZ: float) -> float:
	match resCurve.intShape:
		CityLandCurve.Shape.MIDDLE:
			# The middle lies west of the start.
			var fltFromX: float = fltX + vc2Start.x * _long()
			return _on(pckLine, sqrt(fltFromX * fltFromX + fltZ * fltZ) / _long())
		CityLandCurve.Shape.NOISE:
			var fltNoise: float = CityRegion.noise_at(noiLand, fltX + vc2Slide.x, fltZ + vc2Slide.y, maxf(resCurve.fltSize, 100.0))
			return _on(pckLine, 0.5 + 0.8 * fltNoise)
	return _on(pckLine, vc2Start.x + fltX / _long()) + _on(pckAlongLine, vc2Start.y + fltZ / _long())


## The height at world x, z on the line's scale: -20 to 100, and past those where the two lines add up.
func up(fltX: float, fltZ: float) -> float:
	var fltOut: float = 0.0
	if resCurve.fltWobble <= 0.0:
		fltOut = drawn(fltX, fltZ)
	else:
		var fltScale: float = maxf(resCurve.fltWobbleSize, 100.0)
		var fltPush: float = resCurve.fltWobble * FLT_PUSH
		fltOut = drawn(fltX + CityRegion.noise_at(noiPushX, fltX, fltZ, fltScale * 1.5) * fltPush,
			fltZ + CityRegion.noise_at(noiPushZ, fltX, fltZ, fltScale * 1.5) * fltPush)
		var fltMost: float = resCurve.fltWobble
		if fltOut + fltMost > CityLandCurve.FLT_CITY:
			fltMost = minf(fltMost, FLT_WOBBLE_STEEPEST * fltScale / (4.0 * _steepness(fltOut + fltMost)))
		fltOut += CityRegion.noise_at(noiWobble, fltX, fltZ, fltScale) * 1.4 * fltMost
	var fltR: float = sqrt(fltX * fltX + fltZ * fltZ)
	if fltR < FLT_SURE_FADE:
		fltOut = lerpf(clampf(fltOut, 3.0, 8.0), fltOut, smoothstep(FLT_SURE, FLT_SURE_FADE, fltR))
	return fltOut


## Metres of hill and mountain at world x, z.
func rise(fltX: float, fltZ: float) -> float:
	return rise_of(up(fltX, fltZ))


# ---------------------------------------------------------------- the start

## 2: flat land; 1: near enough to 0 for the wobble to lift some out of the sea; 0: neither.
func _flatness(fltUp: float) -> int:
	if fltUp >= 1.0 and fltUp <= CityLandCurve.FLT_CITY - 1.0:
		return 2
	return 1 if fltUp >= -resCurve.fltWobble * 0.7 and fltUp < 1.0 else 0


## Where on the lines the start goes: as picked if there is flat land, else a little way in from the sea on the widest flat stretch.
func _find_start() -> void:
	var intBest: int = 0
	var fltBest: float = -INF
	# North to south the middle is best, or as near to it as there is flat land.
	for intTry: int in 41:
		var fltAlong: float = 0.5 + (0.0 if intTry == 0 else (1.0 if intTry % 2 == 1 else -1.0) * ceilf(float(intTry) * 0.5) * 0.024)
		var fltLift: float = _on(pckAlongLine, fltAlong)
		if resCurve.fltStart >= 0.0:
			for intI: int in INT_STEPS + 1:
				var intFlat: int = _flatness(pckLine[intI] + fltLift)
				var fltScore: float = -absf(float(intI) / float(INT_STEPS) - resCurve.fltStart)
				if intFlat > intBest or (intFlat == intBest and intFlat > 0 and fltScore > fltBest + 0.05):
					intBest = intFlat
					fltBest = fltScore
					vc2Start = Vector2(float(intI) / float(INT_STEPS), fltAlong)
				elif intFlat == intBest and intFlat > 0 and is_equal_approx(vc2Start.y, fltAlong) and fltScore > fltBest:
					fltBest = fltScore
					vc2Start.x = float(intI) / float(INT_STEPS)
		else:
			var intFrom: int = -1
			for intI: int in INT_STEPS + 2:
				var intFlat: int = _flatness(pckLine[intI] + fltLift) if intI <= INT_STEPS else 0
				var intWas: int = _flatness(pckLine[intFrom] + fltLift) if intFrom >= 0 else 0
				if intFrom >= 0 and intFlat != intWas:
					var fltWide: float = minf(float(intI - intFrom) / float(INT_STEPS) * _long(), 12000.0)
					if intWas > intBest or (intWas == intBest and fltWide > fltBest * 1.2):
						intBest = intWas
						fltBest = fltWide
						vc2Start = Vector2(_place_in(intFrom, intI - 1, fltLift) if intWas == 2 else float(intFrom + intI - 1) * 0.5 / float(INT_STEPS), fltAlong)
					intFrom = -1
				if intFrom < 0 and intFlat > 0:
					intFrom = intI
		if intBest == 2:
			break
	bolFlat = intBest > 0


func _place_in(intFrom: int, intTo: int, fltLift: float) -> float:
	var fltIn: float = minf(FLT_FROM_SEA / _long() * float(INT_STEPS), float(intTo - intFrom) * 0.5)
	var fltAt: float = float(intFrom + intTo) * 0.5
	if intFrom > 0 and pckLine[intFrom - 1] + fltLift < 1.0:
		fltAt = float(intFrom) + fltIn
	elif intTo < INT_STEPS and pckLine[intTo + 1] + fltLift < 1.0:
		fltAt = float(intTo) - fltIn
	return fltAt / float(INT_STEPS)


## Random land: tries places until one has flat land all round it, and keeps the best.
func _find_slide(intSeed: int) -> void:
	var fltBest: float = -1.0
	var vc2Best: Vector2 = Vector2.ZERO
	for intTry: int in INT_TRIES:
		vc2Slide = Vector2(CitySettings.rand01([intSeed, 91, intTry]) - 0.5, CitySettings.rand01([intSeed, 92, intTry]) - 0.5) * 40.0 * resCurve.fltSize
		var fltScore: float = float(_flatness(drawn(0.0, 0.0))) * 4.0
		if fltScore <= 0.0:
			continue
		for intI: int in 8:
			var vc2Way: Vector2 = Vector2.from_angle(TAU * float(intI) / 8.0)
			fltScore += float(_flatness(drawn(vc2Way.x * 1800.0, vc2Way.y * 1800.0)))
		if fltScore > fltBest:
			fltBest = fltScore
			vc2Best = vc2Slide
		if fltScore >= 24.0:
			break
	vc2Slide = vc2Best
	bolFlat = fltBest > 0.0


## How much land a picture shows, metres across, and its middle: all of the line. fltAspect: the picture's width over its height.
func picture(fltAspect: float) -> Vector3:
	var fltSize: float = resCurve.fltSize
	match resCurve.intShape:
		CityLandCurve.Shape.MIDDLE:
			return Vector3(-vc2Start.x * _long(), 0.0, fltSize * fltAspect)
		CityLandCurve.Shape.NOISE:
			return Vector3(0.0, 0.0, fltSize * 5.0)
	var bolLevel: bool = true
	for vc2P: Vector2 in resCurve.pckAlong:
		bolLevel = bolLevel and absf(vc2P.y) < 0.5
	return Vector3((0.5 - vc2Start.x) * fltSize, (0.5 - vc2Start.y) * fltSize, fltSize * (1.0 if bolLevel else fltAspect))

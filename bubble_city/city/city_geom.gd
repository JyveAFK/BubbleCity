class_name CityGeom
extends RefCounted
## Small 2D geometry helpers for the layout, all on convex polygons in a cell's local metres
## (x, z as a Vector2's x, y). Pure functions with no state, so they are safe on worker
## threads. Polygons are kept with a positive area() (counter-clockwise with x right and z
## up, as on the map), so each edge's outward normal is (dz, -dx).

const FLT_EPSILON: float = 0.0001


## The signed area of pckPoly (positive when it winds the way this file keeps polygons).
static func area(pckPoly: PackedVector2Array) -> float:
	var fltSum: float = 0.0
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2A: Vector2 = pckPoly[intI]
		var vc2B: Vector2 = pckPoly[(intI + 1) % intCount]
		fltSum += vc2A.x * vc2B.y - vc2B.x * vc2A.y
	return fltSum * 0.5


## pckPoly winding the positive way (reversed if it wasn't).
static func positive(pckPoly: PackedVector2Array) -> PackedVector2Array:
	if area(pckPoly) >= 0.0:
		return pckPoly
	var pckOut: PackedVector2Array = pckPoly.duplicate()
	pckOut.reverse()
	return pckOut


static func centroid(pckPoly: PackedVector2Array) -> Vector2:
	var fltArea: float = 0.0
	var vc2Sum: Vector2 = Vector2.ZERO
	var intCount: int = pckPoly.size()
	if intCount == 0:
		return Vector2.ZERO
	for intI: int in range(intCount):
		var vc2A: Vector2 = pckPoly[intI]
		var vc2B: Vector2 = pckPoly[(intI + 1) % intCount]
		var fltCross: float = vc2A.x * vc2B.y - vc2B.x * vc2A.y
		fltArea += fltCross
		vc2Sum += (vc2A + vc2B) * fltCross
	if absf(fltArea) < FLT_EPSILON:
		var vc2Mean: Vector2 = Vector2.ZERO
		for vc2P: Vector2 in pckPoly:
			vc2Mean += vc2P
		return vc2Mean / float(intCount)
	return vc2Sum / (3.0 * fltArea)


## The part of pckPoly where vc2Normal . p <= fltC (Sutherland-Hodgman, one plane).
static func clip_half_plane(pckPoly: PackedVector2Array, vc2Normal: Vector2, fltC: float) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2Cur: Vector2 = pckPoly[intI]
		var vc2Next: Vector2 = pckPoly[(intI + 1) % intCount]
		var fltCur: float = vc2Normal.dot(vc2Cur) - fltC
		var fltNext: float = vc2Normal.dot(vc2Next) - fltC
		if fltCur <= 0.0:
			pckOut.append(vc2Cur)
			if fltNext > 0.0:
				pckOut.append(vc2Cur.lerp(vc2Next, fltCur / (fltCur - fltNext)))
		elif fltNext <= 0.0:
			pckOut.append(vc2Cur.lerp(vc2Next, fltCur / (fltCur - fltNext)))
	return pckOut


## pckSubject cut to the inside of the convex polygon pckClip, with pckClip's edges moved
## fltInset metres inwards first (0: as it is).
static func clip_convex(pckSubject: PackedVector2Array, pckClip: PackedVector2Array, fltInset: float = 0.0) -> PackedVector2Array:
	var pckClipPos: PackedVector2Array = positive(pckClip)
	var pckOut: PackedVector2Array = pckSubject
	var intCount: int = pckClipPos.size()
	for intI: int in range(intCount):
		if pckOut.size() < 3:
			return PackedVector2Array()
		var vc2A: Vector2 = pckClipPos[intI]
		var vc2B: Vector2 = pckClipPos[(intI + 1) % intCount]
		var vc2D: Vector2 = vc2B - vc2A
		if vc2D.length_squared() < FLT_EPSILON:
			continue
		var vc2N: Vector2 = Vector2(vc2D.y, -vc2D.x).normalized()
		pckOut = clip_half_plane(pckOut, vc2N, vc2N.dot(vc2A) - fltInset)
	return pckOut if pckOut.size() >= 3 else PackedVector2Array()


## The convex polygon pckPoly with every edge moved fltInset metres inwards.
static func inset_convex(pckPoly: PackedVector2Array, fltInset: float) -> PackedVector2Array:
	return clip_convex(positive(pckPoly), pckPoly, fltInset)


## The convex polygon with each edge i moved arrInsets[i] metres inwards (edge i runs from
## point i to point i + 1).
static func inset_edges(pckPoly: PackedVector2Array, arrInsets: PackedFloat32Array) -> PackedVector2Array:
	var bolFlip: bool = area(pckPoly) < 0.0
	var pckOut: PackedVector2Array = positive(pckPoly)
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2A: Vector2 = pckPoly[intI]
		var vc2B: Vector2 = pckPoly[(intI + 1) % intCount]
		if bolFlip:
			var vc2Swap: Vector2 = vc2A
			vc2A = vc2B
			vc2B = vc2Swap
		var vc2D: Vector2 = vc2B - vc2A
		if vc2D.length_squared() < FLT_EPSILON:
			continue
		var vc2N: Vector2 = Vector2(vc2D.y, -vc2D.x).normalized()
		pckOut = clip_half_plane(pckOut, vc2N, vc2N.dot(vc2A) - arrInsets[intI])
		if pckOut.size() < 3:
			return PackedVector2Array()
	return pckOut


## True if vc2P is inside the convex polygon (either winding).
static func contains_convex(pckPoly: PackedVector2Array, vc2P: Vector2) -> bool:
	var intCount: int = pckPoly.size()
	if intCount < 3:
		return false
	var fltSign: float = 0.0
	for intI: int in range(intCount):
		var vc2A: Vector2 = pckPoly[intI]
		var vc2B: Vector2 = pckPoly[(intI + 1) % intCount]
		var fltCross: float = (vc2B - vc2A).cross(vc2P - vc2A)
		if absf(fltCross) < FLT_EPSILON:
			continue
		if fltSign == 0.0:
			fltSign = signf(fltCross)
		elif signf(fltCross) != fltSign:
			return false
	return true


## The part of the line through vc2P0 along vc2Dir inside the convex polygon, as [start, end]
## (empty if it misses). Cyrus-Beck.
static func clip_line_convex(vc2P0: Vector2, vc2Dir: Vector2, pckPoly: PackedVector2Array) -> PackedVector2Array:
	return _clip_param(vc2P0, vc2Dir, -INF, INF, pckPoly)


## The part of the segment vc2A to vc2B inside the convex polygon, as [start, end] (empty if
## none of it is).
static func clip_segment_convex(vc2A: Vector2, vc2B: Vector2, pckPoly: PackedVector2Array) -> PackedVector2Array:
	return _clip_param(vc2A, vc2B - vc2A, 0.0, 1.0, pckPoly)


static func _clip_param(vc2P0: Vector2, vc2Dir: Vector2, fltT0: float, fltT1: float, pckPoly: PackedVector2Array) -> PackedVector2Array:
	var pckPos: PackedVector2Array = positive(pckPoly)
	var intCount: int = pckPos.size()
	var fltLow: float = fltT0
	var fltHigh: float = fltT1
	for intI: int in range(intCount):
		var vc2A: Vector2 = pckPos[intI]
		var vc2B: Vector2 = pckPos[(intI + 1) % intCount]
		var vc2D: Vector2 = vc2B - vc2A
		var vc2N: Vector2 = Vector2(vc2D.y, -vc2D.x)
		# Inside: n . (p - a) <= 0.
		var fltNum: float = vc2N.dot(vc2P0 - vc2A)
		var fltDen: float = vc2N.dot(vc2Dir)
		if absf(fltDen) < FLT_EPSILON:
			if fltNum > 0.0:
				return PackedVector2Array()
			continue
		var fltT: float = -fltNum / fltDen
		if fltDen > 0.0:
			fltHigh = minf(fltHigh, fltT)
		else:
			fltLow = maxf(fltLow, fltT)
		if fltLow > fltHigh:
			return PackedVector2Array()
	if is_inf(fltLow) or is_inf(fltHigh):
		return PackedVector2Array()
	return PackedVector2Array([vc2P0 + vc2Dir * fltLow, vc2P0 + vc2Dir * fltHigh])


static func closest_on_segment(vc2P: Vector2, vc2A: Vector2, vc2B: Vector2) -> Vector2:
	var vc2D: Vector2 = vc2B - vc2A
	var fltLen2: float = vc2D.length_squared()
	if fltLen2 < FLT_EPSILON:
		return vc2A
	var fltT: float = clampf((vc2P - vc2A).dot(vc2D) / fltLen2, 0.0, 1.0)
	return vc2A + vc2D * fltT


## Where segment A-B crosses segment C-D, or null.
static func segment_cross(vc2A: Vector2, vc2B: Vector2, vc2C: Vector2, vc2D: Vector2) -> Variant:
	var vc2R: Vector2 = vc2B - vc2A
	var vc2S: Vector2 = vc2D - vc2C
	var fltDen: float = vc2R.cross(vc2S)
	if absf(fltDen) < FLT_EPSILON:
		return null
	var fltT: float = (vc2C - vc2A).cross(vc2S) / fltDen
	var fltU: float = (vc2C - vc2A).cross(vc2R) / fltDen
	if fltT < 0.0 or fltT > 1.0 or fltU < 0.0 or fltU > 1.0:
		return null
	return vc2A + vc2R * fltT


## The closest point on the boundary of pckPoly to vc2P.
static func closest_on_boundary(pckPoly: PackedVector2Array, vc2P: Vector2) -> Vector2:
	var vc2Best: Vector2 = vc2P
	var fltBest: float = INF
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2Q: Vector2 = closest_on_segment(vc2P, pckPoly[intI], pckPoly[(intI + 1) % intCount])
		var fltD: float = vc2Q.distance_squared_to(vc2P)
		if fltD < fltBest:
			fltBest = fltD
			vc2Best = vc2Q
	return vc2Best


## A regular polygon (circle) round vc2Centre.
static func circle(vc2Centre: Vector2, fltRadius: float, intSides: int = 20) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(intSides):
		var fltA: float = TAU * float(intI) / float(intSides)
		pckOut.append(vc2Centre + Vector2(cos(fltA), sin(fltA)) * fltRadius)
	return pckOut


## A flat rectangle along the segment A-B, fltWidth wide (a road ribbon).
static func ribbon(vc2A: Vector2, vc2B: Vector2, fltWidth: float) -> PackedVector2Array:
	var vc2D: Vector2 = vc2B - vc2A
	if vc2D.length_squared() < FLT_EPSILON:
		return PackedVector2Array()
	var vc2Side: Vector2 = Vector2(vc2D.y, -vc2D.x).normalized() * (fltWidth * 0.5)
	return positive(PackedVector2Array([vc2A + vc2Side, vc2B + vc2Side, vc2B - vc2Side, vc2A - vc2Side]))

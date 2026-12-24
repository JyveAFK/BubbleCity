class_name CityFinder
extends RefCounted
## Finds the nearest airport, skyport or landmark to a spot (M6): the debug "Find nearest" on the
## teleport card. Airports and skyports come from CityAirports and the districts to try from
## CityLandmarks.kinds_of, neither of which lays a district out; only a likely district is laid
## out, to see where its landmark really stands. Slow the first time: call find() on a worker
## thread.

## What to look for: these, then every CityLandmarks.Kind (its number + INT_FIRST_KIND).
const INT_AIRPORT: int = 0
const INT_SKYPORT: int = 1
const INT_ANY_LANDMARK: int = 2
const INT_FIRST_KIND: int = 3
## How far out it looks: squares (airports, skyports) and districts (landmarks) each way.
const ARR_RINGS: Array[int] = [5, 8]
const INT_CELL_RINGS: int = 45
## Places nearer than this are where you already are, metres.
const FLT_HERE: float = 150.0

## Set from another thread to give up.
var bolStop: bool = false


## Everything find() can look for, in order.
static func names() -> Array[String]:
	var arrOut: Array[String] = ["Airport", "Skyport", "Any landmark"]
	arrOut.append_array(CityLandmarks.STR_NAMES)
	return arrOut


## The nearest one to world x, z that you aren't already at: [name, x, z, distance], or [] if
## there is none within reach.
func find(objLayout: CityLayout, intWhat: int, fltX: float, fltZ: float) -> Array:
	if intWhat == INT_AIRPORT:
		return _find_site(objLayout, CityAirports.Kind.AIRPORT, fltX, fltZ)
	if intWhat == INT_SKYPORT:
		return _find_site(objLayout, CityAirports.Kind.SKYPORT, fltX, fltZ)
	return _find_landmark(objLayout, intWhat - INT_FIRST_KIND, fltX, fltZ)


func _find_site(objLayout: CityLayout, intKind: int, fltX: float, fltZ: float) -> Array:
	var objAirports: CityAirports = objLayout.objAirports
	var arrBest: Array = []
	if objAirports.arrSquare[intKind] <= 0:
		return arrBest
	var fltBest: float = INF
	var fltSize: float = objAirports.square_size(intKind)
	var vc2iHere: Vector2i = objAirports.square_at(intKind, fltX, fltZ)
	for intRing: int in range(ARR_RINGS[intKind] + 1):
		# Nothing in this ring or past it can be nearer.
		if float(intRing - 1) * fltSize > fltBest:
			break
		for vc2iSquare: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			var objSite: CityAirports.Site = objAirports.site(intKind, vc2iSquare)
			if objSite == null:
				continue
			var fltFar: float = Vector2(objSite.fltX - fltX, objSite.fltZ - fltZ).length()
			if fltFar > FLT_HERE and fltFar < fltBest:
				fltBest = fltFar
				arrBest = [objSite.strName, objSite.fltX, objSite.fltZ, fltFar]
	return arrBest


## intKind: a CityLandmarks.Kind, or below 0 for any.
func _find_landmark(objLayout: CityLayout, intKind: int, fltX: float, fltZ: float) -> Array:
	var arrBest: Array = []
	var fltBest: float = INF
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intRing: int in range(INT_CELL_RINGS + 1):
		if float(intRing - 2) * objLayout.fltCell > fltBest:
			break
		for vc2iCell: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			var arrKinds: Array[int] = CityLandmarks.kinds_of(objLayout, vc2iCell)
			if arrKinds.is_empty() or (intKind >= 0 and not arrKinds.has(intKind)):
				continue
			var arrMid: Array[float] = objLayout.site_world(vc2iCell)
			if Vector2(arrMid[0] - fltX, arrMid[1] - fltZ).length() - objLayout.fltCell > fltBest:
				continue
			var objData: CityCellData = objLayout.make_cell(vc2iCell)
			for objLot: CityCellData.Lot in CityLandmarks.landmarks_in(objData):
				if intKind >= 0 and objLot.intLandmark != intKind:
					continue
				# In front of its door, so you see it rather than land in it.
				var vc2At: Vector2 = CityGeom.centroid(objLot.pckPolygon) + objLot.vc2Front * (CityLandmarks.ARR_SIZE[objLot.intLandmark].y * 0.5 + 6.0)
				var fltAtX: float = objData.fltOriginX + vc2At.x
				var fltAtZ: float = objData.fltOriginZ + vc2At.y
				var fltFar: float = Vector2(fltAtX - fltX, fltAtZ - fltZ).length()
				if fltFar > FLT_HERE and fltFar < fltBest:
					fltBest = fltFar
					arrBest = [CityLandmarks.STR_NAMES[objLot.intLandmark], fltAtX, fltAtZ, fltFar]
	return arrBest


## The squares exactly intRing away from one (itself for 0).
static func _ring(vc2iMid: Vector2i, intRing: int) -> Array[Vector2i]:
	var arrOut: Array[Vector2i] = []
	for intDy: int in range(-intRing, intRing + 1):
		var intStep: int = 1 if absi(intDy) == intRing else maxi(intRing * 2, 1)
		for intDx: int in range(-intRing, intRing + 1, intStep):
			arrOut.append(vc2iMid + Vector2i(intDx, intDy))
	return arrOut

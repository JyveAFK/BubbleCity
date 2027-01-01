class_name CityManholes
extends RefCounted
## The manholes you can climb through on foot (CitySewer.Manhole): finds the one you stand at, in the street or at the
## foot of its ladder in the drains, and the way through it. CityPlayer asks; WalkController.climb_way does the climbing.

## How near you must be, along the ground and up or down, metres.
const FLT_REACH: float = 1.5
const FLT_LEVEL: float = 1.2
## The feet end up this far over the street or the drain's floor, metres.
const FLT_OVER: float = 0.08


## The way through the manhole at vc3Feet, from this end of it to the other (scene positions), or empty if there is none
## near. A border road's drain belongs to one of its two districts only, so the ones all round are asked too.
static func way_from(vc3Feet: Vector3, nodStreamer: CityStreamer, nodOrigin: CityOrigin, vc2iCell: Vector2i) -> PackedVector3Array:
	if not nodStreamer.dicChunks.has(vc2iCell):
		return PackedVector3Array()
	var arrCells: Array[Vector2i] = [vc2iCell]
	for vc2iNext: Vector2i in nodStreamer.dicChunks[vc2iCell].objData.arrNeighbours:
		if not arrCells.has(vc2iNext):
			arrCells.append(vc2iNext)
	var pckBest: PackedVector3Array = PackedVector3Array()
	var fltBest: float = FLT_REACH
	for vc2iEach: Vector2i in arrCells:
		if not nodStreamer.dicChunks.has(vc2iEach):
			continue
		var objData: CityCellData = nodStreamer.dicChunks[vc2iEach].objData
		if objData.objSewer == null:
			continue
		var vc2Feet: Vector2 = Vector2(nodOrigin.world_x(vc3Feet.x) - objData.fltOriginX, nodOrigin.world_z(vc3Feet.z) - objData.fltOriginZ)
		for objManhole: CitySewer.Manhole in objData.objSewer.arrManholes:
			var fltFar: float = objManhole.vc2P.distance_to(vc2Feet)
			if fltFar >= fltBest:
				continue
			var fltX: float = objData.fltOriginX + objManhole.vc2P.x
			var fltZ: float = objData.fltOriginZ + objManhole.vc2P.y
			var fltStreet: float = CityGen.ground_height(fltX, fltZ)
			var vc3Top: Vector3 = Vector3(nodOrigin.scene_x(fltX), fltStreet + FLT_OVER, nodOrigin.scene_z(fltZ))
			var vc3Foot: Vector3 = vc3Top + Vector3.DOWN * CitySewer.FLT_FLOOR
			if absf(vc3Feet.y - vc3Top.y) < FLT_LEVEL:
				pckBest = PackedVector3Array([vc3Top, vc3Foot])
			elif absf(vc3Feet.y - vc3Foot.y) < FLT_LEVEL:
				pckBest = PackedVector3Array([vc3Foot, vc3Top])
			else:
				continue
			fltBest = fltFar
	return pckBest


static func goes_down(pckWay: PackedVector3Array) -> bool:
	return pckWay[1].y < pckWay[0].y

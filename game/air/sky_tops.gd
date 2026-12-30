class_name SkyTops
extends RefCounted
## How high things stand in one district, in squares of 10 m, for flying craft to keep clear of (SkyMap puts the districts together). Gathered on
## the worker thread that meshes the district, from what is solid in it and the tips of what isn't: aerials, spires, cables.

const INT_SQUARE: int = 10
## Only every so many points of what isn't solid are looked at: a box has 36, so its top is never missed.
const INT_SKIP: int = 5
const STR_THIN: Array[String] = ["low", "tall", "details", "cables", "village"]

## Its first square, counted from the world's 0, 0, and how many it is across and deep: all of the district, which can reach far out of its
## own square of the grid.
var intX0: int = 0
var intZ0: int = 0
var intWide: int = 0
var intDeep: int = 0
## Its first square's corner, metres from the district's own.
var vc2Corner: Vector2 = Vector2.ZERO
## The highest point in each square, row by row (z), or -INF where this district has nothing.
var pckTops: PackedFloat32Array = PackedFloat32Array()
## Whether it is city.
var bolBuilt: bool = false


static func gather(objData: CityCellData, dicBuilders: Dictionary[String, CityMeshBuilder]) -> SkyTops:
	var objOut: SkyTops = SkyTops.new()
	var intPerCell: int = roundi(CityGen.cell_size() / float(INT_SQUARE))
	var objGround: CityMeshBuilder = dicBuilders["collision"]
	var vc2From: Vector2 = Vector2.ZERO
	var vc2To: Vector2 = Vector2.ONE * CityGen.cell_size()
	for intI: int in range(0, objGround.pckVerts.size(), INT_SKIP):
		var vc2P: Vector2 = Vector2(objGround.pckVerts[intI].x, objGround.pckVerts[intI].z)
		vc2From = vc2From.min(vc2P)
		vc2To = vc2To.max(vc2P)
	# Its first square from its own corner.
	var intOutX: int = floori(vc2From.x / INT_SQUARE) - 1
	var intOutZ: int = floori(vc2From.y / INT_SQUARE) - 1
	objOut.intWide = ceili(vc2To.x / INT_SQUARE) + 1 - intOutX
	objOut.intDeep = ceili(vc2To.y / INT_SQUARE) + 1 - intOutZ
	objOut.intX0 = objData.vc2iCell.x * intPerCell + intOutX
	objOut.intZ0 = objData.vc2iCell.y * intPerCell + intOutZ
	objOut.vc2Corner = Vector2(float(intOutX), float(intOutZ)) * INT_SQUARE
	objOut.bolBuilt = objData.bolBuilt
	objOut.pckTops.resize(objOut.intWide * objOut.intDeep)
	objOut.pckTops.fill(-INF)
	# The ground, and the bottom of the water, under its own square.
	for intZ: int in range(intPerCell):
		for intX: int in range(intPerCell):
			objOut.pckTops[(intZ - intOutZ) * objOut.intWide + intX - intOutX] = maxf(objGround.ground_at((float(intX) + 0.5) * INT_SQUARE, (float(intZ) + 0.5) * INT_SQUARE), 0.0)
	objOut._add_solid(objGround.pckVerts)
	for strName: String in STR_THIN:
		var objFrom: CityMeshBuilder = dicBuilders[strName]
		for objB: CityMeshBuilder in [objFrom, objFrom.objMetal, objFrom.objStruts]:
			if objB != null:
				objOut._add_points(objB.pckVerts)
	return objOut


## The triangles that something could stand on: a building's roof is one, its walls add nothing.
func _add_solid(pckVerts: PackedVector3Array) -> void:
	const FLT_SCALE: float = 1.0 / float(INT_SQUARE)
	var fltShiftX: float = -vc2Corner.x * FLT_SCALE
	var fltShiftZ: float = -vc2Corner.y * FLT_SCALE
	for intI: int in range(0, pckVerts.size() - 2, 3):
		var vc3A: Vector3 = pckVerts[intI]
		var vc3B: Vector3 = pckVerts[intI + 1]
		var vc3C: Vector3 = pckVerts[intI + 2]
		var fltCross: float = (vc3B.x - vc3A.x) * (vc3C.z - vc3A.z) - (vc3B.z - vc3A.z) * (vc3C.x - vc3A.x)
		if absf(fltCross) < 0.2:
			continue
		var fltTop: float = maxf(vc3A.y, maxf(vc3B.y, vc3C.y))
		var intFromX: int = maxi(floori(minf(vc3A.x, minf(vc3B.x, vc3C.x)) * FLT_SCALE + fltShiftX), 0)
		var intFromZ: int = maxi(floori(minf(vc3A.z, minf(vc3B.z, vc3C.z)) * FLT_SCALE + fltShiftZ), 0)
		var intToX: int = mini(floori(maxf(vc3A.x, maxf(vc3B.x, vc3C.x)) * FLT_SCALE + fltShiftX), intWide - 1)
		var intToZ: int = mini(floori(maxf(vc3A.z, maxf(vc3B.z, vc3C.z)) * FLT_SCALE + fltShiftZ), intDeep - 1)
		var bolSmall: bool = intToX - intFromX < 2 and intToZ - intFromZ < 2
		for intZ: int in range(intFromZ, intToZ + 1):
			var intRow: int = intZ * intWide
			for intX: int in range(intFromX, intToX + 1):
				if pckTops[intRow + intX] < fltTop and (bolSmall or _touches(vc3A, vc3B, vc3C, signf(fltCross),
						Vector2((float(intX) + 0.5 - fltShiftX) * INT_SQUARE, (float(intZ) + 0.5 - fltShiftZ) * INT_SQUARE))):
					pckTops[intRow + intX] = fltTop


## Whether a square's middle is in a triangle seen from above, or near enough for the square to reach into it.
static func _touches(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, fltWay: float, vc2At: Vector2) -> bool:
	for arrEdge: Array in [[vc3A, vc3B], [vc3B, vc3C], [vc3C, vc3A]]:
		var vc2Along: Vector2 = Vector2(arrEdge[1].x - arrEdge[0].x, arrEdge[1].z - arrEdge[0].z)
		var fltReach: float = (absf(vc2Along.x) + absf(vc2Along.y)) * float(INT_SQUARE) * 0.5
		if vc2Along.cross(vc2At - Vector2(arrEdge[0].x, arrEdge[0].z)) * fltWay < -fltReach:
			return false
	return true


func _add_points(pckVerts: PackedVector3Array) -> void:
	for intI: int in range(0, pckVerts.size(), INT_SKIP):
		var vc3P: Vector3 = pckVerts[intI]
		var intX: int = floori((vc3P.x - vc2Corner.x) / INT_SQUARE)
		var intZ: int = floori((vc3P.z - vc2Corner.y) / INT_SQUARE)
		if intX >= 0 and intZ >= 0 and intX < intWide and intZ < intDeep and pckTops[intZ * intWide + intX] < vc3P.y:
			pckTops[intZ * intWide + intX] = vc3P.y

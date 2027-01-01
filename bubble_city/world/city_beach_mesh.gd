class_name CityBeachMesh
extends RefCounted
## Draws a district's beach (CityBeach): the sand, wet and shining down by the water, into the "ground"
## surface and the collision, and lamps along the footpath behind it.

const COL_DRY: Color = Color(0.5, 0.42, 0.27, 0.02)
const COL_WET: Color = Color(0.3, 0.25, 0.17, 0.02)
## Sand up to this far over the water is wet, and dry from this far over it, metres.
const FLT_WET: float = 0.16
const FLT_DRY: float = 0.32
## Shoreline from one lamp to the next, and how far in from it they stand, metres.
const FLT_LAMPS: float = 36.0
const FLT_LAMP_IN: float = 0.5
## Lighter and darker patches: by how much, as a share, and how far across, metres.
const FLT_PATCHES: float = 0.14
const FLT_PATCH_SCALE: float = 40.0


static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	if objData.pckSand.is_empty():
		return
	var objOut: CityMeshBuilder = dicB["ground"]
	var objCol: CityMeshBuilder = dicB["collision"]
	var noiPatch: FastNoiseLite = CityGen.objLayout.objBeach.noiChance
	for intI: int in range(0, objData.pckSand.size(), 3):
		var intFirst: int = objOut.pckVerts.size()
		objOut._tri_smooth(objOut._lift(objData.pckSand[intI]), objOut._lift(objData.pckSand[intI + 1]), objOut._lift(objData.pckSand[intI + 2]),
			objData.pckSandNormals[intI], objData.pckSandNormals[intI + 1], objData.pckSandNormals[intI + 2], COL_DRY, CityBlockout.VC2_UV_DRY)
		for intK: int in range(3):
			var vc3P: Vector3 = objData.pckSand[intI + intK]
			var fltDry: float = smoothstep(FLT_WET, FLT_DRY, vc3P.y - objData.fltWaterLevel)
			var fltShade: float = 1.0 + FLT_PATCHES * CityRegion.noise_at(noiPatch, objData.fltOriginX + vc3P.x, objData.fltOriginZ + vc3P.z, FLT_PATCH_SCALE)
			var colSand: Color = COL_WET.lerp(COL_DRY, fltDry)
			objOut.pckColours[intFirst + intK] = Color(colSand.r * fltShade, colSand.g * fltShade, colSand.b * fltShade, colSand.a)
			objOut.pckUvs[intFirst + intK] = CityBlockout.VC2_UV_DRY * fltDry
		objCol._tri(objData.pckSand[intI], objData.pckSand[intI + 1], objData.pckSand[intI + 2], Vector3.UP, COL_DRY, Vector2.ZERO)
	if objData.bolBuilt:
		_lamps(objData, dicB["details"])


static func _lamps(objData: CityCellData, objOut: CityMeshBuilder) -> void:
	var fltNext: float = FLT_LAMPS * 0.5
	for intI: int in range(objData.pckBeachShore.size()):
		if objData.pckBeachShore[intI] == 0:
			continue
		var vc2P: Vector2 = objData.pckShore[intI * 2]
		var vc2D: Vector2 = objData.pckShore[intI * 2 + 1] - vc2P
		var fltLong: float = vc2D.length()
		fltNext -= fltLong
		if fltNext > 0.0 or fltLong < 0.5:
			continue
		fltNext = FLT_LAMPS
		var vc2At: Vector2 = vc2P + vc2D * 0.5 + Vector2(-vc2D.y, vc2D.x) / fltLong * FLT_LAMP_IN
		var vc3Foot: Vector3 = Vector3(vc2At.x, CityStreets.Y_PARK, vc2At.y)
		objOut.box(vc3Foot + Vector3.UP * 2.0, Vector3(0.08, 0.0, 0.0), Vector3(0.0, 2.0, 0.0), Vector3(0.0, 0.0, 0.08), CityBuildings.COL_POLE)
		objOut.box(vc3Foot + Vector3.UP * 4.1, Vector3(0.25, 0.0, 0.0), Vector3(0.0, 0.15, 0.0), Vector3(0.0, 0.0, 0.25), CityBuildings.COL_LAMP)

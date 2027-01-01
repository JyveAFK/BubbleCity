class_name RoofPads
extends RefCounted
## Landing pads for flying craft on some of the city's flat roofs: a raised round deck with lamps round its edge and a mark on it, solid
## like the roof. Made while a district is meshed (CityBuildings._roof), in place of that roof's plant rooms, tanks and aerials, and kept in
## CityCellData.arrRoofPads for the traffic in the air (AirTraffic).

## The deck's radius and height over the roof, metres. The largest taxi is 10 m wide with its fans.
const FLT_RADIUS: float = 6.2
const FLT_DECK: float = 0.45
## Share of the roofs with room that have one, by CityCellData.LotType. Any other type has none.
const DIC_CHANCES: Dictionary[int, float] = {
	CityCellData.LotType.SKYSCRAPER: 0.6,
	CityCellData.LotType.LANDMARK: 0.5,
	CityCellData.LotType.MIDRISE: 0.22,
	CityCellData.LotType.WAREHOUSE: 0.22,
}
## A tower this tall, metres, is for couriers only, and has a pad this often.
const FLT_TOWER: float = 110.0
const FLT_TOWER_CHANCE: float = 0.15
const COL_DECK: Color = Color(0.13, 0.135, 0.15, 0.0)
const COL_MARK: Color = Color(0.72, 0.72, 0.68, 0.12)
const COL_HUT: Color = Color(0.26, 0.27, 0.3, 0.0)
const COL_CORPORATE: Color = Color(0.45, 0.75, 1.0, 3.0)
const COL_ORDINARY: Color = Color(1.0, 0.72, 0.3, 3.0)
const INT_LAMPS: int = 12


class Pad:
	extends RefCounted
	## Its middle, world metres (64-bit), and its deck's height.
	var fltX: float = 0.0
	var fltZ: float = 0.0
	var fltY: float = 0.0
	## On a corporation's tower: rocket couriers use these.
	var bolCorporate: bool = false
	## At a skyport, on the ground: skimmers use these (CityAirportMesh._skyport).
	var bolPort: bool = false
	## No pad at all but a place in the air, where police and private security hover (AirPlan).
	var bolAir: bool = false

	## The same pad always has the same key, also once its district has been made again.
	func key() -> Vector2i:
		return Vector2i(roundi(fltX), roundi(fltZ))


## Puts a pad on a roof if it is one of those that have one. True if so: nothing else goes on it then.
static func build(objData: CityCellData, objLot: CityCellData.Lot, pckRoof: PackedVector2Array, fltTop: float, objOut: CityMeshBuilder,
		objCol: CityMeshBuilder, intSeed: int) -> bool:
	var bolTower: bool = objLot.fltHeight > FLT_TOWER
	if CitySettings.rand01([intSeed, 311]) >= (FLT_TOWER_CHANCE if bolTower else float(DIC_CHANCES.get(objLot.intType, 0.0))):
		return false
	if objLot.intType == CityCellData.LotType.LANDMARK and (objData.intStyle == CityDistrictStyle.Style.GOTHIC or objData.fltFantasy >= 0.5):
		return false # Those have a spire.
	var vc2At: Vector2 = CityGeom.centroid(pckRoof)
	var pckRoom: PackedVector2Array = CityGeom.inset_convex(pckRoof, FLT_RADIUS + 0.4)
	if pckRoom.size() < 3 or not CityGeom.contains_convex(pckRoom, vc2At):
		return false
	var objPad: Pad = Pad.new()
	objPad.fltX = objData.fltOriginX + float(vc2At.x)
	objPad.fltZ = objData.fltOriginZ + float(vc2At.y)
	objPad.fltY = fltTop + FLT_DECK + (0.0 if is_nan(objOut.fltPad) else objOut.fltPad)
	objPad.bolCorporate = bolTower or (objLot.intType == CityCellData.LotType.SKYSCRAPER and objData.intStyle == CityDistrictStyle.Style.CORE)
	objData.arrRoofPads.append(objPad)
	objOut.set_people(CityPeople.Kind.HUMAN)
	var pckDeck: PackedVector2Array = CityGeom.circle(vc2At, FLT_RADIUS, 16)
	objOut.prism(pckDeck, fltTop, fltTop + FLT_DECK, COL_DECK.lightened(0.1), COL_DECK, false, 0.0)
	var fltWas: float = objCol.fltPad
	objCol.fltPad = objOut.fltPad
	objCol.prism(pckDeck, fltTop - 0.1, fltTop + FLT_DECK, Color.WHITE, Color.WHITE, false, 0.0)
	objCol.fltPad = fltWas
	_mark(objOut, vc2At, fltTop + FLT_DECK, COL_CORPORATE if objPad.bolCorporate else COL_ORDINARY, CitySettings.rand01([intSeed, 312]) * PI)
	_beside(objOut, pckRoof, vc2At, fltTop, intSeed)
	return true


## A letter H, a lit ring round it, and the lamps.
static func _mark(objOut: CityMeshBuilder, vc2At: Vector2, fltY: float, colLamp: Color, fltTurn: float) -> void:
	var vc3At: Vector3 = Vector3(vc2At.x, fltY, vc2At.y)
	var basTurn: Basis = Basis(Vector3.UP, fltTurn)
	for vc4Bar: Vector4 in [Vector4(-1.1, 0.0, 0.28, 1.7), Vector4(1.1, 0.0, 0.28, 1.7), Vector4(0.0, 0.0, 0.82, 0.26)]:
		objOut.box(vc3At + basTurn * Vector3(vc4Bar.x, 0.0, vc4Bar.y), basTurn.x * vc4Bar.z, Vector3(0.0, 0.03, 0.0), basTurn.z * vc4Bar.w, COL_MARK)
	for intI: int in range(INT_LAMPS):
		var basAt: Basis = Basis(Vector3.UP, TAU * float(intI) / float(INT_LAMPS))
		objOut.box(vc3At + basAt * Vector3(0.0, 0.0, FLT_RADIUS - 0.35), basAt.x * 0.2, Vector3(0.0, 0.14, 0.0), basAt.z * 0.12, colLamp)
		# Under the brightness that throws light on the streets (CityGlows).
		objOut.box(vc3At + basAt * Vector3(0.0, 0.0, 3.4), basAt.x * 0.62, Vector3(0.0, 0.03, 0.0), basAt.z * 0.07, Color(colLamp, 1.2))


## Beside the deck, where there is room: the way down into the building, in the corner with the most of it, and some machinery in the others.
static func _beside(objOut: CityMeshBuilder, pckRoof: PackedVector2Array, vc2At: Vector2, fltTop: float, intSeed: int) -> void:
	var vc2Best: Vector2 = vc2At
	var pckCorners: PackedVector2Array = CityGeom.inset_convex(pckRoof, 2.0)
	for vc2P: Vector2 in pckCorners:
		if vc2P.distance_to(vc2At) > vc2Best.distance_to(vc2At):
			vc2Best = vc2P
	var fltAway: float = vc2Best.distance_to(vc2At)
	if fltAway < FLT_RADIUS + 2.2:
		return
	var vc2Out: Vector2 = (vc2Best - vc2At) / fltAway
	var vc3X: Vector3 = Vector3(vc2Out.y, 0.0, -vc2Out.x)
	var vc3Z: Vector3 = Vector3(-vc2Out.x, 0.0, -vc2Out.y)
	var vc3At: Vector3 = Vector3(vc2Best.x, fltTop, vc2Best.y)
	objOut.box(vc3At + Vector3(0.0, 1.25, 0.0), vc3X * 1.4, Vector3(0.0, 1.25, 0.0), vc3Z * 1.2, COL_HUT)
	objOut.box(vc3At + Vector3(0.0, 1.05, 0.0) + vc3Z * 1.22, vc3X * 0.5, Vector3(0.0, 1.05, 0.0), vc3Z * 0.04, CityBuildings.COL_DOOR)
	objOut.box(vc3At + Vector3(0.0, 2.25, 0.0) + vc3Z * 1.28, vc3X * 0.3, Vector3(0.0, 0.07, 0.0), vc3Z * 0.08, CityBuildings.COL_DOOR_LAMP)
	for intI: int in range(pckCorners.size()):
		var vc2P: Vector2 = pckCorners[intI].move_toward(vc2At, 1.5)
		if vc2P.distance_to(vc2At) > FLT_RADIUS + 5.0 and vc2P.distance_to(vc2Best) > 5.0 and CitySettings.rand01([intSeed, 314, intI]) < 0.6:
			var fltHalf: float = lerpf(0.5, 0.9, CitySettings.rand01([intSeed, 315, intI]))
			objOut.box(Vector3(vc2P.x, fltTop + fltHalf, vc2P.y), vc3X * 1.5, Vector3(0.0, fltHalf, 0.0), vc3Z * 1.0, CityBuildings.COL_ROOF_KIT)
	# An aerial's pole where it is well away from the craft.
	if fltAway > FLT_RADIUS + 5.0:
		var fltHigh: float = lerpf(2.0, 4.5, CitySettings.rand01([intSeed, 313]))
		var vc3Pole: Vector3 = vc3At + vc3X * 1.1 + Vector3(0.0, 2.5, 0.0)
		objOut.box(vc3Pole + Vector3(0.0, fltHigh * 0.5, 0.0), Vector3(0.05, 0.0, 0.0), Vector3(0.0, fltHigh * 0.5, 0.0), Vector3(0.0, 0.0, 0.05), CityBuildings.COL_ANTENNA)
		objOut.box(vc3Pole + Vector3(0.0, fltHigh + 0.1, 0.0), Vector3(0.12, 0.0, 0.0), Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.0, 0.12), CityBuildings.COL_BEACON)

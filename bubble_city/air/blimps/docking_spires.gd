class_name DockingSpires
extends RefCounted
## Where blimps dock: a lattice mast on the roof of a few corporate towers, with a gangway round its head, and mooring masts beside the runway
## at airports. Made while a district is meshed (CityBuildings._roof, CityAirportMesh._airport) and kept in CityCellData.arrDocks for the
## blimps (Blimps).

## Share of the corporate towers this tall, metres, that have one if there is room.
const FLT_CHANCE: float = 0.045
const FLT_TOWER: float = 200.0
## A mast's height, metres, and half its width at the foot. A blimp's nose is at the top, so the rest of it hangs clear of the roof.
const FLT_HIGH: float = 25.0
const FLT_FOOT: float = 3.4
const FLT_NECK: float = 0.75
## At an airport the blimp's cabin comes down to just over the grass.
const FLT_AIRPORT_HIGH: float = 14.5
## Mooring masts at an airport: along the runway from its middle, and across it.
const ARR_AIRPORT: Array[Vector2] = [Vector2(-240.0, -145.0), Vector2(240.0, -145.0)]
## From the mast's middle to a docked blimp's nose, metres.
const FLT_COUPLING: float = 1.5
const COL_STEEL: Color = Color(0.62, 0.64, 0.68, 0.0)
const COL_DARK: Color = Color(0.15, 0.16, 0.18, 0.0)
const COL_FLOOR: Color = Color(0.24, 0.25, 0.27, 0.0)
const COL_LAMP: Color = Color(0.45, 0.75, 1.0, 3.0)


class Dock:
	extends RefCounted
	## The mast's middle, world metres (64-bit), and the height of a docked blimp's nose.
	var fltX: float = 0.0
	var fltZ: float = 0.0
	var fltY: float = 0.0
	## At an airport, blimps lie along the runway: this way or the opposite.
	var bolAirport: bool = false
	var vc2Along: Vector2 = Vector2.ZERO
	## High over the roofs, at the neighbourhood in the sky (SkyTown): blimps come in and leave at its height, and lie with their nose along vc2Along.
	var bolHigh: bool = false

	## The same mast always has the same key, also once its district has been made again.
	func key() -> Vector2i:
		return Vector2i(roundi(fltX), roundi(fltZ))


## Puts a docking spire on a roof if it is one of those that have one. True if so: nothing else goes on it then. objBig is what is seen from
## afar, objFine what is only seen close up.
static func build(objData: CityCellData, objLot: CityCellData.Lot, pckRoof: PackedVector2Array, fltTop: float, objBig: CityMeshBuilder,
		objFine: CityMeshBuilder, objCol: CityMeshBuilder, intSeed: int) -> bool:
	if objLot.intType != CityCellData.LotType.SKYSCRAPER or objData.intStyle != CityDistrictStyle.Style.CORE or objLot.fltHeight < FLT_TOWER \
			or CitySettings.rand01([intSeed, 321]) >= FLT_CHANCE:
		return false
	var vc2At: Vector2 = CityGeom.centroid(pckRoof)
	var pckRoom: PackedVector2Array = CityGeom.inset_convex(pckRoof, FLT_FOOT + 1.2)
	if pckRoom.size() < 3 or not CityGeom.contains_convex(pckRoom, vc2At):
		return false
	var fltWasBig: float = objBig.fltPad
	var fltWasCol: float = objCol.fltPad
	objBig.fltPad = objFine.fltPad
	objCol.fltPad = objFine.fltPad
	objBig.set_people(CityPeople.Kind.HUMAN)
	objFine.set_people(CityPeople.Kind.HUMAN)
	var trnFoot: Transform3D = Transform3D(Basis(Vector3.UP, objData.fltGridAngle), Vector3(vc2At.x, fltTop, vc2At.y))
	_mast(objBig, objFine, objCol, trnFoot, FLT_HIGH, FLT_FOOT)
	# The way down into the building, beside the foot.
	_part(objFine, trnFoot, Vector3(0.0, 1.3, 0.0), Vector3(2.6, 2.6, 2.6), COL_DARK)
	_part(objFine, trnFoot, Vector3(0.0, 1.05, 1.33), Vector3(1.0, 2.1, 0.06), CityBuildings.COL_DOOR)
	_part(objFine, trnFoot, Vector3(0.0, 2.3, 1.4), Vector3(0.7, 0.14, 0.14), CityBuildings.COL_DOOR_LAMP)
	objBig.fltPad = fltWasBig
	objCol.fltPad = fltWasCol
	_note(objData, objData.fltOriginX + float(vc2At.x), objData.fltOriginZ + float(vc2At.y), fltTop + FLT_HIGH + (0.0 if is_nan(objFine.fltPad) else objFine.fltPad))
	return true


## The mooring masts of the part of an airport that lies in a district.
static func at_airport(objPart: CityAirportMesh.Part) -> void:
	for vc2At: Vector2 in ARR_AIRPORT:
		if not objPart.owns(vc2At.x, vc2At.y):
			continue
		_mast(objPart.objLow, objPart.objLow, objPart.objFrame.objCol, objPart.objFrame.xfSite * Transform3D(Basis.IDENTITY, Vector3(vc2At.x, 0.0, vc2At.y)),
			FLT_AIRPORT_HIGH, 2.2)
		var objDock: Dock = _note(objPart.objData, objPart.objSite.world_x(vc2At), objPart.objSite.world_z(vc2At), objPart.objSite.fltLevel + FLT_AIRPORT_HIGH)
		objDock.bolAirport = true
		objDock.vc2Along = objPart.objSite.vc2Along


static func _note(objData: CityCellData, fltX: float, fltZ: float, fltY: float) -> Dock:
	var objDock: Dock = Dock.new()
	objDock.fltX = fltX
	objDock.fltZ = fltZ
	objDock.fltY = fltY
	objData.arrDocks.append(objDock)
	return objDock


## Four legs that lean in to a neck, braced, with a gangway under the head that a blimp's nose is held by, lamps, and a red beacon on top.
static func _mast(objBig: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder, trnFoot: Transform3D, fltHigh: float, fltFoot: float) -> void:
	var fltDeck: float = fltHigh - 3.2
	var intBays: int = maxi(2, roundi(fltDeck / 5.5))
	for intI: int in range(4):
		var basSide: Basis = Basis(Vector3.UP, PI * 0.5 * float(intI))
		var vc3Low: Vector3 = basSide * Vector3(fltFoot, 0.0, fltFoot)
		var vc3High: Vector3 = basSide * Vector3(FLT_NECK, 0.0, FLT_NECK) + Vector3(0.0, fltDeck, 0.0)
		_bar(objBig, trnFoot, vc3Low, vc3High, 0.42, COL_STEEL)
		var vc3LowNext: Vector3 = Basis(Vector3.UP, PI * 0.5) * vc3Low
		var vc3HighNext: Vector3 = Basis(Vector3.UP, PI * 0.5) * (vc3High * Vector3(1.0, 0.0, 1.0)) + Vector3(0.0, fltDeck, 0.0)
		for intBay: int in range(intBays):
			var fltFrom: float = float(intBay) / float(intBays)
			var fltTo: float = float(intBay + 1) / float(intBays)
			_bar(objBig, trnFoot, vc3Low.lerp(vc3High, fltFrom), vc3LowNext.lerp(vc3HighNext, fltTo), 0.2, COL_STEEL)
			_bar(objBig, trnFoot, vc3LowNext.lerp(vc3HighNext, fltFrom), vc3Low.lerp(vc3High, fltTo), 0.2, COL_STEEL)
			_bar(objBig, trnFoot, vc3Low.lerp(vc3High, fltTo), vc3LowNext.lerp(vc3HighNext, fltTo), 0.24, COL_STEEL)
		# Red lamps half way up, so the mast shows at night.
		_part(objBig, trnFoot, vc3Low.lerp(vc3High, 0.5) * Vector3(1.12, 1.0, 1.12), Vector3(0.4, 0.4, 0.4), CityBuildings.COL_BEACON)
	# The gangway, with a rail and lamps round it.
	var vc3Deck: Vector3 = trnFoot * Vector3(0.0, fltDeck, 0.0)
	objBig.cone(vc3Deck + Vector3(0.0, -0.9, 0.0), 1.0, 2.6, 0.9, 12, COL_DARK, COL_DARK)
	objBig.cone(vc3Deck, 2.8, 2.8, 0.22, 12, COL_FLOOR, COL_FLOOR)
	for intI: int in range(12):
		var fltTurn: float = TAU * float(intI) / 12.0
		var vc3Post: Vector3 = Vector3(sin(fltTurn), 0.0, cos(fltTurn)) * 2.65 + Vector3(0.0, fltDeck + 0.2, 0.0)
		var vc3Next: Vector3 = Vector3(sin(fltTurn + TAU / 12.0), 0.0, cos(fltTurn + TAU / 12.0)) * 2.65 + Vector3(0.0, fltDeck + 0.2, 0.0)
		_bar(objFine, trnFoot, vc3Post, vc3Post + Vector3(0.0, 1.1, 0.0), 0.07, COL_STEEL)
		_bar(objFine, trnFoot, vc3Post + Vector3(0.0, 1.1, 0.0), vc3Next + Vector3(0.0, 1.1, 0.0), 0.07, COL_STEEL)
		if intI % 3 == 0:
			_part(objBig, trnFoot, vc3Post * Vector3(1.05, 1.0, 1.05), Vector3(0.45, 0.3, 0.45), COL_LAMP)
	# The head, which turns with the blimp, and the beacon on a rod over it.
	objBig.cone(vc3Deck, 0.7, 0.55, fltHigh - fltDeck - 0.8, 10, COL_STEEL, COL_STEEL)
	objBig.cone(vc3Deck + Vector3(0.0, fltHigh - fltDeck - 0.8, 0.0), 1.15, 1.15, 1.6, 12, COL_DARK, COL_DARK)
	objBig.cone(vc3Deck + Vector3(0.0, fltHigh - fltDeck + 0.8, 0.0), 0.2, 0.08, 3.4, 6, COL_STEEL, COL_STEEL)
	_part(objBig, trnFoot, Vector3(0.0, fltHigh + 4.4, 0.0), Vector3(0.7, 0.6, 0.7), CityBuildings.COL_BEACON)
	objCol.prism(_square(trnFoot, fltFoot), trnFoot.origin.y - 0.1, trnFoot.origin.y + fltDeck * 0.5, Color.WHITE, Color.WHITE, false, 0.0)
	objCol.prism(_square(trnFoot, 1.5), trnFoot.origin.y + fltDeck * 0.5, trnFoot.origin.y + fltHigh + 0.8, Color.WHITE, Color.WHITE, false, 0.0)
	objCol.prism(_square(trnFoot, 2.4), trnFoot.origin.y + fltDeck - 0.6, trnFoot.origin.y + fltDeck + 0.22, Color.WHITE, Color.WHITE, false, 0.0)


static func _square(trnFoot: Transform3D, fltHalf: float) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for vc2Corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		var vc3P: Vector3 = trnFoot * Vector3(vc2Corner.x * fltHalf, 0.0, vc2Corner.y * fltHalf)
		pckOut.append(Vector2(vc3P.x, vc3P.z))
	return CityGeom.positive(pckOut)


static func _part(objOut: CityMeshBuilder, trnFoot: Transform3D, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	objOut.box(trnFoot * vc3At, trnFoot.basis.x * vc3Size.x * 0.5, trnFoot.basis.y * vc3Size.y * 0.5, trnFoot.basis.z * vc3Size.z * 0.5, colIn)


static func _bar(objOut: CityMeshBuilder, trnFoot: Transform3D, vc3A: Vector3, vc3B: Vector3, fltThick: float, colIn: Color) -> void:
	var vc3From: Vector3 = trnFoot * vc3A
	var vc3To: Vector3 = trnFoot * vc3B
	var vc3Way: Vector3 = (vc3To - vc3From).normalized()
	var vc3X: Vector3 = vc3Way.cross(Vector3.UP if absf(vc3Way.y) < 0.95 else Vector3.RIGHT).normalized()
	objOut.box((vc3From + vc3To) * 0.5, vc3X * fltThick * 0.5, (vc3To - vc3From) * 0.5, vc3X.cross(vc3Way) * fltThick * 0.5, colIn)

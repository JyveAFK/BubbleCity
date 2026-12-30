class_name FlyerCheck
extends RefCounted
## Whether a flying craft (VehicleRecipe) would work: something to keep it up, balanced on both sides and front to back, nothing overlapping, blades
## clear of everything, and nothing under its landing gear. The vehicle editor shows what it says, and the game's own (FlyerMaker) must pass it.
## It measures the real parts, so your own models count at the size they are.

## Parts that keep a craft up or push it, by how their names start, and how much of its weight each could take next to the others, for its size.
const DIC_LIFTS: Dictionary[String, float] = {"rotor_main": 1.0, "rotor_twin": 1.4, "fan": 1.0, "thruster": 1.6, "rocket": 1.6, "lift_jet": 0.6, "hover_pad": 0.4, "engine_jet": 0.5, "engine_turbine": 0.5, "propeller": 0.3}
## Fixed on others on purpose, or too thin to matter: they may touch.
const STR_JOINS: Array[String] = ["arm", "marking", "running", "glow", "lamp", "indicator", "antenna", "beacons", "light", "hatch", "crane", "seat", "handlebars", "saddle", "porthole", "gear", "hardpoint"]
const STR_BLADES: Array[String] = ["rotor", "propeller", "fan"]
## How far apart lift may be from the middle: of the width between left and right, and of the length.
const FLT_SIDEWAYS: float = 0.02
const FLT_ALONG: float = 0.22
## Parts may touch by this much, metres, and something may hang this far under the gear.
const FLT_TOUCH: float = 0.06
const FLT_UNDER: float = 0.06
const INT_SPOKES: int = 24


## Everything wrong with it, in plain words; empty if it is safe.
static func problems(resRecipe: VehicleRecipe) -> PackedStringArray:
	var pckOut: PackedStringArray = PackedStringArray()
	var arrPieces: Array[Array] = VehicleKit.pieces(resRecipe, null)
	if arrPieces.is_empty() or arrPieces[0][0] != -1:
		pckOut.append("It has no hull.")
		return pckOut
	for resFitting: KitFitting in resRecipe.arrFittings:
		if resFitting != null and resFitting.strPart != "" and VehicleKit.spots(VehicleKit.mounts(resRecipe.strBody), resFitting.strMount).is_empty():
			pckOut.append("%s has no place on this hull." % KitLibrary.title_of(resFitting.strPart))
	_check_lift(resRecipe, arrPieces, pckOut)
	_check_weapons(resRecipe, pckOut)
	_check_ground(resRecipe, arrPieces, pckOut)
	_check_blades(resRecipe, arrPieces, pckOut)
	_check_overlaps(resRecipe, arrPieces, pckOut)
	return pckOut


static func _name(resRecipe: VehicleRecipe, arrPiece: Array) -> String:
	return "body" if arrPiece[0] == -1 else resRecipe.arrFittings[arrPiece[0]].strPart


static func _starts(strPart: String, arrStarts: Array[String]) -> bool:
	return arrStarts.any(func(strStart: String) -> bool: return strPart.begins_with(strStart))


static func _is_weapon(strPart: String) -> bool:
	return _starts(strPart, KitFlyerParts.STR_WEAPONS)


# ---------------------------------------------------------------- lift, weapons, ground

static func _check_lift(resRecipe: VehicleRecipe, arrPieces: Array[Array], pckOut: PackedStringArray) -> void:
	# Gas keeps a blimp up.
	var bolGas: bool = resRecipe.strBody == "blimp"
	var fltTotal: float = 0.0
	var vc3Middle: Vector3 = Vector3.ZERO
	for arrPiece: Array in arrPieces:
		var strPart: String = _name(resRecipe, arrPiece)
		for strStart: String in DIC_LIFTS:
			if strPart.begins_with(strStart):
				var trnAt: Transform3D = arrPiece[2]
				var fltLift: float = DIC_LIFTS[strStart] * trnAt.basis.x.length() * trnAt.basis.z.length()
				fltTotal += fltLift
				vc3Middle += (trnAt * (arrPiece[1] as ArrayMesh).get_aabb()).get_center() * fltLift
				break
	if fltTotal <= 0.0:
		pckOut.append("Nothing keeps it up: it needs a fan, a rotor or a thruster." if not bolGas else "Nothing pushes it: it needs a fan or a thruster.")
		return
	vc3Middle /= fltTotal
	var aabbHull: AABB = (arrPieces[0][2] as Transform3D) * (arrPieces[0][1] as ArrayMesh).get_aabb()
	if absf(vc3Middle.x - aabbHull.get_center().x) > maxf(aabbHull.size.x * FLT_SIDEWAYS, 0.02):
		pckOut.append("It would roll over to the %s: its lift is not the same on both sides." % ("left" if vc3Middle.x > 0.0 else "right"))
	# A thruster at the back is fine if something else lifts; one that is all there is must be near the middle, unless jets under it do that.
	# A plane has wings and a runway.
	if bolGas or _hovers(resRecipe) or resRecipe.intRole == FlyerRoles.Role.PLANE:
		return
	if absf(vc3Middle.z - aabbHull.get_center().z) > aabbHull.size.z * FLT_ALONG:
		pckOut.append("It would tip %s: its lift is too far %s. Lift jets under it help." % (["over backwards", "forward"] if vc3Middle.z < aabbHull.get_center().z else ["down at the front", "back"]))


## Lift jets under the front and the back hold it level by themselves.
static func _hovers(resRecipe: VehicleRecipe) -> bool:
	var bolFront: bool = false
	var bolBack: bool = false
	for resFitting: KitFitting in resRecipe.arrFittings:
		if resFitting != null and (resFitting.strPart.begins_with("lift_jet") or resFitting.strPart.begins_with("hover_pad")):
			bolFront = bolFront or resFitting.strMount.begins_with("Lift_Front")
			bolBack = bolBack or resFitting.strMount.begins_with("Lift_Back")
	return bolFront and bolBack


static func _check_weapons(resRecipe: VehicleRecipe, pckOut: PackedStringArray) -> void:
	if FlyerRoles.is_armed(resRecipe.intRole):
		return
	for resFitting: KitFitting in resRecipe.arrFittings:
		if resFitting != null and _is_weapon(resFitting.strPart):
			pckOut.append("%s: only police and private security carry weapons. A hardpoint is an empty mounting point." % KitLibrary.title_of(resFitting.strPart))
			return


## It stands on the ground, which is at 0: nothing may be lower.
static func _check_ground(resRecipe: VehicleRecipe, arrPieces: Array[Array], pckOut: PackedStringArray) -> void:
	var pckSaid: PackedStringArray = PackedStringArray()
	for arrPiece: Array in arrPieces:
		var strTitle: String = KitLibrary.title_of(_name(resRecipe, arrPiece))
		if not pckSaid.has(strTitle) and ((arrPiece[2] as Transform3D) * (arrPiece[1] as ArrayMesh).get_aabb()).position.y < -FLT_UNDER:
			pckSaid.append(strTitle)
			pckOut.append("%s hangs lower than the ground it stands on." % strTitle)


# ---------------------------------------------------------------- blades and overlaps

## Turning blades must not cut into anything: rays from the hub out, and round the edge.
static func _check_blades(resRecipe: VehicleRecipe, arrPieces: Array[Array], pckOut: PackedStringArray) -> void:
	var dicSolid: Dictionary[int, TriangleMesh] = {}
	for intI: int in range(arrPieces.size()):
		var strBlades: String = _name(resRecipe, arrPieces[intI])
		if not _starts(strBlades, STR_BLADES):
			continue
		var arrRim: Array[Vector3] = _swept(strBlades, arrPieces[intI])
		var vc3Hub: Vector3 = Vector3.ZERO
		for vc3Point: Vector3 in arrRim:
			vc3Hub += vc3Point / float(arrRim.size())
		for intJ: int in range(arrPieces.size()):
			var strOther: String = _name(resRecipe, arrPieces[intJ])
			# What a fan is fixed on reaches in under it, and two of them are looked at as whole shapes.
			if intJ == intI or strOther.begins_with("arm") or strOther.begins_with("antenna") or _starts(strOther, STR_BLADES):
				continue
			if not dicSolid.has(intJ):
				dicSolid[intJ] = VehicleKit.moved(arrPieces[intJ][1], arrPieces[intJ][2]).generate_triangle_mesh()
			var bolHit: bool = false
			for intK: int in range(arrRim.size()):
				var vc3Rim: Vector3 = arrRim[intK]
				bolHit = bolHit or not dicSolid[intJ].intersect_segment(vc3Hub.lerp(vc3Rim, 0.2), vc3Rim).is_empty() or not dicSolid[intJ].intersect_segment(vc3Rim, arrRim[(intK + 1) % arrRim.size()]).is_empty()
			if bolHit:
				var strLine: String = "%s would hit the %s." % [KitLibrary.title_of(strBlades), "hull" if intJ == 0 else KitLibrary.title_of(strOther).to_lower()]
				if not pckOut.has(strLine):
					pckOut.append(strLine)


## The circle a part's blades reach, through its middle: flat, unless they turn about the line from side to side or front to back.
static func _swept(strPart: String, arrPiece: Array) -> Array[Vector3]:
	var aabbOf: AABB = (arrPiece[1] as ArrayMesh).get_aabb()
	var fltFar: float = maxf(maxf(aabbOf.size.x, aabbOf.size.y), aabbOf.size.z) * 0.5
	var vc3At: Vector3 = aabbOf.get_center()
	var arrOut: Array[Vector3] = []
	for intK: int in range(INT_SPOKES):
		var fltTurn: float = TAU * float(intK) / float(INT_SPOKES)
		var vc3Way: Vector3 = Vector3(cos(fltTurn), 0.0, sin(fltTurn))
		if strPart.begins_with("rotor_tail"):
			vc3Way = Vector3(0.0, cos(fltTurn), sin(fltTurn))
		elif strPart.begins_with("propeller"):
			vc3Way = Vector3(cos(fltTurn), sin(fltTurn), 0.0)
		elif strPart.begins_with("rotor"):
			vc3At.y = aabbOf.end.y - 0.02 # Its mast is under it.
		arrOut.append((arrPiece[2] as Transform3D) * (vc3At + vc3Way * fltFar))
	return arrOut


## No two of the larger parts in the same place.
static func _check_overlaps(resRecipe: VehicleRecipe, arrPieces: Array[Array], pckOut: PackedStringArray) -> void:
	var arrShapes: Array[PackedVector3Array] = []
	for arrPiece: Array in arrPieces:
		var strPart: String = _name(resRecipe, arrPiece)
		var pckPoints: PackedVector3Array = PackedVector3Array()
		if strPart != "body" and not _starts(strPart, STR_JOINS):
			if strPart.begins_with("rotor"):
				pckPoints.append_array(_swept(strPart, arrPiece))
			else:
				pckPoints = _corners(arrPiece)
		arrShapes.append(pckPoints)
	for intI: int in range(arrPieces.size()):
		for intJ: int in range(intI + 1, arrPieces.size()):
			if arrShapes[intI].is_empty() or arrShapes[intJ].is_empty() or not _overlap(arrShapes[intI], arrShapes[intJ]):
				continue
			var strA: String = KitLibrary.title_of(_name(resRecipe, arrPieces[intI]))
			var strB: String = KitLibrary.title_of(_name(resRecipe, arrPieces[intJ])).to_lower()
			var strLine: String = "%s and %s are in the same place." % [strA, strB] if arrPieces[intI][0] != arrPieces[intJ][0] else "%s: the two of them overlap." % strA
			if not pckOut.has(strLine):
				pckOut.append(strLine)


## Every different corner of a part, where it is on the craft.
static func _corners(arrPiece: Array) -> PackedVector3Array:
	var dicSeen: Dictionary[Vector3, bool] = {}
	var mshOf: ArrayMesh = arrPiece[1]
	for intI: int in range(mshOf.get_surface_count()):
		for vc3Point: Vector3 in mshOf.surface_get_arrays(intI)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			dicSeen[vc3Point.snappedf(0.001)] = true
	return (arrPiece[2] as Transform3D) * PackedVector3Array(dicSeen.keys())


## Whether two shapes overlap, as if wrapped tight: they don't if there is a direction in which one ends before the other begins.
static func _overlap(pckA: PackedVector3Array, pckB: PackedVector3Array) -> bool:
	var arrWays: Array[Vector3] = [Vector3.UP]
	var vc3Between: Vector3 = _middle(pckB) - _middle(pckA)
	if vc3Between.length() > 0.001:
		arrWays.append(vc3Between.normalized())
	for intK: int in range(24):
		var fltTurn: float = PI * float(intK) / 24.0
		arrWays.append(Vector3(cos(fltTurn), 0.0, sin(fltTurn)))
		arrWays.append(Vector3(cos(fltTurn), sin(fltTurn), 0.0))
		arrWays.append(Vector3(0.0, sin(fltTurn), cos(fltTurn)))
	for vc3Way: Vector3 in arrWays:
		var vc2A: Vector2 = _along(pckA, vc3Way)
		var vc2B: Vector2 = _along(pckB, vc3Way)
		if vc2A.y - FLT_TOUCH < vc2B.x or vc2B.y - FLT_TOUCH < vc2A.x:
			return false
	return true


static func _middle(pckPoints: PackedVector3Array) -> Vector3:
	var vc3Sum: Vector3 = Vector3.ZERO
	for vc3Point: Vector3 in pckPoints:
		vc3Sum += vc3Point
	return vc3Sum / float(pckPoints.size())


## Where points begin and end along a direction.
static func _along(pckPoints: PackedVector3Array, vc3Way: Vector3) -> Vector2:
	var vc2Out: Vector2 = Vector2(INF, -INF)
	for vc3Point: Vector3 in pckPoints:
		var fltAt: float = vc3Point.dot(vc3Way)
		vc2Out = Vector2(minf(vc2Out.x, fltAt), maxf(vc2Out.y, fltAt))
	return vc2Out

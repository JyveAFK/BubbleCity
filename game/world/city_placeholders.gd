class_name CityPlaceholders
extends RefCounted
## Built-in placeholder models made from boxes, triangles and cones with vertex colours, in
## metres, written into a CityMeshBuilder at a transform (on a worker thread, into the
## chunk's meshes). The village and farm buildings are SolarPunkGlider's FarmPlaceholders
## (game/farm/farm_placeholders.gd there), brought over to the coding rules: origin at the
## middle of the footprint on the ground, front (the door) facing +z. They are for the
## villages only; the city's own buildings stay the procedural blockout (CityBuildings).
## The port's cranes, containers and ferry terminal are new. Each rural kind has a
## ModelOverride id (CityCellData.STR_RURAL_MODEL_IDS) for swapping in real models later.
##
## Vertex colour alpha is how much a colour glows (the city's shaders), so walls and roofs
## keep it at 0. Window panes use the building shader's PANE style: UV.x 6 plus the
## building's seed, UV.y the share lit (CityBuildings.pane_uv).

const COL_WALLS: Array[Color] = [Color(0.97, 0.95, 0.88, 0.0), Color(0.98, 0.9, 0.78, 0.0), Color(0.93, 0.93, 0.96, 0.0),
	Color(0.99, 0.85, 0.72, 0.0), Color(0.86, 0.9, 0.8, 0.0)]
const COL_ROOFS: Array[Color] = [Color(0.72, 0.3, 0.22, 0.0), Color(0.3, 0.42, 0.5, 0.0), Color(0.8, 0.5, 0.26, 0.0),
	Color(0.32, 0.5, 0.42, 0.0), Color(0.5, 0.33, 0.3, 0.0)]
const COL_BARN_WALLS: Array[Color] = [Color(0.66, 0.24, 0.18, 0.0), Color(0.42, 0.3, 0.22, 0.0), Color(0.3, 0.45, 0.33, 0.0),
	Color(0.8, 0.75, 0.62, 0.0)]
const COL_SOLAR: Color = Color(0.12, 0.2, 0.38, 0.0)
const COL_WOOD: Color = Color(0.45, 0.3, 0.22, 0.0)
const COL_GLASS: Color = Color(0.32, 0.45, 0.6, 0.0)
const COL_SLATE: Color = Color(0.2, 0.22, 0.25, 0.0)
## The port.
const COL_CONTAINERS: Array[Color] = [Color(0.62, 0.16, 0.12, 0.0), Color(0.15, 0.3, 0.55, 0.0), Color(0.2, 0.45, 0.25, 0.0),
	Color(0.75, 0.55, 0.15, 0.0), Color(0.55, 0.56, 0.58, 0.0), Color(0.35, 0.2, 0.4, 0.0), Color(0.8, 0.4, 0.15, 0.0)]
const COL_CRANE: Color = Color(0.78, 0.22, 0.12, 0.0)
const COL_CRANE_WHITE: Color = Color(0.82, 0.82, 0.8, 0.0)
const COL_DECK: Color = Color(0.3, 0.27, 0.24, 0.0)
const COL_CONCRETE: Color = Color(0.4, 0.4, 0.39, 0.0)
const COL_PILE: Color = Color(0.16, 0.14, 0.12, 0.0)
const COL_BOLLARD: Color = Color(0.1, 0.1, 0.1, 0.0)
const COL_BEACON_RED: Color = Color(1.0, 0.1, 0.05, 3.0)
const COL_SIGN_FERRY: Color = Color(0.1, 0.85, 1.0, 2.5)
## A 40 ft container, metres.
const VC3_CONTAINER: Vector3 = Vector3(12.2, 2.6, 2.44)


# ---------------------------------------------------------------- building blocks

## A box of full size vc3Size whose middle is vc3At in the placeholder's own frame xfIn.
static func box(objOut: CityMeshBuilder, xfIn: Transform3D, vc3At: Vector3, vc3Size: Vector3, colIn: Color, vc2Uv: Vector2 = Vector2.ZERO) -> void:
	objOut.box_xf(xfIn * Transform3D(Basis(), vc3At), vc3Size, colIn, vc2Uv)


## A box turned by basIn round its middle vc3At, in the frame xfIn.
static func box_turned(objOut: CityMeshBuilder, xfIn: Transform3D, basIn: Basis, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	objOut.box_xf(xfIn * Transform3D(basIn, vc3At), vc3Size, colIn)


## A quad in the frame xfIn, facing vc3Out (also in that frame).
static func quad(objOut: CityMeshBuilder, xfIn: Transform3D, arrQ: Array, vc3Out: Vector3, colIn: Color) -> void:
	var vc3A: Vector3 = arrQ[0]
	var vc3B: Vector3 = arrQ[1]
	var vc3C: Vector3 = arrQ[2]
	var vc3D: Vector3 = arrQ[3]
	objOut.quad_out(xfIn * vc3A, xfIn * vc3B, xfIn * vc3C, xfIn * vc3D, xfIn.basis * vc3Out, colIn)


## A triangle in the frame xfIn, facing vc3Out.
static func tri(objOut: CityMeshBuilder, xfIn: Transform3D, vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3Out: Vector3, colIn: Color) -> void:
	objOut.tri_out(xfIn * vc3A, xfIn * vc3B, xfIn * vc3C, xfIn.basis * vc3Out, colIn)


## Walls with a gable roof (the ridge along x), as SolarPunkGlider's house(). vc3Size is the
## walls; fltRoofH the ridge's height over them. fltSolar covers that share of the front (+z)
## slope with solar panels. bolDetails adds the door, windows (lit panes, vc2Pane) and a
## chimney.
static func house(objOut: CityMeshBuilder, xfIn: Transform3D, vc3Size: Vector3, fltRoofH: float, colWall: Color, colRoof: Color,
		bolDetails: bool, fltSolar: float, vc2Pane: Vector2) -> void:
	var fltW: float = vc3Size.x
	var fltH: float = vc3Size.y
	var fltD: float = vc3Size.z
	box(objOut, xfIn, Vector3(0.0, fltH * 0.5 - 0.75, 0.0), Vector3(fltW, fltH + 1.5, fltD), colWall)
	var fltO: float = 0.45
	var fltY0: float = fltH
	var fltY1: float = fltH + fltRoofH
	var fltHx: float = fltW * 0.5 + fltO
	var fltHz: float = fltD * 0.5 + fltO
	var vc3Back: Vector3 = Vector3(0.0, fltHz, -fltRoofH).normalized()
	var vc3Front: Vector3 = Vector3(0.0, fltHz, fltRoofH).normalized()
	# The two slopes, and their undersides (seen from below the eaves).
	quad(objOut, xfIn, [Vector3(-fltHx, fltY0 - 0.15, -fltHz), Vector3(fltHx, fltY0 - 0.15, -fltHz), Vector3(fltHx, fltY1, 0.0), Vector3(-fltHx, fltY1, 0.0)], vc3Back, colRoof)
	quad(objOut, xfIn, [Vector3(fltHx, fltY0 - 0.15, fltHz), Vector3(-fltHx, fltY0 - 0.15, fltHz), Vector3(-fltHx, fltY1, 0.0), Vector3(fltHx, fltY1, 0.0)], vc3Front, colRoof.darkened(0.08))
	quad(objOut, xfIn, [Vector3(-fltHx, fltY0 - 0.15, -fltHz), Vector3(-fltHx, fltY1 - 0.2, 0.0), Vector3(fltHx, fltY1 - 0.2, 0.0), Vector3(fltHx, fltY0 - 0.15, -fltHz)], -vc3Back, colRoof.darkened(0.4))
	quad(objOut, xfIn, [Vector3(fltHx, fltY0 - 0.15, fltHz), Vector3(fltHx, fltY1 - 0.2, 0.0), Vector3(-fltHx, fltY1 - 0.2, 0.0), Vector3(-fltHx, fltY0 - 0.15, fltHz)], -vc3Front, colRoof.darkened(0.4))
	# The gable ends.
	var fltGx: float = fltW * 0.5
	var fltGz: float = fltD * 0.5
	tri(objOut, xfIn, Vector3(fltGx, fltY0, -fltGz), Vector3(fltGx, fltY1 - 0.1, 0.0), Vector3(fltGx, fltY0, fltGz), Vector3.RIGHT, colWall)
	tri(objOut, xfIn, Vector3(-fltGx, fltY0, fltGz), Vector3(-fltGx, fltY1 - 0.1, 0.0), Vector3(-fltGx, fltY0, -fltGz), Vector3.LEFT, colWall)
	if fltSolar > 0.0:
		var fltA: float = atan2(fltRoofH, fltHz)
		var fltSlope: float = sqrt(fltHz * fltHz + fltRoofH * fltRoofH)
		var vc3Mid: Vector3 = Vector3(0.0, (fltY0 - 0.15 + fltY1) * 0.5, fltHz * 0.5) + vc3Front * 0.12
		box_turned(objOut, xfIn, Basis(Vector3.RIGHT, fltA), vc3Mid, Vector3(fltW * fltSolar, 0.08, fltSlope * 0.72), COL_SOLAR)
	if not bolDetails:
		return
	box(objOut, xfIn, Vector3(-fltW * 0.15, 1.0, fltD * 0.5 + 0.03), Vector3(1.0, 2.0, 0.08), COL_WOOD)
	var intPane: int = 0
	for fltWx: float in [fltW * 0.22, -fltW * 0.38]:
		for fltSide: float in [1.0, -1.0]:
			box(objOut, xfIn, Vector3(fltWx, 1.6, (fltD * 0.5 + 0.03) * fltSide), Vector3(0.9, 0.9, 0.08), COL_GLASS, _pane(vc2Pane, intPane))
			intPane += 1
		if fltH > 4.5:
			box(objOut, xfIn, Vector3(fltWx, 4.3, fltD * 0.5 + 0.03), Vector3(0.9, 0.9, 0.08), COL_GLASS, _pane(vc2Pane, intPane))
			intPane += 1
	box(objOut, xfIn, Vector3(fltGx + 0.03, 1.6, 0.0), Vector3(0.08, 0.9, 0.9), COL_GLASS, _pane(vc2Pane, intPane))
	box(objOut, xfIn, Vector3(-fltW * 0.3, fltY1 - 0.2, -fltD * 0.18), Vector3(0.6, 1.6, 0.6), colWall.darkened(0.25))


## The pane UV for one window of a house: the house's seed moved on a little per window, so
## some of its windows are lit and some aren't.
static func _pane(vc2Pane: Vector2, intIndex: int) -> Vector2:
	if vc2Pane == Vector2.ZERO:
		return Vector2.ZERO
	var fltSeed: float = fposmod(vc2Pane.x - 6.0 + float(intIndex) * 0.618034, 1.0)
	return Vector2(6.0 + minf(fltSeed, 0.99), vc2Pane.y)


static func _rng(intSeed: int) -> RandomNumberGenerator:
	var rngOut: RandomNumberGenerator = RandomNumberGenerator.new()
	rngOut.seed = intSeed
	return rngOut


# ---------------------------------------------------------------- village and farm buildings

## One rural building (CityCellData.RuralKind) at xfIn. vc2Pane: the lit panes' UV
## (CityBuildings.pane_uv), or zero for none.
static func rural(objOut: CityMeshBuilder, intKind: int, xfIn: Transform3D, intSeed: int, vc2Pane: Vector2) -> void:
	match intKind:
		CityCellData.RuralKind.COTTAGE:
			cottage(objOut, xfIn, intSeed, vc2Pane)
		CityCellData.RuralKind.FARMHOUSE:
			farmhouse(objOut, xfIn, intSeed, vc2Pane)
		CityCellData.RuralKind.BARN:
			barn(objOut, xfIn, intSeed)
		CityCellData.RuralKind.SHED:
			shed(objOut, xfIn, intSeed)
		CityCellData.RuralKind.SILO:
			silo(objOut, xfIn, intSeed)
		CityCellData.RuralKind.CHAPEL:
			chapel(objOut, xfIn, vc2Pane)


## A two-storey farmhouse about 10 x 7 m, some with solar panels on the front roof.
static func farmhouse(objOut: CityMeshBuilder, xfIn: Transform3D, intSeed: int, vc2Pane: Vector2) -> void:
	var rngIn: RandomNumberGenerator = _rng(intSeed)
	var colWall: Color = COL_WALLS[rngIn.randi() % COL_WALLS.size()]
	var colRoof: Color = COL_ROOFS[rngIn.randi() % COL_ROOFS.size()]
	var fltSolar: float = 0.7 if rngIn.randf() < 0.6 else 0.0
	var vc3Size: Vector3 = Vector3(rngIn.randf_range(9.0, 11.0), 5.6, rngIn.randf_range(6.5, 7.5))
	house(objOut, xfIn, vc3Size, rngIn.randf_range(2.6, 3.4), colWall, colRoof, true, fltSolar, vc2Pane)
	# A porch.
	box(objOut, xfIn, Vector3(-1.5, 2.6, 4.2), Vector3(2.6, 0.2, 1.6), colRoof.darkened(0.1))


## A big barn about 20 x 11 m, its long front (big doors) facing +z, its roof often half solar.
static func barn(objOut: CityMeshBuilder, xfIn: Transform3D, intSeed: int) -> void:
	var rngIn: RandomNumberGenerator = _rng(intSeed)
	var colWall: Color = COL_BARN_WALLS[rngIn.randi() % COL_BARN_WALLS.size()]
	var colRoof: Color = Color(0.38, 0.38, 0.4, 0.0) if rngIn.randf() < 0.5 else Color(0.55, 0.32, 0.25, 0.0)
	var fltW: float = rngIn.randf_range(17.0, 23.0)
	var fltD: float = rngIn.randf_range(10.0, 12.0)
	house(objOut, xfIn, Vector3(fltW, 5.5, fltD), rngIn.randf_range(3.5, 4.5), colWall, colRoof, false, 0.85 if rngIn.randf() < 0.75 else 0.0, Vector2.ZERO)
	box(objOut, xfIn, Vector3(0.0, 2.2, fltD * 0.5 + 0.04), Vector3(4.5, 4.4, 0.1), colWall.darkened(0.35))
	box(objOut, xfIn, Vector3(0.0, 2.2, fltD * 0.5 + 0.1), Vector3(4.7, 0.25, 0.06), Color(0.95, 0.93, 0.88, 0.0))


## A shed about 8 x 5 m with a sloping roof, its open side facing +z.
static func shed(objOut: CityMeshBuilder, xfIn: Transform3D, intSeed: int) -> void:
	var rngIn: RandomNumberGenerator = _rng(intSeed)
	var fltW: float = rngIn.randf_range(6.5, 9.0)
	var fltD: float = rngIn.randf_range(4.5, 5.5)
	var colWall: Color = COL_BARN_WALLS[rngIn.randi() % COL_BARN_WALLS.size()].lightened(0.1)
	colWall.a = 0.0
	var colRoof: Color = Color(0.45, 0.45, 0.47, 0.0)
	box(objOut, xfIn, Vector3(0.0, 1.0, 0.0), Vector3(fltW, 4.0, fltD), colWall)
	# A mono-pitch roof, high at the front.
	var fltA: float = atan2(1.2, fltD)
	box_turned(objOut, xfIn, Basis(Vector3.RIGHT, -fltA), Vector3(0.0, 3.6, 0.0), Vector3(fltW + 0.6, 0.2, fltD + 0.8), colRoof)
	box(objOut, xfIn, Vector3(0.0, 1.4, fltD * 0.5 + 0.04), Vector3(fltW * 0.6, 2.8, 0.08), colWall.darkened(0.45))


## A round silo about 5 m across and 11 m tall.
static func silo(objOut: CityMeshBuilder, xfIn: Transform3D, intSeed: int) -> void:
	var rngIn: RandomNumberGenerator = _rng(intSeed)
	var colIn: Color = Color(0.82, 0.84, 0.86, 0.0) if rngIn.randf() < 0.6 else Color(0.6, 0.72, 0.66, 0.0)
	var fltR: float = rngIn.randf_range(2.2, 2.8)
	var fltH: float = rngIn.randf_range(9.0, 12.0)
	var vc3Base: Vector3 = xfIn.origin
	objOut.cone(vc3Base + Vector3(0.0, -1.0, 0.0), fltR, fltR, fltH + 1.0, 14, colIn.darkened(0.1), colIn)
	objOut.cone(vc3Base + Vector3(0.0, fltH, 0.0), fltR + 0.1, 0.0, 1.6, 14, colIn.darkened(0.15), colIn.lightened(0.1))


## A cottage for a village, about 8 x 6 m.
static func cottage(objOut: CityMeshBuilder, xfIn: Transform3D, intSeed: int, vc2Pane: Vector2) -> void:
	var rngIn: RandomNumberGenerator = _rng(intSeed)
	var colWall: Color = COL_WALLS[rngIn.randi() % COL_WALLS.size()]
	var colRoof: Color = COL_ROOFS[rngIn.randi() % COL_ROOFS.size()]
	var fltSolar: float = 0.6 if rngIn.randf() < 0.5 else 0.0
	var vc3Size: Vector3 = Vector3(rngIn.randf_range(6.0, 9.0), rngIn.randf_range(3.0, 5.6), rngIn.randf_range(5.0, 6.5))
	house(objOut, xfIn, vc3Size, rngIn.randf_range(2.0, 3.0), colWall, colRoof, true, fltSolar, vc2Pane)


## A small chapel: a nave about 8 x 15 m with a tower and spire at the front (+z).
static func chapel(objOut: CityMeshBuilder, xfIn: Transform3D, vc2Pane: Vector2) -> void:
	var colStone: Color = Color(0.86, 0.83, 0.76, 0.0)
	var colRoof: Color = Color(0.36, 0.4, 0.44, 0.0)
	# The nave runs along z: a house turned a quarter.
	house(objOut, xfIn * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0.0, -2.0)), Vector3(15.0, 6.0, 8.0), 4.0, colStone, colRoof, false, 0.0, Vector2.ZERO)
	box(objOut, xfIn, Vector3(0.0, 6.5, 7.0), Vector3(4.2, 15.0, 4.2), colStone)
	for intK: int in range(4):
		var basK: Basis = Basis(Vector3.UP, float(intK) * PI * 0.5)
		box_turned(objOut, xfIn, basK, Vector3(0.0, 11.5, 7.0) + basK * Vector3(0.0, 0.0, 2.12), Vector3(0.9, 1.8, 0.08), COL_SLATE)
	var vc3Top: Vector3 = Vector3(0.0, 21.5, 7.0)
	var fltH: float = 2.3
	var arrC: Array[Vector3] = [Vector3(-fltH, 14.0, 7.0 - fltH), Vector3(fltH, 14.0, 7.0 - fltH), Vector3(fltH, 14.0, 7.0 + fltH), Vector3(-fltH, 14.0, 7.0 + fltH)]
	for intK: int in range(4):
		var vc3Mid: Vector3 = (arrC[intK] + arrC[(intK + 1) % 4]) * 0.5
		var vc3Out: Vector3 = Vector3(vc3Mid.x, 0.0, vc3Mid.z - 7.0).normalized() + Vector3(0.0, 0.5, 0.0)
		tri(objOut, xfIn, arrC[intK], arrC[(intK + 1) % 4], vc3Top, vc3Out, colRoof.darkened(0.08 * float(intK % 2)))
	box(objOut, xfIn, Vector3(0.0, 1.4, 9.14), Vector3(1.6, 2.8, 0.1), COL_WOOD)
	var intPane: int = 0
	for fltZ: float in [-6.0, -1.0, 4.0]:
		for fltX: float in [-4.03, 4.03]:
			box(objOut, xfIn, Vector3(fltX, 3.0, fltZ - 2.0), Vector3(0.08, 2.4, 1.0), COL_GLASS, _pane(vc2Pane, intPane))
			intPane += 1


# ---------------------------------------------------------------- the port

## A container stack's container, middle of its foot at vc3Foot in the frame xfIn, lying
## along x.
static func container(objOut: CityMeshBuilder, xfIn: Transform3D, vc3Foot: Vector3, intSeed: int) -> void:
	var colIn: Color = COL_CONTAINERS[intSeed % COL_CONTAINERS.size()]
	box(objOut, xfIn, vc3Foot + Vector3(0.0, VC3_CONTAINER.y * 0.5, 0.0), VC3_CONTAINER, colIn)
	# Door end, a shade darker, so the boxes read as containers.
	box(objOut, xfIn, vc3Foot + Vector3(VC3_CONTAINER.x * 0.5 + 0.02, VC3_CONTAINER.y * 0.5, 0.0), Vector3(0.05, VC3_CONTAINER.y * 0.92, VC3_CONTAINER.z * 0.92), colIn.darkened(0.35))


## A ship-to-shore container crane standing on a quay (its frame: x along the quay's edge,
## +z out over the water, origin on the deck at the water's edge). About 45 m to the boom.
static func gantry_crane(objOut: CityMeshBuilder, xfIn: Transform3D, intSeed: int) -> void:
	var rngIn: RandomNumberGenerator = _rng(intSeed)
	var colMain: Color = COL_CRANE if rngIn.randf() < 0.6 else COL_CRANE_WHITE
	var fltGauge: float = 16.0
	var fltSpan: float = 18.0
	var fltBoomY: float = rngIn.randf_range(38.0, 46.0)
	# Four legs: two at the water's edge, two back on the quay.
	for fltX: float in [-fltSpan * 0.5, fltSpan * 0.5]:
		for fltZ: float in [-1.5, -1.5 - fltGauge]:
			box(objOut, xfIn, Vector3(fltX, fltBoomY * 0.5, fltZ), Vector3(1.4, fltBoomY, 1.4), colMain)
		# Sill beams and the portal's cross beams.
		box(objOut, xfIn, Vector3(fltX, 1.0, -1.5 - fltGauge * 0.5), Vector3(1.6, 2.0, fltGauge + 1.4), colMain.darkened(0.2))
		box(objOut, xfIn, Vector3(fltX, fltBoomY * 0.55, -1.5 - fltGauge * 0.5), Vector3(1.0, 1.0, fltGauge), colMain)
	box(objOut, xfIn, Vector3(0.0, fltBoomY * 0.55, -1.5), Vector3(fltSpan, 1.0, 1.0), colMain)
	box(objOut, xfIn, Vector3(0.0, fltBoomY * 0.55, -1.5 - fltGauge), Vector3(fltSpan, 1.0, 1.0), colMain)
	# The boom: out over the water, and a back reach over the quay.
	var fltOut: float = rngIn.randf_range(38.0, 50.0)
	var fltBack: float = 22.0
	for fltX: float in [-2.2, 2.2]:
		box(objOut, xfIn, Vector3(fltX, fltBoomY, (fltOut - fltBack) * 0.5 - 1.5), Vector3(1.2, 1.8, fltOut + fltBack), colMain)
	box(objOut, xfIn, Vector3(0.0, fltBoomY + 1.0, -1.5 - fltGauge * 0.5), Vector3(fltSpan, 2.0, 2.0), colMain)
	# The machinery house and the A-frame over the legs.
	box(objOut, xfIn, Vector3(0.0, fltBoomY + 3.0, -1.5 - fltGauge * 0.6), Vector3(7.0, 4.0, 7.0), COL_CRANE_WHITE)
	box(objOut, xfIn, Vector3(0.0, fltBoomY + 9.0, -1.5 - fltGauge * 0.5), Vector3(5.0, 16.0, 1.0), colMain)
	# The cab and the spreader under the boom; beacons on top.
	box(objOut, xfIn, Vector3(0.0, fltBoomY - 2.5, fltOut * 0.25), Vector3(3.0, 2.6, 3.0), COL_CRANE_WHITE)
	box(objOut, xfIn, Vector3(0.0, fltBoomY * 0.45, fltOut * 0.25), Vector3(6.0, 0.8, 2.5), Color(0.85, 0.65, 0.1, 0.0))
	box(objOut, xfIn, Vector3(0.0, fltBoomY + 17.3, -1.5 - fltGauge * 0.5), Vector3(0.6, 0.6, 0.6), COL_BEACON_RED)
	box(objOut, xfIn, Vector3(0.0, fltBoomY + 1.3, fltOut - 1.5), Vector3(0.6, 0.6, 0.6), COL_BEACON_RED)


## The ferry terminal: a long glass waiting hall on the pier with a lit sign, its frame: x
## across the pier, +z out along it, origin on the deck in the middle of the hall's foot.
static func ferry_terminal(objOut: CityMeshBuilder, xfIn: Transform3D, fltWidth: float, fltLength: float) -> void:
	var colFrame: Color = Color(0.25, 0.27, 0.3, 0.0)
	var colGlass: Color = Color(0.2, 0.32, 0.4, 0.15)
	box(objOut, xfIn, Vector3(0.0, 3.0, 0.0), Vector3(fltWidth, 6.0, fltLength), colGlass)
	box(objOut, xfIn, Vector3(0.0, 6.3, 0.0), Vector3(fltWidth + 1.6, 0.6, fltLength + 1.6), colFrame)
	box(objOut, xfIn, Vector3(0.0, 0.3, 0.0), Vector3(fltWidth + 0.2, 0.6, fltLength + 0.2), colFrame)
	box(objOut, xfIn, Vector3(0.0, 7.6, -fltLength * 0.5 + 0.5), Vector3(fltWidth * 0.6, 1.6, 0.3), COL_SIGN_FERRY)
	# The gangway frame at the far end, where the ferry will tie up.
	box(objOut, xfIn, Vector3(0.0, 4.0, fltLength * 0.5 + 3.0), Vector3(4.0, 0.5, 6.0), colFrame)
	for fltX: float in [-2.2, 2.2]:
		box(objOut, xfIn, Vector3(fltX, 5.5, fltLength * 0.5 + 5.5), Vector3(0.5, 11.0, 0.5), colFrame)
	box(objOut, xfIn, Vector3(0.0, 11.0, fltLength * 0.5 + 5.5), Vector3(4.9, 0.5, 0.5), colFrame)

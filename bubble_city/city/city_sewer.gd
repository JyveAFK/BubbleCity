class_name CitySewer
extends RefCounted
## The storm drains of one district cell (DESIGN.md 7): plain data, made by CityLayout at the
## end of make_cell and read by CitySewerMesh (and, later, the map tool and the walkers).
## Positions are the cell's local metres like the rest of CityCellData.
##
## The network is the road network seen from underneath. Every arterial, diagonal avenue and
## street carries a tunnel along its centreline (trunks under the big roads, branches under
## the streets; alleys have none), all with the same floor and height so they simply open
## into each other where they cross. Each trench entrance (a low lot with a sewer candidate)
## gets a straight connector tunnel from its pipe mouth to the first tunnel it meets.
##
## They are storm drains, for a city where it pours: arched roofs (vault_y), a manhole up to the street
## about every FLT_MANHOLE_EVERY metres, and a cistern under each park with room for one, which a flood runs
## off into (CityCisterns, at run time).
##
## Depths are metres below the ground at that spot. The cisterns are the deepest (FLT_CISTERN_FLOOR); the
## subway's halls stay under 17 m, so the two never meet (bubble_city/docs/DESIGN.md 7 and 8).

## The tunnels' floor and height: everything shares them, so crossings need no joints.
const FLT_FLOOR: float = 8.5
const FLT_HEIGHT: float = 4.0
## The roof is an arch from this high on the walls up to FLT_HEIGHT in the middle, metres over the floor. All
## tunnels start and end it at the same heights, whatever their width, so where two cross their roofs meet along
## clean diagonals (CitySewerMesh). FLT_VAULT is where its flat strips meet, as shares of the half width.
const FLT_SPRING: float = 2.2
const FLT_VAULT: Array[float] = [-1.0, -0.8660254, -0.5, 0.0, 0.5, 0.8660254, 1.0]
const FLT_TRUNK_WIDTH: float = 5.0
const FLT_BRANCH_WIDTH: float = 3.2
## Roads shorter than this get no tunnel.
const FLT_MIN_ROAD: float = 0.5
## Where tunnels end on one another (a bend, a split in a road, a Y) they meet in a round hub
## chamber this big, and ends this close together count as meeting, metres.
const FLT_HUB_RADIUS: float = 4.5
const FLT_HUB_JOIN: float = 1.5
## How far the layout's street stubs reach past the border (_make_virtual_roads), metres.
const FLT_STUB_OVERSHOOT: float = 1.0
## Tunnels that cross a district border carry on this far past it, metres.
const FLT_BORDER_OVERLAP: float = 0.04
## In shore districts a neighbour's tunnel only counts where there is no water this far to
## either side, metres.
const FLT_COAST_CLEAR: float = 20.0

## Trench entrances: half width, shortest and longest half length of the open trench, the
## ramp's run per metre of drop, and the flat floor kept at the pipe end, metres.
const FLT_TRENCH_HALF_WIDTH: float = 4.5
const FLT_TRENCH_MIN_HALF: float = 12.0
const FLT_TRENCH_MAX_HALF: float = 20.0
const FLT_RAMP_RUN: float = 2.0
## Room kept round the trench inside its lot (the railing and its coping), metres.
const FLT_TRENCH_MARGIN: float = 1.8
## Entrance lots keep this far from the tunnels of arterials and diagonals, so the junctions
## the subway's stations sit on stay clear, metres.
const FLT_MAIN_CLEAR: float = 45.0
## Trenches keep this far from the highways' corridors (out to the frontage roads' kerbs), metres.
const FLT_HIGHWAY_CLEAR: float = 5.0
const FLT_ENTRANCE_CHANCE: float = 0.55
const FLT_MAX_CONNECTOR: float = 70.0

## Manholes: about this far apart along a tunnel under a street, none in one shorter than the second, and this
## far from its ends, from where another opens into it, and from junctions, metres.
const FLT_MANHOLE_EVERY: float = 100.0
const FLT_MANHOLE_LEAST: float = 30.0
const FLT_MANHOLE_CLEAR: float = 6.0
## The strip of the roof the shaft goes up from (from FLT_VAULT[4] to [5], clear of an avenue's median), and half its
## length along the tunnel, metres.
const INT_MANHOLE_STRIP: int = 4
const FLT_MANHOLE_HALF: float = 0.4

## Cisterns under the parks: the floor's depth, the depth the roof's arches start at and reach, metres. The
## tunnels come in at FLT_FLOOR, onto a ledge this wide, with a ramp down along the wall.
const FLT_CISTERN_FLOOR: float = 14.5
const FLT_CISTERN_SPRING: float = 4.6
const FLT_CISTERN_TOP: float = 2.4
const FLT_CISTERN_LEDGE: float = 5.0
const FLT_CISTERN_RAMP: float = 4.0
## How deep the water gets in a flood, metres: it stays under the ledges.
const FLT_CISTERN_FULL: float = 5.2
## Half its length and width, least and most, and the room kept from the park's edge, from tunnels' middles, and from
## highways and the subway's stairs, metres.
const VC2_CISTERN_MIN: Vector2 = Vector2(14.0, 8.0)
const VC2_CISTERN_MAX: Vector2 = Vector2(30.0, 18.0)
const FLT_CISTERN_MARGIN: float = 2.0
const FLT_CISTERN_CLEAR: float = 6.0
## A cistern's tunnel joins another at least this far from that one's ends, metres.
const FLT_JOIN_CLEAR: float = 5.0
## How far a subway stair runs from its top until it is under the cisterns, and half the width kept clear, metres.
const FLT_STAIR_RUN: float = 34.0
const FLT_STAIR_HALF: float = 5.0


## A straight tunnel along vc2A to vc2B.
class Tube:
	extends RefCounted
	var vc2A: Vector2
	var vc2B: Vector2
	var fltWidth: float = 3.2
	## False for the tunnels of the roads the neighbouring districts draw (kept only so the ends
	## here open into them).
	var bolDraw: bool = true
	## True for the tunnels of roads a neighbour draws (not drawn here); false for a tunnel left out
	## because it is too short to show between two hubs (nothing may open into that one).
	var bolVirtual: bool = false
	## Mitre at a join with a slight bend: how far along the tunnel (metres, from vc2A / vc2B, along
	## the direction vc2A to vc2B) each wall's end corner stands, so both pieces meet on the same
	## plane with no wedge open on the outer side (left / right of the direction of travel).
	var fltMitreAL: float = 0.0
	var fltMitreAR: float = 0.0
	var fltMitreBL: float = 0.0
	var fltMitreBR: float = 0.0
	## True for the connector tunnels' start at the trench: no end wall there.
	var bolOpenA: bool = false
	## True where the tunnel's end opens into a hub or carries straight on into the next tunnel.
	var bolOpenB: bool = false
	## Where the walls are left open (a tunnel crosses or ends in this one): per side (left, right
	## of the direction of travel), pairs of metres along the tube from vc2A.
	var arrOpenLeft: Array[Vector2] = []
	var arrOpenRight: Array[Vector2] = []
	## The tunnels that open into this one there, by their place in arrTubes (two tunnels holding each other would
	## never be freed): its roof is cut to meet theirs (CitySewerMesh).
	var pckMet: PackedInt32Array = PackedInt32Array()
	## Under a street, so it has manholes (not a connector, nor a drain under a giant wall).
	var bolStreet: bool = false

	func length() -> float:
		return vc2A.distance_to(vc2B)

	func direction() -> Vector2:
		return (vc2B - vc2A).normalized()

	## The lateral unit vector the "left" wall is along (a quarter turn from the direction).
	func side() -> Vector2:
		var vc2D: Vector2 = direction()
		return Vector2(-vc2D.y, vc2D.x)


## A trench entrance: an open trench sunk into a lot, ramp down at one end, the pipe mouth in
## the other end wall.
class Entrance:
	extends RefCounted
	var vc2Centre: Vector2
	## Unit vector along the trench, pointing from the ramp's top towards the pipe end.
	var vc2U: Vector2
	## Unit vector across it.
	var vc2V: Vector2
	var fltHalfLength: float = 12.0
	var fltHalfWidth: float = 4.5
	var intSeed: int = 0

	## A point at fltU along the trench from its middle (positive towards the pipe) and fltV
	## across it.
	func at(fltU: float, fltV: float) -> Vector2:
		return vc2Centre + vc2U * fltU + vc2V * fltV

	func outline(fltGrow: float = 0.0) -> PackedVector2Array:
		var fltL: float = fltHalfLength + fltGrow
		var fltW: float = fltHalfWidth + fltGrow
		return CityGeom.positive(PackedVector2Array([at(-fltL, -fltW), at(fltL, -fltW), at(fltL, fltW), at(-fltL, fltW)]))


## A manhole's shaft, from a tunnel's roof up to its cover in the street.
class Manhole:
	extends RefCounted
	## The shaft's middle, and how far along the tunnel it is.
	var vc2P: Vector2
	var fltAt: float = 0.0
	## Along the tunnel, and across it from the tunnel's middle to the shaft (the ladder is on that side).
	var vc2Along: Vector2
	var vc2Side: Vector2
	var objTube: Tube


## A cistern under a park: a hall with a sunken floor, on columns. vc2U is along it, vc2V across it.
class Cistern:
	extends RefCounted
	var vc2Centre: Vector2
	var vc2U: Vector2
	var vc2V: Vector2
	## Half its length and width, metres.
	var vc2Half: Vector2
	## Whether a tunnel comes in at each end, with a ledge and a ramp: at -vc2Half.x, and at +vc2Half.x.
	var bolMouthA: bool = false
	var bolMouthB: bool = false

	func at(fltU: float, fltV: float) -> Vector2:
		return vc2Centre + vc2U * fltU + vc2V * fltV

	func outline(fltGrow: float = 0.0) -> PackedVector2Array:
		var fltL: float = vc2Half.x + fltGrow
		var fltW: float = vc2Half.y + fltGrow
		return CityGeom.positive(PackedVector2Array([at(-fltL, -fltW), at(fltL, -fltW), at(fltL, fltW), at(-fltL, fltW)]))

	## From where to where the sunken floor goes, along vc2U.
	func pit() -> Vector2:
		return Vector2(-vc2Half.x + (FLT_CISTERN_LEDGE if bolMouthA else 0.0), vc2Half.x - (FLT_CISTERN_LEDGE if bolMouthB else 0.0))

	## How many bays wide it is: an odd number, so that no row of columns stands in front of the tunnels.
	func bays() -> int:
		return 3 if vc2Half.y < 13.0 else 5


## A round chamber where tunnels end on one another: the middle, and each arm as Vector2(the
## direction out from the middle as an angle, the half angle its mouth takes up).
class Hub:
	extends RefCounted
	var vc2P: Vector2
	var arrArms: Array[Vector2] = []


var arrTubes: Array[Tube] = []
var arrEntrances: Array[Entrance] = []
## The hubs this cell draws (a hub on a border or corner is drawn by one of the districts only).
var arrHubs: Array[Hub] = []
var arrManholes: Array[Manhole] = []
var arrCisterns: Array[Cistern] = []


func is_empty() -> bool:
	return arrTubes.is_empty() and arrEntrances.is_empty() and arrHubs.is_empty()


## The roof's height over the floor, fltShare of the half width from the tunnel's middle (either way).
static func vault_y(fltShare: float) -> float:
	var fltAt: float = clampf(absf(fltShare), 0.0, 1.0)
	for intI: int in range(3, FLT_VAULT.size() - 1):
		if fltAt <= FLT_VAULT[intI + 1]:
			return lerpf(_arch(FLT_VAULT[intI]), _arch(FLT_VAULT[intI + 1]), inverse_lerp(FLT_VAULT[intI], FLT_VAULT[intI + 1], fltAt))
	return FLT_SPRING


static func _arch(fltShare: float) -> float:
	return FLT_SPRING + (FLT_HEIGHT - FLT_SPRING) * sqrt(maxf(1.0 - fltShare * fltShare, 0.0))


## Makes the cell's drains and puts the entrance lots' buildings out of the way (the lots'
## fltHeight goes to 0 and bolTrench is set). Needs the finished layout: roads, lots and highways.
static func plan(objData: CityCellData) -> void:
	var objPlan: CitySewer = CitySewer.new()
	objData.objSewer = objPlan
	# The land with no city has none. Shore districts have the tunnels under their roads (so the
	# network carries on across them and nothing dead-ends at their borders) but no trench
	# entrances; outfalls to the water come later.
	if not objData.bolBuilt or objData.bolCoast:
		return
	# (And the ways under a giant wall between its gates.)
	for objRoad: CityCellData.Road in objData.arrRoads + objData.arrDrains:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY or objRoad.intDeck != CityCellData.Deck.GROUND:
			continue
		if objRoad.length() < FLT_MIN_ROAD:
			continue
		var objOwn: Tube = _tube_for(objRoad, true)
		objOwn.bolStreet = not objData.arrDrains.has(objRoad)
		objPlan.arrTubes.append(objOwn)
	# The tunnels under what the neighbours draw: the borders (the lower-numbered district draws
	# them) and the stubs of their streets that end on this district's borders.
	for objRoad: CityCellData.Road in objData.arrVirtualRoads + objData.arrVirtualDrains:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY or objRoad.intClass == CityCellData.RoadClass.DIAGONAL:
			continue
		if objRoad.intBorderEdge < 0 and objRoad.length() > 20.0:
			continue
		if objRoad.length() < 1.0:
			continue
		var objVirtual: Tube = _tube_for(objRoad, false)
		if objRoad.intBorderEdge < 0 and objVirtual.length() > 1.5:
			# A neighbour's street stub reaches 1 m past the border (for the road's surface); the
			# neighbour's tunnel ends on the border itself.
			objVirtual.vc2B -= objVirtual.direction() * FLT_STUB_OVERSHOOT
		if objData.bolShore:
			# What the neighbour draws is cut at the water there; only trust the dry stretches,
			# so no wall of ours opens into a tunnel that is not there.
			objPlan.arrTubes.append_array(_dry_runs(objData, objVirtual))
		else:
			objPlan.arrTubes.append(objVirtual)
	_make_hubs(objData, objPlan)
	if not objData.bolShore:
		_plan_cisterns(objData, objPlan)
		_plan_entrances(objData, objPlan)
	_find_openings(objPlan)
	_open_border_ends(objData, objPlan)
	_plan_manholes(objData, objPlan)


## The parts of a neighbour's tunnel (not drawn here) that are well inland: sampled every 8 m,
## a sample counts if neither it nor the spots FLT_COAST_CLEAR either side of it are water.
## Returns tubes along those runs (the whole tube if all of it is dry, none if none).
static func _dry_runs(objData: CityCellData, objTube: Tube) -> Array[Tube]:
	var arrOut: Array[Tube] = []
	if CityGen.objLayout == null:
		arrOut.append(objTube)
		return arrOut
	var objRegion: CityRegion = CityGen.objLayout.objRegion
	var fltLen: float = objTube.length()
	var vc2D: Vector2 = objTube.direction()
	var vc2N: Vector2 = objTube.side()
	var vc2O: Vector2 = Vector2(objData.fltOriginX, objData.fltOriginZ)
	var intSteps: int = maxi(1, ceili(fltLen / 8.0))
	var fltRunStart: float = -1.0
	for intI: int in range(intSteps + 1):
		var fltT: float = fltLen * float(intI) / float(intSteps)
		var vc2W: Vector2 = vc2O + objTube.vc2A + vc2D * fltT
		var bolDry: bool = not objRegion.is_water(vc2W.x, vc2W.y) \
			and not objRegion.is_water(vc2W.x + vc2N.x * FLT_COAST_CLEAR, vc2W.y + vc2N.y * FLT_COAST_CLEAR) \
			and not objRegion.is_water(vc2W.x - vc2N.x * FLT_COAST_CLEAR, vc2W.y - vc2N.y * FLT_COAST_CLEAR)
		if bolDry and fltRunStart < 0.0:
			fltRunStart = fltT
		if (not bolDry or intI == intSteps) and fltRunStart >= 0.0:
			var fltRunEnd: float = fltT if bolDry else fltLen * float(intI - 1) / float(intSteps)
			if fltRunEnd - fltRunStart > 0.5:
				var objPart: Tube = Tube.new()
				objPart.vc2A = objTube.vc2A + vc2D * fltRunStart
				objPart.vc2B = objTube.vc2A + vc2D * fltRunEnd
				objPart.fltWidth = objTube.fltWidth
				objPart.bolDraw = false
				arrOut.append(objPart)
			fltRunStart = -1.0
	return arrOut


static func _tube_for(objRoad: CityCellData.Road, bolDraw: bool) -> Tube:
	var objTube: Tube = Tube.new()
	objTube.vc2A = objRoad.vc2A
	objTube.vc2B = objRoad.vc2B
	var bolMain: bool = objRoad.intClass == CityCellData.RoadClass.ARTERIAL or objRoad.intClass == CityCellData.RoadClass.DIAGONAL
	objTube.fltWidth = FLT_TRUNK_WIDTH if bolMain else FLT_BRANCH_WIDTH
	objTube.bolDraw = bolDraw
	objTube.bolVirtual = not bolDraw
	return objTube


# ---------------------------------------------------------------- hubs

## Where the ends of tunnels meet (the road network is made of pieces: bends, splits, three
## districts' borders at a corner), the ends must not be walled off. Two tunnels of the same
## width carrying straight on just lose their end walls; anything else gets a round hub chamber
## with a mouth for each tunnel, which is trimmed back to meet it. Every district sees the same
## ends (its own tunnels and the neighbours' it knows of), so trims agree across borders; only
## one district draws the hub.
static func _make_hubs(objData: CityCellData, objPlan: CitySewer) -> void:
	var arrEnds: Array = []
	for objTube: Tube in objPlan.arrTubes:
		if objTube.length() < 0.3:
			continue
		arrEnds.append([objTube, 0, objTube.vc2A])
		arrEnds.append([objTube, 1, objTube.vc2B])
	var arrJoins: Array = []
	var arrUsed: Array[bool] = []
	arrUsed.resize(arrEnds.size())
	arrUsed.fill(false)
	for intI: int in range(arrEnds.size()):
		if arrUsed[intI]:
			continue
		var objSeed: Tube = arrEnds[intI][0]
		if objSeed.bolOpenA and int(arrEnds[intI][1]) == 0:
			continue
		var vc2P: Vector2 = arrEnds[intI][2]
		var arrCluster: Array[int] = [intI]
		arrUsed[intI] = true
		for intJ: int in range(intI + 1, arrEnds.size()):
			if arrUsed[intJ]:
				continue
			var objOther: Tube = arrEnds[intJ][0]
			if objOther.bolOpenA and int(arrEnds[intJ][1]) == 0:
				continue
			var bolSame: bool = false
			for intC: int in arrCluster:
				if arrEnds[intC][0] == objOther:
					bolSame = true
			if bolSame:
				continue
			if (arrEnds[intJ][2] as Vector2).distance_to(vc2P) < FLT_HUB_JOIN:
				arrCluster.append(intJ)
				arrUsed[intJ] = true
		# A corner of the district is always a hub (three districts meet there and each sees a
		# different part of it, so they could not otherwise agree); elsewhere ends meeting make one.
		var vc2Corner: Vector2 = _corner_at(objData, vc2P)
		var bolCorner: bool = vc2Corner.x < 1.0e8
		if arrCluster.size() < (1 if bolCorner else 2):
			continue
		# The ends meet at their middle (at the corner, exactly there).
		if bolCorner:
			vc2P = vc2Corner
		else:
			var vc2Sum: Vector2 = Vector2.ZERO
			for intC: int in arrCluster:
				vc2Sum += arrEnds[intC][2]
			vc2P = vc2Sum / float(arrCluster.size())
		# A tunnel passing through the spot already opens into the ends (they end inside it).
		var bolThrough: bool = false
		for objTube: Tube in objPlan.arrTubes:
			var bolInCluster: bool = false
			for intC: int in arrCluster:
				if arrEnds[intC][0] == objTube:
					bolInCluster = true
			if bolInCluster:
				continue
			if CityGeom.closest_on_segment(vc2P, objTube.vc2A, objTube.vc2B).distance_to(vc2P) < 0.4:
				bolThrough = true
				break
		if bolThrough and not bolCorner:
			continue
		# Straight on: two tunnels of one width, opposite directions.
		if arrCluster.size() == 2 and not bolCorner:
			var objT0: Tube = arrEnds[arrCluster[0]][0]
			var objT1: Tube = arrEnds[arrCluster[1]][0]
			var vc2D0: Vector2 = _outward(objT0, int(arrEnds[arrCluster[0]][1]))
			var vc2D1: Vector2 = _outward(objT1, int(arrEnds[arrCluster[1]][1]))
			if is_equal_approx(objT0.fltWidth, objT1.fltWidth) and vc2D0.dot(vc2D1) < -0.98:
				_move_end(objT0, int(arrEnds[arrCluster[0]][1]), vc2P)
				_move_end(objT1, int(arrEnds[arrCluster[1]][1]), vc2P)
				_open_end(objT0, int(arrEnds[arrCluster[0]][1]))
				_open_end(objT1, int(arrEnds[arrCluster[1]][1]))
				# Mitred once every end has been moved (their far ends move too, which turns them a little).
				arrJoins.append([objT0, int(arrEnds[arrCluster[0]][1]), objT1, int(arrEnds[arrCluster[1]][1])])
				continue
		var objHub: Hub = Hub.new()
		objHub.vc2P = vc2P
		for intC: int in arrCluster:
			var objTube: Tube = arrEnds[intC][0]
			var intEnd: int = arrEnds[intC][1]
			_move_end(objTube, intEnd, vc2P)
			var vc2Out: Vector2 = _outward(objTube, intEnd)
			var fltDelta: float = asin(minf(objTube.fltWidth * 0.5 / FLT_HUB_RADIUS, 0.98))
			# The arm points from the hub's middle along the tunnel (away from its outward end).
			objHub.arrArms.append(Vector2((-vc2Out).angle(), fltDelta))
			var fltTrim: float = FLT_HUB_RADIUS * cos(fltDelta)
			if objTube.length() > fltTrim + 0.5:
				# Back along the tunnel, away from the hub's middle.
				if intEnd == 0:
					objTube.vc2A -= vc2Out * fltTrim
				else:
					objTube.vc2B -= vc2Out * fltTrim
				_open_end(objTube, intEnd)
			else:
				# Too short to show between the hub and its neighbour: left out.
				objTube.bolDraw = false
		_add_far_edge_arm(objData, vc2P, objHub)
		if _owns_node(objData, vc2P):
			objPlan.arrHubs.append(objHub)
	for arrJoin: Array in arrJoins:
		var vc2O0: Vector2 = _outward(arrJoin[0], int(arrJoin[1]))
		var vc2O1: Vector2 = _outward(arrJoin[2], int(arrJoin[3]))
		_mitre(arrJoin[0], int(arrJoin[1]), vc2O0, vc2O0 - vc2O1)
		_mitre(arrJoin[2], int(arrJoin[3]), vc2O1, vc2O0 - vc2O1)


## Where the node is a corner of this district, three districts meet and the third border (the
## one between the two neighbours) is not this district's to know: its tunnel leaves the corner
## along the line half way between their sites, so the hub gets a mouth for it too.
## The district's corner within FLT_HUB_JOIN of vc2P, or a far-away Vector2 if there is none.
static func _corner_at(objData: CityCellData, vc2P: Vector2) -> Vector2:
	for vc2Corner: Vector2 in objData.pckPolygon:
		if vc2Corner.distance_to(vc2P) < FLT_HUB_JOIN:
			return vc2Corner
	return Vector2(1.0e9, 1.0e9)


## Tunnels that reach a border of the district with the next one built and nothing there to meet
## (a diagonal avenue crossing the border, drawn in pieces by each side) carry straight on.
static func _open_border_ends(objData: CityCellData, objPlan: CitySewer) -> void:
	var pckPoly: PackedVector2Array = objData.pckPolygon
	var intCount: int = pckPoly.size()
	for objTube: Tube in objPlan.arrTubes:
		if not objTube.bolDraw:
			continue
		for intEnd: int in range(2):
			if (intEnd == 0 and objTube.bolOpenA) or (intEnd == 1 and objTube.bolOpenB):
				continue
			var vc2E: Vector2 = objTube.vc2A if intEnd == 0 else objTube.vc2B
			var fltAt: float = 0.0 if intEnd == 0 else objTube.length()
			if is_open(objTube.arrOpenLeft, fltAt) and is_open(objTube.arrOpenRight, fltAt):
				continue # it ends inside another tunnel already
			for intI: int in range(intCount):
				if CityGeom.closest_on_segment(vc2E, pckPoly[intI], pckPoly[(intI + 1) % intCount]).distance_to(vc2E) > 0.6:
					continue
				var vc2iOther: Vector2i = objData.arrNeighbours[intI]
				if vc2iOther != CityHighways.VC2I_NONE and CityGen.objLayout != null and CityGen.objLayout.cell_builds(vc2iOther):
					# Not where it only runs along the border (a border road): its end is a corner.
					var vc2Edge: Vector2 = (pckPoly[(intI + 1) % intCount] - pckPoly[intI]).normalized()
					if absf(objTube.direction().dot(vc2Edge)) < 0.9:
						_open_end(objTube, intEnd)
						# Carry on a little past the border: the two sides cut it a few mm apart, and the overlap
						# (same colour, same plane) hides that crack.
						_move_end(objTube, intEnd, vc2E + _outward(objTube, intEnd) * FLT_BORDER_OVERLAP)
				break


static func _add_far_edge_arm(objData: CityCellData, vc2P: Vector2, objHub: Hub) -> void:
	if CityGen.objLayout == null:
		return
	var pckPoly: PackedVector2Array = objData.pckPolygon
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		if pckPoly[intI].distance_to(vc2P) > 2.0:
			continue
		var vc2iA: Vector2i = objData.arrNeighbours[(intI + intCount - 1) % intCount]
		var vc2iB: Vector2i = objData.arrNeighbours[intI]
		if vc2iA == CityHighways.VC2I_NONE or vc2iB == CityHighways.VC2I_NONE or vc2iA == vc2iB:
			return
		if not CityGen.objLayout.cell_builds(vc2iA) or not CityGen.objLayout.cell_builds(vc2iB):
			return
		var arrSiteA: Array[float] = CityGen.objLayout.site_world(vc2iA)
		var arrSiteB: Array[float] = CityGen.objLayout.site_world(vc2iB)
		var vc2Across: Vector2 = Vector2(arrSiteB[0] - arrSiteA[0], arrSiteB[1] - arrSiteA[1])  # a difference: the same local or world
		if vc2Across.length() < 1.0:
			return
		var vc2Edge: Vector2 = Vector2(-vc2Across.y, vc2Across.x).normalized()
		if vc2Edge.dot(vc2P - objData.vc2Site) < 0.0:
			vc2Edge = -vc2Edge
		var fltAngle: float = vc2Edge.angle()
		for vc2Arm: Vector2 in objHub.arrArms:
			if absf(angle_difference(vc2Arm.x, fltAngle)) < 0.25:
				return
		var fltWidth: float = FLT_TRUNK_WIDTH if CityGen.objLayout.edge_is_arterial(vc2iA, vc2iB) else FLT_BRANCH_WIDTH
		objHub.arrArms.append(Vector2(fltAngle, asin(minf(fltWidth * 0.5 / FLT_HUB_RADIUS, 0.98))))
		return


## The unit vector pointing out of a tunnel's end (away from the tunnel).
## Sets the wall corners of a tunnel's end on the mitre plane (normal vc2Normal) through the end
## point, so a slight bend between two tunnels of one width has no wedge open on the outer side.
## vc2Out is the unit vector pointing out of the tunnel at this end.
static func _mitre(objTube: Tube, intEnd: int, vc2Out: Vector2, vc2Normal: Vector2) -> void:
	var vc2M: Vector2 = vc2Normal.normalized()
	var fltOut: float = vc2Out.dot(vc2M)
	if absf(fltOut) < 0.2:
		return
	var vc2N: Vector2 = objTube.side()
	var fltHalf: float = objTube.fltWidth * 0.5
	# Along the outward direction from the end point to the plane, for the left (+side) and right wall.
	var fltLeft: float = -fltHalf * vc2N.dot(vc2M) / fltOut
	var fltRight: float = fltHalf * vc2N.dot(vc2M) / fltOut
	# Stored along the tunnel's own direction (vc2A to vc2B): the outward direction is its reverse at A.
	if intEnd == 0:
		objTube.fltMitreAL = -fltLeft
		objTube.fltMitreAR = -fltRight
	else:
		objTube.fltMitreBL = fltLeft
		objTube.fltMitreBR = fltRight


static func _outward(objTube: Tube, intEnd: int) -> Vector2:
	return -objTube.direction() if intEnd == 0 else objTube.direction()


static func _move_end(objTube: Tube, intEnd: int, vc2To: Vector2) -> void:
	if intEnd == 0:
		objTube.vc2A = vc2To
	else:
		objTube.vc2B = vc2To


static func _open_end(objTube: Tube, intEnd: int) -> void:
	if intEnd == 0:
		objTube.bolOpenA = true
	else:
		objTube.bolOpenB = true


## True if this district is the one that draws the hub at vc2P: the lowest-numbered of the built
## districts that meet there (the district itself if the spot is inside it).
static func _owns_node(objData: CityCellData, vc2P: Vector2) -> bool:
	var pckPoly: PackedVector2Array = objData.pckPolygon
	var intCount: int = pckPoly.size()
	var arrCells: Array[Vector2i] = []
	for intI: int in range(intCount):
		if pckPoly[intI].distance_to(vc2P) < 2.0:
			arrCells.append(objData.arrNeighbours[(intI + intCount - 1) % intCount])
			arrCells.append(objData.arrNeighbours[intI])
	if arrCells.is_empty():
		for intI: int in range(intCount):
			if CityGeom.closest_on_segment(vc2P, pckPoly[intI], pckPoly[(intI + 1) % intCount]).distance_to(vc2P) < 2.0:
				arrCells.append(objData.arrNeighbours[intI])
	for vc2iOther: Vector2i in arrCells:
		if vc2iOther == CityHighways.VC2I_NONE or vc2iOther == objData.vc2iCell:
			continue
		if CityGen.objLayout != null and not CityGen.objLayout.cell_builds(vc2iOther):
			continue
		if vc2iOther.y < objData.vc2iCell.y or (vc2iOther.y == objData.vc2iCell.y and vc2iOther.x < objData.vc2iCell.x):
			return false
	return true


# ---------------------------------------------------------------- entrances

static func _plan_entrances(objData: CityCellData, objPlan: CitySewer) -> void:
	var arrMain: Array[Tube] = []
	for objTube: Tube in objPlan.arrTubes:
		if objTube.fltWidth >= FLT_TRUNK_WIDTH:
			arrMain.append(objTube)
	for intB: int in range(objData.arrBlocks.size()):
		var objBlock: CityCellData.Block = objData.arrBlocks[intB]
		if objBlock.bolWet:
			continue
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if not objLot.bolSewerCandidate or objLot.fltHeight <= 0.0 or objLot.pckPolygon.size() < 3:
				continue
			var fltRoll: float = CitySettings.rand01([objData.intSeed, 71, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objLot.intIndex])
			if fltRoll > FLT_ENTRANCE_CHANCE:
				continue
			var vc2C: Vector2 = CityGeom.centroid(objLot.pckPolygon)
			if _near_tubes(vc2C, arrMain, FLT_MAIN_CLEAR):
				continue
			var objEntrance: Entrance = _fit_trench(objLot, objData.intSeed)
			if objEntrance == null or _near_highway(objData, objEntrance):
				continue
			if not _connect(objPlan, objEntrance):
				continue
			objPlan.arrEntrances.append(objEntrance)
			objLot.bolTrench = true
			objLot.fltHeight = 0.0
			break


static func _near_tubes(vc2At: Vector2, arrList: Array[Tube], fltReach: float) -> bool:
	for objTube: Tube in arrList:
		if CityGeom.closest_on_segment(vc2At, objTube.vc2A, objTube.vc2B).distance_to(vc2At) < fltReach:
			return true
	return false


## True if the trench would come within FLT_HIGHWAY_CLEAR of a highway's corridor (the deck, its
## ramps and interchanges, and the frontage roads beside them).
static func _near_highway(objData: CityCellData, objEntrance: Entrance) -> bool:
	var pckOutline: PackedVector2Array = objEntrance.outline(FLT_HIGHWAY_CLEAR)
	for pckArea: PackedVector2Array in objData.arrCorridors:
		if not Geometry2D.intersect_polygons(pckOutline, pckArea).is_empty():
			return true
	return false


## The longest trench that fits inside the lot (with the margin round it) along its longest
## edge, or null if even the shortest does not.
static func _fit_trench(objLot: CityCellData.Lot, intSeed: int) -> Entrance:
	var pckPoly: PackedVector2Array = CityGeom.positive(objLot.pckPolygon)
	var vc2C: Vector2 = CityGeom.centroid(pckPoly)
	var vc2Long: Vector2 = Vector2.RIGHT
	var fltLong: float = 0.0
	for intI: int in range(pckPoly.size()):
		var vc2D: Vector2 = pckPoly[(intI + 1) % pckPoly.size()] - pckPoly[intI]
		if vc2D.length() > fltLong:
			fltLong = vc2D.length()
			vc2Long = vc2D / fltLong
	var objOut: Entrance = Entrance.new()
	objOut.vc2Centre = vc2C
	objOut.vc2U = vc2Long
	objOut.vc2V = Vector2(-vc2Long.y, vc2Long.x)
	objOut.fltHalfWidth = FLT_TRENCH_HALF_WIDTH
	objOut.intSeed = CitySettings.hash_ints([intSeed, 72, objLot.intIndex])
	var fltBest: float = 0.0
	var fltHalf: float = FLT_TRENCH_MIN_HALF
	while fltHalf <= FLT_TRENCH_MAX_HALF:
		objOut.fltHalfLength = fltHalf
		var bolFits: bool = true
		for vc2P: Vector2 in objOut.outline(FLT_TRENCH_MARGIN):
			if not CityGeom.contains_convex(pckPoly, vc2P):
				bolFits = false
				break
		if not bolFits:
			break
		fltBest = fltHalf
		fltHalf += 1.0
	if fltBest <= 0.0:
		return null
	objOut.fltHalfLength = fltBest
	return objOut


## Gives the trench its pipe: a connector tunnel straight out of one end wall to the first
## tunnel it meets. The end with the nearer tunnel gets the pipe. False if neither end reaches
## one.
static func _connect(objPlan: CitySewer, objEntrance: Entrance) -> bool:
	var fltBestT: float = INF
	var fltBestSign: float = 0.0
	for fltSign: float in [1.0, -1.0]:
		var vc2Mouth: Vector2 = objEntrance.at(fltSign * objEntrance.fltHalfLength, 0.0)
		var vc2Dir: Vector2 = objEntrance.vc2U * fltSign
		for objTube: Tube in objPlan.arrTubes:
			var fltT: float = _ray_hit(vc2Mouth, vc2Dir, objTube)
			if fltT >= 3.0 and fltT < fltBestT and fltT <= FLT_MAX_CONNECTOR:
				fltBestT = fltT
				fltBestSign = fltSign
	if fltBestSign == 0.0:
		return false
	if fltBestSign < 0.0:
		# The pipe is at the u end by definition: turn the trench round.
		objEntrance.vc2U = -objEntrance.vc2U
		objEntrance.vc2V = -objEntrance.vc2V
	var vc2From: Vector2 = objEntrance.at(objEntrance.fltHalfLength, 0.0)
	var objConnector: Tube = Tube.new()
	objConnector.vc2A = vc2From
	objConnector.vc2B = vc2From + objEntrance.vc2U * fltBestT
	objConnector.fltWidth = FLT_BRANCH_WIDTH
	objConnector.bolOpenA = true
	objPlan.arrTubes.append(objConnector)
	return true


## How far along vc2Dir from vc2From the ray first meets objTube's line (within its length),
## or -1.
static func _ray_hit(vc2From: Vector2, vc2Dir: Vector2, objTube: Tube) -> float:
	var vc2E: Vector2 = objTube.vc2B - objTube.vc2A
	var fltCross: float = vc2Dir.cross(vc2E)
	if absf(fltCross) < 0.0001:
		return -1.0
	var vc2Rel: Vector2 = objTube.vc2A - vc2From
	var fltT: float = vc2Rel.cross(vc2E) / fltCross
	var fltS: float = vc2Rel.cross(vc2Dir) / fltCross
	if fltS < 0.0 or fltS > 1.0 or fltT < 0.0:
		return -1.0
	return fltT


# ---------------------------------------------------------------- cisterns

## A cistern under each park with room for one and a street's tunnel to join. Not by the shore, where the sea is
## higher than its floor.
static func _plan_cisterns(objData: CityCellData, objPlan: CitySewer) -> void:
	if objData.intArea >= 0:
		return
	var arrStairs: Array[PackedVector2Array] = []
	if CityGen.objLayout != null:
		for objHole: Entrance in CityGen.objLayout.objSubway.holes_for(objData.vc2iCell):
			# From behind the stair's top until it is deep enough.
			var vc2Top: Vector2 = objHole.at(-objHole.fltHalfLength - FLT_STAIR_HALF, 0.0)
			arrStairs.append(CityGeom.ribbon(vc2Top, vc2Top + objHole.vc2U * (FLT_STAIR_RUN + FLT_STAIR_HALF), FLT_STAIR_HALF * 2.0))
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.intType != CityCellData.BlockType.PARK or objBlock.bolWet:
			continue
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intType != CityCellData.LotType.PARK or objLot.fltHeight > 0.0:
				continue
			var objCistern: Cistern = _fit_cistern(objLot.pckPolygon)
			if objCistern == null or not _cistern_clear(objData, objPlan, arrStairs, objCistern):
				continue
			objCistern.bolMouthA = _join_cistern(objPlan, arrStairs, objCistern, -1.0)
			objCistern.bolMouthB = _join_cistern(objPlan, arrStairs, objCistern, 1.0)
			if objCistern.bolMouthA or objCistern.bolMouthB:
				objPlan.arrCisterns.append(objCistern)


## The largest cistern that fits under a park, along its longest edge or across that; null if none does.
static func _fit_cistern(pckPark: PackedVector2Array) -> Cistern:
	if pckPark.size() < 3:
		return null
	var pckRoom: PackedVector2Array = CityGeom.inset_convex(pckPark, FLT_CISTERN_MARGIN)
	if pckRoom.size() < 3:
		return null
	var vc2Long: Vector2 = Vector2.ZERO
	for intI: int in range(pckRoom.size()):
		var vc2Edge: Vector2 = pckRoom[(intI + 1) % pckRoom.size()] - pckRoom[intI]
		if vc2Edge.length_squared() > vc2Long.length_squared():
			vc2Long = vc2Edge
	vc2Long = vc2Long.normalized()
	var objTry: Cistern = Cistern.new()
	objTry.vc2Centre = CityGeom.centroid(pckRoom)
	var fltBest: float = 0.0
	var vc2BestU: Vector2 = Vector2.ZERO
	var vc2BestHalf: Vector2 = Vector2.ZERO
	for vc2Way: Vector2 in [vc2Long, Vector2(-vc2Long.y, vc2Long.x)]:
		objTry.vc2U = vc2Way
		objTry.vc2V = Vector2(-vc2Way.y, vc2Way.x)
		var fltL: float = VC2_CISTERN_MIN.x
		while fltL <= VC2_CISTERN_MAX.x:
			var fltW: float = VC2_CISTERN_MIN.y
			while fltW <= VC2_CISTERN_MAX.y:
				objTry.vc2Half = Vector2(fltL, fltW)
				if fltL * fltW > fltBest and _all_inside(pckRoom, objTry.outline()):
					fltBest = fltL * fltW
					vc2BestU = vc2Way
					vc2BestHalf = objTry.vc2Half
				fltW += 2.0
			fltL += 2.0
	if fltBest <= 0.0:
		return null
	objTry.vc2U = vc2BestU
	objTry.vc2V = Vector2(-vc2BestU.y, vc2BestU.x)
	objTry.vc2Half = vc2BestHalf
	return objTry


static func _all_inside(pckRoom: PackedVector2Array, pckShape: PackedVector2Array) -> bool:
	for vc2P: Vector2 in pckShape:
		if not CityGeom.contains_convex(pckRoom, vc2P):
			return false
	return true


## True if nothing else is under that part of the park.
static func _cistern_clear(objData: CityCellData, objPlan: CitySewer, arrStairs: Array[PackedVector2Array], objCistern: Cistern) -> bool:
	var pckRoom: PackedVector2Array = objCistern.outline(FLT_CISTERN_CLEAR)
	for objTube: Tube in objPlan.arrTubes:
		if not CityGeom.clip_segment_convex(objTube.vc2A, objTube.vc2B, pckRoom).is_empty():
			return false
	for pckArea: PackedVector2Array in objData.arrCorridors + arrStairs:
		if not Geometry2D.intersect_polygons(pckRoom, pckArea).is_empty():
			return false
	return true


## The tunnel from one end of a cistern (fltSign along vc2U) to the first one it meets. False if that is too far, is
## drawn by a neighbour (who knows nothing of this cistern, so its wall would stay shut), or ends just there.
static func _join_cistern(objPlan: CitySewer, arrStairs: Array[PackedVector2Array], objCistern: Cistern, fltSign: float) -> bool:
	var vc2From: Vector2 = objCistern.at(objCistern.vc2Half.x * fltSign, 0.0)
	var vc2Way: Vector2 = objCistern.vc2U * fltSign
	var objFirst: Tube = null
	var fltFirst: float = FLT_MAX_CONNECTOR
	for objTube: Tube in objPlan.arrTubes:
		var fltFar: float = _ray_hit(vc2From, vc2Way, objTube)
		if fltFar >= 3.0 and fltFar < fltFirst:
			fltFirst = fltFar
			objFirst = objTube
	if objFirst == null or not objFirst.bolDraw:
		return false
	var vc2Meet: Vector2 = vc2From + vc2Way * fltFirst
	if minf(vc2Meet.distance_to(objFirst.vc2A), vc2Meet.distance_to(objFirst.vc2B)) < FLT_JOIN_CLEAR:
		return false
	for pckStair: PackedVector2Array in arrStairs:
		if not CityGeom.clip_segment_convex(vc2From, vc2Meet, pckStair).is_empty():
			return false
	var objJoin: Tube = Tube.new()
	objJoin.vc2A = vc2From
	objJoin.vc2B = vc2Meet
	objJoin.fltWidth = FLT_BRANCH_WIDTH
	objJoin.bolOpenA = true
	objPlan.arrTubes.append(objJoin)
	return true


# ---------------------------------------------------------------- manholes

## Shafts up to the street along every tunnel under one, about FLT_MANHOLE_EVERY apart. Each is moved along until it is
## clear of the junctions, or left out.
static func _plan_manholes(objData: CityCellData, objPlan: CitySewer) -> void:
	for objTube: Tube in objPlan.arrTubes:
		var fltLength: float = objTube.length()
		if not objTube.bolDraw or not objTube.bolStreet or fltLength < FLT_MANHOLE_LEAST:
			continue
		var intCount: int = maxi(1, roundi(fltLength / FLT_MANHOLE_EVERY))
		var fltShare: float = (FLT_VAULT[INT_MANHOLE_STRIP] + FLT_VAULT[INT_MANHOLE_STRIP + 1]) * 0.5
		var vc2Side: Vector2 = objTube.side()
		for intI: int in range(intCount):
			for fltMove: float in [0.0, 6.0, -6.0, 12.0, -12.0, 18.0, -18.0, 26.0, -26.0, 34.0, -34.0]:
				var fltAt: float = fltLength * (float(intI) + 0.5) / float(intCount) + fltMove
				var vc2P: Vector2 = objTube.vc2A + objTube.direction() * fltAt + vc2Side * (objTube.fltWidth * 0.5 * fltShare)
				if not _manhole_clear(objData, objTube, fltAt, vc2P):
					continue
				var objNew: Manhole = Manhole.new()
				objNew.vc2P = vc2P
				objNew.fltAt = fltAt
				objNew.vc2Along = objTube.direction()
				objNew.vc2Side = vc2Side
				objNew.objTube = objTube
				objPlan.arrManholes.append(objNew)
				break


static func _manhole_clear(objData: CityCellData, objTube: Tube, fltAt: float, vc2P: Vector2) -> bool:
	if fltAt < FLT_MANHOLE_CLEAR or fltAt > objTube.length() - FLT_MANHOLE_CLEAR:
		return false
	for vc2Range: Vector2 in objTube.arrOpenLeft + objTube.arrOpenRight:
		if fltAt > vc2Range.x - FLT_MANHOLE_CLEAR and fltAt < vc2Range.y + FLT_MANHOLE_CLEAR:
			return false
	for objJunction: CityCellData.Junction in objData.arrJunctions:
		if objJunction.vc2Position.distance_to(vc2P) < maxf(objJunction.fltRadius, 5.0) + FLT_MANHOLE_CLEAR:
			return false
	return true


# ---------------------------------------------------------------- openings

## Works out, for every drawn tunnel, where its walls stand inside another tunnel (so they are
## left out and the two open into each other).
static func _find_openings(objPlan: CitySewer) -> void:
	for objTube: Tube in objPlan.arrTubes:
		if not objTube.bolDraw and not objTube.bolOpenA:
			continue
		var vc2D: Vector2 = objTube.direction()
		var vc2N: Vector2 = objTube.side()
		var fltHalf: float = objTube.fltWidth * 0.5
		for objOther: Tube in objPlan.arrTubes:
			if objOther == objTube:
				continue
			var vc2E: Vector2 = objOther.direction()
			var vc2M: Vector2 = Vector2(-vc2E.y, vc2E.x)
			# Nearly parallel: no crossing to open (and collinear pieces must not open their whole length).
			if absf(vc2D.dot(vc2M)) < 0.05:
				continue
			# A little less than the other tunnel's half width, so the walls overlap its walls and
			# leave no slit at the corners.
			var fltReach: float = objOther.fltWidth * 0.5 - 0.02
			var vc2Rel: Vector2 = objTube.vc2A - objOther.vc2A
			for fltSide: float in [1.0, -1.0]:
				var fltLat0: float = vc2Rel.dot(vc2M) + fltSide * fltHalf * vc2N.dot(vc2M)
				var fltLon0: float = vc2Rel.dot(vc2E) + fltSide * fltHalf * vc2N.dot(vc2E)
				var vc2Lat: Vector2 = _strip(fltLat0, vc2D.dot(vc2M), -fltReach, fltReach)
				var vc2Lon: Vector2 = _strip(fltLon0, vc2D.dot(vc2E), 0.02, objOther.length() - 0.02)
				var fltFrom: float = maxf(vc2Lat.x, vc2Lon.x)
				var fltTo: float = minf(vc2Lat.y, vc2Lon.y)
				if fltTo - fltFrom < 0.05 or fltTo < -0.1 or fltFrom > objTube.length() + 0.1:
					continue
				var intOther: int = objPlan.arrTubes.find(objOther)
				if not objTube.pckMet.has(intOther):
					objTube.pckMet.append(intOther)
				if fltSide > 0.0:
					objTube.arrOpenLeft.append(Vector2(fltFrom, fltTo))
				else:
					objTube.arrOpenRight.append(Vector2(fltFrom, fltTo))


## The t range where fltF0 + fltF1 * t lies between fltLo and fltHi (an empty range as (1, 0)).
static func _strip(fltF0: float, fltF1: float, fltLo: float, fltHi: float) -> Vector2:
	if absf(fltF1) < 0.000001:
		if fltF0 > fltLo and fltF0 < fltHi:
			return Vector2(-INF, INF)
		return Vector2(1.0, 0.0)
	var fltA: float = (fltLo - fltF0) / fltF1
	var fltB: float = (fltHi - fltF0) / fltF1
	return Vector2(minf(fltA, fltB), maxf(fltA, fltB))


## True if fltT (metres along the tunnel) is inside one of the open ranges.
static func is_open(arrOpen: Array[Vector2], fltT: float) -> bool:
	for vc2Range: Vector2 in arrOpen:
		if fltT >= vc2Range.x and fltT <= vc2Range.y:
			return true
	return false


# ---------------------------------------------------------------- holes in the ground

## The pieces of the convex polygons left after the trenches are cut out of them (each piece
## convex), so the road sheet and the block slabs have a hole where an entrance is.
static func carve(objData: CityCellData, arrPolys: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var arrCuts: Array = []
	if objData.objSewer != null:
		arrCuts.append_array(objData.objSewer.arrEntrances)
	arrCuts.append_array(objData.arrSubwayHoles)
	arrCuts.append_array(objData.arrSiteHoles)
	if arrCuts.is_empty():
		return arrPolys
	var arrOut: Array[PackedVector2Array] = arrPolys
	for varCut: Variant in arrCuts:
		var objEntrance: Entrance = varCut
		var arrNext: Array[PackedVector2Array] = []
		var fltReach: float = objEntrance.fltHalfLength + objEntrance.fltHalfWidth + 0.5
		for pckPoly: PackedVector2Array in arrOut:
			# Only the polygons the hole touches are cut (a rectangle test first, so big
			# concave ones elsewhere stay as they are).
			var rctPoly: Rect2 = Rect2(pckPoly[0], Vector2.ZERO)
			for vc2P: Vector2 in pckPoly:
				rctPoly = rctPoly.expand(vc2P)
			if not rctPoly.grow(0.1).intersects(Rect2(objEntrance.vc2Centre - Vector2(fltReach, fltReach), Vector2(fltReach, fltReach) * 2.0)):
				arrNext.append(pckPoly)
				continue
			arrNext.append_array(_subtract_rect(pckPoly, objEntrance))
		arrOut = arrNext
	return arrOut


static func _subtract_rect(pckPoly: PackedVector2Array, objEntrance: Entrance) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	var fltU: float = objEntrance.vc2U.dot(objEntrance.vc2Centre)
	var fltV: float = objEntrance.vc2V.dot(objEntrance.vc2Centre)
	var fltL: float = objEntrance.fltHalfLength
	var fltW: float = objEntrance.fltHalfWidth
	var pckBefore: PackedVector2Array = CityGeom.clip_half_plane(pckPoly, objEntrance.vc2U, fltU - fltL)
	var pckAfter: PackedVector2Array = CityGeom.clip_half_plane(pckPoly, -objEntrance.vc2U, -(fltU + fltL))
	var pckMid: PackedVector2Array = CityGeom.clip_half_plane(pckPoly, objEntrance.vc2U, fltU + fltL)
	pckMid = CityGeom.clip_half_plane(pckMid, -objEntrance.vc2U, -(fltU - fltL))
	var pckLeft: PackedVector2Array = CityGeom.clip_half_plane(pckMid, objEntrance.vc2V, fltV - fltW)
	var pckRight: PackedVector2Array = CityGeom.clip_half_plane(pckMid, -objEntrance.vc2V, -(fltV + fltW))
	for pckPiece: PackedVector2Array in [pckBefore, pckAfter, pckLeft, pckRight]:
		if pckPiece.size() >= 3 and absf(CityGeom.area(pckPiece)) > 0.01:
			arrOut.append(pckPiece)
	return arrOut

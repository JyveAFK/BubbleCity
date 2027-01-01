class_name CityHighways
extends RefCounted
## The big loops (docs/DESIGN.md "Highways and walls"): huge ring roads that roughly follow
## district borders, with rare interchanges where three meet. Pure data, no nodes, safe on
## worker threads. CityHighwayStreets fits the streets round them, CityHighwayMesh draws them.
##
## How every district agrees on a route, whichever is built first:
## - Coarse "regions" come from a honeycomb of sites about fltLoopSize apart, each moved a
##   little (a honeycomb keeps the corners where three regions meet far apart and near 120
##   degrees). A district belongs to the region whose site is nearest its own.
## - A dense region may be cut in two by one downtown route through its site. Only one in
##   three regions can be (a 3-colouring of the honeycomb), so two never end at one spot.
## - A border between districts of different regions is on a route. A Route is the whole chain
##   of borders between two corners where three regions meet (the interchanges): it is walked
##   end to end, smoothed as one curve, and made once, so no district can disagree about it.
## - Along a route everything is a function of the distance s from its start: height (never
##   steeper than FLT_SLOPE, or up to CitySettings.fltMountainGrade in the mountains), on/off
##   ramps, and the places where a road crosses underneath.
## - A route is made in two steps: its plan (curve, ramps, ground) needs nothing else, then
##   its heights need the heights of the interchanges at its ends (interchange_height), which
##   are worked out from the plans of the routes that meet there. So a deck always reaches both
##   its interchanges and is never under the ground.
## - In the mountains a route may leave the borders by up to FLT_CONTOUR_REACH to go round a
##   mountain rather than over it (_contour).
## - An Interchange joins its three routes with six one-way Links, one for each way a car can
##   go. At its gate (FLT_GATE from the corner) each carriageway splits into a two-lane inner
##   link and a one-lane outer link with no gap or step. Carriageways arrive FLT_LIFT higher
##   than they leave, and links come down along their way, so links that cross in plan pass
##   over each other.
##
## The giant walls (drawn by CityWallMesh) are a second CityHighways, CityLayout.objWalls, beside the
## highways' own, CityLayout.objHighways. Either may be off (CitySettings.bolHighways, bolWalls):
## - A wall is a Route too (bolWall): less smoothed, so it keeps to the district borders. It
##   runs from corner to corner, and three walls meet in a round tower (an Interchange with
##   bolWall, whose links are just the side roads' curves).
## - It stands on dry land only (pckStands), not on small islands, and ends in a tower at the
##   water's edge.
## - Its pckCross are gates, where a border road meets the wall, about fltGateSpacing apart.
## - The walls' honeycomb lies half a loop to the east of the highways', so they cross near the
##   middle of their routes, well away from the corners of both, and nearly squarely.
##
## Where a highway and a wall cross, the wall has a Pass: an extra-wide gate that the highway goes
## through on its deck, with the wall's side roads underneath. Who works out what, so that neither
## waits for the other in a circle:
## - A highway's curve (_curve_of) needs nothing from the walls.
## - A wall's curve bends to cross the highways' squarely (_square_up).
## - A highway's plan keeps ramps, stations and cross streets away from the walls' curves
##   (pckWalls), and its heights clear the walls' side roads.
## - A wall's own plan then looks at the finished highways (_meet_highways). Where one can't pass
##   well (at a sharp angle, by ramps or an interchange, or alongside), the wall leaves a gap,
##   with a tower either side.
##
## A walled city saved before highways and walls were set apart (CitySettings.bolOldWalls) keeps
## what it had: walls on the highways' loops, and raised downtown highways between them:
## - Each downtown route ends at a gate in the wall, which it turns to meet squarely. Its deck comes down to the ground before
##   the wall (its terminus): a cross street joins it to the frontage roads, and an avenue
##   carries on through the gate.
##
## A region preset may name an area the highways keep out of (Miami: downtown, the bay and the
## islands). All of it counts as one region, so no route runs inside it and one runs along its
## edge, joined to the others by interchanges as usual.
##
## A preset may also have loops of its own size near a spot (fltHighwayLoopSize; Miami: a
## closer network over the city). They are a honeycomb too, set out from that spot. Further off
## its cells are put together into groups about as big as the usual loops (loop_region_at), so
## still only three regions ever meet at a corner. These loops have no downtown routes, and
## every one of their routes has ramps at its middle. The walls keep the usual loops, and don't
## mind the area that highways keep out of.
##
## Sideways distances are to the right of the way a route or link runs (x, z with z south:
## right of (dx, dz) is (-dz, dx)), unless said otherwise.

enum Level { NONE, MAIN, DOWNTOWN }

const VC2I_NONE: Vector2i = Vector2i(-2147483647, -2147483647)
## The one region that is all of the area highways keep out of (CityRegion.highways_keep_out).
const VC3I_KEEP_OUT: Vector3i = Vector3i(-2147483647, -2147483647, 0)
## Region sites move this far from their place in the honeycomb, as a share of the loop size.
const FLT_SITE_JITTER: float = 0.1
## The same for a preset's own loops: little, so they lie much the same whatever the seed.
const FLT_OWN_JITTER: float = 0.05
const FLT_ROW: float = 0.8660254
## Regions that are a group of the preset's own loops are numbered from here (their x).
const INT_GROUP_IDS: int = 1 << 24
## The honeycomb's six neighbours (axial steps), in order round the compass.
const ARR_HEX: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]
## A route is at most this many district borders long.
const INT_WALK_MAX: int = 160
## Routes shorter than this can't hold their two interchanges and are left out, metres.
const FLT_MIN_ROUTE: float = 1500.0
## The curve is worked out at points about this far apart, and drawn in stretches this long.
const FLT_FINE: float = 20.0
const FLT_STEP: float = 14.0
## The tightest bend on a route, metres.
const FLT_MIN_RADIUS: float = 280.0

## Interchanges: distance from the corner to the gates, the stretch before a gate over which
## the arriving carriageway climbs, and how much higher it arrives, metres.
const FLT_GATE: float = 450.0
const FLT_APPROACH: float = 240.0
const FLT_LIFT: float = 7.0
## The lower deck's height over the highest ground at an interchange.
const FLT_INTERCHANGE_RAISE: float = 9.5
## Steepest a deck climbs, as a share, before rounding (in the mountains: fltMountainGrade).
const FLT_SLOPE: float = 0.035
## The mountain grade comes in where the mountains (CityRegion.mountain_height) are this high, metres.
const FLT_MOUNTAIN_LOW: float = 20.0
const FLT_MOUNTAIN_HIGH: float = 80.0
## How many routes on an interchange's height allows for higher ones, in the mountains.
const INT_REACH: int = 1
## The least a deck lies over the ground under it, metres.
const FLT_DECK_OVER: float = 1.2
## Going round mountains: how far a route may stray sideways, the grid its way is looked for
## on (along and across), the grade it tries to keep under, and what each 1% over that costs,
## as a share of the way's length.
const FLT_CONTOUR_REACH: float = 900.0
const FLT_CONTOUR_STEP: float = 100.0
const FLT_CONTOUR_SIDE: float = 75.0
const FLT_CONTOUR_GRADE: float = 0.05
const FLT_CONTOUR_COST: float = 1.0
## The deck's girder is this thick under its surface; the links' is thinner.
const FLT_DECK_THICKNESS: float = 2.5
const FLT_LINK_THICKNESS: float = 1.4
## Where two links split: the paved wedge between them ends in a rounded barrier nose where it
## is FLT_SPLIT_GAP wide, and the space behind that is solid until it is FLT_NOSE_GAP wide.
const FLT_SPLIT_GAP: float = 2.0
const FLT_NOSE_GAP: float = 4.5
## Across a carriageway, from the route's middle: the median barrier's edge, the first lane's
## inner edge, lane width.
const FLT_MEDIAN_EDGE: float = 1.1
const FLT_FIRST_LANE: float = 4.1
const FLT_LANE: float = 4.0
const FLT_PARAPET: float = 0.7

## Ramps: distances from the cross street where a ramp's lane starts to leave the deck, where
## it is clear of it, and where it reaches the ground; and its width.
const FLT_RAMP_OUT: float = 420.0
const FLT_RAMP_CLEAR: float = 300.0
const FLT_RAMP_FOOT: float = 60.0
const FLT_RAMP_WIDTH: float = 7.0
## The whole zone a ramp site changes: the added lane before the ramp and the frontage road's
## bend round it.
const FLT_RAMP_ZONE: float = 540.0
## A ramp site keeps this far from the ends of its route, and from the route's other sites.
const FLT_RAMP_END: float = 1300.0
const FLT_RAMP_GAP: float = 1120.0
## Cross streets keep this far from a placed road (CityRoadOverride) under the same highway, metres.
const FLT_PLACED_CROSS: float = 100.0

## Islands: land no bigger than this many lattice squares of FLT_ISLAND_STEP metres with water
## all round (3600 of 50 m: 9 square km). A set of ramps there needs dry land only for its
## cross street and the ramps' feet, this far each way along the route; the rest of the ramps
## may stand in the water. It may be this close to the route's ends, and the route may bend
## this far aside for it, starting this far away.
const FLT_ISLAND_STEP: float = 50.0
const INT_ISLAND_MAX: int = 3600
const FLT_ISLAND_FOOT: float = 72.0
const FLT_ISLAND_END: float = 800.0
const FLT_ISLAND_BEND: float = 150.0
const FLT_ISLAND_REACH: float = 600.0
## The ground may differ this much over the site; on hillier islands the first fit is taken.
const FLT_ISLAND_RELIEF: float = 2.5
## Island ramps with no room for the full length before the interchange's gate are squeezed, to
## this share of it at the least (beyond their feet).
const FLT_RAMP_SQUEEZE: float = 0.7

## The frontage road beside the deck: its centre line's distance from the deck's edge (more
## beside ramps), and its width.
const FLT_FRONTAGE_OFFSET: float = 9.0
const FLT_FRONTAGE_RAMP: float = 6.0
const FLT_FRONTAGE_WIDTH: float = 11.0
## Walls: the tightest bend, how far the last stretch to a corner is straightened over, the
## distance from a corner's middle to where the side roads start to curve round it, and the
## side roads' middle's distance from the wall's face.
const FLT_WALL_RADIUS: float = 110.0
const FLT_WALL_STRAIGHT: float = 320.0
const FLT_WALL_GATE: float = 90.0
const FLT_WALL_FRONT: float = 13.0
## Half the width of a gate's opening, and the least it is from the wall's ends.
const FLT_GATE_HALF: float = 8.0
const FLT_GATE_END: float = 170.0
## Out in open land: how far apart a giant wall's gates are, and how near a village must be for one, or for a service
## station on a highway that got none by chance, metres.
const FLT_OPEN_GATES: float = 2400.0
const FLT_VILLAGE_STATION: float = 4200.0
## The walls' honeycomb is this far to the east of the highways', in loops.
const FLT_WALL_ASIDE: float = 0.5
## Extra-wide gates: the opening leaves this much either side of the highway's middle, over the
## wall's whole foot; it is this high over the deck, with at least this much wall above; it is no
## wider than this along the wall; and the sine of the angle they cross at is at least this.
const FLT_PASS_SIDE: float = 25.0
const FLT_PASS_FOOT: float = 21.5
const FLT_PASS_ROOM: float = 9.5
const FLT_PASS_ABOVE: float = 16.0
const FLT_PASS_WIDE: float = 130.0
const FLT_PASS_SINE: float = 0.62
## A wall that would cross a highway at a sharper angle than this (its sine) is bent to cross it squarely, straight for this
## far either way and back on its own line this far on.
const FLT_SQUARE_SINE: float = 0.85
const FLT_SQUARE_STRAIGHT: float = 90.0
const FLT_SQUARE_REACH: float = 520.0
## The wall must stand this far past either side of the opening. Gates and drains keep this far from it.
const FLT_PASS_STANDS: float = 60.0
const FLT_PASS_GATES: float = 120.0
## Such a gate is at least this far from the ends of the wall, and of the highway.
const FLT_PASS_END: float = 250.0
const FLT_PASS_HIGHWAY_END: float = 850.0
## Along a highway, ramps and cross streets keep this far from a wall's middle.
const FLT_WALL_RAMPS: float = FLT_RAMP_ZONE + 130.0
const FLT_WALL_CROSS: float = 135.0
## Without such a gate the wall keeps this far from a highway's middle, and from its interchanges'
## and a corner of three walls this far from a highway.
const FLT_WALL_AWAY: float = 110.0
const FLT_WALL_OFF_CORNER: float = 560.0
const FLT_WALL_CORNER_AWAY: float = 210.0
## Where a wall ends on land its side roads join up round the tower, this far past the wall's end.
const FLT_WALL_ROUND: float = 31.0
## Dry stretches of wall shorter than this aren't built.
const FLT_WALL_LEAST: float = 100.0
## It is built straight across water narrower than this many stretches.
const INT_WALL_SPAN: int = 4
## Drains under the wall are about this far apart.
const FLT_DRAIN_SPACING: float = 380.0
## The wall's height changes over about this far; the ground under it is evened out over
## FLT_WALL_GROUND.
const FLT_WALL_SCALE: float = 1400.0
const FLT_WALL_GROUND: float = 220.0

## Where a highway ends at a wall: its cross street's distance from the wall's middle, how far
## past the cross street the deck starts, how long it takes to leave the lie of the street,
## the avenue's width, and how much of the route bends to meet the wall squarely.
const FLT_TERM_CROSS: float = 112.0
const FLT_TERM_DECK: float = 48.0
const FLT_TERM_BLEND: float = 60.0
const FLT_TERM_WIDTH: float = 26.0
const FLT_TERM_BEND: float = 700.0

## The road that crosses under the deck from one frontage road to the other.
const FLT_CROSS_WIDTH: float = 12.0

## Water is felt this far from a point (the water field's blur), metres, and sampled every
## FLT_WET_STEP.
const FLT_WET_STEP: float = 150.0
const INT_WET_RADIUS: int = 5
## Most entries kept in a cache before it is cleared.
const INT_CACHE_MAX: int = 40000


## An extra-wide gate: the opening in a wall that a highway goes through.
class Pass:
	extends RefCounted
	## Where it starts and ends along the wall, metres, and the height it is open up to.
	var fltFrom: float = 0.0
	var fltTo: float = 0.0
	var fltTop: float = 0.0
	## The highway, and where along it the wall's middle is.
	var objHighway: Route
	var fltAt: float = 0.0


## One highway from interchange to interchange. Positions are local metres of vc2iFrame.
class Route:
	extends RefCounted
	var strKey: String = ""
	var intId: int = 0
	var intLevel: int = 1 # Level.MAIN
	var vc2iFrame: Vector2i
	## The three districts at each end's corner, lowest first.
	var arrStart: Array[Vector2i] = []
	var arrEnd: Array[Vector2i] = []
	## The whole curve, corner to corner, at even steps of fltFine.
	var pckFine: PackedVector2Array = PackedVector2Array()
	var fltFine: float = 20.0
	var fltLength: float = 0.0
	## The part between the two gates, cut into even stretches: distance from the start, middle,
	## direction, ground, and the surface height of the right and left carriageways.
	var pckS: PackedFloat32Array = PackedFloat32Array()
	var pckC: PackedVector2Array = PackedVector2Array()
	var pckT: PackedVector2Array = PackedVector2Array()
	var pckGround: PackedFloat32Array = PackedFloat32Array()
	## How much the deck may have climbed or fallen by each point since the first, metres: it
	## is level by the interchanges and gets steeper in the mountains.
	var pckClimb: PackedFloat32Array = PackedFloat32Array()
	var bolMountain: bool = false
	## The lowest the deck may be there. In the mountains it keeps clear of the highest ground
	## a little way either side, so rounding a crest off doesn't cut into it.
	var pckLow: PackedFloat32Array = PackedFloat32Array()
	## True once its heights are worked out (only then is it given out by route_of).
	var bolDone: bool = false
	var pckTopR: PackedFloat32Array = PackedFloat32Array()
	var pckTopL: PackedFloat32Array = PackedFloat32Array()
	var pckWet: PackedByteArray = PackedByteArray()
	## Where the cross street of each set of on/off ramps is (empty: no ramps on this route).
	## Whole metres, so they are the same numbers in pckCross.
	var pckRamps: PackedFloat32Array = PackedFloat32Array()
	## How long each set's ramps are beyond their feet, as a share of the full length.
	var pckSqueeze: PackedFloat32Array = PackedFloat32Array()
	## The set of ramps out in open land that leads to a service station (CityCountry; -1: none),
	## and which side of the route the station is on (1: the right).
	var fltStation: float = -1.0
	var fltStationSide: float = 1.0
	## Where roads cross under the deck (the ramps' cross street too).
	var pckCross: PackedFloat32Array = PackedFloat32Array()
	var fltHalf: float = 22.5
	var rctBox: Rect2
	## A giant wall, not a highway. pckTopR is its walkway's height and pckGround the evened-out
	## ground its height is measured from.
	var bolWall: bool = false
	## The frontage roads' middles' distance from fltHalf.
	var fltFront: float = 9.0
	## How far from each end the pckS part starts and stops.
	var fltInset0: float = 450.0
	var fltInset1: float = 450.0
	## 1 where it is built (highways: everywhere).
	var pckStands: PackedByteArray = PackedByteArray()
	## Walls: whether each end is joined to the tower at its corner; where downtown routes end
	## on it (not all have a gate); where drains pass underneath.
	var bolTie0: bool = false
	var bolTie1: bool = false
	var pckTermini: PackedFloat32Array = PackedFloat32Array()
	## Those of its gates (in pckCross too) that stand out in open land, for the roads between villages (CityCountryRoads).
	var pckOpenGates: PackedFloat32Array = PackedFloat32Array()
	var pckDrains: PackedFloat32Array = PackedFloat32Array()
	## Walls: the extra-wide gates for highways, and those of its ends (their numbers in pckS) that
	## are on land beside a highway, where the side roads join up round the tower.
	var arrPasses: Array[Pass] = []
	var pckRound: PackedInt32Array = PackedInt32Array()
	## Highways: where giant walls may cross, metres along it, and for each how far either way the
	## deck must be clear of the walls' side roads.
	var pckWalls: PackedFloat32Array = PackedFloat32Array()
	var pckWallReach: PackedFloat32Array = PackedFloat32Array()
	## Highways that end at a wall: the end's cross street (-1: an interchange there), whether
	## the avenue reaches the wall's side road, and there the points where the frontage roads
	## meet that road (right and left). The deck is only built from fltDeck0 to fltDeck1.
	var fltTerm0: float = -1.0
	var fltTerm1: float = -1.0
	var bolAvenue0: bool = false
	var bolAvenue1: bool = false
	var pckMeet0: PackedVector2Array = PackedVector2Array()
	var pckMeet1: PackedVector2Array = PackedVector2Array()
	var fltDeck0: float = -INF
	var fltDeck1: float = INF

	func stands(intK: int) -> bool:
		return pckStands[intK] == 1

	## True if a wall is open at fltS for a highway, with fltMore metres to spare either side.
	func in_pass(fltS: float, fltMore: float = 0.0) -> bool:
		for objPass: Pass in arrPasses:
			if fltS > objPass.fltFrom - fltMore and fltS < objPass.fltTo + fltMore:
				return true
		return false

	## True beside or under the low start of a deck that ends at a wall, and along its avenue.
	func at_terminus(fltS: float) -> bool:
		return fltS < fltDeck0 + 90.0 or fltS > fltDeck1 - 90.0

	## 1 where a deck that ends at a wall lies on the street, to 0 where it has its own height.
	func on_street(fltS: float) -> float:
		return 1.0 - smoothstep(0.0, CityHighways.FLT_TERM_BLEND, minf(fltS - fltDeck0, fltDeck1 - fltS))

	## The middle of the route fltS from its start.
	func point_at(fltS: float) -> Vector2:
		var fltK: float = clampf(fltS / fltFine, 0.0, float(pckFine.size() - 1))
		var intK: int = mini(floori(fltK), pckFine.size() - 2)
		return pckFine[intK].lerp(pckFine[intK + 1], fltK - float(intK))

	func tangent_at(fltS: float) -> Vector2:
		return (point_at(fltS + fltFine) - point_at(fltS - fltFine)).normalized()

	func right_at(fltS: float) -> Vector2:
		var vc2T: Vector2 = tangent_at(fltS)
		return Vector2(-vc2T.y, vc2T.x)

	## Distance along the route from the nearest ramps' cross street (INF with no ramps), as it
	## would be with full-length ramps, so the FLT_RAMP_ distances fit squeezed ones too.
	func ramp_u(fltS: float) -> float:
		var fltBest: float = INF
		for intI: int in range(pckRamps.size()):
			var fltD: float = absf(fltS - pckRamps[intI])
			fltBest = minf(fltBest, minf(fltD, CityHighways.FLT_RAMP_FOOT) + maxf(fltD - CityHighways.FLT_RAMP_FOOT, 0.0) / pckSqueeze[intI])
		return fltBest

	## The other way round: the real distance from cross street intI for a ramp_u of fltU.
	func ramp_reach(intI: int, fltU: float) -> float:
		return minf(fltU, CityHighways.FLT_RAMP_FOOT) + maxf(fltU - CityHighways.FLT_RAMP_FOOT, 0.0) * pckSqueeze[intI]

	## The frontage roads' distance from the route's middle.
	func frontage_at(fltS: float) -> float:
		return fltHalf + fltFront + CityHighways.FLT_FRONTAGE_RAMP * (1.0 - smoothstep(440.0, CityHighways.FLT_RAMP_ZONE, ramp_u(fltS)))

	## A ramp's middle's distance from the route's middle: from the hard shoulder out to beside
	## the deck.
	func ramp_side(fltU: float) -> float:
		return fltHalf - 3.5 + 7.0 * (1.0 - smoothstep(CityHighways.FLT_RAMP_CLEAR, CityHighways.FLT_RAMP_OUT, fltU))

	## How far up a ramp is, 0 at the ground to 1 at the deck.
	func ramp_rise(fltU: float) -> float:
		# An even slope, eased over the first and last tenth.
		const FLT_EASE: float = 0.1
		var fltT: float = clampf(inverse_lerp(CityHighways.FLT_RAMP_FOOT, CityHighways.FLT_RAMP_CLEAR, fltU), 0.0, 1.0)
		var fltEnd: float = minf(fltT, 1.0 - fltT)
		var fltPart: float = (fltEnd - FLT_EASE * 0.5) / (1.0 - FLT_EASE)
		if fltEnd < FLT_EASE:
			fltPart = fltEnd * fltEnd / (2.0 * FLT_EASE * (1.0 - FLT_EASE))
		return fltPart if fltT < 0.5 else 1.0 - fltPart

	## The height of the carriageway (right or left) where the ramp at fltS leaves it, so the ramp
	## climbs evenly to there whatever the deck does on the way.
	func ramp_top(fltS: float, bolRight: bool) -> float:
		var intRamp: int = 0
		for intI: int in range(1, pckRamps.size()):
			if absf(fltS - pckRamps[intI]) < absf(fltS - pckRamps[intRamp]):
				intRamp = intI
		var fltX: float = pckRamps[intRamp]
		var fltAt: float = fltX + ramp_reach(intRamp, CityHighways.FLT_RAMP_CLEAR) * signf(fltS - fltX)
		var fltK: float = clampf((fltAt - pckS[0]) / (pckS[1] - pckS[0]), 0.0, float(pckS.size() - 1))
		var intAt: int = mini(floori(fltK), pckS.size() - 2)
		var pckTop: PackedFloat32Array = pckTopR if bolRight else pckTopL
		return lerpf(pckTop[intAt], pckTop[intAt + 1], fltK - float(intAt))


## One one-way road through an interchange, in the interchange's frame. Sideways is towards
## the side traffic keeps to (right, or left where the city drives on the left).
class Link:
	extends RefCounted
	var intFrom: int = 0
	var intTo: int = 0
	## The two-lane link that crosses others (true), or the one-lane one round the outside.
	var bolInner: bool = false
	var fltWidth: float = 11.0
	## Its middle's distance from the route's middle at both gates.
	var fltOffset: float = 6.6
	var pckS: PackedFloat32Array = PackedFloat32Array()
	var pckC: PackedVector2Array = PackedVector2Array()
	## Unit vector to the keep side at each point.
	var pckN: PackedVector2Array = PackedVector2Array()
	var pckTop: PackedFloat32Array = PackedFloat32Array()
	## How far from its start it runs flush beside the link it splits from, and from its end
	## beside the one it joins (no barrier between them there).
	var fltJoin0: float = 0.0
	var fltJoin1: float = 0.0
	## Outer links: those two inner links, and how far from each end the space between the two
	## parapets is filled solid.
	var objWith0: Link
	var objWith1: Link
	var fltNose0: float = 0.0
	var fltNose1: float = 0.0

	func length() -> float:
		return pckS[pckS.size() - 1]

	func _find(fltS: float) -> float:
		var fltAt: float = clampf(fltS, 0.0, length())
		var intK: int = clampi(pckS.bsearch(fltAt) - 1, 0, pckS.size() - 2)
		return float(intK) + clampf((fltAt - pckS[intK]) / maxf(pckS[intK + 1] - pckS[intK], 0.001), 0.0, 1.0)

	func point_at(fltS: float, fltSide: float = 0.0) -> Vector2:
		var fltK: float = _find(fltS)
		var intK: int = mini(floori(fltK), pckS.size() - 2)
		var fltF: float = fltK - float(intK)
		return pckC[intK].lerp(pckC[intK + 1], fltF) + pckN[intK].lerp(pckN[intK + 1], fltF) * fltSide

	## The edge of the surface on the side of the link it splits from or joins, fltD from its
	## start (bolStart) or end.
	func gap_edge(fltD: float, bolStart: bool) -> Vector2:
		return point_at(fltD if bolStart else length() - fltD, fltWidth * (0.5 if bolInner else -0.5))

	func top_at(fltS: float) -> float:
		var fltK: float = _find(fltS)
		var intK: int = mini(floori(fltK), pckS.size() - 2)
		return lerpf(pckTop[intK], pckTop[intK + 1], fltK - float(intK))


## Where three routes meet.
class Interchange:
	extends RefCounted
	var strKey: String = ""
	var vc2iFrame: Vector2i
	var vc2At: Vector2
	## Each arm's direction out of the corner, its route, and whether the route starts here.
	var arrDirs: Array[Vector2] = []
	var arrRoutes: Array[Route] = []
	var arrAtStart: Array[bool] = []
	var fltHeight: float = 0.0
	var arrLinks: Array[Link] = []
	var rctBox: Rect2
	## The frontage roads' distance from the arms' middles.
	var fltFront: float = 31.5
	## Where three walls meet; bolStands: on dry land, so there is a tower.
	var bolWall: bool = false
	var bolStands: bool = true


var objLayout: CityLayout
var resSettings: CitySettings
var objRegion: CityRegion
var intSeed: int = 0
var fltCell: float = 400.0
var objMutex: Mutex = Mutex.new()
## Cell -> its region (hex x, hex y, half).
var dicRegions: Dictionary[Vector2i, Vector3i] = {}
## Region -> which way its downtown route runs (0 to 2), -1 for none.
var dicSplit: Dictionary[Vector2i, int] = {}
## A cell's polygon and labels (CityLayout.voronoi), kept because chains ask for them a lot.
var dicVor: Dictionary[Vector2i, Array] = {}
## Border "x,y,x,y" -> its Route (null: none).
var dicEdgeRoute: Dictionary[String, Route] = {}
## The same for the plans of routes, which may not have their heights yet.
var dicEdgePlan: Dictionary[String, Route] = {}
## Corner (_key3) -> how high its interchange must be for its own routes, and for its
## neighbours' too.
var dicCornerNeed: Dictionary[String, float] = {}
var dicCornerHeight: Dictionary[String, float] = {}
var dicInterchanges: Dictionary[String, Interchange] = {}
## The same with only where each lies worked out (interchange_at, bolPlan).
var dicInterchangePlans: Dictionary[String, Interchange] = {}
var dicAnchorKept: Dictionary[String, bool] = {}
## The water field at a lattice point (see wet_at).
var dicWet: Dictionary[Vector2i, float] = {}
## The same as dicEdgePlan, for the curves of walls (_curve_of).
var dicEdgeCurve: Dictionary[String, Route] = {}
var objSeaWall: CitySeaWall
## These are the giant walls (CityLayout.objWalls), not the highways.
var bolForWalls: bool = false


func _init(objLayoutIn: CityLayout, resSettingsIn: CitySettings, objRegionIn: CityRegion, intSeedIn: int, bolWallsIn: bool) -> void:
	objLayout = objLayoutIn
	resSettings = resSettingsIn
	objRegion = objRegionIn
	bolForWalls = bolWallsIn
	intSeed = CitySettings.hash_ints([intSeedIn, 96]) if own_walls() else intSeedIn
	fltCell = maxf(resSettings.fltCellSize, 50.0)
	objSeaWall = CitySeaWall.new(self)


func enabled() -> bool:
	return resSettings.bolWalls if bolForWalls else resSettings.bolHighways


## True if these are the giant walls, and they are on.
func walled() -> bool:
	return bolForWalls and resSettings.bolWalls


## True if these are walls on loops of their own, not a saved city's on the highways' loops.
func own_walls() -> bool:
	return walled() and (resSettings.bolHighways or not resSettings.bolOldWalls)


## 1 where traffic keeps right, -1 where it keeps left: the side of a route (seen along it)
## that traffic going its way is on.
func keep_side() -> float:
	return -1.0 if resSettings.bolDriveOnLeft else 1.0


static func right_of(vc2D: Vector2) -> Vector2:
	return Vector2(-vc2D.y, vc2D.x)


# ---------------------------------------------------------------- regions

func _loop_size() -> float:
	return maxf(resSettings.fltLoopSize, 5000.0)


## How far east the honeycomb is moved, in loops.
func _aside() -> float:
	return FLT_WALL_ASIDE if own_walls() else 0.0


## A region's site in world metres [x, z] (64-bit). Region (0, 0) is round the world's origin.
func region_site(vc2iR: Vector2i) -> Array[float]:
	var fltS: float = _loop_size()
	var fltJx: float = (CitySettings.rand01([intSeed, 71, vc2iR.x, vc2iR.y]) - 0.5) * 2.0 * FLT_SITE_JITTER
	var fltJz: float = (CitySettings.rand01([intSeed, 72, vc2iR.x, vc2iR.y]) - 0.5) * 2.0 * FLT_SITE_JITTER
	var arrOut: Array[float] = [(float(vc2iR.x) + 0.5 * float(vc2iR.y & 1) + fltJx + _aside()) * fltS, (float(vc2iR.y) * FLT_ROW + fltJz) * fltS]
	return arrOut


## True if the preset sets the loops' size and place itself.
func own_loops() -> bool:
	return objRegion.resPreset.fltHighwayLoopSize > 0.0 and not walled()


## The site of one of the preset's own loops, world metres [x, z]. Loop (0, 0) is at vc2HighwayLoopsAt.
func own_loop_site(vc2iLoop: Vector2i) -> Array[float]:
	var fltS: float = maxf(objRegion.resPreset.fltHighwayLoopSize, 5000.0)
	var vc2Mid: Vector2 = objRegion.resPreset.vc2HighwayLoopsAt
	var fltJx: float = (CitySettings.rand01([intSeed, 79, vc2iLoop.x, vc2iLoop.y]) - 0.5) * 2.0 * FLT_OWN_JITTER
	var fltJz: float = (CitySettings.rand01([intSeed, 80, vc2iLoop.x, vc2iLoop.y]) - 0.5) * 2.0 * FLT_OWN_JITTER
	var arrOut: Array[float] = [vc2Mid.x + (float(vc2iLoop.x) + 0.5 * float(vc2iLoop.y & 1) + fltJx) * fltS,
		vc2Mid.y + (float(vc2iLoop.y) * FLT_ROW + fltJz) * fltS]
	return arrOut


## region_at where the preset has its own loops: the nearest one's, or the group it is in. Loops
## whose site is in the area highways keep out of are left out, so what is left of them goes to
## the loops beside them and no thin strip runs along that area's edge.
func loop_region_at(fltX: float, fltZ: float) -> Vector3i:
	var resPreset: CityRegionPreset = objRegion.resPreset
	var fltS: float = maxf(resPreset.fltHighwayLoopSize, 5000.0)
	var intRow: int = roundi((fltZ - resPreset.vc2HighwayLoopsAt.y) / (fltS * FLT_ROW))
	var vc2iBest: Vector2i = Vector2i.ZERO
	var arrBest: Array[float] = own_loop_site(vc2iBest)
	var fltBest: float = INF
	for intY: int in range(intRow - 2, intRow + 3):
		var intX0: int = roundi((fltX - resPreset.vc2HighwayLoopsAt.x) / fltS - 0.5 * float(intY & 1))
		for intX: int in range(intX0 - 2, intX0 + 3):
			var arrSite: Array[float] = own_loop_site(Vector2i(intX, intY))
			var fltD: float = Vector2(fltX - arrSite[0], fltZ - arrSite[1]).length_squared()
			if fltD < fltBest and not objRegion.highways_keep_out(arrSite[0], arrSite[1]):
				fltBest = fltD
				vc2iBest = Vector2i(intX, intY)
				arrBest = arrSite
	if Vector2(arrBest[0] - resPreset.vc2HighwayLoopsAt.x, arrBest[1] - resPreset.vc2HighwayLoopsAt.y).length() <= resPreset.fltHighwayLoopsReach:
		return Vector3i(vc2iBest.x, vc2iBest.y, 0)
	var vc2iGroup: Vector2i = _nearest_site(arrBest[0], arrBest[1])
	return Vector3i(vc2iGroup.x + INT_GROUP_IDS, vc2iGroup.y, 0)


## The neighbour of a region in one of the six directions (ARR_HEX).
static func hex_neighbour(vc2iR: Vector2i, intDir: int) -> Vector2i:
	var intQ: int = vc2iR.x - ((vc2iR.y - (vc2iR.y & 1)) >> 1)
	var vc2iStep: Vector2i = ARR_HEX[posmod(intDir, 6)]
	var intRow: int = vc2iR.y + vc2iStep.y
	return Vector2i(intQ + vc2iStep.x + ((intRow - (intRow & 1)) >> 1), intRow)


## Which way a region's downtown route runs: direction n and n + 3 of ARR_HEX, or -1 if it has
## none (not dense enough at its middle, or not its colour's turn). With walls on, all of them run
## east to west: they cross the walls at the middle of one, and the other two ways end on a wall.
func split_of(vc2iR: Vector2i) -> int:
	var intQ: int = vc2iR.x - ((vc2iR.y - (vc2iR.y & 1)) >> 1)
	if not resSettings.bolDowntownRoutes or own_loops() or own_walls() or posmod(intQ - vc2iR.y, 3) != 0:
		return -1
	objMutex.lock()
	var intKnown: int = dicSplit.get(vc2iR, -2)
	objMutex.unlock()
	if intKnown != -2:
		return intKnown
	var arrSite: Array[float] = region_site(vc2iR)
	var intOut: int = -1
	var arrOffs: Array[Vector2] = [Vector2.ZERO, Vector2(600.0, 0.0), Vector2(-600.0, 0.0), Vector2(0.0, 600.0), Vector2(0.0, -600.0)]
	if objRegion.highways_keep_out(arrSite[0], arrSite[1]):
		arrOffs.clear() # What was left of the route would be a stump.
	for vc2Off: Vector2 in arrOffs:
		var vc4S: Vector4 = objRegion.sample_packed(arrSite[0] + vc2Off.x, arrSite[1] + vc2Off.y)
		if vc4S.x < 0.5 and int(vc4S.y) == CityRegion.Band.CITY and vc4S.w >= resSettings.fltDowntownDensity:
			intOut = 0 if resSettings.bolWalls and not walled() else CitySettings.hash_ints([intSeed, 77, vc2iR.x, vc2iR.y]) % 3
			break
	objMutex.lock()
	dicSplit[vc2iR] = intOut
	objMutex.unlock()
	return intOut


## The region (without its half) whose site is nearest a world point.
func _nearest_site(fltX: float, fltZ: float) -> Vector2i:
	var fltS: float = _loop_size()
	var intRow: int = roundi(fltZ / (fltS * FLT_ROW))
	var vc2iBest: Vector2i = Vector2i.ZERO
	var fltBest: float = INF
	for intY: int in range(intRow - 1, intRow + 2):
		var intX0: int = roundi(fltX / fltS - 0.5 * float(intY & 1) - _aside())
		for intX: int in range(intX0 - 1, intX0 + 2):
			var arrSite: Array[float] = region_site(Vector2i(intX, intY))
			var vc2D: Vector2 = Vector2(fltX - arrSite[0], fltZ - arrSite[1])
			if vc2D.length_squared() < fltBest:
				fltBest = vc2D.length_squared()
				vc2iBest = Vector2i(intX, intY)
	return vc2iBest


## About how far a world point is from where the loops run, metres: half the way between its nearest site's distance and the next one's. INF if
## there are no loops. The routes themselves follow district borders, a few hundred metres either side of that.
func loops_away(fltX: float, fltZ: float) -> float:
	if not enabled():
		return INF
	var bolOwn: bool = own_loops()
	var fltS: float = maxf(objRegion.resPreset.fltHighwayLoopSize, 5000.0) if bolOwn else _loop_size()
	var vc2Mid: Vector2 = objRegion.resPreset.vc2HighwayLoopsAt if bolOwn else Vector2(_aside() * fltS, 0.0)
	var intRow: int = roundi((fltZ - vc2Mid.y) / (fltS * FLT_ROW))
	var fltFirst: float = INF
	var fltSecond: float = INF
	for intY: int in range(intRow - 1, intRow + 2):
		var intX0: int = roundi((fltX - vc2Mid.x) / fltS - 0.5 * float(intY & 1))
		for intX: int in range(intX0 - 1, intX0 + 2):
			var arrSite: Array[float] = own_loop_site(Vector2i(intX, intY)) if bolOwn else region_site(Vector2i(intX, intY))
			var fltD: float = Vector2(fltX - arrSite[0], fltZ - arrSite[1]).length()
			if fltD < fltFirst:
				fltSecond = fltFirst
				fltFirst = fltD
			elif fltD < fltSecond:
				fltSecond = fltD
	return (fltSecond - fltFirst) * 0.5


## The region of a world point: the nearest site, and which half if a downtown route cuts it.
func region_at(fltX: float, fltZ: float) -> Vector3i:
	if not own_walls() and objRegion.highways_keep_out(fltX, fltZ):
		return VC3I_KEEP_OUT
	if own_loops():
		return loop_region_at(fltX, fltZ)
	var vc2iBest: Vector2i = _nearest_site(fltX, fltZ)
	var intSplit: int = split_of(vc2iBest)
	var intHalf: int = 0
	if intSplit >= 0:
		# The cut runs from the site towards the sites either side, so it meets the outline
		# about midway between the corners.
		var arrMine: Array[float] = region_site(vc2iBest)
		var vc2To: Vector2 = Vector2(fltX - arrMine[0], fltZ - arrMine[1])
		var arrA: Array[float] = region_site(hex_neighbour(vc2iBest, intSplit))
		var arrB: Array[float] = region_site(hex_neighbour(vc2iBest, intSplit + 3))
		var fltA: float = Vector2(arrA[0] - arrMine[0], arrA[1] - arrMine[1]).angle()
		var fltB: float = Vector2(arrB[0] - arrMine[0], arrB[1] - arrMine[1]).angle()
		intHalf = 0 if fposmod(vc2To.angle() - fltA, TAU) < fposmod(fltB - fltA, TAU) else 1
	return Vector3i(vc2iBest.x, vc2iBest.y, intHalf)


## The region of a district, from its site. Cached.
func region_of(vc2iCell: Vector2i) -> Vector3i:
	objMutex.lock()
	if dicRegions.has(vc2iCell):
		var vc3iKnown: Vector3i = dicRegions[vc2iCell]
		objMutex.unlock()
		return vc3iKnown
	objMutex.unlock()
	var arrSite: Array[float] = objLayout.site_world(vc2iCell)
	var vc3iOut: Vector3i = region_at(arrSite[0], arrSite[1])
	if own_loops():
		vc3iOut = _with_neighbours(vc2iCell, vc3iOut)
	objMutex.lock()
	if dicRegions.size() > INT_CACHE_MAX:
		dicRegions.clear()
	dicRegions[vc2iCell] = vc3iOut
	objMutex.unlock()
	return vc3iOut


## A district's region vc3iMine, or, if none of its neighbours is in that one, the region most of
## them are in: a loop round a single district is too small to be a route, and would leave a hole
## in the ones it lies on.
func _with_neighbours(vc2iCell: Vector2i, vc3iMine: Vector3i) -> Vector3i:
	var dicCount: Dictionary[Vector3i, int] = {}
	for vc2iNext: Vector2i in _vor(vc2iCell)[1]:
		if vc2iNext == CityLayout.VC2I_NONE:
			continue
		var arrSite: Array[float] = objLayout.site_world(vc2iNext)
		var vc3iTheirs: Vector3i = region_at(arrSite[0], arrSite[1])
		if vc3iTheirs == vc3iMine:
			return vc3iMine
		dicCount[vc3iTheirs] = dicCount.get(vc3iTheirs, 0) + 1
	var vc3iOut: Vector3i = vc3iMine
	for vc3iTheirs: Vector3i in dicCount:
		if vc3iOut == vc3iMine or dicCount[vc3iTheirs] > dicCount[vc3iOut] or (dicCount[vc3iTheirs] == dicCount[vc3iOut] and vc3iTheirs < vc3iOut):
			vc3iOut = vc3iTheirs
	return vc3iOut


## Which route (Level) the border between two districts is on, the same from either side.
func edge_level(vc2iA: Vector2i, vc2iB: Vector2i) -> int:
	var vc3iA: Vector3i = region_of(vc2iA)
	var vc3iB: Vector3i = region_of(vc2iB)
	if vc3iA == vc3iB:
		return Level.NONE
	return Level.DOWNTOWN if vc3iA.x == vc3iB.x and vc3iA.y == vc3iB.y else Level.MAIN


# ---------------------------------------------------------------- walking the borders

## A district's [polygon, labels] (CityLayout.voronoi), cached.
func _vor(vc2iCell: Vector2i) -> Array:
	objMutex.lock()
	if dicVor.has(vc2iCell):
		var arrKnown: Array = dicVor[vc2iCell]
		objMutex.unlock()
		return arrKnown
	objMutex.unlock()
	var arrNew: Array = objLayout.voronoi(vc2iCell)
	objMutex.lock()
	if dicVor.size() > INT_CACHE_MAX:
		dicVor.clear()
	dicVor[vc2iCell] = arrNew
	objMutex.unlock()
	return arrNew


static func _less(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
	return vc2iA.y < vc2iB.y or (vc2iA.y == vc2iB.y and vc2iA.x < vc2iB.x)


## The three cells of a corner, lowest first.
static func _sorted3(vc2iA: Vector2i, vc2iB: Vector2i, vc2iC: Vector2i) -> Array[Vector2i]:
	var arrIds: Array[Vector2i] = [vc2iA, vc2iB, vc2iC]
	arrIds.sort_custom(func(vc2iX: Vector2i, vc2iY: Vector2i) -> bool: return _less(vc2iX, vc2iY))
	return arrIds


static func _key3(arrIds: Array[Vector2i]) -> String:
	return "%d,%d,%d,%d,%d,%d" % [arrIds[0].x, arrIds[0].y, arrIds[1].x, arrIds[1].y, arrIds[2].x, arrIds[2].y]


## The metres from cell vc2iFrom's square corner to vc2iTo's.
func _shift(vc2iTo: Vector2i, vc2iFrom: Vector2i) -> Vector2:
	return Vector2(float(vc2iTo.x - vc2iFrom.x), float(vc2iTo.y - vc2iFrom.y)) * fltCell


## The corner shared by cells P, Q and R, in P's local metres (INF if not found).
func _corner_local(vc2iP: Vector2i, vc2iQ: Vector2i, vc2iR: Vector2i) -> Vector2:
	var arrVor: Array = _vor(vc2iP)
	var pckPoly: PackedVector2Array = arrVor[0]
	var arrLabels: Array = arrVor[1]
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2iPrev: Vector2i = arrLabels[(intI + intCount - 1) % intCount]
		var vc2iHere: Vector2i = arrLabels[intI]
		if (vc2iPrev == vc2iQ and vc2iHere == vc2iR) or (vc2iPrev == vc2iR and vc2iHere == vc2iQ):
			return pckPoly[intI]
	return Vector2.INF


## Walking along the border P|Q away from the corner it shares with R: the corner at its other
## end, as [Vector2i S (the third cell there), Vector2 position in P's local metres], or []
## if it can't be found.
func _far_corner(vc2iP: Vector2i, vc2iQ: Vector2i, vc2iR: Vector2i) -> Array:
	var arrVor: Array = _vor(vc2iP)
	var pckPoly: PackedVector2Array = arrVor[0]
	var arrLabels: Array = arrVor[1]
	var intCount: int = pckPoly.size()
	for intJ: int in range(intCount):
		if arrLabels[intJ] != vc2iQ:
			continue
		var vc2iL0: Vector2i = arrLabels[(intJ + intCount - 1) % intCount]
		var vc2iL1: Vector2i = arrLabels[(intJ + 1) % intCount]
		if vc2iL0 == vc2iR:
			return [vc2iL1, pckPoly[(intJ + 1) % intCount]]
		if vc2iL1 == vc2iR:
			return [vc2iL0, pckPoly[intJ]]
	return []


static func _edge_key(vc2iA: Vector2i, vc2iB: Vector2i) -> String:
	var bolSwap: bool = _less(vc2iB, vc2iA)
	var vc2iLo: Vector2i = vc2iB if bolSwap else vc2iA
	var vc2iHi: Vector2i = vc2iA if bolSwap else vc2iB
	return "%d,%d,%d,%d" % [vc2iLo.x, vc2iLo.y, vc2iHi.x, vc2iHi.y]


## Follows a route from the corner (P, Q, R) along the border P|Q to the corner where three
## routes meet. Returns {"pts": the corners passed (local to vc2iFrame, the last included),
## "edges": the borders followed ([P, Q, the third cell behind]), "end": the last corner's
## three cells, or [] if the route doesn't end}.
func _walk(vc2iFrame: Vector2i, vc2iP: Vector2i, vc2iQ: Vector2i, vc2iR: Vector2i) -> Dictionary:
	var pckPts: PackedVector2Array = PackedVector2Array()
	var arrEdges: Array = []
	var arrEnd: Array[Vector2i] = []
	var vc2iCurP: Vector2i = vc2iP
	var vc2iCurQ: Vector2i = vc2iQ
	var vc2iCurR: Vector2i = vc2iR
	# A wall runs on past the end of a downtown route.
	var bolPast: bool = walled() and edge_level(vc2iP, vc2iQ) == Level.MAIN
	for intStep: int in range(INT_WALK_MAX):
		var arrFar: Array = _far_corner(vc2iCurP, vc2iCurQ, vc2iCurR)
		if arrFar.is_empty():
			break
		var vc2iS: Vector2i = arrFar[0]
		pckPts.append((arrFar[1] as Vector2) + _shift(vc2iCurP, vc2iFrame))
		arrEdges.append([vc2iCurP, vc2iCurQ, vc2iCurR, vc2iS])
		var intQS: int = edge_level(vc2iCurQ, vc2iS)
		var intPS: int = edge_level(vc2iCurP, vc2iS)
		var bolQS: bool = intQS == Level.MAIN or (intQS != Level.NONE and not bolPast)
		var bolPS: bool = intPS == Level.MAIN or (intPS != Level.NONE and not bolPast)
		if bolQS and bolPS:
			arrEnd = _sorted3(vc2iCurP, vc2iCurQ, vc2iS)
			break
		if bolQS:
			vc2iCurR = vc2iCurP
			vc2iCurP = vc2iCurQ
			vc2iCurQ = vc2iS
		else:
			vc2iCurR = vc2iCurQ
			vc2iCurQ = vc2iS
	return {"pts": pckPts, "edges": arrEdges, "end": arrEnd}


## The route a border is on, or null. Made whole the first time any of its borders is asked for.
func route_of(vc2iA: Vector2i, vc2iB: Vector2i) -> Route:
	if edge_level(vc2iA, vc2iB) == Level.NONE:
		return null
	var strKey: String = _edge_key(vc2iA, vc2iB)
	objMutex.lock()
	var bolKnown: bool = dicEdgeRoute.has(strKey)
	var objKnown: Route = dicEdgeRoute[strKey] if bolKnown else null
	objMutex.unlock()
	if bolKnown:
		return objKnown
	var objRoute: Route = _plan_of(vc2iA, vc2iB)
	if objRoute != null:
		_profile(objRoute)
	objMutex.lock()
	if dicEdgeRoute.size() > INT_CACHE_MAX:
		dicEdgeRoute.clear()
	dicEdgeRoute[strKey] = objRoute
	objMutex.unlock()
	return objRoute


## The plan of the route a border is on, or null: the route itself, maybe without its heights.
func _plan_of(vc2iA: Vector2i, vc2iB: Vector2i) -> Route:
	return _make_of(vc2iA, vc2iB, dicEdgePlan, false)


## Only the curve of the route a border is on (pckFine, fltLength and rctBox), or null: what can be known of a highway
## before the walls are, and of a wall before the highways' ramps are.
func _curve_of(vc2iA: Vector2i, vc2iB: Vector2i) -> Route:
	return _make_of(vc2iA, vc2iB, dicEdgeCurve, true)


## _plan_of or _curve_of, kept in dicKept.
func _make_of(vc2iA: Vector2i, vc2iB: Vector2i, dicKept: Dictionary[String, Route], bolCurve: bool) -> Route:
	if edge_level(vc2iA, vc2iB) == Level.NONE:
		return null
	var strKey: String = _edge_key(vc2iA, vc2iB)
	objMutex.lock()
	var bolKnown: bool = dicKept.has(strKey)
	var objKnown: Route = dicKept[strKey] if bolKnown else null
	objMutex.unlock()
	if bolKnown:
		return objKnown
	var arrVor: Array = _vor(vc2iA)
	var arrLabels: Array = arrVor[1]
	var intAt: int = arrLabels.find(vc2iB)
	if intAt < 0:
		return null
	var intCount: int = arrLabels.size()
	var dicOut: Dictionary = _walk(vc2iA, vc2iA, vc2iB, arrLabels[(intAt + 1) % intCount])
	var dicBack: Dictionary = _walk(vc2iA, vc2iA, vc2iB, arrLabels[(intAt + intCount - 1) % intCount])
	var objRoute: Route = null
	var arrEndA: Array[Vector2i] = dicOut["end"]
	var arrEndB: Array[Vector2i] = dicBack["end"]
	if not arrEndA.is_empty() and not arrEndB.is_empty() and _key3(arrEndA) != _key3(arrEndB):
		# Walked again from the end with the lower corner, so it comes out the same whichever
		# border it was found from.
		var bolA: bool = _corner_less(arrEndA, arrEndB)
		var arrStart: Array[Vector2i] = arrEndA if bolA else arrEndB
		var arrLast: Array = ((dicOut if bolA else dicBack)["edges"] as Array)[-1]
		objRoute = _make_route(arrStart, arrLast[0], arrLast[1], arrLast[3], bolCurve)
	objMutex.lock()
	if dicKept.has(strKey):
		objRoute = dicKept[strKey] # Another thread was first: everyone shares that one.
	else:
		if dicKept.size() > INT_CACHE_MAX:
			dicKept.clear()
		for arrEdge: Array in (dicOut["edges"] as Array) + (dicBack["edges"] as Array):
			dicKept[_edge_key(arrEdge[0], arrEdge[1])] = objRoute
	objMutex.unlock()
	return objRoute


static func _corner_less(arrA: Array[Vector2i], arrB: Array[Vector2i]) -> bool:
	for intI: int in range(3):
		if arrA[intI] != arrB[intI]:
			return _less(arrA[intI], arrB[intI])
	return false


# ---------------------------------------------------------------- one route

## The plan of the route that leaves the corner arrStart along the border P|Q (R the corner's third cell).
## bolCurve: only its curve (_curve_of).
func _make_route(arrStart: Array[Vector2i], vc2iP: Vector2i, vc2iQ: Vector2i, vc2iR: Vector2i, bolCurve: bool = false) -> Route:
	var vc2iFrame: Vector2i = arrStart[0]
	var dicWalk: Dictionary = _walk(vc2iFrame, vc2iP, vc2iQ, vc2iR)
	var pckChain: PackedVector2Array = PackedVector2Array([_corner_local(vc2iFrame, arrStart[1], arrStart[2])])
	pckChain.append_array(dicWalk["pts"])
	var objRoute: Route = Route.new()
	objRoute.vc2iFrame = vc2iFrame
	objRoute.arrStart = arrStart
	objRoute.arrEnd = dicWalk["end"]
	objRoute.intLevel = edge_level(vc2iP, vc2iQ)
	objRoute.strKey = ("w" if own_walls() else "") + _edge_key(vc2iP, vc2iQ)
	objRoute.intId = CitySettings.hash_ints([intSeed, 73, mini(vc2iP.x, vc2iQ.x), mini(vc2iP.y, vc2iQ.y), maxi(vc2iP.x, vc2iQ.x), maxi(vc2iP.y, vc2iQ.y)])
	objRoute.bolWall = walled() and objRoute.intLevel == Level.MAIN
	objRoute.fltHalf = (resSettings.fltWallThickness if objRoute.bolWall else resSettings.fltHighwayWidth) * 0.5
	if objRoute.bolWall:
		objRoute.fltFront = FLT_WALL_FRONT
		objRoute.fltInset0 = FLT_WALL_GATE
		objRoute.fltInset1 = FLT_WALL_GATE
	_shape(objRoute, pckChain)
	if objRoute.fltLength < FLT_MIN_ROUTE:
		return null
	if objRoute.bolWall:
		_square_up(objRoute)
		if bolCurve:
			return objRoute
		_wall_profile(objRoute, dicWalk)
		objRoute.bolDone = true
		return objRoute
	if not walled():
		_contour(objRoute)
	var bolTerminus: bool = walled()
	if bolTerminus and not (_aim(objRoute, true) and _aim(objRoute, false)):
		return null
	if resSettings.bolRamps and resSettings.fltJunctionMinDistance > 0.0:
		_place_island_ramps(objRoute)
	if bolCurve:
		return objRoute
	_find_walls(objRoute)
	if resSettings.bolRamps and resSettings.fltJunctionMinDistance > 0.0:
		_place_ramp(objRoute, vc2iP, vc2iQ)
		if not walled():
			_place_station(objRoute)
	if bolTerminus and not (_terminus(objRoute, true) and _terminus(objRoute, false)):
		return null
	if bolTerminus:
		# No ramps where the deck comes down.
		for intI: int in range(objRoute.pckRamps.size() - 1, -1, -1):
			if minf(objRoute.pckRamps[intI] - objRoute.fltTerm0, objRoute.fltTerm1 - objRoute.pckRamps[intI]) < FLT_RAMP_ZONE + 260.0:
				objRoute.pckRamps.remove_at(intI)
				objRoute.pckSqueeze.remove_at(intI)
	_survey(objRoute)
	return objRoute


## Moves a route sideways in the mountains, up to FLT_CONTOUR_REACH, so it goes along their
## sides rather than straight up and down: the cheapest way over a grid of spots, where a way
## costs its length and more wherever the ground along it is steeper than FLT_CONTOUR_GRADE.
func _contour(objRoute: Route) -> void:
	var pckWas: PackedVector2Array = objRoute.pckFine
	var vc2A: Vector2 = pckWas[0]
	var vc2Along: Vector2 = pckWas[pckWas.size() - 1] - vc2A
	var fltAlong: float = vc2Along.length()
	var intN: int = roundi(fltAlong / FLT_CONTOUR_STEP)
	if intN < 4:
		return
	vc2Along /= fltAlong
	var vc2Side: Vector2 = right_of(vc2Along)
	var fltStep: float = fltAlong / float(intN)
	# How far to the side the route is at each step along the straight line between its ends.
	var pckMid: PackedFloat32Array = PackedFloat32Array()
	pckMid.resize(intN + 1)
	var intOn: int = 0
	for vc2P: Vector2 in pckWas:
		while intOn <= intN and (vc2P - vc2A).dot(vc2Along) >= fltStep * float(intOn) - 0.01:
			pckMid[intOn] = (vc2P - vc2A).dot(vc2Side)
			intOn += 1
	# How far it may move there: not by the interchanges, and only in the mountains.
	var pckReach: PackedFloat32Array = PackedFloat32Array()
	var bolAny: bool = false
	for intK: int in range(intN + 1):
		var fltAt: float = fltStep * float(intK)
		var arrW: Array[float] = _world(objRoute.vc2iFrame, vc2A + vc2Along * fltAt + vc2Side * pckMid[intK])
		var fltReach: float = FLT_CONTOUR_REACH * smoothstep(FLT_MOUNTAIN_LOW, FLT_MOUNTAIN_HIGH, objRegion.mountain_height(arrW[0], arrW[1]))
		pckReach.append(minf(fltReach, maxf(minf(fltAt, fltAlong - fltAt) - 900.0, 0.0) * 0.6))
		bolAny = bolAny or pckReach[intK] >= FLT_CONTOUR_SIDE
	if not bolAny:
		return
	var intM: int = floori(FLT_CONTOUR_REACH / FLT_CONTOUR_SIDE)
	var intWide: int = intM * 2 + 1
	var pckCost: PackedFloat32Array = PackedFloat32Array()
	var pckHigh: PackedFloat32Array = PackedFloat32Array()
	pckCost.resize(intWide)
	pckCost.fill(INF)
	pckHigh.resize(intWide)
	pckCost[intM] = 0.0
	var arrW0: Array[float] = _world(objRoute.vc2iFrame, vc2A)
	# The rough ground will do, and is quicker (none: a flat world, where there are no mountains).
	var resTerrain: CityTerrainSettings = CityGen.objTerrain
	if resTerrain == null:
		return
	pckHigh[intM] = resTerrain.far_height(arrW0[0], arrW0[1])
	var pckFrom: PackedInt32Array = PackedInt32Array()
	pckFrom.resize(intWide * (intN + 1))
	for intK: int in range(1, intN + 1):
		var pckCostNew: PackedFloat32Array = PackedFloat32Array()
		var pckHighNew: PackedFloat32Array = PackedFloat32Array()
		pckCostNew.resize(intWide)
		pckCostNew.fill(INF)
		pckHighNew.resize(intWide)
		for intJ: int in range(intWide):
			var fltOff: float = float(intJ - intM) * FLT_CONTOUR_SIDE
			if absf(fltOff) > pckReach[intK]:
				continue
			var arrW: Array[float] = _world(objRoute.vc2iFrame, vc2A + vc2Along * (fltStep * float(intK)) + vc2Side * (pckMid[intK] + fltOff))
			var fltHigh: float = resTerrain.far_height(arrW[0], arrW[1])
			pckHighNew[intJ] = fltHigh
			# From the same spot at the last step, or one either side of it.
			for intI: int in range(maxi(intJ - 1, 0), mini(intJ + 2, intWide)):
				if pckCost[intI] == INF:
					continue
				var fltWay: float = Vector2(fltStep, pckMid[intK] - pckMid[intK - 1] + float(intJ - intI) * FLT_CONTOUR_SIDE).length()
				var fltOver: float = maxf(absf(fltHigh - pckHigh[intI]) / fltWay - FLT_CONTOUR_GRADE, 0.0) * 100.0
				var fltCost: float = pckCost[intI] + fltWay * (1.0 + fltOver * FLT_CONTOUR_COST + 0.15 * absf(float(intJ - intI)))
				if fltCost < pckCostNew[intJ]:
					pckCostNew[intJ] = fltCost
					pckFrom[intK * intWide + intJ] = intI
		pckCost = pckCostNew
		pckHigh = pckHighNew
	if pckCost[intM] == INF:
		return
	var pckWay: PackedVector2Array = PackedVector2Array()
	var intBack: int = intM
	for intK: int in range(intN, -1, -1):
		pckWay.append(vc2A + vc2Along * (fltStep * float(intK)) + vc2Side * (pckMid[intK] + float(intBack - intM) * FLT_CONTOUR_SIDE))
		intBack = pckFrom[intK * intWide + intBack]
	pckWay.reverse()
	pckWay[0] = vc2A
	pckWay[intN] = pckWas[pckWas.size() - 1]
	_shape(objRoute, pckWay, 120.0)
	if _tightest(objRoute.pckFine) < minf(FLT_MIN_RADIUS, _tightest(pckWas)):
		_set_curve(objRoute, pckWas)


## Smooths the chain of district corners into the route's curve: evened out, blurred along its
## length (over fltBlur metres, 0: as far as intRouteSmoothing says), and drawn onto a straight
## line for the last stretch to each interchange.
func _shape(objRoute: Route, pckChain: PackedVector2Array, fltBlur: float = 0.0) -> void:
	var pckEven: PackedVector2Array = _even(pckChain, FLT_FINE)
	var fltSigma: float = (55.0 if objRoute.bolWall else 45.0 * float(maxi(resSettings.intRouteSmoothing, 1))) / FLT_FINE
	if fltBlur > 0.0:
		fltSigma = fltBlur / FLT_FINE
	var fltRadius: float = FLT_WALL_RADIUS if objRoute.bolWall else FLT_MIN_RADIUS
	var pckOut: PackedVector2Array = PackedVector2Array()
	# Smoothed further until no bend is tighter than that.
	for intTry: int in range(8):
		var pckSmooth: PackedVector2Array = _even(_blur(pckEven, fltSigma), FLT_FINE)
		if objRoute.bolWall:
			# Off along the corner's own borders: three borders are never close together there.
			var intLast: int = pckChain.size() - 1
			pckOut = _straight_ends(pckSmooth, FLT_WALL_STRAIGHT, (pckChain[1] - pckChain[0]).normalized(), (pckChain[intLast - 1] - pckChain[intLast]).normalized())
		else:
			pckOut = _straight_ends(pckSmooth, 1300.0)
		if _tightest(pckOut) >= fltRadius:
			break
		fltSigma *= 1.35
	_set_curve(objRoute, pckOut)


static func _set_curve(objRoute: Route, pckOut: PackedVector2Array) -> void:
	objRoute.pckFine = pckOut
	objRoute.fltFine = pckOut[0].distance_to(pckOut[1])
	objRoute.fltLength = objRoute.fltFine * float(pckOut.size() - 1)
	objRoute.rctBox = Rect2(pckOut[0], Vector2.ZERO)
	for vc2P: Vector2 in pckOut:
		objRoute.rctBox = objRoute.rctBox.expand(vc2P)


## The radius of a line's tightest bend, metres, measured over three points at a time.
static func _tightest(pckLine: PackedVector2Array) -> float:
	var fltBest: float = INF
	for intK: int in range(2, pckLine.size() - 2):
		var vc2A: Vector2 = pckLine[intK] - pckLine[intK - 2]
		var vc2B: Vector2 = pckLine[intK + 2] - pckLine[intK]
		fltBest = minf(fltBest, (vc2A.length() + vc2B.length()) * 0.5 / maxf(absf(vc2A.angle_to(vc2B)), 0.00001))
	return fltBest


## A route's curve with its last stretch to each interchange drawn onto a straight line.
## The lines point where the curve is fltReach on, unless their directions are given.
static func _straight_ends(pckP: PackedVector2Array, fltReach: float, vc2Dir0: Vector2 = Vector2.ZERO, vc2Dir1: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var fltLen: float = float(pckP.size() - 1) * pckP[0].distance_to(pckP[1])
	var fltFar: float = minf(fltReach, fltLen * 0.42)
	var intFar: int = clampi(roundi(fltFar / FLT_FINE), 1, pckP.size() - 1)
	var intN: int = pckP.size()
	var vc2D0: Vector2 = (pckP[intFar] - pckP[0]).normalized()
	var vc2D1: Vector2 = (pckP[intN - 1 - intFar] - pckP[intN - 1]).normalized()
	if vc2Dir0 != Vector2.ZERO:
		vc2D0 = vc2Dir0
		vc2D1 = vc2Dir1
	var pckOut: PackedVector2Array = pckP.duplicate()
	for intK: int in range(intFar + 1):
		var fltS: float = float(intK) * FLT_FINE
		var fltW: float = smoothstep(fltFar * 0.55, fltFar, fltS)
		pckOut[intK] = (pckP[0] + vc2D0 * fltS).lerp(pckP[intK], fltW)
		pckOut[intN - 1 - intK] = (pckP[intN - 1] + vc2D1 * fltS).lerp(pckP[intN - 1 - intK], fltW)
	return _even(_blur(pckOut, 4.0), FLT_FINE)


## A line cut into even steps of about fltStep.
static func _even(pckLine: PackedVector2Array, fltStep: float) -> PackedVector2Array:
	var fltTotal: float = 0.0
	for intI: int in range(1, pckLine.size()):
		fltTotal += pckLine[intI].distance_to(pckLine[intI - 1])
	var intCount: int = maxi(2, roundi(fltTotal / fltStep))
	var fltEach: float = fltTotal / float(intCount)
	var pckOut: PackedVector2Array = PackedVector2Array([pckLine[0]])
	var fltDone: float = 0.0
	var intSeg: int = 1
	for intK: int in range(1, intCount):
		var fltWant: float = fltEach * float(intK)
		var fltSeg: float = pckLine[intSeg].distance_to(pckLine[intSeg - 1])
		while intSeg < pckLine.size() - 1 and fltDone + fltSeg < fltWant:
			fltDone += fltSeg
			intSeg += 1
			fltSeg = pckLine[intSeg].distance_to(pckLine[intSeg - 1])
		pckOut.append(pckLine[intSeg - 1].lerp(pckLine[intSeg], clampf((fltWant - fltDone) / maxf(fltSeg, 0.0001), 0.0, 1.0)))
	pckOut.append(pckLine[pckLine.size() - 1])
	return pckOut


## A line blurred along its length (Gaussian, fltSigma in points). Past each end it carries on
## as its own mirror image through the end point, so the ends stay put and straight ends stay
## straight.
static func _blur(pckLine: PackedVector2Array, fltSigma: float) -> PackedVector2Array:
	var intN: int = pckLine.size()
	var intR: int = mini(ceili(fltSigma * 2.6), intN - 1)
	var pckW: PackedFloat32Array = PackedFloat32Array()
	var fltTotal: float = 0.0
	for intD: int in range(intR + 1):
		var fltW: float = exp(-0.5 * float(intD * intD) / (fltSigma * fltSigma))
		pckW.append(fltW)
		fltTotal += fltW if intD == 0 else fltW * 2.0
	var pckLong: PackedVector2Array = PackedVector2Array()
	for intI: int in range(-intR, intN + intR):
		if intI < 0:
			pckLong.append(pckLine[0] * 2.0 - pckLine[-intI])
		elif intI >= intN:
			pckLong.append(pckLine[intN - 1] * 2.0 - pckLine[2 * (intN - 1) - intI])
		else:
			pckLong.append(pckLine[intI])
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(intN):
		var vc2Sum: Vector2 = pckLong[intI + intR] * pckW[0]
		for intD: int in range(1, intR + 1):
			vc2Sum += (pckLong[intI + intR - intD] + pckLong[intI + intR + intD]) * pckW[intD]
		pckOut.append(vc2Sum / fltTotal)
	pckOut[0] = pckLine[0]
	pckOut[intN - 1] = pckLine[intN - 1]
	return pckOut


## World x, z (64-bit) of a frame's local point.
func _world(vc2iFrame: Vector2i, vc2P: Vector2) -> Array[float]:
	var arrOut: Array[float] = [float(vc2iFrame.x) * fltCell + vc2P.x, float(vc2iFrame.y) * fltCell + vc2P.y]
	return arrOut


## True if there is city on dry land at a spot of the route and as far as its frontage roads.
func _on_city(objRoute: Route, fltS: float) -> bool:
	var vc2C: Vector2 = objRoute.point_at(fltS)
	var vc2N: Vector2 = objRoute.right_at(fltS)
	for fltSide: float in [0.0, 45.0, -45.0]:
		var arrW: Array[float] = _world(objRoute.vc2iFrame, vc2C + vc2N * fltSide)
		if objRegion.is_water(arrW[0], arrW[1]):
			return false
		if not objLayout.cell_builds(objLayout.cell_at(arrW[0], arrW[1])):
			return false
	return true


## Cuts the route between its gates into stretches and looks at the ground under each.
func _survey(objRoute: Route) -> void:
	const INT_CREST: int = 4
	var pckRise: PackedFloat32Array = PackedFloat32Array()
	var fltFrom: float = objRoute.fltInset0
	var fltTo: float = objRoute.fltLength - objRoute.fltInset1
	var intN: int = maxi(4, roundi((fltTo - fltFrom) / FLT_STEP))
	var fltStep: float = (fltTo - fltFrom) / float(intN)
	for intK: int in range(intN + 1):
		var fltS: float = fltFrom + fltStep * float(intK)
		var vc2C: Vector2 = objRoute.point_at(fltS)
		var vc2T: Vector2 = objRoute.tangent_at(fltS)
		var vc2N: Vector2 = right_of(vc2T)
		objRoute.pckS.append(fltS)
		objRoute.pckC.append(vc2C)
		objRoute.pckT.append(vc2T)
		var arrW: Array[float] = _world(objRoute.vc2iFrame, vc2C)
		var fltG: float = -INF
		for fltSide: float in [0.0, 1.0, -1.0]:
			var vc2Off: Vector2 = vc2N * (fltSide * objRoute.fltHalf)
			fltG = maxf(fltG, CityGen.natural_height(arrW[0] + vc2Off.x, arrW[1] + vc2Off.y))
		var bolWet: bool = objRegion.is_water(arrW[0], arrW[1])
		objRoute.pckWet.append(1 if bolWet else 0)
		objRoute.pckGround.append(maxf(fltG, 0.0) if bolWet else fltG)
		objRoute.pckStands.append(1)
		# How steep it may be here, and none of it by an interchange.
		var fltGrade: float = FLT_SLOPE
		var fltRise: float = objRegion.mountain_height(arrW[0], arrW[1])
		pckRise.append(fltRise)
		if fltRise > FLT_MOUNTAIN_LOW:
			fltGrade = maxf(lerpf(FLT_SLOPE, resSettings.fltMountainGrade, smoothstep(FLT_MOUNTAIN_LOW, FLT_MOUNTAIN_HIGH, fltRise)), FLT_SLOPE)
			objRoute.bolMountain = true
		var fltEnd: float = minf(fltS if objRoute.fltTerm0 < 0.0 else INF, objRoute.fltLength - fltS if objRoute.fltTerm1 < 0.0 else INF)
		if fltRise > FLT_MOUNTAIN_HIGH:
			fltGrade *= smoothstep(FLT_GATE + 20.0, FLT_GATE + FLT_APPROACH + 20.0, fltEnd)
		elif fltEnd <= FLT_GATE + FLT_APPROACH + 60.0:
			fltGrade = 0.0
		objRoute.pckClimb.append(objRoute.pckClimb[intK - 1] + fltGrade * fltStep if intK > 0 else 0.0)
	for intK: int in range(intN + 1):
		var fltLow: float = objRoute.pckGround[intK]
		if objRoute.bolMountain and pckRise[intK] > FLT_MOUNTAIN_LOW:
			for intJ: int in range(maxi(intK - INT_CREST, 0), mini(intK + INT_CREST, intN) + 1):
				fltLow = maxf(fltLow, objRoute.pckGround[intJ])
		# Over a placed road (CityRoadOverride) and its bridges, with room for what drives there.
		var arrOver: Array[float] = _world(objRoute.vc2iFrame, objRoute.pckC[intK])
		if objLayout.by_placed_road(arrOver[0], arrOver[1], objRoute.fltHalf + resSettings.fltDiagonalWidth):
			fltLow += resSettings.fltBridgeRise + resSettings.fltHighwayClearance + FLT_DECK_THICKNESS
		objRoute.pckLow.append(fltLow + FLT_DECK_OVER)
	# The deck starts and stops at a cut.
	if objRoute.fltTerm0 >= 0.0:
		objRoute.fltDeck0 = objRoute.pckS[roundi((objRoute.fltTerm0 + FLT_TERM_DECK - fltFrom) / fltStep)]
	if objRoute.fltTerm1 >= 0.0:
		objRoute.fltDeck1 = objRoute.pckS[roundi((objRoute.fltTerm1 - FLT_TERM_DECK - fltFrom) / fltStep)]


## The surface heights along the route: the raise wanted there over the ground, up at every
## road crossing, down to a ramp's reach beside ramps, level into the interchanges, and never
## steeper than pckClimb allows.
func _profile(objRoute: Route) -> void:
	objMutex.lock()
	var bolDone: bool = objRoute.bolDone
	objMutex.unlock()
	if bolDone:
		return
	var fltFrom: float = objRoute.pckS[0]
	var intN: int = objRoute.pckS.size() - 1
	var fltStep: float = (objRoute.pckS[intN] - fltFrom) / float(intN)
	# Where roads could cross: the ramps' cross street, and every fltCrossingSpacing or so. At
	# every other one the deck is raised if need be; between those only where it is high anyway.
	var fltClear: float = resSettings.fltHighwayClearance + FLT_DECK_THICKNESS + 0.8
	var pckTry: PackedFloat32Array = PackedFloat32Array()
	var pckForce: PackedFloat32Array = PackedFloat32Array()
	pckTry.append_array(objRoute.pckRamps)
	pckForce.append_array(objRoute.pckRamps)
	var fltSpacing: float = resSettings.fltCrossingSpacing
	var pckPlaced: PackedFloat32Array = _placed_crossings(objRoute)
	if fltSpacing > 0.0:
		fltSpacing = maxf(fltSpacing, 100.0)
		var intX: int = 0
		var fltAt: float = FLT_GATE + FLT_APPROACH + 160.0
		while fltAt < objRoute.fltLength - FLT_GATE - FLT_APPROACH - 160.0:
			var fltX: float = fltAt + (CitySettings.rand01([intSeed, 76, objRoute.intId, intX]) - 0.5) * fltSpacing * 0.3
			if objRoute.ramp_u(fltX) > FLT_RAMP_ZONE + 40.0 and _gap_to(fltX, pckPlaced) > FLT_PLACED_CROSS and _gap_to(fltX, objRoute.pckWalls) > FLT_WALL_CROSS \
					and _on_city(objRoute, fltX):
				pckTry.append(fltX)
				if intX % 2 == 0:
					pckForce.append(fltX)
			fltAt += fltSpacing
			intX += 1
	var pckH: PackedFloat32Array = PackedFloat32Array()
	var fltR0: float = 0.0
	var fltR1: float = 0.0
	for intK: int in range(intN + 1):
		# The wanted raise changes slowly: asked every fourth point and blended between.
		if intK % 4 == 0:
			fltR0 = _raise_on(objRoute, intK)
			fltR1 = _raise_on(objRoute, mini(intK + 4, intN))
		var fltLow: float = lerpf(fltR0, fltR1, float(intK % 4) / 4.0)
		var fltH: float = maxf(objRoute.pckGround[intK] + fltLow, objRoute.pckLow[intK])
		for fltX: float in pckForce:
			if absf(objRoute.pckS[intK] - fltX) < FLT_STEP * 2.0 + 14.0:
				fltH = maxf(fltH, objRoute.pckGround[intK] + fltClear)
		for intI: int in range(objRoute.pckWalls.size()):
			if absf(objRoute.pckS[intK] - objRoute.pckWalls[intI]) < objRoute.pckWallReach[intI] + FLT_STEP * 4.0:
				fltH = maxf(fltH, objRoute.pckGround[intK] + fltClear)
		pckH.append(fltH)
	if not objRoute.pckRamps.is_empty():
		# A ramp comes down over a short way, so the deck isn't higher there than it must be.
		for intK: int in range(intN + 1):
			var fltOver: float = INF
			for intI: int in range(objRoute.pckRamps.size()):
				fltOver = minf(fltOver, maxf(absf(objRoute.pckS[intK] - objRoute.pckRamps[intI]) - objRoute.ramp_reach(intI, FLT_RAMP_OUT), 0.0) * FLT_SLOPE)
			# But never into a bridge below it.
			pckH[intK] = maxf(minf(pckH[intK], objRoute.pckGround[intK] + fltClear + 0.2 + fltOver), objRoute.pckLow[intK])
	var bolLift0: bool = objRoute.fltTerm0 < 0.0
	var bolLift1: bool = objRoute.fltTerm1 < 0.0
	var fltH0: float = interchange_height(objRoute.arrStart) if bolLift0 else 0.0
	var fltH1: float = interchange_height(objRoute.arrEnd) if bolLift1 else 0.0
	var fltAll: float = objRoute.pckClimb[intN]
	# Steeper all along if that is what it takes to get from one interchange to the other.
	var fltMore: float = 1.0
	if bolLift0 and bolLift1:
		fltMore = maxf(absf(fltH1 - fltH0) / maxf(fltAll, 1.0), 1.0)
	for intK: int in range(intN + 1):
		var fltD0: float = objRoute.pckClimb[intK] * fltMore
		var fltD1: float = (fltAll - objRoute.pckClimb[intK]) * fltMore
		if bolLift0:
			pckH[intK] = clampf(pckH[intK], fltH0 - fltD0, fltH0 + fltD0)
		if bolLift1:
			pckH[intK] = clampf(pckH[intK], fltH1 - fltD1, fltH1 + fltD1)
	if not bolLift0:
		_come_down(objRoute, pckH, objRoute.fltDeck0, 1.0)
	if not bolLift1:
		_come_down(objRoute, pckH, objRoute.fltDeck1, -1.0)
	# No steeper than the slope, filling dips rather than cutting tops.
	for intK: int in range(1, intN + 1):
		pckH[intK] = maxf(pckH[intK], pckH[intK - 1] - (objRoute.pckClimb[intK] - objRoute.pckClimb[intK - 1]) * fltMore)
	for intK: int in range(intN - 1, -1, -1):
		pckH[intK] = maxf(pckH[intK], pckH[intK + 1] - (objRoute.pckClimb[intK + 1] - objRoute.pckClimb[intK]) * fltMore)
	var pckPts: PackedVector2Array = _rounded(objRoute, pckH)
	var fltKeep: float = keep_side()
	var pckTopR: PackedFloat32Array = PackedFloat32Array()
	var pckTopL: PackedFloat32Array = PackedFloat32Array()
	var pckCross: PackedFloat32Array = PackedFloat32Array()
	for intK: int in range(intN + 1):
		var fltTop: float = pckPts[intK].y
		# Arriving carriageways climb to the interchange's upper level.
		var fltGo: float = FLT_LIFT * (1.0 - smoothstep(FLT_GATE, FLT_GATE + FLT_APPROACH, objRoute.fltLength - objRoute.pckS[intK]))
		var fltCome: float = FLT_LIFT * (1.0 - smoothstep(FLT_GATE, FLT_GATE + FLT_APPROACH, objRoute.pckS[intK]))
		if not bolLift1:
			fltGo = 0.0
		if not bolLift0:
			fltCome = 0.0
		pckTopR.append(fltTop + (fltGo if fltKeep > 0.0 else fltCome))
		pckTopL.append(fltTop + (fltCome if fltKeep > 0.0 else fltGo))
	pckTry.sort()
	for fltX: float in pckTry:
		var intK: int = clampi(roundi((fltX - fltFrom) / fltStep), 1, intN - 1)
		var bolHigh: bool = true
		for intJ: int in range(intK - 1, intK + 2):
			if minf(pckTopR[intJ], pckTopL[intJ]) - objRoute.pckGround[intJ] < fltClear - 0.6:
				bolHigh = false
		if bolHigh or objRoute.pckRamps.has(fltX):
			pckCross.append(fltX)
	for fltTerm: float in [objRoute.fltTerm0, objRoute.fltTerm1]:
		if fltTerm >= 0.0:
			pckCross.append(fltTerm)
	# Two threads may have worked it out at once: the first one's (the same) is kept.
	objMutex.lock()
	if not objRoute.bolDone:
		objRoute.pckTopR = pckTopR
		objRoute.pckTopL = pckTopL
		objRoute.pckCross = pckCross
		objRoute.bolDone = true
	objMutex.unlock()


## The heights with their corners rounded off (points with the height as y). Rounding cuts the
## tops of crests, so a deck that lies low there is lifted a little until it clears the ground.
func _rounded(objRoute: Route, pckH: PackedFloat32Array) -> PackedVector2Array:
	const INT_WIDE: int = 6
	var pckPts: PackedVector2Array = PackedVector2Array()
	for fltH: float in pckH:
		pckPts.append(Vector2(0.0, fltH))
	var pckOut: PackedVector2Array = _blur(pckPts, 3.0)
	for intTry: int in range(4):
		var bolLow: bool = false
		for intK: int in range(1, pckH.size() - 1):
			# Never more than the deck was meant to have there (it lies on the street at a wall).
			var fltShort: float = minf(objRoute.pckGround[intK] + FLT_DECK_OVER - 0.2, pckH[intK]) - pckOut[intK].y
			if fltShort < 0.05:
				continue
			bolLow = true
			for intJ: int in range(maxi(intK - INT_WIDE, 1), mini(intK + INT_WIDE + 1, pckH.size() - 1)):
				pckPts[intJ].y = maxf(pckPts[intJ].y, pckH[intJ] + (pckPts[intK].y - pckH[intK] + fltShort) * (1.0 - absf(float(intJ - intK)) / float(INT_WIDE + 1)))
		if not bolLow:
			break
		pckOut = _blur(pckPts, 3.0)
	return pckOut


## Keeps a deck low enough to come down to the ground at fltEnd, where it stops (fltWay: the
## way along the route it leaves there).
func _come_down(objRoute: Route, pckH: PackedFloat32Array, fltEnd: float, fltWay: float) -> void:
	var intEnd: int = clampi(roundi((fltEnd - objRoute.pckS[0]) / (objRoute.pckS[1] - objRoute.pckS[0])), 0, pckH.size() - 1)
	var fltG: float = objRoute.pckGround[intEnd]
	for intK: int in range(pckH.size()):
		var fltD: float = maxf((objRoute.pckS[intK] - fltEnd) * fltWay, 0.0)
		pckH[intK] = minf(pckH[intK], maxf(fltG + fltD * FLT_SLOPE, objRoute.pckGround[intK] + 1.2 * smoothstep(0.0, FLT_TERM_BLEND, fltD)))


func _raise_on(objRoute: Route, intK: int) -> float:
	var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.pckC[intK])
	return raise_at(arrW[0], arrW[1])


## The lower level's height at the interchange at a corner: what its own routes need, and high
## enough that each route can climb from here to its other end.
func interchange_height(arrIds: Array[Vector2i]) -> float:
	var strKey: String = _key3(arrIds)
	objMutex.lock()
	var varKnown: Variant = dicCornerHeight.get(strKey)
	objMutex.unlock()
	if varKnown != null:
		return varKnown
	var fltOut: float = _reach_need(arrIds, INT_REACH, "")
	objMutex.lock()
	if dicCornerHeight.size() > 2000:
		dicCornerHeight.clear()
	dicCornerHeight[strKey] = fltOut
	objMutex.unlock()
	return fltOut


## _corner_need, and what is left of the needs of the interchanges up to intSteps routes away
## after climbing all the way there. strFrom: the route it was reached by ("" for none).
func _reach_need(arrIds: Array[Vector2i], intSteps: int, strFrom: String) -> float:
	var fltOut: float = _corner_need(arrIds)
	if intSteps <= 0:
		return fltOut
	var strKey: String = _key3(arrIds)
	for arrPick: Array in [[0, 1], [1, 2], [0, 2]]:
		var objRoute: Route = _plan_of(arrIds[int(arrPick[0])], arrIds[int(arrPick[1])])
		if objRoute == null or not objRoute.bolMountain or objRoute.strKey == strFrom:
			continue # Hills alone are never too high to reach.
		var arrFar: Array[Vector2i] = objRoute.arrEnd if _key3(objRoute.arrStart) == strKey else objRoute.arrStart
		fltOut = maxf(fltOut, _reach_need(arrFar, intSteps - 1, objRoute.strKey) - objRoute.pckClimb[objRoute.pckClimb.size() - 1])
	return fltOut


## The least height of an interchange for its links to clear the ground under them and for its
## routes to clear the ground beyond without climbing too steeply.
func _corner_need(arrIds: Array[Vector2i]) -> float:
	const FLT_SAMPLE: float = 24.0
	var strKey: String = _key3(arrIds)
	objMutex.lock()
	var varKnown: Variant = dicCornerNeed.get(strKey)
	objMutex.unlock()
	if varKnown != null:
		return varKnown
	var fltOut: float = FLT_INTERCHANGE_RAISE
	# Each route's gate here and the way out of the corner there.
	var arrGates: Array[Vector2] = []
	var arrOut: Array[Vector2] = []
	for arrPick: Array in [[0, 1], [1, 2], [0, 2]]:
		var objRoute: Route = _plan_of(arrIds[int(arrPick[0])], arrIds[int(arrPick[1])])
		if objRoute == null:
			continue
		var bolStart: bool = _key3(objRoute.arrStart) == strKey
		var intLast: int = objRoute.pckS.size() - 1
		arrGates.append(objRoute.pckC[0 if bolStart else intLast] + _shift(objRoute.vc2iFrame, arrIds[0]))
		arrOut.append(objRoute.pckT[0] if bolStart else -objRoute.pckT[intLast])
		for intK: int in range(intLast + 1):
			var fltClimb: float = objRoute.pckClimb[intK] if bolStart else objRoute.pckClimb[intLast] - objRoute.pckClimb[intK]
			fltOut = maxf(fltOut, objRoute.pckLow[intK] - fltClimb)
	for intA: int in range(arrGates.size()):
		for intB: int in range(intA):
			var fltFar: float = arrGates[intA].distance_to(arrGates[intB])
			var fltHandle: float = _handle(fltFar, absf((-arrOut[intA]).angle_to(arrOut[intB])))
			var intN: int = ceili(fltFar / FLT_SAMPLE)
			for intK: int in range(intN + 1):
				var fltT: float = float(intK) / float(intN)
				var vc2P: Vector2 = arrGates[intA].bezier_interpolate(arrGates[intA] - arrOut[intA] * fltHandle, arrGates[intB] - arrOut[intB] * fltHandle, arrGates[intB], fltT)
				var vc2N: Vector2 = right_of(arrGates[intA].bezier_derivative(arrGates[intA] - arrOut[intA] * fltHandle, arrGates[intB] - arrOut[intB] * fltHandle, arrGates[intB], fltT).normalized())
				for fltSide: float in [0.0, 20.0, -20.0]:
					var arrW: Array[float] = _world(arrIds[0], vc2P + vc2N * fltSide)
					fltOut = maxf(fltOut, CityGen.natural_height(arrW[0], arrW[1]) + FLT_INTERCHANGE_RAISE)
	objMutex.lock()
	if dicCornerNeed.size() > 2000:
		dicCornerNeed.clear()
	dicCornerNeed[strKey] = fltOut
	objMutex.unlock()
	return fltOut


# ---------------------------------------------------------------- ramps

## Where the route passes over the placed roads (CityRoadOverride), metres along it. Those run on under it
## (CityHighwayStreets), so there are no ramps or cross streets close by.
func _placed_crossings(objRoute: Route) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	for arrLeg: Array in objLayout.arrPlacedLegs:
		var vc2P: Vector2 = Vector2(float(arrLeg[0]) - float(objRoute.vc2iFrame.x) * fltCell, float(arrLeg[1]) - float(objRoute.vc2iFrame.y) * fltCell)
		var vc2Q: Vector2 = Vector2(float(arrLeg[2]) - float(objRoute.vc2iFrame.x) * fltCell, float(arrLeg[3]) - float(objRoute.vc2iFrame.y) * fltCell)
		for intK: int in range(objRoute.pckFine.size() - 1):
			if CityGeom.segment_cross(objRoute.pckFine[intK], objRoute.pckFine[intK + 1], vc2P, vc2Q) != null:
				pckOut.append(float(intK) * objRoute.fltFine)
	return pckOut


## Puts the route's on/off ramps near its anchor, if the anchor survives the thinning and
## there is dry city for them, clear of any on islands.
func _place_ramp(objRoute: Route, vc2iP: Vector2i, vc2iQ: Vector2i) -> void:
	var vc3iA: Vector3i = region_of(vc2iP)
	var vc3iB: Vector3i = region_of(vc2iQ)
	var vc2iA: Vector2i = Vector2i(vc3iA.x, vc3iA.y)
	var vc2iB: Vector2i = Vector2i(vc3iB.x, vc3iB.y)
	var vc2Anchor: Vector2 = objRoute.pckFine[objRoute.pckFine.size() >> 1]
	# Along the area highways keep out of, or a preset's own loops: the route's middle will do.
	if not own_loops() and vc3iA != VC3I_KEEP_OUT and vc3iB != VC3I_KEEP_OUT:
		if not _anchor_kept(vc2iA, vc2iB):
			return
		var arrAnchor: Array[float] = _anchor(vc2iA, vc2iB)
		vc2Anchor = Vector2(arrAnchor[0] - float(objRoute.vc2iFrame.x) * fltCell, arrAnchor[1] - float(objRoute.vc2iFrame.y) * fltCell)
	var intBest: int = 0
	for intK: int in range(objRoute.pckFine.size()):
		if objRoute.pckFine[intK].distance_squared_to(vc2Anchor) < objRoute.pckFine[intBest].distance_squared_to(vc2Anchor):
			intBest = intK
	# Whole metres, so it is the same number in 32-bit arrays (pckCross).
	var fltNear: float = roundf(float(intBest) * objRoute.fltFine)
	var pckPlaced: PackedFloat32Array = _placed_crossings(objRoute)
	for intTry: int in range(21):
		var fltS: float = fltNear + 100.0 * float((intTry + 1) >> 1) * (1.0 if intTry % 2 == 0 else -1.0)
		if fltS < FLT_RAMP_END or fltS > objRoute.fltLength - FLT_RAMP_END or objRoute.ramp_u(fltS) < FLT_RAMP_GAP \
				or _gap_to(fltS, pckPlaced) < FLT_RAMP_ZONE or _gap_to(fltS, objRoute.pckWalls) < FLT_WALL_RAMPS:
			continue
		var bolGood: bool = true
		for intK: int in range(-4, 5):
			if not _on_city(objRoute, fltS + float(intK) * FLT_RAMP_ZONE / 4.0):
				bolGood = false
				break
		if bolGood:
			objRoute.pckRamps.append(fltS)
			objRoute.pckSqueeze.append(1.0)
			return


## Gives some routes a service station out in open land (CityCountry): a set of ramps like any
## other, clear of the rest, where the ground is dry and nearly level.
func _place_station(objRoute: Route) -> void:
	var intCount: int = floori((objRoute.fltLength - FLT_RAMP_END * 2.0) / 100.0)
	if intCount < 1 or resSettings.fltServiceStations <= 0.0:
		return
	var fltShare: float = resSettings.fltServiceStations
	var arrHalf: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(objRoute.fltLength * 0.5))
	if CityDesert.is_desert(objLayout.objRegion, arrHalf[0], arrHalf[1]):
		fltShare = maxf(fltShare, minf(fltShare * CityDesert.FLT_STATIONS_TIMES, CityDesert.FLT_STATIONS_MOST))
	if CitySettings.rand01([intSeed, 78, objRoute.intId, 1]) >= fltShare:
		_place_village_station(objRoute, intCount)
		return
	var intFirst: int = CitySettings.hash_ints([intSeed, 78, objRoute.intId, 2]) % intCount
	var fltSide: float = 1.0 if CitySettings.rand01([intSeed, 78, objRoute.intId, 3]) < 0.5 else -1.0
	for intTry: int in range(intCount):
		# Whole metres, as for the other ramps.
		var fltS: float = roundf(FLT_RAMP_END + 100.0 * float((intFirst + intTry) % intCount))
		if objRoute.ramp_u(fltS) < FLT_RAMP_GAP or _gap_to(fltS, objRoute.pckWalls) < FLT_WALL_RAMPS or not _in_open_land(objRoute, fltS):
			continue
		for fltTry: float in [fltSide, -fltSide]:
			if objLayout.objCountry.station_fits(objRoute, fltS, fltTry):
				objRoute.fltStation = fltS
				objRoute.fltStationSide = fltTry
				objRoute.pckRamps.append(fltS)
				objRoute.pckSqueeze.append(1.0)
				return


## A service station on a route that got none, where a village is close enough for its road to come to it: as near to
## that village as there is room.
func _place_village_station(objRoute: Route, intCount: int) -> void:
	if not resSettings.bolCountryRoads:
		return
	var arrMid: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(objRoute.fltLength * 0.5))
	var arrVillages: Array[Vector3] = objLayout.objCountry.villages_near(arrMid[0], arrMid[1], objRoute.fltLength * 0.5 + FLT_VILLAGE_STATION)
	# Every spot by how far it is from a village: [distance, distance along the route, side the village is on].
	var arrSpots: Array[Array] = []
	for intI: int in range(intCount):
		var fltS: float = roundf(FLT_RAMP_END + 100.0 * float(intI))
		var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(fltS))
		var arrSpot: Array = [FLT_VILLAGE_STATION, fltS, 1.0]
		for vc3V: Vector3 in arrVillages:
			var vc2To: Vector2 = Vector2(vc3V.x - arrW[0], vc3V.y - arrW[1])
			if vc2To.length() < float(arrSpot[0]):
				arrSpot = [vc2To.length(), fltS, 1.0 if vc2To.dot(objRoute.right_at(fltS)) > 0.0 else -1.0]
		if float(arrSpot[0]) < FLT_VILLAGE_STATION:
			arrSpots.append(arrSpot)
	arrSpots.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	for arrSpot: Array in arrSpots:
		var fltS: float = arrSpot[1]
		if objRoute.ramp_u(fltS) < FLT_RAMP_GAP or _gap_to(fltS, objRoute.pckWalls) < FLT_WALL_RAMPS or not _in_open_land(objRoute, fltS):
			continue
		for fltTry: float in [float(arrSpot[2]), -float(arrSpot[2])]:
			if objLayout.objCountry.station_fits(objRoute, fltS, fltTry):
				objRoute.fltStation = fltS
				objRoute.fltStationSide = fltTry
				objRoute.pckRamps.append(fltS)
				objRoute.pckSqueeze.append(1.0)
				return


## True if there is dry land with no city all along a set of ramps at fltS, and the ground
## doesn't rise or fall much from there.
func _in_open_land(objRoute: Route, fltS: float) -> bool:
	var arrMid: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(fltS))
	var fltG: float = CityGen.natural_height(arrMid[0], arrMid[1])
	for intK: int in [0, 4, -4, 2, -2, 3, -3, 1, -1]:
		var fltAt: float = fltS + float(intK) * FLT_RAMP_ZONE / 4.0
		for fltSide: float in [0.0, 45.0, -45.0]:
			var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(fltAt) + objRoute.right_at(fltAt) * fltSide)
			if not objLayout.objCountry.is_open(arrW[0], arrW[1]):
				return false
			if absf(CityGen.natural_height(arrW[0], arrW[1]) - fltG) > CityCountry.FLT_RAMP_RELIEF:
				return false
	return true


## Puts a set of on/off ramps on every island the route crosses that has streets and room for
## one, whatever fltJunctionMinDistance says: there may be no other way there. Where the route
## only clips an island's edge, it is bent a little to pass over enough land.
func _place_island_ramps(objRoute: Route) -> void:
	const FLT_LOOK: float = 20.0
	# The middle of every stretch of land the route passes over, and how long it is.
	var pckLand: PackedVector2Array = PackedVector2Array()
	var pckLong: PackedFloat32Array = PackedFloat32Array()
	var intTo: int = floori((objRoute.fltLength - FLT_GATE) / FLT_LOOK)
	var intDry: int = -1
	for intK: int in range(ceili(FLT_GATE / FLT_LOOK), intTo + 2):
		var bolDry: bool = false
		if intK <= intTo:
			var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(float(intK) * FLT_LOOK))
			bolDry = not objRegion.is_water(arrW[0], arrW[1])
		if bolDry and intDry < 0:
			intDry = intK
		elif not bolDry and intDry >= 0:
			pckLand.append(objRoute.point_at(float(intDry + ((intK - intDry) >> 1)) * FLT_LOOK))
			pckLong.append(float(intK - intDry) * FLT_LOOK)
			intDry = -1
	var pckSites: PackedVector2Array = PackedVector2Array()
	var dicDone: Dictionary[Vector2i, bool] = {}
	for intI: int in range(pckLand.size()):
		var vc2iIsland: Vector2i = _island_at(objRoute, pckLand[intI])
		if vc2iIsland == VC2I_NONE or dicDone.has(vc2iIsland):
			continue
		for fltRelief: float in [FLT_ISLAND_RELIEF, INF]:
			if _fit_island(objRoute, _nearest_s(objRoute, pckLand[intI]), pckLong[intI], pckSites, fltRelief):
				dicDone[vc2iIsland] = true
				break


## Finds room for ramps on the island the route crosses near fltMid (fltLong metres of land),
## with the least bending of the route, and puts them there. pckSites: where the sites so far
## are; they keep their places when the route's length changes. False if there is no room.
func _fit_island(objRoute: Route, fltMid: float, fltLong: float, pckSites: PackedVector2Array, fltRelief: float) -> bool:
	var intSteps: int = ceili((fltLong * 0.5 + 100.0) / 20.0)
	var pckPlaced: PackedFloat32Array = _placed_crossings(objRoute)
	for intOff: int in range(0, 2 * roundi(FLT_ISLAND_BEND / 25.0) + 1):
		var fltOff: float = 25.0 * float((intOff + 1) >> 1) * (1.0 if intOff % 2 == 0 else -1.0)
		for intTry: int in range(intSteps * 2 + 1):
			var fltS: float = fltMid + 20.0 * float((intTry + 1) >> 1) * (1.0 if intTry % 2 == 0 else -1.0)
			var fltEnd: float = minf(fltS, objRoute.fltLength - fltS)
			if fltEnd < FLT_ISLAND_END or objRoute.ramp_u(fltS) < FLT_RAMP_GAP or _gap_to(fltS, pckPlaced) < FLT_RAMP_ZONE:
				continue
			# The bend starts and ends at the gate or FLT_ISLAND_REACH away, whichever is nearer.
			var fltReach: float = minf(FLT_ISLAND_REACH, fltEnd - FLT_GATE)
			if absf(fltOff) * PI * PI * 0.5 / (fltReach * fltReach) > 1.0 / FLT_MIN_RADIUS:
				continue
			if not _island_room(objRoute, fltS, fltOff, fltRelief):
				continue
			var vc2At: Vector2 = objRoute.point_at(fltS) + objRoute.right_at(fltS) * fltOff
			if fltOff != 0.0:
				var pckBent: PackedVector2Array = _bent(objRoute, fltS, fltOff, fltReach)
				if _tightest(pckBent) < minf(FLT_MIN_RADIUS, _tightest(objRoute.pckFine)):
					continue
				_set_curve(objRoute, pckBent)
			pckSites.append(vc2At)
			# As long as fits, with a little left before the gate to change lanes in.
			objRoute.pckSqueeze.append(clampf((fltEnd - FLT_GATE - 25.0 - FLT_RAMP_FOOT) / (FLT_RAMP_OUT - FLT_RAMP_FOOT), FLT_RAMP_SQUEEZE, 1.0))
			objRoute.pckRamps.clear()
			for vc2Site: Vector2 in pckSites:
				objRoute.pckRamps.append(roundf(_nearest_s(objRoute, vc2Site)))
			return true
	return false


## True if a cross street and ramps' feet at fltS, with the route moved fltOff to the right
## there, are all on dry land of a district with city, and the frontage road on at least one
## side is too, with the ground no more than fltRelief from lowest to highest.
func _island_room(objRoute: Route, fltS: float, fltOff: float, fltRelief: float) -> bool:
	var fltLow: float = INF
	var fltHigh: float = -INF
	var bolRight: bool = true
	var bolLeft: bool = true
	for intK: int in [0, 3, -3, 2, -2, 1, -1]:
		var fltAt: float = fltS + float(intK) * FLT_ISLAND_FOOT / 3.0
		for fltSide: float in [0.0, 33.0, -33.0, 45.0, -45.0]:
			var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(fltAt) + objRoute.right_at(fltAt) * (fltOff + fltSide))
			if not objRegion.is_water(arrW[0], arrW[1]) and objLayout.cell_builds(objLayout.cell_at(arrW[0], arrW[1])):
				var fltG: float = CityGen.natural_height(arrW[0], arrW[1])
				fltLow = minf(fltLow, fltG)
				fltHigh = maxf(fltHigh, fltG)
				if fltHigh - fltLow > fltRelief:
					return false
				continue
			if absf(fltSide) < 40.0 or intK == 0:
				return false
			if fltSide > 0.0:
				bolRight = false
			else:
				bolLeft = false
	return bolRight or bolLeft


## The route's curve moved fltOff to the right at fltS, less and less out to fltReach away.
static func _bent(objRoute: Route, fltS: float, fltOff: float, fltReach: float) -> PackedVector2Array:
	var pckOut: PackedVector2Array = objRoute.pckFine.duplicate()
	for intK: int in range(pckOut.size()):
		var fltAt: float = float(intK) * objRoute.fltFine
		if absf(fltAt - fltS) < fltReach:
			pckOut[intK] += objRoute.right_at(fltAt) * (fltOff * (0.5 + 0.5 * cos(PI * (fltAt - fltS) / fltReach)))
	return _even(pckOut, FLT_FINE)


## How far along the route its nearest point to vc2P is.
static func _nearest_s(objRoute: Route, vc2P: Vector2) -> float:
	var fltBest: float = INF
	var fltOut: float = 0.0
	for intK: int in range(objRoute.pckFine.size() - 1):
		var vc2On: Vector2 = CityGeom.closest_on_segment(vc2P, objRoute.pckFine[intK], objRoute.pckFine[intK + 1])
		if vc2On.distance_squared_to(vc2P) < fltBest:
			fltBest = vc2On.distance_squared_to(vc2P)
			fltOut = float(intK) * objRoute.fltFine + vc2On.distance_to(objRoute.pckFine[intK])
	return fltOut


## The island at a point (in the route's frame): its first lattice square (the same wherever on it the
## route is asked about), or VC2I_NONE if the land there is bigger than an island.
func _island_at(objRoute: Route, vc2P: Vector2) -> Vector2i:
	var arrW: Array[float] = _world(objRoute.vc2iFrame, vc2P)
	var vc2iStart: Vector2i = Vector2i(roundi(arrW[0] / FLT_ISLAND_STEP), roundi(arrW[1] / FLT_ISLAND_STEP))
	# A narrow bit of land may fall between the lattice's points: try those round it.
	if objRegion.is_water(float(vc2iStart.x) * FLT_ISLAND_STEP, float(vc2iStart.y) * FLT_ISLAND_STEP):
		var bolFound: bool = false
		for vc2iStep: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var vc2iTry: Vector2i = vc2iStart + vc2iStep
			if not objRegion.is_water(float(vc2iTry.x) * FLT_ISLAND_STEP, float(vc2iTry.y) * FLT_ISLAND_STEP):
				vc2iStart = vc2iTry
				bolFound = true
				break
		if not bolFound:
			return VC2I_NONE
	var vc2iFirst: Vector2i = vc2iStart
	var dicSeen: Dictionary[Vector2i, bool] = {vc2iStart: true}
	var arrLand: Array[Vector2i] = [vc2iStart]
	var intAt: int = 0
	while intAt < arrLand.size():
		if arrLand.size() > INT_ISLAND_MAX:
			return VC2I_NONE
		var vc2iHere: Vector2i = arrLand[intAt]
		intAt += 1
		if _less(vc2iHere, vc2iFirst):
			vc2iFirst = vc2iHere
		for vc2iStep: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var vc2iNext: Vector2i = vc2iHere + vc2iStep
			if dicSeen.has(vc2iNext):
				continue
			dicSeen[vc2iNext] = true
			if not objRegion.is_water(float(vc2iNext.x) * FLT_ISLAND_STEP, float(vc2iNext.y) * FLT_ISLAND_STEP):
				arrLand.append(vc2iNext)
	return vc2iFirst


## Where a pair of neighbouring regions' ramps are wanted: halfway between their sites; a
## region with itself: its downtown route's, at its site. World metres [x, z].
func _anchor(vc2iA: Vector2i, vc2iB: Vector2i) -> Array[float]:
	var arrA: Array[float] = region_site(vc2iA)
	var arrB: Array[float] = region_site(vc2iB)
	var arrOut: Array[float] = [(arrA[0] + arrB[0]) * 0.5, (arrA[1] + arrB[1]) * 0.5]
	return arrOut


## Which of two close anchors stays: the lower. Downtown routes' come first.
func _anchor_rank(vc2iA: Vector2i, vc2iB: Vector2i) -> int:
	if vc2iA == vc2iB:
		return -1
	var vc2iLo: Vector2i = vc2iA if _less(vc2iA, vc2iB) else vc2iB
	var vc2iHi: Vector2i = vc2iB if _less(vc2iA, vc2iB) else vc2iA
	return CitySettings.hash_ints([intSeed, 74, vc2iLo.x, vc2iLo.y, vc2iHi.x, vc2iHi.y])


## True if two neighbouring regions' border has a downtown route ending on it (it then has an
## interchange where its ramps would go).
func _border_split(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
	for arrPair: Array in [[vc2iA, vc2iB], [vc2iB, vc2iA]]:
		var intSplit: int = split_of(arrPair[0])
		if intSplit >= 0 and (hex_neighbour(arrPair[0], intSplit) == arrPair[1] or hex_neighbour(arrPair[0], intSplit + 3) == arrPair[1]):
			return true
	return false


## True if no lower-ranked anchor is within fltJunctionMinDistance.
func _anchor_kept(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
	if vc2iA != vc2iB and _border_split(vc2iA, vc2iB):
		return false
	var strKey: String = _edge_key(vc2iA, vc2iB)
	objMutex.lock()
	var bolKnown: bool = dicAnchorKept.has(strKey)
	var bolWas: bool = dicAnchorKept[strKey] if bolKnown else false
	objMutex.unlock()
	if bolKnown:
		return bolWas
	var arrMine: Array[float] = _anchor(vc2iA, vc2iB)
	var intMine: int = _anchor_rank(vc2iA, vc2iB)
	var fltSpacing: float = resSettings.fltJunctionMinDistance
	var intReach: int = ceili(fltSpacing / _loop_size()) + 2
	var bolKeep: bool = true
	for intY: int in range(vc2iA.y - intReach, vc2iA.y + intReach + 1):
		for intX: int in range(vc2iA.x - intReach, vc2iA.x + intReach + 1):
			var vc2iR: Vector2i = Vector2i(intX, intY)
			var arrOthers: Array[Vector2i] = [hex_neighbour(vc2iR, 0), hex_neighbour(vc2iR, 1), hex_neighbour(vc2iR, 2)]
			if split_of(vc2iR) >= 0:
				arrOthers.append(vc2iR)
			for vc2iO: Vector2i in arrOthers:
				if _edge_key(vc2iR, vc2iO) == strKey or _anchor_rank(vc2iR, vc2iO) >= intMine:
					continue
				var arrTheirs: Array[float] = _anchor(vc2iR, vc2iO)
				if objRegion.highways_keep_out(arrTheirs[0], arrTheirs[1]):
					continue
				if Vector2(arrTheirs[0] - arrMine[0], arrTheirs[1] - arrMine[1]).length() < fltSpacing \
						and (vc2iR == vc2iO or not _border_split(vc2iR, vc2iO)):
					bolKeep = false
	objMutex.lock()
	dicAnchorKept[strKey] = bolKeep
	objMutex.unlock()
	return bolKeep


# ---------------------------------------------------------------- walls

## True if a wall may stand at a world point: dry, and not on a small island.
func _wall_ground(fltX: float, fltZ: float) -> bool:
	if objRegion.is_water(fltX, fltZ):
		return false
	var objHere: Route = Route.new()
	objHere.vc2iFrame = objLayout.cell_at(fltX, fltZ)
	return wet_at(fltX, fltZ) < 0.12 or _island_at(objHere, Vector2(fltX - float(objHere.vc2iFrame.x) * fltCell, fltZ - float(objHere.vc2iFrame.y) * fltCell)) == VC2I_NONE


## The evened-out ground at a world point that a wall's height is measured from.
func wall_base(fltX: float, fltZ: float) -> float:
	return _lattice(fltX, fltZ, FLT_WALL_GROUND, func(intX: int, intZ: int) -> float:
		return maxf(CityGen.natural_height(float(intX) * FLT_WALL_GROUND, float(intZ) * FLT_WALL_GROUND), 0.0))


## How high a wall stands over wall_base there: slow noise between the two heights set, so walls
## that meet are the same height where they do.
func wall_height(fltX: float, fltZ: float) -> float:
	var fltLow: float = minf(resSettings.fltWallHeightLow, resSettings.fltWallHeightHigh)
	var fltHigh: float = maxf(resSettings.fltWallHeightLow, resSettings.fltWallHeightHigh)
	return lerpf(fltLow, fltHigh, _lattice(fltX, fltZ, FLT_WALL_SCALE, func(intX: int, intZ: int) -> float:
		return CitySettings.rand01([intSeed, 78, intX, intZ])))


## Values on a square lattice blended smoothly between its points.
static func _lattice(fltX: float, fltZ: float, fltStep: float, fnValue: Callable) -> float:
	var intIx: int = floori(fltX / fltStep)
	var intIz: int = floori(fltZ / fltStep)
	var fltTx: float = smoothstep(0.0, 1.0, fltX / fltStep - float(intIx))
	var fltTz: float = smoothstep(0.0, 1.0, fltZ / fltStep - float(intIz))
	return lerpf(lerpf(fnValue.call(intIx, intIz), fnValue.call(intIx + 1, intIz), fltTx),
		lerpf(fnValue.call(intIx, intIz + 1), fnValue.call(intIx + 1, intIz + 1), fltTx), fltTz)


## Everything about a wall along its curve: where it stands, its height, gates and drains.
func _wall_profile(objRoute: Route, dicWalk: Dictionary) -> void:
	var fltFrom: float = objRoute.fltInset0
	var fltTo: float = objRoute.fltLength - objRoute.fltInset1
	var intN: int = maxi(4, roundi((fltTo - fltFrom) / FLT_STEP))
	var fltStep: float = (fltTo - fltFrom) / float(intN)
	for intK: int in range(intN + 1):
		var fltS: float = fltFrom + fltStep * float(intK)
		var vc2C: Vector2 = objRoute.point_at(fltS)
		objRoute.pckS.append(fltS)
		objRoute.pckC.append(vc2C)
		objRoute.pckT.append(objRoute.tangent_at(fltS))
		var arrW: Array[float] = _world(objRoute.vc2iFrame, vc2C)
		var bolWet: bool = objRegion.is_water(arrW[0], arrW[1])
		var fltBase: float = wall_base(arrW[0], arrW[1])
		objRoute.pckWet.append(1 if bolWet else 0)
		objRoute.pckStands.append(0 if bolWet else 1)
		objRoute.pckGround.append(fltBase)
		objRoute.pckTopR.append(fltBase + wall_height(arrW[0], arrW[1]))
	objRoute.pckTopL = objRoute.pckTopR.duplicate()
	_wall_shores(objRoute)
	_meet_highways(objRoute)
	for bolStart: bool in [true, false]:
		var bolTie: bool = objRoute.stands(0 if bolStart else intN)
		for fltD: float in [0.0, FLT_WALL_GATE * 0.35, FLT_WALL_GATE * 0.7]:
			var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(fltD if bolStart else objRoute.fltLength - fltD))
			bolTie = bolTie and not objRegion.is_water(arrW[0], arrW[1]) and (fltD > 0.0 or _corner_ground(arrW[0], arrW[1]))
		if bolStart:
			objRoute.bolTie0 = bolTie
		else:
			objRoute.bolTie1 = bolTie
	_place_gates(objRoute, dicWalk)


## Leaves out the dry stretches that are too short or on a small island, and runs the others
## on a little so the tower at their end stands at the water's edge (or reaches the sea wall).
func _wall_shores(objRoute: Route) -> void:
	var intN: int = objRoute.pckS.size()
	var fltStep: float = objRoute.pckS[1] - objRoute.pckS[0]
	var intOn: int = ceili(CitySeaWall.FLT_REACH / fltStep) if resSettings.bolSeaWall else 1
	var intK: int = 0
	while intK < intN:
		if objRoute.pckWet[intK] == 1:
			intK += 1
			continue
		var intFrom: int = intK
		while intK < intN and objRoute.pckWet[intK] == 0:
			intK += 1
		if intFrom == 0 and intK == intN:
			return
		var arrMid: Array[float] = _world(objRoute.vc2iFrame, objRoute.pckC[(intFrom + intK) >> 1])
		var bolKeep: bool = float(intK - intFrom) * fltStep >= FLT_WALL_LEAST and _wall_ground(arrMid[0], arrMid[1])
		if not bolKeep:
			for intI: int in range(intFrom, intK):
				objRoute.pckStands[intI] = 0
			continue
		for intI: int in range(maxi(intFrom - intOn, 0), mini(intK + intOn, intN)):
			objRoute.pckStands[intI] = 1
	# Across a narrow bit of water it just carries on.
	var intOpen: int = -1
	for intI: int in range(intN):
		if not objRoute.stands(intI):
			continue
		if intOpen >= 0 and intI - intOpen <= INT_WALL_SPAN:
			for intJ: int in range(intOpen + 1, intI):
				objRoute.pckStands[intJ] = 1
		intOpen = intI
	_wall_bridges(objRoute)


## Leaves a gap, with a tower either side, where a street bridge's deck passes the wall at the shore.
func _wall_bridges(objRoute: Route) -> void:
	var intN: int = objRoute.pckS.size()
	var dicBridges: Dictionary[Vector2i, Array] = {}
	for intK: int in range(intN):
		if not objRoute.stands(intK):
			continue
		var bolShore: bool = false
		for intI: int in range(maxi(intK - 5, 0), mini(intK + 6, intN)):
			bolShore = bolShore or objRoute.pckWet[intI] == 1
		if not bolShore:
			continue
		var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.pckC[intK])
		var vc2iCell: Vector2i = objLayout.cell_at(arrW[0], arrW[1])
		if not dicBridges.has(vc2iCell):
			var objCell: CityCellData = CityCellData.new()
			objCell.vc2iCell = vc2iCell
			objCell.fltOriginX = float(vc2iCell.x) * fltCell
			objCell.fltOriginZ = float(vc2iCell.y) * fltCell
			objCell.pckPolygon = _vor(vc2iCell)[0]
			objCell.arrNeighbours = _vor(vc2iCell)[1]
			objCell.bolBuilt = objLayout.cell_builds(vc2iCell)
			dicBridges[vc2iCell] = objLayout.bridges_near(objCell, 60.0, true)
		var vc2At: Vector2 = objRoute.pckC[intK] - _shift(vc2iCell, objRoute.vc2iFrame)
		for objRoad: CityCellData.Road in dicBridges[vc2iCell]:
			if CityGeom.closest_on_segment(vc2At, objRoad.vc2A, objRoad.vc2B).distance_to(vc2At) < CityWallMesh.FLT_END_RADIUS + objRoad.fltWidth * 0.5 + 3.0:
				objRoute.pckStands[intK] = 0
				break


## True if a gate or drain fits at fltS: the wall stands there, with city on dry land either side.
func _gate_room(objRoute: Route, fltS: float) -> bool:
	if fltS < FLT_GATE_END or fltS > objRoute.fltLength - FLT_GATE_END or objRoute.in_pass(fltS, FLT_PASS_GATES):
		return false
	var intK: int = clampi(floori((fltS - objRoute.pckS[0]) / (objRoute.pckS[1] - objRoute.pckS[0])), 2, objRoute.pckS.size() - 4)
	for intI: int in range(intK - 2, intK + 4):
		if not objRoute.stands(intI):
			return false
	return _on_city(objRoute, fltS)


## The gates: one at the end of each downtown route, then wherever a district border's road
## meets the wall, as long as they keep about fltGateSpacing apart. And the drains between.
func _place_gates(objRoute: Route, dicWalk: Dictionary) -> void:
	var fltSpacing: float = resSettings.fltGateSpacing
	var pckTry: PackedFloat32Array = PackedFloat32Array()
	var arrEdges: Array = dicWalk["edges"]
	var pckPts: PackedVector2Array = dicWalk["pts"]
	for intI: int in range(arrEdges.size() - 1):
		var vc2iP: Vector2i = arrEdges[intI][0]
		var vc2iQ: Vector2i = arrEdges[intI][1]
		var vc2iS: Vector2i = arrEdges[intI][3]
		if edge_level(vc2iP, vc2iS) == Level.DOWNTOWN or edge_level(vc2iQ, vc2iS) == Level.DOWNTOWN:
			objRoute.pckTermini.append(roundf(clampf(_nearest_s(objRoute, pckPts[intI]), FLT_GATE_END, objRoute.fltLength - FLT_GATE_END)))
			continue
		# The border that leaves the wall here: where its road comes to the wall's side road.
		var bolOnQ: bool = edge_level(vc2iQ, vc2iS) == Level.MAIN
		var vc2iOff: Vector2i = vc2iP if bolOnQ else vc2iQ
		var arrFar: Array = _far_corner(vc2iOff, vc2iS, vc2iQ if bolOnQ else vc2iP)
		if arrFar.is_empty():
			continue
		var vc2Far: Vector2 = (arrFar[1] as Vector2) + _shift(vc2iOff, objRoute.vc2iFrame)
		var vc2D: Vector2 = (vc2Far - pckPts[intI]).normalized()
		var fltLen: float = vc2Far.distance_to(pckPts[intI])
		var fltAlong: float = fltLen
		while fltAlong > -200.0:
			var vc2At: Vector2 = pckPts[intI] + vc2D * fltAlong
			var fltS: float = _nearest_s(objRoute, vc2At)
			if objRoute.point_at(fltS).distance_to(vc2At) <= objRoute.frontage_at(fltS):
				if fltAlong < fltLen:
					pckTry.append(roundf(fltS))
				break
			fltAlong -= 4.0
	if fltSpacing > 0.0:
		fltSpacing = maxf(fltSpacing, 150.0)
		for fltS: float in objRoute.pckTermini:
			if _gate_room(objRoute, fltS):
				objRoute.pckCross.append(fltS)
		if own_walls():
			# Where a placed road (CityRoadOverride) comes to the wall: there may be no other way on.
			for fltAt: float in _placed_crossings(objRoute):
				if _gap_to(roundf(fltAt), objRoute.pckCross) >= 150.0 and _gate_room(objRoute, roundf(fltAt)):
					objRoute.pckCross.append(roundf(fltAt))
		pckTry.sort()
		for fltS: float in pckTry:
			if _gap_to(fltS, objRoute.pckCross) >= fltSpacing * 0.75 and _gate_room(objRoute, fltS):
				objRoute.pckCross.append(fltS)
		objRoute.pckCross.sort()
	var fltAt: float = FLT_GATE_END + FLT_DRAIN_SPACING * 0.5
	while fltAt < objRoute.fltLength - FLT_GATE_END:
		if _gap_to(fltAt, objRoute.pckCross) > 90.0 and _gate_room(objRoute, fltAt):
			objRoute.pckDrains.append(fltAt)
		fltAt += FLT_DRAIN_SPACING
	if fltSpacing > 0.0 and resSettings.bolCountryRoads:
		_place_open_gates(objRoute)


## Gates where a wall runs through open land, for the roads between the villages on either side: about
## FLT_OPEN_GATES apart, on level ground, where there is a village within reach.
func _place_open_gates(objRoute: Route) -> void:
	var arrMid: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(objRoute.fltLength * 0.5))
	var arrVillages: Array[Vector3] = objLayout.objCountry.villages_near(arrMid[0], arrMid[1], objRoute.fltLength * 0.5 + FLT_VILLAGE_STATION)
	if arrVillages.is_empty():
		return
	var intCount: int = maxi(floori(objRoute.fltLength / FLT_OPEN_GATES), 1)
	for intI: int in range(intCount):
		var fltMiddle: float = objRoute.fltLength * (float(intI) + 0.5) / float(intCount)
		for intTry: int in range(17):
			@warning_ignore("integer_division")
			var fltS: float = roundf(fltMiddle + float((intTry + 1) / 2) * 60.0 * (1.0 if intTry % 2 == 0 else -1.0))
			if _open_gate_fits(objRoute, fltS, arrVillages):
				objRoute.pckOpenGates.append(fltS)
				break
	objRoute.pckCross.append_array(objRoute.pckOpenGates)
	objRoute.pckCross.sort()


func _open_gate_fits(objRoute: Route, fltS: float, arrVillages: Array[Vector3]) -> bool:
	if fltS < FLT_GATE_END + 60.0 or fltS > objRoute.fltLength - FLT_GATE_END - 60.0 or _gap_to(fltS, objRoute.pckCross) < FLT_OPEN_GATES * 0.4 \
			or objRoute.in_pass(fltS, FLT_PASS_GATES):
		return false
	var fltStep: float = objRoute.pckS[1] - objRoute.pckS[0]
	for intK: int in range(floori((fltS - 90.0 - objRoute.pckS[0]) / fltStep), ceili((fltS + 90.0 - objRoute.pckS[0]) / fltStep) + 1):
		if intK < 0 or intK >= objRoute.pckS.size() or not objRoute.stands(intK):
			return false
	var vc2C: Vector2 = objRoute.point_at(fltS)
	var vc2N: Vector2 = objRoute.right_at(fltS)
	var arrC: Array[float] = _world(objRoute.vc2iFrame, vc2C)
	var fltG: float = CityGen.natural_height(arrC[0], arrC[1])
	for fltOut: float in [0.0, 30.0, -30.0, 70.0, -70.0, 130.0, -130.0]:
		for fltAlong: float in [0.0, 45.0, -45.0]:
			var vc2P: Vector2 = vc2N * fltOut + vc2N.orthogonal() * fltAlong
			if not objLayout.objCountry.is_open(arrC[0] + vc2P.x, arrC[1] + vc2P.y) \
					or absf(CityGen.natural_height(arrC[0] + vc2P.x, arrC[1] + vc2P.y) - fltG) > 1.5 + absf(fltOut) * 0.06:
				return false
	for vc3V: Vector3 in arrVillages:
		if Vector2(vc3V.x - arrC[0], vc3V.y - arrC[1]).length() < FLT_VILLAGE_STATION:
			return true
	return false


static func _gap_to(fltS: float, pckList: PackedFloat32Array) -> float:
	var fltBest: float = INF
	for fltOther: float in pckList:
		fltBest = minf(fltBest, absf(fltS - fltOther))
	return fltBest


# ---------------------------------------------------------------- where highways and walls cross

## A highway's pckWalls: where the walls' curves cross it, on ground they may stand on.
func _find_walls(objRoute: Route) -> void:
	var objWalls: CityHighways = objLayout.objWalls
	if bolForWalls or not objWalls.enabled():
		return
	var arrSpots: Array[Vector2] = []
	for objWall: Route in objWalls._curves_along(objRoute):
		for vc3Spot: Vector3 in _crossings(objRoute, objWall):
			var bolGround: bool = false
			for fltOff: float in [0.0, 80.0, -80.0]:
				var arrW: Array[float] = _world(objWall.vc2iFrame, objWall.point_at(vc3Spot.y + fltOff))
				bolGround = bolGround or objWalls._wall_ground(arrW[0], arrW[1])
			if bolGround:
				# The side roads' far kerbs, seen along the highway from its middle to its edges.
				var fltSine: float = maxf(vc3Spot.z, 0.4)
				var fltReach: float = (objWall.fltHalf + objWall.fltFront + FLT_FRONTAGE_WIDTH * 0.5 + 2.0) / fltSine
				arrSpots.append(Vector2(vc3Spot.x, fltReach + objRoute.fltHalf * sqrt(1.0 - fltSine * fltSine) / fltSine))
	arrSpots.sort()
	for vc2Spot: Vector2 in arrSpots:
		objRoute.pckWalls.append(vc2Spot.x)
		objRoute.pckWallReach.append(vc2Spot.y)


## Bends a wall where it would cross a highway at a sharp angle, or several times over, so that it crosses once and squarely.
func _square_up(objRoute: Route) -> void:
	var objHighways: CityHighways = objLayout.objHighways
	if not own_walls() or not objHighways.enabled():
		return
	for objHighway: Route in objHighways._curves_along(objRoute):
		var arrCross: Array[Vector3] = _crossings(objRoute, objHighway)
		if arrCross.is_empty() or arrCross.size() % 2 == 0:
			continue
		arrCross.sort()
		if arrCross.size() == 1 and arrCross[0].z >= FLT_SQUARE_SINE:
			continue
		var vc2Shift: Vector2 = _shift(objHighway.vc2iFrame, objRoute.vc2iFrame)
		var fltFirst: float = arrCross[0].x
		var fltLast: float = arrCross[arrCross.size() - 1].x
		var fltAt: float = 0.0
		for vc3Spot: Vector3 in arrCross:
			fltAt += vc3Spot.y / float(arrCross.size())
		var bolDone: bool = false
		# Squarely if it can be done, or else a little less so.
		for vc2Try: Vector2 in [Vector2(1.0, 0.0), Vector2(1.5, 0.0), Vector2(1.0, 0.35), Vector2(1.5, 0.35), Vector2(2.0, 0.0), Vector2(1.0, 0.7), Vector2(1.5, 0.7), Vector2(2.0, 0.7)]:
			var fltFrom: float = fltFirst - FLT_SQUARE_REACH * vc2Try.x
			var fltTo: float = fltLast + FLT_SQUARE_REACH * vc2Try.x
			if bolDone:
				break
			if fltFrom < FLT_WALL_STRAIGHT or fltTo > objRoute.fltLength - FLT_WALL_STRAIGHT:
				continue
			var vc2Mid: Vector2 = objHighway.point_at(fltAt) + vc2Shift
			var vc2Way: Vector2 = objHighway.right_at(fltAt)
			var vc2Whole: Vector2 = objRoute.point_at(fltTo) - objRoute.point_at(fltFrom)
			if vc2Way.dot(vc2Whole) < 0.0:
				vc2Way = -vc2Way
			vc2Way = vc2Way.rotated(clampf(vc2Way.angle_to(vc2Whole), -vc2Try.y, vc2Try.y))
			var pckNew: PackedVector2Array = PackedVector2Array()
			var intFrom: int = floori(fltFrom / objRoute.fltFine)
			var intTo: int = ceili(fltTo / objRoute.fltFine)
			pckNew.append_array(objRoute.pckFine.slice(0, intFrom))
			pckNew.append_array(_swing(objRoute.pckFine[intFrom], objRoute.tangent_at(float(intFrom) * objRoute.fltFine), vc2Mid - vc2Way * FLT_SQUARE_STRAIGHT, vc2Way))
			pckNew.append_array(_swing(vc2Mid + vc2Way * FLT_SQUARE_STRAIGHT, vc2Way, objRoute.pckFine[intTo], objRoute.tangent_at(float(intTo) * objRoute.fltFine)))
			pckNew.append_array(objRoute.pckFine.slice(intTo + 1))
			var objTry: Route = Route.new()
			objTry.vc2iFrame = objRoute.vc2iFrame
			_set_curve(objTry, _even(pckNew, FLT_FINE))
			if _tightest(objTry.pckFine) >= minf(FLT_WALL_RADIUS * 0.8, _tightest(objRoute.pckFine)) and _crossings(objTry, objHighway).size() == 1:
				_set_curve(objRoute, objTry.pckFine)
				bolDone = true


## An easy curve from one point and heading to another.
static func _swing(vc2A: Vector2, vc2Ta: Vector2, vc2B: Vector2, vc2Tb: Vector2) -> PackedVector2Array:
	var fltHandle: float = vc2A.distance_to(vc2B) * 0.4
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(25):
		pckOut.append(vc2A.bezier_interpolate(vc2A + vc2Ta * fltHandle, vc2B - vc2Tb * fltHandle, vc2B, float(intI) / 24.0))
	return pckOut


## The curves of all routes that may come near one of the others.
func _curves_along(objRoute: Route) -> Array[Route]:
	var arrOut: Array[Route] = []
	for vc2iCell: Vector2i in _cells_along(objRoute, 2 if bolForWalls or not _near_mountains(objRoute.arrStart[0]) else 2 + ceili(FLT_CONTOUR_REACH / fltCell)):
		for vc2iN: Vector2i in _vor(vc2iCell)[1]:
			if vc2iN == VC2I_NONE:
				continue
			var objWall: Route = _curve_of(vc2iCell, vc2iN)
			if objWall != null and not arrOut.has(objWall):
				arrOut.append(objWall)
	return arrOut


## The districts a route's curve runs through, and intRings more round each.
func _cells_along(objRoute: Route, intRings: int) -> Array[Vector2i]:
	var dicCells: Dictionary[Vector2i, bool] = {}
	for intK: int in range(0, objRoute.pckFine.size(), 8):
		var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.pckFine[intK])
		var vc2iHere: Vector2i = Vector2i(floori(arrW[0] / fltCell), floori(arrW[1] / fltCell))
		if dicCells.has(vc2iHere) and dicCells[vc2iHere]:
			continue
		for intDz: int in range(-intRings, intRings + 1):
			for intDx: int in range(-intRings, intRings + 1):
				var vc2iAt: Vector2i = vc2iHere + Vector2i(intDx, intDz)
				if not dicCells.has(vc2iAt):
					dicCells[vc2iAt] = false
		dicCells[vc2iHere] = true
	return dicCells.keys()


## Where two routes' curves cross: metres along objA, metres along objB, and the sine of the angle between them.
func _crossings(objA: Route, objB: Route) -> Array[Vector3]:
	const INT_JUMP: int = 12
	var arrOut: Array[Vector3] = []
	var vc2Shift: Vector2 = _shift(objB.vc2iFrame, objA.vc2iFrame)
	if not objA.rctBox.grow(1.0).intersects(Rect2(objB.rctBox.position + vc2Shift, objB.rctBox.size).grow(1.0)):
		return arrOut
	var intLastA: int = objA.pckFine.size() - 1
	var intLastB: int = objB.pckFine.size() - 1
	# In long steps first: only two that come near each other are looked at closely.
	var fltNear: float = float(INT_JUMP) * (objA.fltFine + objB.fltFine) * 0.5 + 1.0
	for intI: int in range(0, intLastA, INT_JUMP):
		var intIe: int = mini(intI + INT_JUMP, intLastA)
		var vc2Ma: Vector2 = objA.pckFine[(intI + intIe) >> 1]
		for intJ: int in range(0, intLastB, INT_JUMP):
			var intJe: int = mini(intJ + INT_JUMP, intLastB)
			if vc2Ma.distance_to(objB.pckFine[(intJ + intJe) >> 1] + vc2Shift) > fltNear + objA.fltFine + objB.fltFine:
				continue
			for intA: int in range(intI, intIe):
				var vc2A0: Vector2 = objA.pckFine[intA]
				var vc2A1: Vector2 = objA.pckFine[intA + 1]
				for intB: int in range(intJ, intJe):
					var varHit: Variant = CityGeom.segment_cross(vc2A0, vc2A1, objB.pckFine[intB] + vc2Shift, objB.pckFine[intB + 1] + vc2Shift)
					if varHit == null:
						continue
					var vc2Hit: Vector2 = varHit
					var fltSa: float = (float(intA) + vc2Hit.distance_to(vc2A0) / objA.fltFine) * objA.fltFine
					var fltSb: float = (float(intB) + vc2Hit.distance_to(objB.pckFine[intB] + vc2Shift) / objB.fltFine) * objB.fltFine
					arrOut.append(Vector3(fltSa, fltSb, absf(objA.tangent_at(fltSa).cross(objB.tangent_at(fltSb)))))
	return arrOut


## True if a corner tower of three walls may stand at a world point: on a wall's ground, and clear of the highways.
func _corner_ground(fltX: float, fltZ: float) -> bool:
	if not _wall_ground(fltX, fltZ):
		return false
	var objHighways: CityHighways = objLayout.objHighways
	if not own_walls() or not objHighways.enabled():
		return true
	for objHighway: Route in objHighways.routes_in(fltX - 700.0, fltZ - 700.0, fltX + 700.0, fltZ + 700.0):
		var vc2At: Vector2 = Vector2(fltX - float(objHighway.vc2iFrame.x) * fltCell, fltZ - float(objHighway.vc2iFrame.y) * fltCell)
		if not objHighway.rctBox.grow(FLT_WALL_OFF_CORNER + 150.0).has_point(vc2At):
			continue
		if minf(vc2At.distance_to(objHighway.pckFine[0]), vc2At.distance_to(objHighway.pckFine[objHighway.pckFine.size() - 1])) < FLT_WALL_OFF_CORNER + FLT_WALL_GATE:
			return false
		if objHighway.point_at(_nearest_s(objHighway, vc2At)).distance_to(vc2At) < FLT_WALL_CORNER_AWAY:
			return false
	return true


## Opens a wall for the highways it meets: an extra-wide gate where one can cross well (arrPasses), and elsewhere a gap,
## with the wall kept FLT_WALL_AWAY from the highway.
func _meet_highways(objRoute: Route) -> void:
	var objHighways: CityHighways = objLayout.objHighways
	if not own_walls() or not objHighways.enabled():
		return
	var intN: int = objRoute.pckS.size()
	var fltStep: float = objRoute.pckS[1] - objRoute.pckS[0]
	var pckGone: PackedByteArray = PackedByteArray()
	pckGone.resize(intN)
	var arrGood: Array[Pass] = []
	for objHighway: Route in objHighways._plans_along(objRoute):
		var vc2Shift: Vector2 = _shift(objHighway.vc2iFrame, objRoute.vc2iFrame)
		if not objRoute.rctBox.grow(FLT_WALL_OFF_CORNER).intersects(Rect2(objHighway.rctBox.position + vc2Shift, objHighway.rctBox.size)):
			continue
		for vc2Corner: Vector2 in [objHighway.pckFine[0], objHighway.pckFine[objHighway.pckFine.size() - 1]]:
			for intK: int in range(intN):
				if objRoute.pckC[intK].distance_to(vc2Corner + vc2Shift) < FLT_WALL_OFF_CORNER:
					pckGone[intK] = 1
		# Each run of the wall that is close to the highway either crosses it once, well, or goes.
		var arrCross: Array[Vector3] = _crossings(objRoute, objHighway)
		var intFrom: int = -1
		for intK: int in range(intN + 1):
			if intK < intN and _gap_from(objHighway, objRoute.pckC[intK] - vc2Shift) < FLT_WALL_AWAY:
				if intFrom < 0:
					intFrom = intK
				continue
			if intFrom < 0:
				continue
			var fltFrom: float = objRoute.pckS[intFrom] - fltStep
			var fltTo: float = objRoute.pckS[intK - 1] + fltStep
			var arrIn: Array[Vector3] = arrCross.filter(func(vc3Spot: Vector3) -> bool: return vc3Spot.x >= fltFrom and vc3Spot.x <= fltTo)
			var objPass: Pass = _pass_at(objRoute, objHighway, arrIn[0]) if arrIn.size() == 1 else null
			if objPass != null:
				arrGood.append(objPass)
			else:
				for intI: int in range(intFrom, intK):
					pckGone[intI] = 1
			intFrom = -1
	# One that something else spoils goes too: another highway beside it, or no wall to go through.
	for intI: int in range(arrGood.size()):
		var objPass: Pass = arrGood[intI]
		var bolGood: bool = true
		for intK: int in range(intN):
			if objRoute.pckS[intK] > objPass.fltFrom - FLT_PASS_STANDS - fltStep and objRoute.pckS[intK] < objPass.fltTo + FLT_PASS_STANDS + fltStep:
				bolGood = bolGood and objRoute.stands(intK) and pckGone[intK] == 0
		for objOther: Pass in arrGood:
			if objOther != objPass and objOther.fltFrom < objPass.fltTo + FLT_PASS_GATES * 2.0 and objOther.fltTo > objPass.fltFrom - FLT_PASS_GATES * 2.0:
				bolGood = false
		if bolGood:
			objRoute.arrPasses.append(objPass)
			continue
		var fltMid: float = (objPass.fltFrom + objPass.fltTo) * 0.5
		for intK: int in range(intN):
			if absf(objRoute.pckS[intK] - fltMid) < FLT_WALL_AWAY * 2.0 and _gap_from(objPass.objHighway, objRoute.pckC[intK] - _shift(objPass.objHighway.vc2iFrame, objRoute.vc2iFrame)) < FLT_WALL_AWAY:
				pckGone[intK] = 1
	if not pckGone.has(1):
		return
	var pckWas: PackedByteArray = objRoute.pckStands.duplicate()
	for intK: int in range(intN):
		if pckGone[intK] == 1:
			objRoute.pckStands[intK] = 0
	# What is left of it between two gaps may be too short to build.
	var intAt: int = 0
	while intAt < intN:
		var intFirst: int = intAt
		while intAt < intN and objRoute.stands(intAt):
			intAt += 1
		if intAt > intFirst and (intFirst > 0 or intAt < intN) and float(intAt - 1 - intFirst) * fltStep < FLT_WALL_LEAST:
			for intI: int in range(intFirst, intAt):
				objRoute.pckStands[intI] = 0
		elif intAt > intFirst:
			if intFirst > 0 and pckWas[intFirst - 1] == 1:
				objRoute.pckRound.append(intFirst)
			if intAt < intN and pckWas[intAt] == 1:
				objRoute.pckRound.append(intAt - 1)
		intAt = maxi(intAt, intFirst + 1)


## The plans of all highways that may come near a route.
func _plans_along(objRoute: Route) -> Array[Route]:
	var arrOut: Array[Route] = []
	# A highway may leave the borders it follows (near).
	var intRings: int = 3
	if _near_mountains(objRoute.arrStart[0]) or _near_mountains(objRoute.arrEnd[0]):
		intRings += ceili(FLT_CONTOUR_REACH / fltCell)
	for vc2iCell: Vector2i in _cells_along(objRoute, intRings):
		for objOther: Route in routes_by(vc2iCell):
			if not arrOut.has(objOther):
				arrOut.append(objOther)
	return arrOut


## How far a point in a route's own frame is from its middle, metres (INF if well clear of it).
static func _gap_from(objRoute: Route, vc2P: Vector2) -> float:
	if not objRoute.rctBox.grow(FLT_WALL_AWAY * 2.0).has_point(vc2P):
		return INF
	return objRoute.point_at(_nearest_s(objRoute, vc2P)).distance_to(vc2P)


## The extra-wide gate for a highway that crosses a wall at vc3Spot (_crossings), or null if it can't pass well there.
func _pass_at(objRoute: Route, objHighway: Route, vc3Spot: Vector3) -> Pass:
	if vc3Spot.z < FLT_PASS_SINE or vc3Spot.x < FLT_PASS_END or vc3Spot.x > objRoute.fltLength - FLT_PASS_END \
			or vc3Spot.y < FLT_PASS_HIGHWAY_END or vc3Spot.y > objHighway.fltLength - FLT_PASS_HIGHWAY_END or objHighway.ramp_u(vc3Spot.y) < FLT_WALL_RAMPS - 20.0:
		return null
	var vc2Shift: Vector2 = _shift(objHighway.vc2iFrame, objRoute.vc2iFrame)
	# The highway's middle as a few straight lines: enough to measure from.
	var pckNear: PackedVector2Array = PackedVector2Array()
	for intI: int in range(-10, 11):
		pckNear.append(objHighway.point_at(vc3Spot.y + float(intI) * 20.0) + vc2Shift)
	var objOut: Pass = Pass.new()
	objOut.objHighway = objHighway
	objOut.fltAt = vc3Spot.y
	for fltWay: float in [-1.0, 1.0]:
		var fltS: float = vc3Spot.x
		var fltGap: float = 0.0
		while fltGap < FLT_PASS_SIDE:
			fltS += fltWay
			if absf(fltS - vc3Spot.x) > FLT_PASS_WIDE:
				return null
			fltGap = INF
			for fltSide: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				var vc2P: Vector2 = objRoute.point_at(fltS) + objRoute.right_at(fltS) * (fltSide * FLT_PASS_FOOT)
				for intI: int in range(pckNear.size() - 1):
					fltGap = minf(fltGap, CityGeom.closest_on_segment(vc2P, pckNear[intI], pckNear[intI + 1]).distance_to(vc2P))
		if fltWay < 0.0:
			objOut.fltFrom = fltS
		else:
			objOut.fltTo = fltS
	if objOut.fltTo - objOut.fltFrom > FLT_PASS_WIDE:
		return null
	# High enough over the deck, which must be clear of the side roads, and well under the wall's top.
	var objHighways: CityHighways = objLayout.objHighways
	objHighways._profile(objHighway)
	var fltClear: float = resSettings.fltHighwayClearance + FLT_DECK_THICKNESS + 0.2
	var intAt: int = objHighway.pckWalls.bsearch(vc3Spot.y - 1.0)
	var fltReach: float = objHighway.pckWallReach[intAt] if intAt < objHighway.pckWalls.size() else 60.0
	objOut.fltTop = -INF
	for intK: int in range(objHighway.pckS.size()):
		if absf(objHighway.pckS[intK] - vc3Spot.y) > fltReach + FLT_STEP:
			continue
		if absf(objHighway.pckS[intK] - vc3Spot.y) <= fltReach and minf(objHighway.pckTopR[intK], objHighway.pckTopL[intK]) - objHighway.pckGround[intK] < fltClear:
			return null
		objOut.fltTop = maxf(objOut.fltTop, maxf(objHighway.pckTopR[intK], objHighway.pckTopL[intK]) + FLT_PASS_ROOM)
	for intK: int in range(objRoute.pckS.size()):
		if objRoute.pckS[intK] > objOut.fltFrom - FLT_PASS_STANDS and objRoute.pckS[intK] < objOut.fltTo + FLT_PASS_STANDS and objRoute.pckTopR[intK] - objOut.fltTop < FLT_PASS_ABOVE:
			return null
	return objOut


# ---------------------------------------------------------------- where a highway ends at a wall

## The wall a downtown route ends at and where on it: [Route, distance along it, shift to the
## downtown route's frame], or [] if there is none.
func _wall_at(objRoute: Route, bolStart: bool) -> Array:
	var arrIds: Array[Vector2i] = objRoute.arrStart if bolStart else objRoute.arrEnd
	var vc2Corner: Vector2 = objRoute.pckFine[0 if bolStart else objRoute.pckFine.size() - 1]
	for arrPick: Array in [[0, 1], [1, 2], [0, 2]]:
		if edge_level(arrIds[int(arrPick[0])], arrIds[int(arrPick[1])]) != Level.MAIN:
			continue
		var objWall: Route = route_of(arrIds[int(arrPick[0])], arrIds[int(arrPick[1])])
		if objWall == null:
			continue
		var vc2Shift: Vector2 = _shift(objWall.vc2iFrame, objRoute.vc2iFrame)
		var fltBest: float = -1.0
		for fltS: float in objWall.pckTermini:
			if fltBest < 0.0 or (objWall.point_at(fltS) + vc2Shift).distance_to(vc2Corner) < (objWall.point_at(fltBest) + vc2Shift).distance_to(vc2Corner):
				fltBest = fltS
		if fltBest >= 0.0:
			return [objWall, fltBest, vc2Shift]
	return []


## Bends one end of a downtown route so it meets its gate in the wall squarely.
func _aim(objRoute: Route, bolStart: bool) -> bool:
	var arrWall: Array = _wall_at(objRoute, bolStart)
	if arrWall.is_empty():
		return false
	var objWall: Route = arrWall[0]
	var vc2Gate: Vector2 = objWall.point_at(arrWall[1]) + (arrWall[2] as Vector2)
	var pckLine: PackedVector2Array = objRoute.pckFine.duplicate()
	if not bolStart:
		pckLine.reverse()
	var intBend: int = roundi(minf(FLT_TERM_BEND, objRoute.fltLength * 0.3) / objRoute.fltFine)
	var vc2From: Vector2 = pckLine[intBend]
	var vc2N: Vector2 = objWall.right_at(arrWall[1])
	if vc2N.dot(vc2From - vc2Gate) < 0.0:
		vc2N = -vc2N
	var fltStraight: float = FLT_TERM_CROSS + FLT_TERM_DECK + FLT_TERM_BLEND
	var vc2Near: Vector2 = vc2Gate + vc2N * fltStraight
	var vc2T: Vector2 = (pckLine[intBend - 1] - pckLine[intBend + 1]).normalized()
	var fltHandle: float = vc2From.distance_to(vc2Near) * 0.4
	var pckOut: PackedVector2Array = PackedVector2Array([vc2Gate])
	for intK: int in range(1, 11):
		pckOut.append(vc2Gate + vc2N * (fltStraight * float(intK) / 10.0))
	for intK: int in range(1, 31):
		pckOut.append(vc2Near.bezier_interpolate(vc2Near + vc2N * fltHandle, vc2From + vc2T * fltHandle, vc2From, float(intK) / 30.0))
	pckOut.append_array(pckLine.slice(intBend + 1))
	if not bolStart:
		pckOut.reverse()
	_set_curve(objRoute, _even(pckOut, FLT_FINE))
	return true


## Works out one end of a downtown route: its cross street near the wall's gate, or, if the
## ground there is wet, the last place inland with room. False if there is none.
func _terminus(objRoute: Route, bolStart: bool) -> bool:
	var arrWall: Array = _wall_at(objRoute, bolStart)
	if arrWall.is_empty():
		return false
	var objWall: Route = arrWall[0]
	var fltWall: float = arrWall[1]
	var fltFront: float = objWall.frontage_at(fltWall)
	var intK: int = clampi(roundi((fltWall - objWall.pckS[0]) / (objWall.pckS[1] - objWall.pckS[0])), 0, objWall.pckS.size() - 1)
	var bolAvenue: bool = objWall.stands(intK) and _dry_between(objRoute, bolStart, fltFront, FLT_TERM_CROSS + FLT_TERM_DECK + FLT_TERM_BLEND)
	var fltTerm: float = FLT_TERM_CROSS
	if not bolAvenue:
		# Where the hills let the deck come down gently, if there is such a place.
		fltTerm = -1.0
		for bolGentle: bool in [true, false]:
			var fltTry: float = FLT_TERM_CROSS
			while fltTerm < 0.0 and fltTry < objRoute.fltLength * 0.35:
				if _dry_between(objRoute, bolStart, fltTry - 20.0, fltTry + FLT_TERM_DECK + FLT_TERM_BLEND) and (not bolGentle or _gentle(objRoute, bolStart, fltTry)):
					fltTerm = fltTry
				fltTry += 40.0
		if fltTerm < 0.0:
			return false
	var pckMeet: PackedVector2Array = PackedVector2Array()
	if bolAvenue:
		var fltSign: float = 1.0 if bolStart else -1.0
		for fltSide: float in [1.0, -1.0]:
			var fltFar: float = fltFront + 60.0 if bolStart else objRoute.fltLength - fltFront - 60.0
			var vc2From: Vector2 = objRoute.point_at(fltFar) + objRoute.right_at(fltFar) * (fltSide * objRoute.frontage_at(fltFar))
			var vc2To: Vector2 = -objRoute.tangent_at(fltFar) * fltSign
			var vc2Hit: Vector2 = vc2From + vc2To * 60.0
			# Down the frontage road until it is as near the wall as the wall's side road is.
			for intI: int in range(30, 101):
				var vc2At: Vector2 = vc2From + vc2To * float(intI)
				var vc2On: Vector2 = objWall.point_at(_nearest_s(objWall, vc2At - (arrWall[2] as Vector2))) + (arrWall[2] as Vector2)
				if vc2On.distance_to(vc2At) <= fltFront:
					vc2Hit = vc2At
					break
			pckMeet.append(vc2Hit)
	if bolStart:
		objRoute.bolAvenue0 = bolAvenue
		objRoute.pckMeet0 = pckMeet
		objRoute.fltTerm0 = fltTerm
		objRoute.fltInset0 = fltFront if bolAvenue else fltTerm
	else:
		objRoute.bolAvenue1 = bolAvenue
		objRoute.pckMeet1 = pckMeet
		objRoute.fltTerm1 = objRoute.fltLength - fltTerm
		objRoute.fltInset1 = fltFront if bolAvenue else fltTerm
	return true


## True if the ground never rises or falls much from a cross street fltTerm from one end to
## where the deck is well up.
func _gentle(objRoute: Route, bolStart: bool, fltTerm: float) -> bool:
	var fltFirst: float = 0.0
	for intI: int in range(-1, 18):
		var fltD: float = fltTerm + float(intI) * 20.0
		var fltS: float = fltD if bolStart else objRoute.fltLength - fltD
		var fltLow: float = INF
		var fltHigh: float = -INF
		for fltSide: float in [0.0, 22.0, -22.0]:
			var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(fltS) + objRoute.right_at(fltS) * fltSide)
			var fltG: float = maxf(CityGen.natural_height(arrW[0], arrW[1]), 0.0)
			fltLow = minf(fltLow, fltG)
			fltHigh = maxf(fltHigh, fltG)
		if intI == -1:
			fltFirst = fltHigh
		if fltHigh - fltFirst > 0.8 + 0.035 * float(intI + 1) * 20.0 or (intI < 7 and (fltFirst - fltLow > 3.0 or fltHigh - fltLow > 2.0)):
			return false
	return true


## True if a route's ground is dry as far out as its frontage roads from fltA to fltB from one end.
func _dry_between(objRoute: Route, bolStart: bool, fltA: float, fltB: float) -> bool:
	var intParts: int = ceili((fltB - fltA) / 15.0)
	for intI: int in range(intParts + 1):
		var fltD: float = lerpf(fltA, fltB, float(intI) / float(intParts))
		var fltS: float = fltD if bolStart else objRoute.fltLength - fltD
		for fltSide: float in [0.0, 20.0, -20.0, 40.0, -40.0]:
			var arrW: Array[float] = _world(objRoute.vc2iFrame, objRoute.point_at(fltS) + objRoute.right_at(fltS) * fltSide)
			if objRegion.is_water(arrW[0], arrW[1]):
				return false
	return true


# ---------------------------------------------------------------- interchanges

## The interchange at a corner where three routes meet, or null if a route there is missing.
## bolPlan: only where it lies is asked (its links' heights and the spots where they join are left out).
func interchange_at(arrIds: Array[Vector2i], bolPlan: bool = false) -> Interchange:
	var strKey: String = _key3(arrIds)
	objMutex.lock()
	var dicFrom: Dictionary[String, Interchange] = dicInterchangePlans if bolPlan and not dicInterchanges.has(strKey) else dicInterchanges
	var bolKnown: bool = dicFrom.has(strKey)
	var objKnown: Interchange = dicFrom[strKey] if bolKnown else null
	objMutex.unlock()
	if bolKnown:
		return objKnown
	var objNew: Interchange = _make_interchange(arrIds, bolPlan)
	var dicInto: Dictionary[String, Interchange] = dicInterchangePlans if bolPlan else dicInterchanges
	objMutex.lock()
	if dicInto.size() > 2000:
		dicInto.clear()
	dicInto[strKey] = objNew
	objMutex.unlock()
	return objNew


func _make_interchange(arrIds: Array[Vector2i], bolPlan: bool) -> Interchange:
	var objX: Interchange = Interchange.new()
	objX.strKey = _key3(arrIds)
	objX.vc2iFrame = arrIds[0]
	objX.vc2At = _corner_local(arrIds[0], arrIds[1], arrIds[2])
	objX.bolWall = walled()
	if objX.bolWall and (edge_level(arrIds[0], arrIds[1]) != Level.MAIN or edge_level(arrIds[1], arrIds[2]) != Level.MAIN or edge_level(arrIds[0], arrIds[2]) != Level.MAIN):
		return null # A downtown route's end at a wall.
	for arrPick: Array in [[0, 1], [1, 2], [0, 2]]:
		var vc2iA: Vector2i = arrIds[int(arrPick[0])]
		var vc2iB: Vector2i = arrIds[int(arrPick[1])]
		var objRoute: Route = _plan_of(vc2iA, vc2iB) if bolPlan else route_of(vc2iA, vc2iB)
		if objRoute == null:
			return null
		var bolStart: bool = _key3(objRoute.arrStart) == objX.strKey
		objX.arrRoutes.append(objRoute)
		objX.arrAtStart.append(bolStart)
		objX.arrDirs.append(objRoute.pckT[0] if bolStart else -objRoute.pckT[objRoute.pckT.size() - 1])
	var arrW: Array[float] = _world(objX.vc2iFrame, objX.vc2At)
	objX.fltHeight = 0.0 if objX.bolWall or bolPlan else interchange_height(arrIds)
	objX.fltFront = objX.arrRoutes[0].fltHalf + objX.arrRoutes[0].fltFront
	objX.bolStands = not objX.bolWall or _corner_ground(arrW[0], arrW[1])
	var fltKeep: float = keep_side()
	for intFrom: int in range(3):
		var intA: int = (intFrom + 1) % 3
		var intB: int = (intFrom + 2) % 3
		var vc2Head: Vector2 = -objX.arrDirs[intFrom]
		# How far towards the keep side each way out turns: the one that turns more is outside.
		var fltA: float = vc2Head.angle_to(objX.arrDirs[intA]) * fltKeep
		var fltB: float = vc2Head.angle_to(objX.arrDirs[intB]) * fltKeep
		if objX.bolWall:
			objX.arrLinks.append(_make_link(objX, intFrom, intA if fltA >= fltB else intB, false))
			continue
		objX.arrLinks.append(_make_link(objX, intFrom, intA, fltA < fltB))
		objX.arrLinks.append(_make_link(objX, intFrom, intB, fltB <= fltA))
	for objLink: Link in objX.arrLinks:
		if not objX.bolWall and not bolPlan:
			_join_link(objX, objLink)
	objX.rctBox = Rect2(objX.vc2At, Vector2.ZERO)
	for objLink: Link in objX.arrLinks:
		for vc2P: Vector2 in objLink.pckC:
			objX.rctBox = objX.rctBox.expand(vc2P)
	if own_walls():
		objX.strKey = "w" + objX.strKey # Not taken for a highways' interchange at the same corner.
	return objX


## A gate's middle, in the interchange's frame.
func gate_of(objX: Interchange, intArm: int) -> Vector2:
	var objRoute: Route = objX.arrRoutes[intArm]
	var vc2G: Vector2 = objRoute.pckC[0] if objX.arrAtStart[intArm] else objRoute.pckC[objRoute.pckC.size() - 1]
	return vc2G + _shift(objRoute.vc2iFrame, objX.vc2iFrame)


## A link from one arm to another: a cubic curve that leaves and arrives along the arms.
func _make_link(objX: Interchange, intFrom: int, intTo: int, bolInner: bool) -> Link:
	var objLink: Link = Link.new()
	objLink.intFrom = intFrom
	objLink.intTo = intTo
	objLink.bolInner = bolInner
	var fltSplit: float = FLT_FIRST_LANE + FLT_LANE * 2.0
	var fltEdge: float = resSettings.fltHighwayWidth * 0.5 - FLT_PARAPET
	objLink.fltWidth = fltSplit - FLT_MEDIAN_EDGE if bolInner else fltEdge - fltSplit
	objLink.fltOffset = (fltSplit + FLT_MEDIAN_EDGE) * 0.5 if bolInner else (fltEdge + fltSplit) * 0.5
	if objX.bolWall: # The wall's side road itself.
		objLink.fltWidth = FLT_FRONTAGE_WIDTH
		objLink.fltOffset = objX.fltFront
	var fltKeep: float = keep_side()
	var vc2T0: Vector2 = -objX.arrDirs[intFrom]
	var vc2T1: Vector2 = objX.arrDirs[intTo]
	var vc2P0: Vector2 = gate_of(objX, intFrom) + right_of(vc2T0) * (fltKeep * objLink.fltOffset)
	var vc2P3: Vector2 = gate_of(objX, intTo) + right_of(vc2T1) * (fltKeep * objLink.fltOffset)
	var fltTurn: float = absf(vc2T0.angle_to(vc2T1))
	var fltHandle: float = _handle(vc2P0.distance_to(vc2P3), fltTurn)
	var vc2P1: Vector2 = vc2P0 + vc2T0 * fltHandle
	var vc2P2: Vector2 = vc2P3 - vc2T1 * fltHandle
	var intN: int = maxi(8, roundi(vc2P0.distance_to(vc2P3) * 1.05 / 11.0))
	var fltS: float = 0.0
	for intK: int in range(intN + 1):
		var fltT: float = float(intK) / float(intN)
		var vc2P: Vector2 = vc2P0.bezier_interpolate(vc2P1, vc2P2, vc2P3, fltT)
		var vc2D: Vector2 = vc2P0.bezier_derivative(vc2P1, vc2P2, vc2P3, fltT).normalized()
		if intK > 0:
			fltS += vc2P.distance_to(objLink.pckC[intK - 1])
		objLink.pckS.append(fltS)
		objLink.pckC.append(vc2P)
		objLink.pckN.append(right_of(vc2D) * fltKeep)
	# High where it starts, low where it ends; inner links hold each level while they cross.
	var fltHold: float = minf(180.0 if bolInner else 90.0, fltS * 0.3)
	for intK: int in range(intN + 1):
		objLink.pckTop.append(objX.fltHeight + FLT_LIFT * (1.0 - smoothstep(fltHold, fltS - fltHold, objLink.pckS[intK])))
	return objLink


## How long the handles of a cubic curve are that turns by fltTurn between two points fltFar
## apart, so it comes out near a circle's arc.
static func _handle(fltFar: float, fltTurn: float) -> float:
	if fltTurn <= 0.05:
		return fltFar / 3.0
	return fltFar * (4.0 / 3.0) * tan(fltTurn * 0.25) / (2.0 * sin(fltTurn * 0.5))


## Works out where an outer link splits from the inner one it starts beside, and where it joins
## the one it ends beside: how far from each end they run flush, and how far the solid nose
## between their parapets goes on past that. Both links stop and start at the same spots.
func _join_link(objX: Interchange, objLink: Link) -> void:
	if objLink.bolInner:
		return
	for objOther: Link in objX.arrLinks:
		if not objOther.bolInner:
			continue
		if objOther.intFrom == objLink.intFrom:
			objLink.objWith0 = objOther
			objLink.fltJoin0 = _gap_reaches(objLink, objOther, true, FLT_SPLIT_GAP)
			objLink.fltNose0 = _gap_reaches(objLink, objOther, true, FLT_NOSE_GAP)
			objOther.fltJoin0 = objLink.fltJoin0
		if objOther.intTo == objLink.intTo:
			objLink.objWith1 = objOther
			objLink.fltJoin1 = _gap_reaches(objLink, objOther, false, FLT_SPLIT_GAP)
			objLink.fltNose1 = _gap_reaches(objLink, objOther, false, FLT_NOSE_GAP)
			objOther.fltJoin1 = objLink.fltJoin1


## How far from their shared end (bolStart: where they start) the gap between an outer and an
## inner link's surfaces gets fltGap wide, metres.
static func _gap_reaches(objOuter: Link, objInner: Link, bolStart: bool, fltGap: float) -> float:
	var fltMost: float = minf(objOuter.length(), objInner.length()) * 0.5
	var fltD: float = 0.0
	while fltD < fltMost and objOuter.gap_edge(fltD, bolStart).distance_to(objInner.gap_edge(fltD, bolStart)) < fltGap:
		fltD += 0.5
	return fltD


# ---------------------------------------------------------------- what is near a district

## Everything of the network that reaches a district: {"routes": [[Route, shift]...],
## "interchanges": [[Interchange, shift]...]}, the shift taking their positions to the
## district's local metres. bolPlan: only where they lie is asked, not how high, which is much quicker. The routes'
## heights and the interchanges' links may then be missing.
func near(vc2iCell: Vector2i, pckPoly: PackedVector2Array, bolPlan: bool = false) -> Dictionary:
	var arrRoutes: Array = []
	var arrCross: Array = []
	var dicOut: Dictionary = {"routes": arrRoutes, "interchanges": arrCross}
	if not enabled():
		return dicOut
	# The curve may leave the borders it follows by a few hundred metres: look two rings out,
	# and further in the mountains, where it goes round them.
	var intRings: int = 2
	if not walled() and _near_mountains(vc2iCell):
		intRings += ceili(FLT_CONTOUR_REACH / fltCell)
	var vc3iMine: Vector3i = region_of(vc2iCell)
	var bolMixed: bool = false
	for intDy: int in range(-intRings - 1, intRings + 2):
		for intDx: int in range(-intRings - 1, intRings + 2):
			if region_of(vc2iCell + Vector2i(intDx, intDy)) != vc3iMine:
				bolMixed = true
	if not bolMixed:
		return dicOut
	var rctCell: Rect2 = Rect2(pckPoly[0], Vector2.ZERO)
	for vc2P: Vector2 in pckPoly:
		rctCell = rctCell.expand(vc2P)
	rctCell = rctCell.grow(90.0)
	var dicSeen: Dictionary[String, bool] = {}
	for intDy: int in range(-intRings, intRings + 1):
		for intDx: int in range(-intRings, intRings + 1):
			var vc2iC: Vector2i = vc2iCell + Vector2i(intDx, intDy)
			var arrLabels: Array = _vor(vc2iC)[1]
			for vc2iN: Vector2i in arrLabels:
				if vc2iN == VC2I_NONE or region_of(vc2iN) == region_of(vc2iC):
					continue
				var objRoute: Route = _plan_of(vc2iC, vc2iN) if bolPlan else route_of(vc2iC, vc2iN)
				if objRoute == null or dicSeen.has(objRoute.strKey):
					continue
				dicSeen[objRoute.strKey] = true
				var vc2Shift: Vector2 = _shift(objRoute.vc2iFrame, vc2iCell)
				for vc2P: Vector2 in objRoute.pckC:
					if rctCell.has_point(vc2P + vc2Shift):
						arrRoutes.append([objRoute, vc2Shift])
						break
				for arrIds: Array[Vector2i] in [objRoute.arrStart, objRoute.arrEnd]:
					if dicSeen.has(_key3(arrIds)):
						continue
					dicSeen[_key3(arrIds)] = true
					if _shift(arrIds[0], vc2iCell).length() > 3000.0:
						continue
					var objX: Interchange = interchange_at(arrIds, bolPlan)
					if objX == null:
						continue
					var vc2ShiftX: Vector2 = _shift(objX.vc2iFrame, vc2iCell)
					if Rect2(objX.rctBox.position + vc2ShiftX, objX.rctBox.size).intersects(rctCell):
						arrCross.append([objX, vc2ShiftX])
	return dicOut


## The highway road (deck, ramp or interchange link) a spot in a district is over, for putting
## the player down on it: [local x, local z, surface height, heading], in a lane there and facing
## the way its traffic goes. The highest one below fltY; empty if there is none (giant walls
## don't count). objData must be the spot's own district.
static func road_below(objData: CityCellData, vc2At: Vector2, fltY: float) -> Array[float]:
	var arrOut: Array[float] = []
	var fltBest: float = -INF
	for arrNear: Array in objData.arrRoutes:
		var objRoute: Route = arrNear[0]
		if objRoute.bolWall:
			continue
		var vc2P: Vector2 = vc2At - (arrNear[1] as Vector2)
		for intK: int in range(objRoute.pckC.size() - 1):
			var fltF: float = _along(objRoute.pckC[intK], objRoute.pckC[intK + 1], vc2P)
			if fltF < 0.0:
				continue
			var fltS: float = lerpf(objRoute.pckS[intK], objRoute.pckS[intK + 1], fltF)
			if fltS < objRoute.fltDeck0 or fltS > objRoute.fltDeck1:
				continue
			var vc2T: Vector2 = objRoute.pckT[intK].lerp(objRoute.pckT[intK + 1], fltF).normalized()
			var vc2C: Vector2 = objRoute.pckC[intK].lerp(objRoute.pckC[intK + 1], fltF)
			var fltSide: float = (vc2P - vc2C).dot(right_of(vc2T))
			var fltWay: float = 1.0 if fltSide >= 0.0 else -1.0
			var pckTop: PackedFloat32Array = objRoute.pckTopR if fltWay > 0.0 else objRoute.pckTopL
			var fltTop: float = lerpf(pckTop[intK], pckTop[intK + 1], fltF)
			var fltLane: float = FLT_FIRST_LANE + FLT_LANE * 1.5
			if absf(fltSide) > objRoute.fltHalf:
				# Beside the deck: on a ramp, or not on the highway.
				var fltU: float = objRoute.ramp_u(fltS)
				fltLane = objRoute.ramp_side(fltU)
				if fltU < FLT_RAMP_FOOT or fltU > FLT_RAMP_OUT or absf(absf(fltSide) - fltLane) > FLT_RAMP_WIDTH * 0.5:
					continue
				var vc2R: Vector2 = vc2C + right_of(vc2T) * fltLane * fltWay + (arrNear[1] as Vector2)
				fltTop = lerpf(CityGen.ground_height(objData.fltOriginX + vc2R.x, objData.fltOriginZ + vc2R.y),
					objRoute.ramp_top(fltS, fltWay > 0.0) if fltU < FLT_RAMP_CLEAR else fltTop, objRoute.ramp_rise(fltU))
			if fltTop > fltY or fltTop <= fltBest:
				continue
			fltBest = fltTop
			var vc2Spot: Vector2 = vc2C + right_of(vc2T) * fltLane * fltWay + (arrNear[1] as Vector2)
			var vc2Go: Vector2 = vc2T * fltWay * (-1.0 if objData.bolDriveOnLeft else 1.0)
			arrOut = [vc2Spot.x, vc2Spot.y, fltTop, atan2(-vc2Go.x, -vc2Go.y)]
	for arrNear: Array in objData.arrInterchanges:
		var objX: Interchange = arrNear[0]
		if objX.bolWall:
			continue
		var vc2P: Vector2 = vc2At - (arrNear[1] as Vector2)
		for objLink: Link in objX.arrLinks:
			for intK: int in range(objLink.pckC.size() - 1):
				var fltF: float = _along(objLink.pckC[intK], objLink.pckC[intK + 1], vc2P)
				if fltF < 0.0:
					continue
				var vc2C: Vector2 = objLink.pckC[intK].lerp(objLink.pckC[intK + 1], fltF)
				var vc2N: Vector2 = objLink.pckN[intK].lerp(objLink.pckN[intK + 1], fltF).normalized()
				var fltTop: float = lerpf(objLink.pckTop[intK], objLink.pckTop[intK + 1], fltF)
				if absf((vc2P - vc2C).dot(vc2N)) > objLink.fltWidth * 0.5 or fltTop > fltY or fltTop <= fltBest:
					continue
				fltBest = fltTop
				# The two-lane links: the lane on the side traffic keeps to.
				var vc2Spot: Vector2 = vc2C + vc2N * (objLink.fltWidth * 0.2 if objLink.bolInner else 0.0) + (arrNear[1] as Vector2)
				var vc2Go: Vector2 = (objLink.pckC[intK + 1] - objLink.pckC[intK]).normalized()
				arrOut = [vc2Spot.x, vc2Spot.y, fltTop, atan2(-vc2Go.x, -vc2Go.y)]
	return arrOut


## How far along A to B (0 to 1) the point beside vc2P is, or -1 if it is past either end (with a
## little to spare, so no spot falls between two stretches of a bend).
static func _along(vc2A: Vector2, vc2B: Vector2, vc2P: Vector2) -> float:
	var vc2D: Vector2 = vc2B - vc2A
	var fltF: float = (vc2P - vc2A).dot(vc2D) / maxf(vc2D.length_squared(), 0.0001)
	return clampf(fltF, 0.0, 1.0) if fltF >= -0.1 and fltF <= 1.1 else -1.0


## Every route that may come into a box (world metres), and maybe some more: their plans, which
## may not have their heights yet. bolCurves: only their curves (_curve_of), which is much quicker.
func routes_in(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float, bolCurves: bool = false) -> Array[Route]:
	var arrOut: Array[Route] = []
	if not enabled():
		return arrOut
	# A route may leave the borders it follows (near).
	var intRings: int = 2
	var vc2iMid: Vector2i = objLayout.cell_at((fltX0 + fltX1) * 0.5, (fltZ0 + fltZ1) * 0.5)
	if not walled() and (_near_mountains(vc2iMid) or fltX1 - fltX0 > 2000.0):
		intRings += ceili(FLT_CONTOUR_REACH / fltCell)
	var dicSeen: Dictionary[String, bool] = {}
	for intZ: int in range(floori(fltZ0 / fltCell) - intRings, floori(fltZ1 / fltCell) + intRings + 1):
		for intX: int in range(floori(fltX0 / fltCell) - intRings, floori(fltX1 / fltCell) + intRings + 1):
			for objRoute: Route in routes_by(Vector2i(intX, intZ), bolCurves):
				if not dicSeen.has(objRoute.strKey):
					dicSeen[objRoute.strKey] = true
					arrOut.append(objRoute)
	return arrOut


## The plans of the routes that follow a district's own borders.
func routes_by(vc2iCell: Vector2i, bolCurves: bool = false) -> Array[Route]:
	var arrOut: Array[Route] = []
	if not enabled():
		return arrOut
	var vc3iMine: Vector3i = region_of(vc2iCell)
	var bolMixed: bool = false
	for intDy: int in range(-1, 2):
		for intDx: int in range(-1, 2):
			if region_of(vc2iCell + Vector2i(intDx, intDy)) != vc3iMine:
				bolMixed = true
	if not bolMixed:
		return arrOut
	for vc2iN: Vector2i in _vor(vc2iCell)[1]:
		if vc2iN == VC2I_NONE or region_of(vc2iN) == vc3iMine:
			continue
		var objRoute: Route = _curve_of(vc2iCell, vc2iN) if bolCurves else _plan_of(vc2iCell, vc2iN)
		if objRoute != null and not arrOut.has(objRoute):
			arrOut.append(objRoute)
	return arrOut


## True if a route may have been moved to near this district to go round a mountain.
func _near_mountains(vc2iCell: Vector2i) -> bool:
	var arrW: Array[float] = objLayout.site_world(vc2iCell)
	for vc2Off: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		if objRegion.mountain_height(arrW[0] + vc2Off.x * FLT_CONTOUR_REACH, arrW[1] + vc2Off.y * FLT_CONTOUR_REACH) > 0.0:
			return true
	return false


# ---------------------------------------------------------------- height

## How much water is near a world point, 0 to 1: the share of a window (about 1.5 km across)
## round it that is water, blended between a lattice of points so it changes smoothly. Used to
## raise a deck gradually towards open water.
func wet_at(fltX: float, fltZ: float) -> float:
	var fltGx: float = fltX / FLT_WET_STEP
	var fltGz: float = fltZ / FLT_WET_STEP
	var intIx: int = floori(fltGx)
	var intIz: int = floori(fltGz)
	var fltTx: float = fltGx - float(intIx)
	var fltTz: float = fltGz - float(intIz)
	var fltA: float = _wet_lattice(intIx, intIz)
	var fltB: float = _wet_lattice(intIx + 1, intIz)
	var fltC: float = _wet_lattice(intIx, intIz + 1)
	var fltD: float = _wet_lattice(intIx + 1, intIz + 1)
	return lerpf(lerpf(fltA, fltB, fltTx), lerpf(fltC, fltD, fltTx), fltTz)


func _wet_lattice(intIx: int, intIz: int) -> float:
	var vc2iKey: Vector2i = Vector2i(intIx, intIz)
	objMutex.lock()
	if dicWet.has(vc2iKey):
		var fltKnown: float = dicWet[vc2iKey]
		objMutex.unlock()
		return fltKnown
	objMutex.unlock()
	var intWet: int = 0
	var intAll: int = 0
	for intDz: int in range(-INT_WET_RADIUS, INT_WET_RADIUS + 1):
		for intDx: int in range(-INT_WET_RADIUS, INT_WET_RADIUS + 1):
			intAll += 1
			if objRegion.is_water((float(intIx + intDx)) * FLT_WET_STEP, (float(intIz + intDz)) * FLT_WET_STEP):
				intWet += 1
	var fltOut: float = float(intWet) / float(intAll)
	objMutex.lock()
	if dicWet.size() > INT_CACHE_MAX:
		dicWet.clear()
	dicWet[vc2iKey] = fltOut
	objMutex.unlock()
	return fltOut


## How far the deck stands above the ground at a world point, metres: slow noise from 0 (at
## grade) up to fltHighwayRaise, raised towards three quarters of that in dense city (downtown)
## and, gradually, towards open water (a bridge), so every district gets the same height there
## and the same for every loop.
func raise_at(fltX: float, fltZ: float) -> float:
	var fltScale: float = maxf(resSettings.fltRaiseScale, 200.0)
	var fltGx: float = fltX / fltScale
	var fltGz: float = fltZ / fltScale
	var intIx: int = floori(fltGx)
	var intIz: int = floori(fltGz)
	var fltTx: float = fltGx - float(intIx)
	var fltTz: float = fltGz - float(intIz)
	fltTx = fltTx * fltTx * (3.0 - 2.0 * fltTx)
	fltTz = fltTz * fltTz * (3.0 - 2.0 * fltTz)
	var fltA: float = CitySettings.rand01([intSeed, 75, intIx, intIz])
	var fltB: float = CitySettings.rand01([intSeed, 75, intIx + 1, intIz])
	var fltC: float = CitySettings.rand01([intSeed, 75, intIx, intIz + 1])
	var fltD: float = CitySettings.rand01([intSeed, 75, intIx + 1, intIz + 1])
	var fltN: float = lerpf(lerpf(fltA, fltB, fltTx), lerpf(fltC, fltD, fltTx), fltTz)
	var fltMax: float = resSettings.fltHighwayRaise
	var fltRaise: float = smoothstep(resSettings.fltRaiseLow, resSettings.fltRaiseHigh, fltN) * fltMax
	# Downtown: dense city keeps the deck up.
	var vc4S: Vector4 = objRegion.sample_packed(fltX, fltZ)
	if vc4S.x < 0.5 and int(vc4S.y) == CityRegion.Band.CITY:
		fltRaise = maxf(fltRaise, smoothstep(0.35, 0.75, vc4S.w) * fltMax * 0.75)
	# Water: rises well before the shore and stays up out over it.
	fltRaise = maxf(fltRaise, smoothstep(0.04, 0.55, wet_at(fltX, fltZ)) * fltMax * 0.75)
	return fltRaise

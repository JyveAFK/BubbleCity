class_name AirportLines
extends RefCounted
## The way in and out of one airport: how high the city stands under the line of its runway, past both ends, and so how steeply planes and
## cargo ships must climb and come down there, and which way they use the runway. run() on a worker thread, once for each airport: it lays
## out the districts under the line, which takes some seconds.
##
## Places are the airport's own (CityAirports.Site): x along the runway, y (z in 3D) out of its front, heights over its ground.

## How far past the wall it looks, in stretches of this many metres.
const FLT_FAR: float = 6000.0
const FLT_PART: float = 100.0
## This far to each side of the line, metres. Near the airport further towards the front, where the ships come in.
const FLT_ASIDE: float = 75.0
const FLT_SHIPS_ASIDE: float = 190.0
const FLT_SHIPS_TO: float = 1400.0
## Stay this far over the roofs, for what stands on them.
const FLT_PLANES_OVER: float = 28.0
const FLT_SHIPS_OVER: float = 32.0
## What isn't a building (decks, cranes, trees) is thought to be this high, from where buildings may be tall; and a giant wall.
const FLT_OTHERS: float = 40.0
const FLT_WALL: float = 130.0
## Planes touch down here, metres from the runway's middle back towards where they come from, and leave the ground at the latest here,
## on from the middle.
const FLT_TOUCH: float = 560.0
const FLT_LIFT_OFF: float = 380.0
## A cargo ship goes straight up and down this far over the apron.
const FLT_HOVER: float = 46.0
## Climbing starts gently: how far it takes to get to the full slope, metres.
const FLT_EASE_IN: float = 120.0
const FLT_EASE_OUT: float = 220.0
const FLT_EASE_SHIP: float = 300.0
const FLT_LEAST: float = 0.055
const FLT_LEAST_OUT: float = 0.12
const FLT_LEAST_SHIP: float = 0.075

var objSite: CityAirports.Site
## 1: they land and take off towards +x, -1: towards -x.
var fltWay: float = 1.0
## Metres up for each metre on.
var fltPlaneIn: float = FLT_LEAST
var fltPlaneOut: float = FLT_LEAST_OUT
var fltShipIn: float = FLT_LEAST_SHIP
var fltShipOut: float = FLT_LEAST_SHIP
## Done, and call it off.
var bolReady: bool = false
var bolStop: bool = false


func _init(objSiteIn: CityAirports.Site) -> void:
	objSite = objSiteIn


## On a worker thread.
func run(objLayout: CityLayout) -> void:
	CityGen.use_task_terrain()
	var arrTops: Array[PackedFloat32Array] = [_tops(objLayout, -1.0), _tops(objLayout, 1.0)]
	CityGen.release_task_terrain()
	if bolStop:
		return
	var arrIn: Array[float] = []
	var arrOut: Array[float] = []
	for intEnd: int in range(2):
		arrIn.append(_slope(arrTops[intEnd], FLT_TOUCH, FLT_EASE_IN, FLT_PLANES_OVER, 0.0, FLT_LEAST))
		arrOut.append(_slope(arrTops[intEnd], FLT_LIFT_OFF, FLT_EASE_OUT, FLT_PLANES_OVER, 0.0, FLT_LEAST_OUT))
	# In over the lower side, unless that makes taking off much steeper.
	fltWay = 1.0 if arrIn[0] * 1.5 + arrOut[1] <= arrIn[1] * 1.5 + arrOut[0] else -1.0
	var intIn: int = 0 if fltWay > 0.0 else 1
	fltPlaneIn = arrIn[intIn]
	fltPlaneOut = arrOut[1 - intIn]
	var fltApron: float = objSite.pckHangars[1] * fltWay
	fltShipIn = _slope(arrTops[intIn], -fltApron, FLT_EASE_SHIP, FLT_SHIPS_OVER, FLT_HOVER, FLT_LEAST_SHIP)
	fltShipOut = _slope(arrTops[1 - intIn], fltApron, FLT_EASE_SHIP, FLT_SHIPS_OVER, FLT_HOVER, FLT_LEAST_SHIP)
	bolReady = true


## How high things stand in each stretch past the wall at one end, over the airport's ground.
func _tops(objLayout: CityLayout, fltEnd: float) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	pckOut.resize(roundi(FLT_FAR / FLT_PART))
	pckOut.fill(-INF)
	var dicDone: Dictionary[Vector2i, bool] = {}
	for intI: int in range(pckOut.size()):
		var fltPast: float = (float(intI) + 0.5) * FLT_PART
		if fltPast > 700.0:
			pckOut[intI] = FLT_WALL if objLayout.objWalls.enabled() else FLT_OTHERS
		for fltSide: float in [-1.0, 0.0, 1.0]:
			if bolStop:
				return pckOut
			var vc2At: Vector2 = Vector2(fltEnd * (objSite.vc2Half.x + fltPast), CityAirports.FLT_RUNWAY_T + fltSide * _aside(fltPast, fltSide))
			var fltX: float = objSite.world_x(vc2At)
			var fltZ: float = objSite.world_z(vc2At)
			var fltGround: float = CityGen.ground_height(fltX, fltZ) - objSite.fltLevel
			pckOut[intI] = maxf(pckOut[intI], fltGround + (FLT_OTHERS if fltPast > 700.0 else 0.0))
			var vc2iCell: Vector2i = objLayout.cell_at(fltX, fltZ)
			if not dicDone.has(vc2iCell):
				dicDone[vc2iCell] = true
				if objLayout.cell_builds(vc2iCell):
					_add_cell(objLayout.make_cell(vc2iCell), fltEnd, pckOut)
	return pckOut


static func _aside(fltPast: float, fltSide: float) -> float:
	return FLT_SHIPS_ASIDE if fltSide > 0.0 and fltPast < FLT_SHIPS_TO else FLT_ASIDE


func _add_cell(objData: CityCellData, fltEnd: float, pckTops: PackedFloat32Array) -> void:
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.fltHeight <= 0.0:
				continue
			var vc2From: Vector2 = Vector2.INF
			var vc2To: Vector2 = -Vector2.INF
			for vc2P: Vector2 in objLot.pckPolygon:
				var vc2At: Vector2 = objSite.to_local(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y)
				vc2At = Vector2(vc2At.x * fltEnd - objSite.vc2Half.x, vc2At.y - CityAirports.FLT_RUNWAY_T)
				vc2From = vc2From.min(vc2At)
				vc2To = vc2To.max(vc2At)
			if vc2To.y < -FLT_ASIDE or vc2From.y > _aside(vc2From.x, 1.0):
				continue
			var vc2Mid: Vector2 = CityGeom.centroid(objLot.pckPolygon)
			var fltTop: float = objLot.fltHeight + CityGen.ground_height(objData.fltOriginX + vc2Mid.x, objData.fltOriginZ + vc2Mid.y) - objSite.fltLevel
			for intI: int in range(maxi(floori(vc2From.x / FLT_PART), 0), mini(floori(vc2To.x / FLT_PART), pckTops.size() - 1) + 1):
				pckTops[intI] = maxf(pckTops[intI], fltTop)


## The gentlest slope that clears them all from a spot this far on from the runway's middle, away from it.
func _slope(pckTops: PackedFloat32Array, fltFrom: float, fltEase: float, fltOver: float, fltStart: float, fltLeast: float) -> float:
	var fltOut: float = fltLeast
	for intI: int in range(pckTops.size()):
		# A plane that touches down on this side of the middle is nearer to the wall it came over.
		var fltOn: float = float(intI) * FLT_PART + objSite.vc2Half.x - fltFrom
		var fltRoom: float = fltOver * clampf(fltOn / 600.0, 0.3, 1.0)
		if fltOn > 50.0:
			fltOut = maxf(fltOut, (pckTops[intI] + fltRoom - fltStart) * (fltOn + fltEase) / (fltOn * fltOn))
	return fltOut


## How high it is this far on.
static func climbed(fltOn: float, fltSlope: float, fltEase: float) -> float:
	return fltSlope * fltOn * fltOn / (fltOn + fltEase) if fltOn > 0.0 else 0.0

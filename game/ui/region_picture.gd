class_name RegionPicture
extends TextureRect
## A small map of a region with a seed, for the title: city (lighter where it is denser), water, farmland,
## plains, desert and mountains, with a dot where you start. It is worked out from the region alone
## (CityRegion), so no city has to be laid out; streets and highways are not on it. A worker thread makes it,
## and pictures made before are kept until the game closes.
##
## Drop it in: make one, give it a custom_minimum_size and call show_region(), or show_preset() for a map that is not saved.

## How much land it shows, metres across, and its size in pixels.
const FLT_ACROSS: float = 26000.0
const VC2_PIXELS: Vector2i = Vector2i(168, 112)
const INT_KEPT: int = 60
## By CityTerrainType.Type; the city's own goes up to COL_DENSE.
const COL_TYPES: Array[Color] = [Color(0.3, 0.27, 0.38), Color(0.28, 0.4, 0.29), Color(0.4, 0.52, 0.27), Color(0.55, 0.64, 0.42),
	Color(0.82, 0.72, 0.48), Color(0.52, 0.5, 0.47), Color(0.82, 0.81, 0.86), Color(0.13, 0.3, 0.58)]
const COL_DENSE: Color = Color(0.86, 0.76, 0.95)

static var dicMade: Dictionary[Vector2i, ImageTexture] = {}

## The region (its number, as OwnMaps has it) and seed wanted, and the ones being made.
var vc2Wanted: Vector2i = Vector2i(-1, -1)
var vc2Making: Vector2i = Vector2i(-1, -1)
## A map that is not saved: its preset, and how much land to show. Its picture is not kept.
var resLoose: CityRegionPreset
var fltAcross: float = FLT_ACROSS
## The middle of the picture, metres from the start.
var vc2Middle: Vector2 = Vector2.ZERO
var intLoose: int = 0
## The last one made is of a map that is not saved.
var bolLooseShown: bool = false
var intTask: int = -1
var bolStop: bool = false
var imgMade: Image


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func show_region(intPreset: int, intSeed: int) -> void:
	vc2Wanted = Vector2i(intPreset, intSeed)
	resLoose = null
	fltAcross = FLT_ACROSS
	vc2Middle = Vector2.ZERO
	bolLooseShown = false
	if dicMade.has(vc2Wanted):
		texture = dicMade[vc2Wanted]
		queue_redraw()
		return
	bolStop = intTask >= 0 and vc2Making != vc2Wanted
	set_process(true)


## A map that is not saved, fltLand metres across round vc2Round (metres from the start). While its values change, each picture is finished before the next one starts.
func show_preset(resPreset: CityRegionPreset, intSeed: int, fltLand: float, vc2Round: Vector2 = Vector2.ZERO) -> void:
	intLoose += 1
	vc2Wanted = Vector2i(-1 - intLoose, intSeed)
	resLoose = resPreset
	fltAcross = fltLand
	vc2Middle = vc2Round
	set_process(true)


## Forgets the pictures of a map that was changed.
static func forget(intPreset: int) -> void:
	for vc2iKey: Vector2i in dicMade.keys():
		if vc2iKey.x == intPreset:
			dicMade.erase(vc2iKey)


func _process(_fltDelta: float) -> void:
	if intTask >= 0:
		if not WorkerThreadPool.is_task_completed(intTask):
			return
		_finish()
	if vc2Making == vc2Wanted and bolLooseShown:
		set_process(false)
	elif dicMade.has(vc2Wanted):
		texture = dicMade[vc2Wanted]
		queue_redraw()
		set_process(false)
	elif is_visible_in_tree():
		_start()


func _exit_tree() -> void:
	if intTask >= 0:
		bolStop = true
		_finish()


## The settings' region is read here, on the main thread: it may read the water shapes' textures.
func _start() -> void:
	vc2Making = vc2Wanted
	bolStop = false
	var resSettings: CitySettings = (load(LandSurvey.STR_CITY_SETTINGS) as CitySettings).duplicate() as CitySettings
	resSettings.intMasterSeed = vc2Making.y
	if resLoose != null:
		resSettings.resRegionPreset = resLoose
	elif vc2Making.x > 0:
		resSettings.resRegionPreset = OwnMaps.preset(vc2Making.x)
	var objRegion: CityRegion = CityRegion.new(resSettings.region_preset(), resSettings.system_seed("layout"), resSettings.arrWaterOverrides)
	intTask = WorkerThreadPool.add_task(_make.bind(objRegion, fltAcross, vc2Middle), false, "Draw a region")


func _finish() -> void:
	WorkerThreadPool.wait_for_task_completion(intTask)
	intTask = -1
	if bolStop or imgMade == null:
		return
	if vc2Making.x < 0:
		if vc2Wanted.x < 0: # Else a saved map has been asked for since.
			texture = ImageTexture.create_from_image(imgMade)
			bolLooseShown = true
			queue_redraw()
		return
	if dicMade.size() >= INT_KEPT:
		dicMade.erase(dicMade.keys()[0])
	dicMade[vc2Making] = ImageTexture.create_from_image(imgMade)


## On a worker thread.
func _make(objRegion: CityRegion, fltLand: float, vc2Round: Vector2) -> void:
	imgMade = null
	var imgNew: Image = Image.create_empty(VC2_PIXELS.x, VC2_PIXELS.y, false, Image.FORMAT_RGB8)
	var fltStep: float = fltLand / float(VC2_PIXELS.x)
	var fltLeast: float = objRegion.resPreset.fltMinCityDensity
	for intY: int in VC2_PIXELS.y:
		if bolStop:
			return
		for intX: int in VC2_PIXELS.x:
			var fltX: float = vc2Round.x + (float(intX) + 0.5 - float(VC2_PIXELS.x) * 0.5) * fltStep
			var fltZ: float = vc2Round.y + (float(intY) + 0.5 - float(VC2_PIXELS.y) * 0.5) * fltStep
			var intType: int = CityTerrainType.at(objRegion, fltX, fltZ, fltLeast)
			var colSpot: Color = COL_TYPES[intType]
			if intType == CityTerrainType.Type.CITY:
				colSpot = colSpot.lerp(COL_DENSE, clampf(objRegion.sample_packed(fltX, fltZ).w, 0.0, 1.0) * 0.7)
			imgNew.set_pixel(intX, intY, colSpot)
	imgMade = imgNew


## Where you start, and an edge.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Ui.COL_LINE, false, 4.0)
	if texture != null and (bolLooseShown or dicMade.get(vc2Wanted) == texture):
		var vc2Dot: Vector2 = size * 0.5 - vc2Middle * size.x / fltAcross
		draw_circle(vc2Dot, 7.0, Color.BLACK)
		draw_circle(vc2Dot, 5.0, Color.WHITE)

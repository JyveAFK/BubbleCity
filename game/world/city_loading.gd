class_name CityLoading
extends Node
## Starts the city behind the loading cover, and tells the cover how far it has got. The steps:
## surveying the land (where the airports and skyports round the start are, which every height on
## the ground depends on), preparing the trees (CityTrees), on the web and phones getting every material
## and the sounds ready (CityWarmup, CitySound.prepare_next), and building the first ring of
## districts (CityStreamer).
##
## The survey takes seconds, so it is done on a worker thread, and the world is held still until
## it is in: the camera and the streamer ask for the ground's height, and would otherwise do the
## same search themselves on the main thread, freezing the screen. The 3D view, which the cover
## hides anyway, is not drawn until the trees are in either: baking them takes some 70 drawn frames,
## which is long on a slow machine if each also draws the city. Added last by world.gd. Prints how long
## each step took (LoadTimings).

## How much of the bar each step fills.
const FLT_SURVEY: float = 0.45
const FLT_TREES: float = 0.1
const FLT_SHADERS: float = 0.1
const FLT_DISTRICTS: float = 0.35
## In a browser and on phones: seconds of steady frames before the cover goes.
const FLT_SETTLE: float = 1.5

var nodWorld: Node
var nodCover: LoadingCover
var nodStreamer: CityStreamer
var objAirports: CityAirports
var nodSound: CitySound
## Null where nothing has to be got ready (CityWarmup.is_needed).
var nodWarmup: CityWarmup
var bolSoundsReady: bool = false
## The searches to do: [CityAirports.Kind, square].
var arrSearches: Array[Array] = []
## Searches finished (written by the survey's task).
var intSearched: int = 0
var intTask: int = -1
var bolStopping: bool = false
## True while this keeps the 3D view from being drawn.
var bolHiding: bool = false
## For LoadTimings: when this started, when the last step but one was done, and the steps already printed
## (Time.get_ticks_usec).
var intBeganUs: int = 0
var intSoundsUs: int = 0
var intReadyUs: int = 0
var dicNoted: Dictionary[String, bool] = {}


## Call before adding it. fltX, fltZ: where the camera starts, world metres.
func setup(nodWorldIn: Node, nodCoverIn: LoadingCover, nodStreamerIn: CityStreamer, objLayout: CityLayout, fltX: float, fltZ: float, nodSoundIn: CitySound, nodWarmupIn: CityWarmup) -> void:
	nodWorld = nodWorldIn
	nodCover = nodCoverIn
	nodStreamer = nodStreamerIn
	objAirports = objLayout.objAirports
	nodSound = nodSoundIn
	nodWarmup = nodWarmupIn
	if nodWarmup != null:
		nodCover.fltSettle = FLT_SETTLE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_searches(0.0, 0.0) # CityStreamer measures the camera's height from here.
	_add_searches(fltX, fltZ)
	var fltCell: float = objLayout.fltCell
	var fltReach: float = objLayout.resSettings.fltFirstRing
	var intReach: int = ceili(fltReach / fltCell)
	for intDz: int in range(-intReach, intReach + 1):
		for intDx: int in range(-intReach, intReach + 1):
			_add_searches(fltX + clampf(float(intDx) * fltCell, -fltReach, fltReach), fltZ + clampf(float(intDz) * fltCell, -fltReach, fltReach))


func _add_searches(fltX: float, fltZ: float) -> void:
	for intKind: int in [CityAirports.Kind.AIRPORT, CityAirports.Kind.SKYPORT]:
		if objAirports.arrSquare[intKind] <= 0:
			continue
		var arrSearch: Array = [intKind, objAirports.square_at(intKind, fltX, fltZ)]
		if not arrSearches.has(arrSearch):
			arrSearches.append(arrSearch)


func _ready() -> void:
	LoadTimings.world_made()
	intBeganUs = Time.get_ticks_usec()
	nodWorld.process_mode = Node.PROCESS_MODE_DISABLED
	if not nodCover.bolIsCleared and not get_viewport().disable_3d:
		bolHiding = true
		get_viewport().disable_3d = true
	intTask = WorkerThreadPool.add_task(_survey, true, "Survey the land")
	_show()


## On a worker thread.
func _survey() -> void:
	for arrSearch: Array in arrSearches:
		if bolStopping:
			return
		objAirports.site(arrSearch[0], arrSearch[1])
		intSearched += 1


func _process(_fltDelta: float) -> void:
	if intTask >= 0 and WorkerThreadPool.is_task_completed(intTask):
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
		nodWorld.process_mode = Node.PROCESS_MODE_INHERIT
	# Drawn while the districts come in, so what the graphics card must get ready for them is done
	# behind the cover. Also if the cover has given up waiting.
	# The warm-up can start as soon as the trees are in: until it is done, it is all the camera sees.
	if bolHiding and (nodCover.bolIsCleared or ((intTask < 0 or nodWarmup != null) and CityTrees.is_ready())):
		_show_3d()
		if nodWarmup != null and not nodCover.bolIsCleared:
			nodWarmup.start()
	if not bolSoundsReady and intTask < 0 and nodStreamer.first_ring_ready():
		if intSoundsUs == 0:
			intSoundsUs = Time.get_ticks_usec()
		bolSoundsReady = nodSound.prepare_next()
	_show()
	_note_steps()
	if nodCover.bolIsCleared and intTask < 0:
		_note_play()
		_end_warmup()
		queue_free()


## Prints each step once, the frame it is seen to be done. They overlap, so their times do not add up.
func _note_steps() -> void:
	if intTask < 0:
		_note_once("Land surveyed", intBeganUs)
	if CityTrees.is_ready():
		_note_once("Trees ready", intBeganUs)
	if nodStreamer.first_ring_ready():
		_note_once("Districts ready (%d)" % nodStreamer.first_ring_count().y, intBeganUs)
	if bolSoundsReady:
		_note_once("Sounds ready", intSoundsUs)
	if intReadyUs == 0 and is_ready():
		intReadyUs = Time.get_ticks_usec()
		LoadTimings.note("Everything ready" + (", waiting for steady frames" if nodCover.fltSettle > 0.0 else ""))


func _note_once(strStep: String, intFromUs: int) -> void:
	if dicNoted.has(strStep):
		return
	dicNoted[strStep] = true
	LoadTimings.note("%s: took %.2f s" % [strStep, LoadTimings.seconds_since(intFromUs)])


func _note_play() -> void:
	if intReadyUs > 0 and nodCover.fltSettle > 0.0:
		LoadTimings.note("Steady frames: waited %.2f s" % LoadTimings.seconds_since(intReadyUs))
	LoadTimings.note("PLAY STARTS: %.2f s in all" % LoadTimings.seconds_since(LoadTimings.intStartUs))
	LoadTimings.intStartUs = -1
	if CityWarmup.is_needed():
		var nodTimings: LoadTimings = LoadTimings.new()
		nodWorld.add_child(nodTimings)
		nodTimings.watch()


func _show_3d() -> void:
	bolHiding = false
	get_viewport().disable_3d = false


func _end_warmup() -> void:
	if nodWarmup != null:
		nodWarmup.queue_free()
		nodWarmup = null


func _exit_tree() -> void:
	bolStopping = true
	if bolHiding:
		_show_3d()
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1


## For the cover's cbIsReady: everything it waits for is in.
func is_ready() -> bool:
	return intTask < 0 and not bolHiding and CityTrees.is_ready() and (nodWarmup == null or nodWarmup.bolDone) and nodStreamer.first_ring_ready() and bolSoundsReady


func _show() -> void:
	var fltSurvey: float = 1.0
	var strSurvey: String = "done"
	if intTask >= 0:
		var intDone: int = mini(intSearched, arrSearches.size() - 1)
		fltSurvey = (float(intDone) + objAirports.fltSearch) / float(maxi(arrSearches.size(), 1))
		strSurvey = "%d%%" % floori(fltSurvey * 100.0)
	var vc2iRing: Vector2i = nodStreamer.first_ring_count()
	var strDistricts: String = "waiting"
	if vc2iRing.y > 0:
		strDistricts = "done" if vc2iRing.x >= vc2iRing.y else "%d of %d" % [vc2iRing.x, vc2iRing.y]
	var strShaders: String = "" if nodWarmup == null else "Preparing materials: %s\n" % nodWarmup.progress_text()
	var fltShaders: float = 1.0 if nodWarmup == null else nodWarmup.progress()
	nodCover.set_stage("Surveying the land: %s\nPreparing trees: %s\n%sBuilding districts: %s" % [strSurvey, CityTrees.progress_text(), strShaders, strDistricts],
		FLT_SURVEY * fltSurvey + FLT_TREES * CityTrees.progress() + FLT_SHADERS * fltShaders + FLT_DISTRICTS * nodStreamer.first_ring_progress())

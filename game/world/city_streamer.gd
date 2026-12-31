class_name CityStreamer
extends Node3D
## Streams the endless city round the camera (DESIGN.md 5): every district cell whose centre
## is within the ring is made on a worker thread (CityLayout.make_cell, then
## CityBlockout.build and CityChunk.make_meshes), in priority order (cells near the camera first, then ahead of its
## heading, then the sides, then behind; see CitySettings.fltNearFirst), and added to the scene piece by piece within a time
## budget a frame, so flying fast never stalls a frame. Cells far behind are freed. The ring grows
## with the camera's height so the view from high up is filled too.
##
## The chunks are the district cells themselves (about 400 m), so nothing has to be clipped
## across chunk edges; later milestones swap each piece of a cell's blockout for the real
## mesh in the same chunk.

## Emitted when a cell's chunk is added (for the loading cover's progress).
signal chunk_added(vc2iCell: Vector2i)

## Milliseconds a frame may spend adding cells while the first ones come in, behind the loading cover.
const FLT_LOADING_BUDGET_MS: float = 12.0

var objLayout: CityLayout
var objOrigin: CityOrigin
var nodCamera: Node3D
var resSettings: CitySettings

var dicChunks: Dictionary[Vector2i, CityChunk] = {}
## Built chunks that left the ring, kept out of the scene (still alive) so they can be swapped
## back in without being made again: cell -> chunk. Not freed by the tree, so this frees them.
var dicCache: Dictionary[Vector2i, CityChunk] = {}
var intCacheBytes: int = 0
## Cells being made: cell -> WorkerThreadPool task id.
var dicTasks: Dictionary[Vector2i, int] = {}
## Finished work waiting to be added (filled by the workers): cell -> [data, surfaces, generation].
var dicResults: Dictionary[Vector2i, Array] = {}
var objMutex: Mutex = Mutex.new()
## Bumped for a cell when its overrides change, so older work for it is thrown away.
var dicGeneration: Dictionary[Vector2i, int] = {}
var dicFailed: Dictionary[Vector2i, bool] = {}
var dicConsumed: Dictionary[Vector2i, bool] = {} ## Cells whose result _add_ready took before _collect saw the task finish.
## Cells wanted now, nearest first, and the ring they were worked out for.
var arrWanted: Array[Vector2i] = []
var dicWanted: Dictionary[Vector2i, float] = {}
## Build priority per wanted cell (lower first): distance, weighted by the heading.
var dicPriority: Dictionary[Vector2i, float] = {}
## Which way the camera is heading (unit, flat), and the heading the order was last made for.
var vc2Heading: Vector2 = Vector2(0.0, -1.0)
var vc2SortedHeading: Vector2 = Vector2(INF, INF)
var vc2LastPos: Vector2 = Vector2(INF, INF)
var vc2LastCentre: Vector2 = Vector2(INF, INF)
var fltLastRing: float = 0.0
var fltRing: float = 0.0
var intMaxTasks: int = 2
## The same while you play.
var intPlayTasks: int = 2
## Holds the target frame rate while cells are made (CitySettings.intTargetFps).
var objPacer: CityPacer = CityPacer.new()
var intFrameAt: int = 0
var fltDisplayFps: float = 0.0
var bolWasBuilding: bool = false
## False until play starts (begin_play) or everything is built: behind the loading cover it goes at full speed.
var bolSettled: bool = false
var bolWasPaused: bool = false
## Frames to wait before the next round of adding finished cells (the pacer slows it down).
var intRoundWait: int = 0
## The finished cell being put in the scene, a piece at a time (CityChunk.step), and its generation,
## its worker's timing, the milliseconds it has taken so far, the longest of any frame, and how many frames.
var nodHalf: CityChunk = null
var intHalfGeneration: int = 0
var strHalfTiming: String = ""
var fltHalfMs: float = 0.0
var fltHalfWorst: float = 0.0
var intHalfFrames: int = 0
var bolDebug: bool = false
var bolStopping: bool = false


func setup(objLayoutIn: CityLayout, objOriginIn: CityOrigin, nodCameraIn: Node3D) -> void:
	objLayout = objLayoutIn
	objOrigin = objOriginIn
	nodCamera = nodCameraIn
	resSettings = objLayout.resSettings
	CityChunk.matRoadOwn = resSettings.matRoad
	CityChunk.set_building_materials([resSettings.matStone, resSettings.matMetal, resSettings.matStruts])
	intMaxTasks = resSettings.intWorkers
	if intMaxTasks <= 0:
		intMaxTasks = clampi(OS.get_processor_count() - 1, 1, 4)
		# The physics (and the renderer) wait for the same threads each frame. With one left, the first odd job to take it
		# holds up the frame until a district is finished.
		intPlayTasks = clampi(OS.get_processor_count() - 2, 1, 4)
	else:
		intPlayTasks = intMaxTasks
	objOrigin.origin_shifted.connect(_on_origin_shifted)
	objLayout.cells_changed.connect(_on_cells_changed)


func _process(_fltDelta: float) -> void:
	if objLayout == null or nodCamera == null:
		return
	_pace()
	_update_heading(_fltDelta)
	if _update_wanted():
		_drop_far()
	elif vc2Heading.dot(vc2SortedHeading) < 0.95:
		_sort_wanted() # Turned more than about 18 degrees: build order changes.
	_reuse_cached()
	_collect()
	_start_tasks()
	if intRoundWait > 0:
		intRoundWait -= 1
	else:
		_add_ready()
		intRoundWait = objPacer.frames_per_round() - 1
	_add_collision()


## The loading cover has gone. From now on the frame rate comes first, except while the game is paused (you are picking a
## vehicle, say): then it goes on building, at full speed.
func begin_play() -> void:
	bolSettled = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	objPacer.ease_in()


## Measures the last frame and sets how hard to work in this one (CityPacer). The real clock:
## delta is smoothed by Godot, which hides late frames.
func _pace() -> void:
	var intNow: int = Time.get_ticks_usec()
	var bolFirst: bool = intFrameAt == 0
	var fltFrameMs: float = float(intNow - intFrameAt) / 1000.0
	intFrameAt = intNow
	objPacer.intTargetFps = resSettings.intTargetFps
	if bolFirst or Engine.get_process_frames() % 120 == 0:
		fltDisplayFps = _find_display_fps()
	var bolBuilding: bool = _is_building()
	if not bolSettled:
		bolSettled = not dicChunks.is_empty() and not bolBuilding
	elif get_tree().paused:
		objPacer.rest()
	elif bolWasPaused:
		objPacer.ease_in()
	elif not bolFirst:
		objPacer.update(fltFrameMs, bolWasBuilding, fltDisplayFps)
	bolWasPaused = get_tree().paused
	bolWasBuilding = bolBuilding


func _is_building() -> bool:
	if not dicTasks.is_empty() or nodHalf != null:
		return true
	objMutex.lock()
	var bolWaiting: bool = not dicResults.is_empty()
	objMutex.unlock()
	return bolWaiting


## How many frames came late for the target frame rate while building, since the start.
func get_late_frame_count() -> int:
	return objPacer.intLateFrames


## The most frames per second the frame cap and the screen allow (0 = no limit).
func _find_display_fps() -> float:
	var fltMost: float = float(Engine.max_fps)
	if DisplayServer.get_name() != "headless" and DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED:
		var fltScreen: float = DisplayServer.screen_get_refresh_rate()
		if fltScreen > 0.0:
			fltMost = minf(fltMost, fltScreen) if fltMost > 0.0 else fltScreen
	return fltMost


## The camera's world position [x, z], 64-bit.
func _camera_world_xz() -> Array[float]:
	var vc3At: Vector3 = nodCamera.global_position
	var arrOut: Array[float] = [objOrigin.world_x(vc3At.x), objOrigin.world_z(vc3At.z)]
	return arrOut


## The heading: the direction the camera has been moving (smoothed) once it moves faster
## than 3 m/s, otherwise the way it faces, flattened.
func _update_heading(fltDelta: float) -> void:
	var arrAt: Array[float] = _camera_world_xz()
	var vc2Pos: Vector2 = Vector2(arrAt[0], arrAt[1])
	var vc2Want: Vector2 = Vector2.ZERO
	if vc2LastPos.x != INF and fltDelta > 0.0:
		var vc2Move: Vector2 = vc2Pos - vc2LastPos
		if vc2Move.length() / fltDelta > 3.0 and vc2Move.length() < 500.0:
			vc2Want = vc2Move.normalized()
	vc2LastPos = vc2Pos
	if vc2Want == Vector2.ZERO:
		var vc3Fwd: Vector3 = -nodCamera.global_transform.basis.z
		var vc2Face: Vector2 = Vector2(vc3Fwd.x, vc3Fwd.z)
		if vc2Face.length() < 0.2:
			return # Looking straight down: keep the last heading.
		vc2Want = vc2Face.normalized()
	var vc2New: Vector2 = vc2Heading.lerp(vc2Want, clampf(fltDelta * 2.0, 0.0, 1.0))
	if vc2New.length() > 0.01:
		vc2Heading = vc2New.normalized()
	else:
		vc2Heading = vc2Want


## Orders arrWanted by build priority: near cells first, then ahead before sides before behind.
func _sort_wanted() -> void:
	vc2SortedHeading = vc2Heading
	var arrAt: Array[float] = _camera_world_xz()
	dicPriority.clear()
	for vc2iCell: Vector2i in arrWanted:
		var fltD: float = float(dicWanted[vc2iCell])
		if fltD <= resSettings.fltNearFirst:
			dicPriority[vc2iCell] = fltD
			continue
		var arrSite: Array[float] = objLayout.site_world(vc2iCell)
		var vc2To: Vector2 = Vector2(arrSite[0] - arrAt[0], arrSite[1] - arrAt[1]) / maxf(fltD, 0.001)
		var fltCos: float = vc2To.dot(vc2Heading)
		dicPriority[vc2iCell] = fltD * (1.0 + resSettings.fltBehindPenalty * (1.0 - fltCos) * 0.5)
	arrWanted.sort_custom(func(vc2iA: Vector2i, vc2iB: Vector2i) -> bool: return dicPriority[vc2iA] < dicPriority[vc2iB])


## The cells within the ring, in build order. Worked out again once the camera has moved half
## a cell (less for a small ring) or the ring has changed; returns true when it was.
func _update_wanted() -> bool:
	var arrAt: Array[float] = _camera_world_xz()
	var fltHeight: float = maxf(nodCamera.global_position.y - CityGen.ground_height(0.0, 0.0), 0.0)
	fltRing = minf(resSettings.fltRingRadius + fltHeight * resSettings.fltRingPerHeight, resSettings.fltRingMax)
	var vc2Centre: Vector2 = Vector2(arrAt[0], arrAt[1])
	var fltCell: float = objLayout.fltCell
	# A small ring is looked at again sooner, or its missing districts would come near.
	var fltStep: float = minf(fltCell * 0.5, fltRing * 0.1)
	if vc2Centre.distance_to(vc2LastCentre) < fltStep and absf(fltRing - fltLastRing) < fltStep:
		return false
	vc2LastCentre = vc2Centre
	fltLastRing = fltRing
	arrWanted.clear()
	dicWanted.clear()
	var intCx: int = floori(arrAt[0] / fltCell)
	var intCz: int = floori(arrAt[1] / fltCell)
	var intReach: int = ceili(fltRing / fltCell) + 1
	for intDz: int in range(-intReach, intReach + 1):
		for intDx: int in range(-intReach, intReach + 1):
			var vc2iCell: Vector2i = Vector2i(intCx + intDx, intCz + intDz)
			var arrSite: Array[float] = objLayout.site_world(vc2iCell)
			var fltDx: float = arrSite[0] - arrAt[0]
			var fltDz: float = arrSite[1] - arrAt[1]
			var fltD: float = sqrt(fltDx * fltDx + fltDz * fltDz)
			if fltD <= fltRing:
				dicWanted[vc2iCell] = fltD
				arrWanted.append(vc2iCell)
	_sort_wanted()
	return true


## Frees chunks well outside the ring (a margin so they don't flicker in and out).
func _drop_far() -> void:
	if dicChunks.is_empty():
		return
	var arrAt: Array[float] = _camera_world_xz()
	var fltKeep: float = fltRing * 1.2 + objLayout.fltCell
	var arrDrop: Array[Vector2i] = []
	for vc2iCell: Vector2i in dicChunks:
		if dicWanted.has(vc2iCell):
			continue
		var arrSite: Array[float] = objLayout.site_world(vc2iCell)
		var fltDx: float = arrSite[0] - arrAt[0]
		var fltDz: float = arrSite[1] - arrAt[1]
		if fltDx * fltDx + fltDz * fltDz > fltKeep * fltKeep:
			arrDrop.append(vc2iCell)
	for vc2iCell: Vector2i in arrDrop:
		_retire(vc2iCell)
	_trim_cache()


## Takes a chunk out of the scene and keeps it for reuse (or frees it if the cache is off).
func _retire(vc2iCell: Vector2i) -> void:
	var nodChunk: CityChunk = dicChunks[vc2iCell]
	dicChunks.erase(vc2iCell)
	if resSettings.cache_limit_mb() <= 0.0:
		nodChunk.queue_free()
		return
	remove_child(nodChunk) # Out of the tree: no drawing, no collision, nothing to update.
	if dicCache.has(vc2iCell):
		_free_cached(vc2iCell)
	dicCache[vc2iCell] = nodChunk
	intCacheBytes += nodChunk.intBytes


func _free_cached(vc2iCell: Vector2i) -> void:
	var nodChunk: CityChunk = dicCache[vc2iCell]
	dicCache.erase(vc2iCell)
	intCacheBytes -= nodChunk.intBytes
	nodChunk.free()


## Frees kept chunks that are too far from the camera, then the furthest while over the
## memory limit.
func _trim_cache() -> void:
	if dicCache.is_empty():
		return
	var arrAt: Array[float] = _camera_world_xz()
	var fltKeep: float = fltRing * resSettings.fltCacheKeepFactor + objLayout.fltCell
	var dicDist: Dictionary[Vector2i, float] = {}
	for vc2iCell: Vector2i in dicCache.keys():
		var arrSite: Array[float] = objLayout.site_world(vc2iCell)
		var fltDx: float = arrSite[0] - arrAt[0]
		var fltDz: float = arrSite[1] - arrAt[1]
		var fltD: float = sqrt(fltDx * fltDx + fltDz * fltDz)
		if fltD > fltKeep:
			_free_cached(vc2iCell)
		else:
			dicDist[vc2iCell] = fltD
	var intLimit: int = int(resSettings.cache_limit_mb() * 1048576.0)
	if intCacheBytes <= intLimit:
		return
	var arrOrder: Array[Vector2i] = dicDist.keys()
	arrOrder.sort_custom(func(vc2iA: Vector2i, vc2iB: Vector2i) -> bool: return dicDist[vc2iA] > dicDist[vc2iB])
	for vc2iCell: Vector2i in arrOrder:
		if intCacheBytes <= intLimit:
			break
		_free_cached(vc2iCell)


## Swaps wanted cells that are in the cache back into the scene, nearest first, within the
## frame's time budget (the same one as new cells).
func _reuse_cached() -> void:
	if dicCache.is_empty():
		return
	var intStart: int = Time.get_ticks_usec()
	for vc2iCell: Vector2i in arrWanted:
		if not dicCache.has(vc2iCell):
			continue
		if Time.get_ticks_usec() - intStart > int(resSettings.fltAddBudgetMs * 1000.0):
			return
		var nodChunk: CityChunk = dicCache[vc2iCell]
		dicCache.erase(vc2iCell)
		intCacheBytes -= nodChunk.intBytes
		nodChunk.set_debug(bolDebug)
		add_child(nodChunk)
		_place(nodChunk)
		dicChunks[vc2iCell] = nodChunk
		chunk_added.emit(vc2iCell)


## Finished tasks: tidy them up (their results are already waiting in dicResults).
func _collect() -> void:
	var arrDone: Array[Vector2i] = []
	for vc2iCell: Vector2i in dicTasks:
		if WorkerThreadPool.is_task_completed(dicTasks[vc2iCell]):
			arrDone.append(vc2iCell)
	for vc2iCell: Vector2i in arrDone:
		WorkerThreadPool.wait_for_task_completion(dicTasks[vc2iCell])
		dicTasks.erase(vc2iCell)
		objMutex.lock()
		var bolHasResult: bool = dicResults.has(vc2iCell) or dicConsumed.has(vc2iCell)
		dicConsumed.erase(vc2iCell)
		objMutex.unlock()
		if not bolHasResult and not dicFailed.has(vc2iCell):
			dicFailed[vc2iCell] = true
			push_warning("[CityStreamer] Cell %s failed to build (see the errors above); it is skipped." % [vc2iCell])


func _start_tasks() -> void:
	for vc2iCell: Vector2i in arrWanted:
		if dicTasks.size() >= objPacer.builders(intPlayTasks if bolSettled and not get_tree().paused else intMaxTasks):
			return
		if dicChunks.has(vc2iCell) or dicCache.has(vc2iCell) or dicTasks.has(vc2iCell) or dicFailed.has(vc2iCell):
			continue
		if nodHalf != null and nodHalf.vc2iCell == vc2iCell and intHalfGeneration == int(dicGeneration.get(vc2iCell, 0)):
			continue
		objMutex.lock()
		var bolWaiting: bool = dicResults.has(vc2iCell)
		objMutex.unlock()
		if bolWaiting:
			continue
		var intGeneration: int = dicGeneration.get(vc2iCell, 0)
		dicTasks[vc2iCell] = WorkerThreadPool.add_task(_work.bind(vc2iCell, intGeneration), resSettings.bolHighPriorityTasks, "City cell %s" % [vc2iCell])


## On a worker thread: one cell's layout and blockout arrays.
func _work(vc2iCell: Vector2i, intGeneration: int) -> void:
	if bolStopping:
		return
	var intT0: int = Time.get_ticks_msec()
	if resSettings.bolTaskTerrainCopy:
		CityGen.use_task_terrain()
	var objData: CityCellData = objLayout.make_cell(vc2iCell)
	var intT1: int = Time.get_ticks_msec()
	var dicSurfaces: Dictionary = CityBlockout.build(objData)
	var intT2: int = Time.get_ticks_msec()
	if resSettings.bolTaskTerrainCopy:
		CityGen.release_task_terrain()
	var intTriangles: int = 0
	for strName: String in dicSurfaces:
		if strName != "collision" and strName != "instances":
			var pckVerts: PackedVector3Array = dicSurfaces[strName][Mesh.ARRAY_VERTEX]
			@warning_ignore("integer_division")
			intTriangles += pckVerts.size() / 3
	var intInstances: int = 0
	if dicSurfaces.has("instances"):
		for strKind: String in dicSurfaces["instances"]:
			@warning_ignore("integer_division")
			intInstances += (dicSurfaces["instances"][strKind] as PackedFloat32Array).size() / CityInstances.INT_FLOATS
	CityChunk.make_meshes(dicSurfaces)
	var strTiming: String = "layout %d ms, meshes %d + %d ms, %d triangles, %d instances" % [intT1 - intT0, intT2 - intT1,
		Time.get_ticks_msec() - intT2, intTriangles, intInstances]
	objMutex.lock()
	dicResults[vc2iCell] = [objData, dicSurfaces, intGeneration, strTiming]
	objMutex.unlock()


## Adds finished cells to the scene, nearest first and a piece at a time, within the frame's time
## budget: a big one takes several frames. Behind the loading cover there is no frame to protect.
func _add_ready() -> void:
	var intStart: int = Time.get_ticks_usec()
	var intBudget: int = int((resSettings.fltAddBudgetMs if bolSettled else maxf(resSettings.fltAddBudgetMs, FLT_LOADING_BUDGET_MS)) * 1000.0)
	while Time.get_ticks_usec() - intStart <= intBudget:
		if nodHalf == null and not _next_half():
			return
		var intBefore: int = Time.get_ticks_usec()
		intHalfFrames += 1
		var bolWhole: bool = false
		while not bolWhole and Time.get_ticks_usec() - intStart <= intBudget:
			bolWhole = nodHalf.step()
		var fltMs: float = float(Time.get_ticks_usec() - intBefore) / 1000.0
		fltHalfMs += fltMs
		fltHalfWorst = maxf(fltHalfWorst, fltMs)
		if bolWhole:
			_finish_half()


## Takes the nearest finished cell to put in the scene. False if there is none.
func _next_half() -> bool:
	objMutex.lock()
	var arrReady: Array[Vector2i] = []
	arrReady.assign(dicResults.keys())
	objMutex.unlock()
	arrReady.sort_custom(func(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
		return float(dicPriority.get(vc2iA, INF)) < float(dicPriority.get(vc2iB, INF)))
	for vc2iCell: Vector2i in arrReady:
		objMutex.lock()
		var arrResult: Array = dicResults[vc2iCell]
		dicResults.erase(vc2iCell)
		dicConsumed[vc2iCell] = true # So _collect doesn't take a result used already for a failure.
		objMutex.unlock()
		if int(arrResult[2]) != int(dicGeneration.get(vc2iCell, 0)) or not dicWanted.has(vc2iCell):
			continue # Out of date, or no longer wanted.
		nodHalf = CityChunk.new()
		nodHalf.process_mode = Node.PROCESS_MODE_PAUSABLE # This node itself goes on.
		nodHalf.setup(arrResult[0], arrResult[1])
		intHalfGeneration = int(arrResult[2])
		strHalfTiming = arrResult[3]
		fltHalfMs = 0.0
		fltHalfWorst = 0.0
		intHalfFrames = 0
		add_child(nodHalf)
		return true
	return false


func _finish_half() -> void:
	var nodChunk: CityChunk = nodHalf
	var vc2iCell: Vector2i = nodChunk.vc2iCell
	nodHalf = null
	if intHalfGeneration != int(dicGeneration.get(vc2iCell, 0)):
		nodChunk.queue_free() # Its overrides changed meanwhile: it is being made again.
		return
	if dicChunks.has(vc2iCell):
		dicChunks[vc2iCell].queue_free()
	nodChunk.set_debug(bolDebug)
	print("[CityStreamer] Cell %s: %s, added in %.1f ms over %d frames, at most %.1f ms in one (%d still being made)" % [vc2iCell,
		strHalfTiming, fltHalfMs, intHalfFrames, fltHalfWorst, dicTasks.size()])
	_place(nodChunk)
	dicChunks[vc2iCell] = nodChunk
	chunk_added.emit(vc2iCell)


## Gives the nearest chunk without collision inside fltCollisionRadius its collision (one a
## frame, so it never stalls).
func _add_collision() -> void:
	if dicChunks.is_empty():
		return
	var arrAt: Array[float] = _camera_world_xz()
	var fltRadius: float = resSettings.fltCollisionRadius
	var nodBest: CityChunk = null
	var fltBest: float = fltRadius * fltRadius
	for vc2iCell: Vector2i in dicChunks:
		var nodChunk: CityChunk = dicChunks[vc2iCell]
		if nodChunk.has_collision():
			continue
		var fltDx: float = nodChunk.objData.fltOriginX + float(nodChunk.objData.vc2Site.x) - arrAt[0]
		var fltDz: float = nodChunk.objData.fltOriginZ + float(nodChunk.objData.vc2Site.y) - arrAt[1]
		var fltD: float = fltDx * fltDx + fltDz * fltDz
		if fltD < fltBest:
			fltBest = fltD
			nodBest = nodChunk
	if nodBest != null:
		nodBest.make_collision()


## A chunk at its cell's square corner, relative to the floating origin (exact: whole metres
## minus whole metres).
func _place(nodChunk: CityChunk) -> void:
	var fltCell: float = objLayout.fltCell
	nodChunk.position = Vector3(float(nodChunk.vc2iCell.x) * fltCell - float(objOrigin.intOriginX), 0.0,
		float(nodChunk.vc2iCell.y) * fltCell - float(objOrigin.intOriginZ))


func _on_origin_shifted(_vc3Offset: Vector3) -> void:
	for vc2iCell: Vector2i in dicChunks:
		_place(dicChunks[vc2iCell])
	# Kept chunks are placed again when they come back (_reuse_cached), so nothing to move.
	vc2LastCentre = Vector2(INF, INF)


## Overrides changed: remake those cells (all of them for an empty list).
func _on_cells_changed(arrCells: Array[Vector2i]) -> void:
	var arrIds: Array[Vector2i] = arrCells
	if arrIds.is_empty():
		arrIds.assign(dicChunks.keys())
	if arrCells.is_empty():
		_free_all_cached()
	for vc2iCell: Vector2i in arrIds:
		dicGeneration[vc2iCell] = int(dicGeneration.get(vc2iCell, 0)) + 1
		dicFailed.erase(vc2iCell)
		if dicCache.has(vc2iCell):
			_free_cached(vc2iCell) # Made with the old values.
		if dicChunks.has(vc2iCell):
			# Kept until the new one arrives? Simpler: drop it now, it is remade nearest first.
			dicChunks[vc2iCell].queue_free()
			dicChunks.erase(vc2iCell)


func set_debug(bolOn: bool) -> void:
	bolDebug = bolOn
	for vc2iCell: Vector2i in dicChunks:
		dicChunks[vc2iCell].set_debug(bolOn)
	for vc2iCell: Vector2i in dicCache:
		dicCache[vc2iCell].set_debug(bolOn)


## CityChunk.fltRangeShare has changed: every chunk made already, the kept ones and the one being added too.
func follow_range_share() -> void:
	for vc2iCell: Vector2i in dicChunks:
		dicChunks[vc2iCell].follow_range_share()
	for vc2iCell: Vector2i in dicCache:
		dicCache[vc2iCell].follow_range_share()
	if nodHalf != null:
		nodHalf.follow_range_share()


## True once every cell within fltFirstRing of the camera is in the scene (the loading
## cover waits for this).
func first_ring_ready() -> bool:
	return first_ring_progress() >= 1.0


## The share (0 to 1) of the first ring that is in the scene.
func first_ring_progress() -> float:
	var vc2iRing: Vector2i = first_ring_count()
	if arrWanted.is_empty():
		return 0.0
	return 1.0 if vc2iRing.y == 0 else float(vc2iRing.x) / float(vc2iRing.y)


## How many cells of the first ring are in the scene (x), of how many (y; 0 until the ring is
## worked out).
func first_ring_count() -> Vector2i:
	var intTotal: int = 0
	var intDone: int = 0
	for vc2iCell: Vector2i in arrWanted:
		if float(dicWanted[vc2iCell]) > resSettings.fltFirstRing:
			continue
		intTotal += 1
		if dicChunks.has(vc2iCell) or dicFailed.has(vc2iCell):
			intDone += 1
	return Vector2i(intDone, intTotal)


## Every cell is made again (after a jump, so nothing from the old place is kept).
func clear_all() -> void:
	for vc2iCell: Vector2i in dicChunks:
		dicChunks[vc2iCell].queue_free()
	dicChunks.clear()
	if nodHalf != null:
		nodHalf.queue_free()
		nodHalf = null
	_free_all_cached()
	vc2LastCentre = Vector2(INF, INF)


func _free_all_cached() -> void:
	for vc2iCell: Vector2i in dicCache:
		dicCache[vc2iCell].free()
	dicCache.clear()
	intCacheBytes = 0


func cached_count() -> int:
	return dicCache.size()


func cache_mb() -> float:
	return float(intCacheBytes) / 1048576.0


func loaded_count() -> int:
	return dicChunks.size()


func pending_count() -> int:
	objMutex.lock()
	var intWaiting: int = dicResults.size()
	objMutex.unlock()
	return dicTasks.size() + intWaiting + (1 if nodHalf != null else 0)


## Waits for the workers before the scene goes, so none is left touching freed data.
func _exit_tree() -> void:
	bolStopping = true
	for vc2iCell: Vector2i in dicTasks:
		WorkerThreadPool.wait_for_task_completion(dicTasks[vc2iCell])
	dicTasks.clear()
	_free_all_cached()

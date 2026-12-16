extends RefCounted
class_name WorldChunkManager

## Streaming coordinator for 100m x 100m open-world terrain chunks (12x12 grid = 1200m).
## Keeps WebGL 2 memory bounded by loading nearby chunks incrementally and releasing far ones.

const CHUNK_SIZE := 100.0
const HALF_GRID := 6

var active_chunks: Dictionary = {}
var load_queue: Array[Vector2i] = []
var current_center: Vector2i = Vector2i(9999, 9999)
var view_radius: int = 3


func world_to_chunk(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / CHUNK_SIZE), floori(pos.z / CHUNK_SIZE))


func chunk_center_world(coord: Vector2i) -> Vector3:
	return Vector3((coord.x + 0.5) * CHUNK_SIZE, 0.0, (coord.y + 0.5) * CHUNK_SIZE)


func is_valid_chunk(coord: Vector2i) -> bool:
	return coord.x >= -HALF_GRID and coord.x < HALF_GRID and coord.y >= -HALF_GRID and coord.y < HALF_GRID


func release_all(on_unload: Callable) -> void:
	for coord in active_chunks:
		on_unload.call(coord,active_chunks[coord])
	active_chunks.clear()
	load_queue.clear()
	current_center=Vector2i(9999,9999)


func update_focus(player_pos: Vector3, radius: int, on_unload: Callable = Callable()) -> void:
	var previous_radius := view_radius
	view_radius = maxi(1, radius)
	var center := world_to_chunk(player_pos)
	if previous_radius == view_radius and center == current_center and not active_chunks.is_empty():
		return
	current_center = center

	var desired := {}
	for dx in range(-view_radius, view_radius + 1):
		for dz in range(-view_radius, view_radius + 1):
			if dx * dx + dz * dz > view_radius * view_radius + 1:
				continue
			var c := center + Vector2i(dx, dz)
			if is_valid_chunk(c):
				desired[c] = true

	var to_remove: Array[Vector2i] = []
	for existing in active_chunks.keys():
		if not desired.has(existing):
			to_remove.append(existing)
	for c in to_remove:
		var payload = active_chunks[c]
		active_chunks.erase(c)
		if on_unload.is_valid():
			on_unload.call(c, payload)

	load_queue.clear()
	for c in desired.keys():
		if not active_chunks.has(c):
			load_queue.append(c)
	load_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(center) < b.distance_squared_to(center)
	)


func step_budgeted_loads(max_per_frame: int, on_load: Callable) -> int:
	var loaded := 0
	while loaded < max_per_frame and not load_queue.is_empty():
		var coord: Vector2i = load_queue.pop_front()
		if active_chunks.has(coord):
			continue
		var payload = on_load.call(coord) if on_load.is_valid() else true
		active_chunks[coord] = payload
		loaded += 1
	return loaded

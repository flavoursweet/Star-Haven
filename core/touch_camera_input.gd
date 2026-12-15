extends RefCounted
class_name TouchCameraInput

## Pure click/tap-to-move + cross-platform camera gesture controller.
## PC: Left click (or hold) moves/interacts; Right drag orbits; Mouse wheel zooms.
## Mobile/Tablet: Single tap moves/interacts; Single drag orbits; Two-finger pinch zooms.

const TAP_MAX_DRAG_PX := 14.0
const HOLD_REPATH_INTERVAL := 0.22
const ORBIT_MOUSE_SENS := 0.008
const PITCH_MOUSE_SENS := 0.005
const ORBIT_TOUCH_SENS := 0.0065
const PITCH_TOUCH_SENS := 0.0045
const PINCH_ZOOM_SENS := 0.032

var touches: Dictionary = {}
var tap_start_pos: Vector2 = Vector2.ZERO
var tap_moved: bool = false
var last_pinch_dist: float = 0.0

var left_held: bool = false
var hold_timer: float = 0.0
var hold_pos: Vector2 = Vector2.ZERO


func reset() -> void:
	touches.clear()
	tap_moved = false
	last_pinch_dist = 0.0
	left_held = false
	hold_timer = 0.0


func tick_hold(dt: float, on_move_click: Callable) -> void:
	if not left_held:
		return
	hold_timer += dt
	if hold_timer >= HOLD_REPATH_INTERVAL:
		hold_timer = 0.0
		if on_move_click.is_valid():
			on_move_click.call(hold_pos, true)


func handle_event(
	e: InputEvent,
	on_click: Callable,
	on_orbit_delta: Callable,
	on_zoom_delta: Callable
) -> bool:
	if e is InputEventMouseMotion:
		if left_held:
			hold_pos = e.position
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			on_orbit_delta.call(-e.relative.x * ORBIT_MOUSE_SENS, e.relative.y * PITCH_MOUSE_SENS)
			return true
		return false

	if e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if e.pressed:
					left_held = true
					hold_timer = 0.0
					hold_pos = e.position
					on_click.call(e.position, false)
				else:
					left_held = false
					hold_timer = 0.0
				return true
			MOUSE_BUTTON_WHEEL_UP:
				if e.pressed:
					on_zoom_delta.call(-0.83)
					return true
			MOUSE_BUTTON_WHEEL_DOWN:
				if e.pressed:
					on_zoom_delta.call(0.83)
					return true
		return false

	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
			if touches.size() == 1:
				tap_start_pos = e.position
				tap_moved = false
			elif touches.size() == 2:
				tap_moved = true
				last_pinch_dist = _pinch_distance()
		else:
			var was_single := touches.size() == 1 and not tap_moved
			var release_pos: Vector2 = e.position
			touches.erase(e.index)
			if touches.size() < 2:
				last_pinch_dist = 0.0
			if was_single:
				on_click.call(release_pos, false)
		return true

	if e is InputEventScreenDrag:
		touches[e.index] = e.position
		if touches.size() == 1:
			if e.position.distance_to(tap_start_pos) > TAP_MAX_DRAG_PX:
				tap_moved = true
			if tap_moved:
				on_orbit_delta.call(-e.relative.x * ORBIT_TOUCH_SENS, e.relative.y * PITCH_TOUCH_SENS)
		elif touches.size() == 2:
			tap_moved = true
			var dist := _pinch_distance()
			if last_pinch_dist > 0.0:
				var delta := (last_pinch_dist - dist) * PINCH_ZOOM_SENS
				on_zoom_delta.call(delta)
			last_pinch_dist = dist
		return true

	return false


func _pinch_distance() -> float:
	if touches.size() < 2:
		return 0.0
	var vals := touches.values()
	return (vals[0] as Vector2).distance_to(vals[1] as Vector2)

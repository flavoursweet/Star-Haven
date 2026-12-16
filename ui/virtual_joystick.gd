extends Control
class_name StarlingJoystick

## Auto-adaptive translucent mobile/tablet virtual joystick (bottom-left thumb zone).
## Supports simultaneous multi-touch: left thumb steers here while right thumb rotates camera.

const BASE_RADIUS := 62.0
const KNOB_RADIUS := 25.0
const DEADZONE := 0.12

var touch_index: int = -1
var output: Vector2 = Vector2.ZERO
var center_local: Vector2 = Vector2(92.0, 92.0)
var knob_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sync_center()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_sync_center()
		queue_redraw()


func _sync_center() -> void:
	center_local = size * 0.5 if size.x > 1.0 else Vector2(92.0, 92.0)


func reset() -> void:
	touch_index = -1
	output = Vector2.ZERO
	knob_offset = Vector2.ZERO
	queue_redraw()


func is_active() -> bool:
	return touch_index >= 0


func handle_touch_event(e: InputEvent) -> bool:
	if not visible:
		return false
	_sync_center()
	if e is InputEventScreenTouch:
		var local_p: Vector2 = e.position - global_position
		if e.pressed:
			if touch_index == -1 and local_p.distance_to(center_local) <= BASE_RADIUS * 1.38:
				touch_index = e.index
				_update_knob(local_p)
				return true
		else:
			if e.index == touch_index:
				reset()
				return true
	elif e is InputEventScreenDrag:
		if e.index == touch_index:
			var local_p: Vector2 = e.position - global_position
			_update_knob(local_p)
			return true
	return false


func _update_knob(local_p: Vector2) -> void:
	var delta := local_p - center_local
	var dist := delta.length()
	if dist > BASE_RADIUS:
		delta = delta * (BASE_RADIUS / dist)
	knob_offset = delta
	var norm := delta / BASE_RADIUS
	if norm.length() < DEADZONE:
		output = Vector2.ZERO
	else:
		output = Vector2(norm.x, -norm.y) # +Y = forward (matching W key)
	queue_redraw()


func _draw() -> void:
	var c := center_local
	# Soft outer thumb ring
	draw_circle(c, BASE_RADIUS, Color("13365166"))
	draw_arc(c, BASE_RADIUS, 0.0, TAU, 40, Color("fff9e4aa"), 2.6, true)
	draw_arc(c, BASE_RADIUS * 0.48, 0.0, TAU, 28, Color("fff9e43a"), 1.5, true)
	# Subtle directional tick dots (Up/Down/Left/Right)
	for d in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		draw_circle(c + d * (BASE_RADIUS - 12.0), 3.2, Color("ffdc7399"))
	# Tactile inner thumb knob
	var kp := c + knob_offset
	var active := touch_index >= 0
	draw_circle(kp, KNOB_RADIUS + 3.0, Color("0b203366"))
	draw_circle(kp, KNOB_RADIUS, Color("ffdc73ee") if active else Color("fff4d4cc"))
	draw_arc(kp, KNOB_RADIUS, 0.0, TAU, 28, Color("ffffffdd"), 2.0, true)

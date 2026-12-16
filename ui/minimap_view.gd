extends Control
class_name MinimapView

## Real-time HUD Minimap centered on the player's world XZ coordinates.
## Click anywhere on the minimap to open the full 12-region World Map.

const Layout = preload("res://world/world_layout.gd")

signal map_clicked

const VIEW_RADIUS_M := 215.0

var player_xz: Vector2 = Vector2(-145.0, 255.0)
var player_yaw: float = 0.0
var camera_orbit: float = 0.0
var font_bold: Font
var town


func setup(bold_font: Font) -> void:
	font_bold = bold_font
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	queue_redraw()


func update_pose(xz: Vector2, yaw: float, cam_orbit: float) -> void:
	if xz.distance_squared_to(player_xz) > 0.04 or absf(yaw - player_yaw) > 0.02 or absf(cam_orbit - camera_orbit) > 0.02:
		player_xz = xz
		player_yaw = yaw
		camera_orbit = cam_orbit
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		map_clicked.emit()


var towns: SubViewport
var whole: SubViewport

# Bake both static layers once. Movement only changes the crop and heading overlay.
func _plate(is_town: bool) -> SubViewport:
	var layer=SubViewport.new()
	layer.disable_3d=true
	layer.size=Vector2i(352,352) if is_town else Vector2i(576,576)
	layer.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(layer)
	var canvas=Node2D.new()
	layer.add_child(canvas)
	canvas.draw.connect(_paint_town.bind(canvas) if is_town else _paint_world.bind(canvas))
	return layer

func _w2m(w:Vector2) -> Vector2:
	return Vector2(288,288)+w*_r2m(1.)

func _r2m(r:float) -> float:
	return r*73./VIEW_RADIUS_M

func _paint_world(canvas:Node2D):
	var rect=Rect2(0,0,576,576)
	canvas.draw_rect(rect,Color("155275"))
	# Continent polygon
	var land_pts := PackedVector2Array()
	for p in Layout.CONTINENT_OUTLINE:
		land_pts.append(_w2m(p))
	canvas.draw_colored_polygon(land_pts, Color("84c06a"))

	# Offshore islets
	for isl in Layout.OFFSHORE_ISLETS:
		canvas.draw_circle(_w2m(isl["center"]), _r2m(isl["radius"]), isl["color"])

	# Ground region washes
	for r in Layout.REGIONS:
		if r["is_sky"]:
			continue
		var c := _w2m(r["center"])
		var col: Color = r["color"]
		canvas.draw_circle(c, _r2m(float(r["radius"]) * 0.65), Color(col.r, col.g, col.b, 0.55))

	# Lake & Moat
	canvas.draw_circle(_w2m(Vector2(-270.0, -150.0)), _r2m(74.0), Color("42c5e6"))
	canvas.draw_arc(_w2m(Vector2(0.0, -35.0)), _r2m(62.0), 0, TAU, 32, Color("58d5f0"), 2.5, true)

	# Rivers
	for rv in Layout.RIVERS:
		var pts := PackedVector2Array()
		for p in rv["points"]:
			pts.append(_w2m(p))
		canvas.draw_polyline(pts, rv["color"], 2.2, true)

	# Roads & Bridges
	for rd in Layout.ROADS:
		var pts := PackedVector2Array()
		for p in rd["points"]:
			pts.append(_w2m(p))
		canvas.draw_polyline(pts, Color("fff0c4d0"), 2.0 if rd["main"] else 1.3, true)
	for br in Layout.BRIDGES:
		canvas.draw_circle(_w2m(br["pos"]), 2.8, Color("ffd275"))

	# Region pins
	for r in Layout.REGIONS:
		if r["is_sky"]:
			continue
		var rc := _w2m(r["center"])
		if rect.grow(8).has_point(rc):
			canvas.draw_circle(rc, 3.6, Color("133046"))
			canvas.draw_circle(rc, 2.4, r["accent"])


func _paint_town(canvas:Node2D):
	var c=Vector2(176,176)
	canvas.draw_rect(Rect2(0,0,352,352),Color("589575"))
	for x in [0,-19,17]:
		canvas.draw_line(c+Vector2(x,-36)*2.17,c+Vector2(x,36)*2.17,Color("ebc997"),15. if x==0 else 7.)
	for y in [2,-18,16]:
		canvas.draw_line(c+Vector2(-36,y)*2.17,c+Vector2(36,y)*2.17,Color("ebc997"),9.)
	canvas.draw_circle(c+Vector2(0,-4.34),19.,Color("ffe1ab"))
	canvas.draw_circle(c+Vector2(0,-4.34),6.,Color("389fcb"))
	canvas.draw_circle(c+Vector2(-18,10)*2.17,8.,Color("65d8ed"))
	for b in town.bounds:
		if b[1].x<1.6 or b[1].y<1.: continue
		if b[0]==Vector2(-18,10) or b[0]==Vector2(0,-2): continue
		canvas.draw_set_transform(c+b[0]*2.17,-b[2])
		var rect=Rect2(-b[1]*2.17,b[1]*4.34)
		canvas.draw_rect(rect,Color("b76551") if b[0].x>0 else Color("18636f"))
		canvas.draw_rect(rect,Color("ffeabd"),false,.85)
	canvas.draw_set_transform(Vector2.ZERO)
	for i in [1,2,3,4,6,7,8,9]:
		var p=town.STOPS[i][1]
		var q=c+Vector2(p.x,p.z)*2.17
		canvas.draw_circle(q,3.5,Color("754834"))
		canvas.draw_circle(q,2.6,Color("ffdc62" if i<8 else "93fff6"))

func _draw() -> void:
	var center := size * 0.5
	var origin := Vector2(-145,255)
	if town and player_xz.distance_to(origin)<37:
		if not towns: towns=_plate(true)
		draw_texture(towns.get_texture(),center-Vector2(176,176)+(origin-player_xz)*2.17)
		draw_rect(Rect2(0,size.y-19,size.x,19),Color("17385497"))
	else:
		if not whole: whole=_plate(false)
		draw_texture(whole.get_texture(),center-_w2m(player_xz))
	# Camera view cone
	var look_dir := Vector2(-sin(camera_orbit), -cos(camera_orbit))
	var cone_a := look_dir.rotated(-0.42) * 26.0
	var cone_b := look_dir.rotated(0.42) * 26.0
	draw_colored_polygon(PackedVector2Array([center, center + cone_a, center + cone_b]), Color("fff7c244"))

	# Player directional chevron
	var fwd := Vector2(sin(player_yaw), cos(player_yaw))
	var right := Vector2(fwd.y, -fwd.x)
	var arrow := PackedVector2Array([
		center + fwd * 8.5,
		center - fwd * 5.0 + right * 5.8,
		center - fwd * 2.5,
		center - fwd * 5.0 - right * 5.8,
	])
	draw_colored_polygon(arrow, Color("133046"))
	var inner := PackedVector2Array([
		center + fwd * 6.5,
		center - fwd * 3.6 + right * 4.0,
		center - fwd * 1.6,
		center - fwd * 3.6 - right * 4.0,
	])
	draw_colored_polygon(inner, Color("ffdd5c"))

	# North indicator & click hint
	if font_bold:
		draw_string(font_bold, Vector2(size.x - 20, 16), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ffdf89"))
		draw_string(font_bold, Vector2(6, size.y - 6), "点击展开", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("fffbeec8"))

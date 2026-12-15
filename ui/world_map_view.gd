extends Control
class_name WorldMapView

## Interactive 2D World Concept Map for Starling Isles (星灵群岛).
## Renders the exact 12-region geography, smoothed coastline, hydrology, roads, bridges,
## elevation accents, and floating sky layer from WorldLayout.

const Layout = preload("res://world/world_layout.gd")

signal region_selected(region_data: Dictionary)

var selected_id: String = "starlight_castle"
var hovered_id: String = ""
var player_xz: Vector2 = Vector2(-145.0, 255.0)
var player_yaw: float = 0.0
var map_rect: Rect2 = Rect2(0, 0, 598, 498)
var font_reg: Font
var font_bold: Font


func setup(reg_font: Font, bold_font: Font) -> void:
	font_reg = reg_font
	font_bold = bold_font
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	queue_redraw()


func set_player_pose(xz: Vector2, yaw: float) -> void:
	player_xz = xz
	player_yaw = yaw
	queue_redraw()


func _world_to_canvas(w: Vector2) -> Vector2:
	# Preserve 1:1 aspect ratio inside map_rect centered horizontally.
	var span_px: float = minf(map_rect.size.x, map_rect.size.y) * 0.96
	var origin: Vector2 = map_rect.get_center() - Vector2(span_px, span_px) * 0.5
	var u: float = (w.x + Layout.HALF_SPAN) / Layout.WORLD_SPAN
	var v: float = (w.y + Layout.HALF_SPAN) / Layout.WORLD_SPAN
	return origin + Vector2(u * span_px, v * span_px)


func _world_radius_to_px(r: float) -> float:
	var span_px: float = minf(map_rect.size.x, map_rect.size.y) * 0.96
	return (r / Layout.WORLD_SPAN) * span_px


func _chaikin_closed(pts: Array, iterations: int = 2) -> PackedVector2Array:
	var cur: Array = pts.duplicate()
	for _it in iterations:
		var nxt: Array = []
		var n := cur.size()
		for i in n:
			var a: Vector2 = cur[i]
			var b: Vector2 = cur[(i + 1) % n]
			nxt.append(a.lerp(b, 0.25))
			nxt.append(a.lerp(b, 0.75))
		cur = nxt
	var out := PackedVector2Array()
	for p in cur:
		out.append(_world_to_canvas(p))
	return out


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hit := _pick_region(event.position)
		if hit != hovered_id:
			hovered_id = hit
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _pick_region(event.position)
		if hit != "":
			selected_id = hit
			region_selected.emit(Layout.get_region(hit))
			queue_redraw()


func _pick_region(pt: Vector2) -> String:
	var best_id := ""
	var best_dist := 44.0
	for r in Layout.REGIONS:
		var c := _world_to_canvas(r["center"])
		var d := pt.distance_to(c)
		if d < best_dist:
			best_dist = d
			best_id = r["id"]
	return best_id


func _draw_peak(center: Vector2, sz: float, fill: Color, cap: Color) -> void:
	var tri := PackedVector2Array([
		center + Vector2(0, -sz),
		center + Vector2(-sz * 0.9, sz * 0.6),
		center + Vector2(sz * 0.9, sz * 0.6),
	])
	draw_colored_polygon(tri, fill)
	var top := PackedVector2Array([
		center + Vector2(0, -sz),
		center + Vector2(-sz * 0.36, -sz * 0.34),
		center + Vector2(0, -sz * 0.18),
		center + Vector2(sz * 0.36, -sz * 0.34),
	])
	draw_colored_polygon(top, cap)


func _draw() -> void:
	map_rect = Rect2(Vector2.ZERO, size)
	var min_dim := minf(map_rect.size.x, map_rect.size.y)

	# 1. Ocean background + soft bathymetry glow (clipped cleanly inside control)
	draw_rect(map_rect, Color("154e70"), true)
	draw_circle(map_rect.get_center(), min_dim * 0.56, Color("1b6187"))
	draw_circle(map_rect.get_center(), min_dim * 0.44, Color("23789c"))

	# Subtle 100m chunk grid lines (12x12 chunks)
	for i in range(0, 13):
		var world_val := -Layout.HALF_SPAN + i * 100.0
		var a := _world_to_canvas(Vector2(world_val, -Layout.HALF_SPAN))
		var b := _world_to_canvas(Vector2(world_val, Layout.HALF_SPAN))
		var c := _world_to_canvas(Vector2(-Layout.HALF_SPAN, world_val))
		var d := _world_to_canvas(Vector2(Layout.HALF_SPAN, world_val))
		draw_line(a, b, Color(1, 1, 1, 0.07), 1.0)
		draw_line(c, d, Color(1, 1, 1, 0.07), 1.0)

	# 2. Smoothed continent shallow shelf, beach rim, and lush green landmass
	var shelf_raw: Array = []
	var inner_raw: Array = []
	for p in Layout.CONTINENT_OUTLINE:
		shelf_raw.append(p * 1.065)
		inner_raw.append(p * 0.935)
	draw_colored_polygon(_chaikin_closed(shelf_raw, 2), Color("5ee0d858"))
	draw_colored_polygon(_chaikin_closed(Layout.CONTINENT_OUTLINE, 2), Color("e5d89e"))
	draw_colored_polygon(_chaikin_closed(inner_raw, 2), Color("88c46c"))

	# Offshore coral islets
	for isl in Layout.OFFSHORE_ISLETS:
		var ic := _world_to_canvas(isl["center"])
		var ir := _world_radius_to_px(isl["radius"])
		draw_circle(ic, ir * 1.32, Color("66e5dc52"))
		draw_circle(ic, ir, isl["color"])
		draw_circle(ic, ir * 0.72, isl["color"].lightened(0.08))

	# 3. Ground biome color washes (11 surface regions)
	for r in Layout.REGIONS:
		if r["is_sky"]:
			continue
		var c := _world_to_canvas(r["center"])
		var rad := _world_radius_to_px(r["radius"])
		var col: Color = r["color"]
		draw_circle(c, rad * 0.92, Color(col.r, col.g, col.b, 0.44))
		draw_circle(c, rad * 0.58, Color(col.r, col.g, col.b, 0.72))

	# Stylized highland mountain silhouettes along the Northern barrier ridge
	for mp in [
		[Vector2(-295, -395), 11.0, Color("87b2cf"), Color("ffffff")],
		[Vector2(-215, -345), 13.0, Color("7faac9"), Color("ffffff")],
		[Vector2(-35, -430), 14.0, Color("665a78"), Color("d9cfe6")],
		[Vector2(60, -405), 15.0, Color("5c506e"), Color("e8d8b5")],
		[Vector2(255, -370), 13.0, Color("994430"), Color("ffae4a")],
		[Vector2(335, -325), 11.0, Color("8a3b2a"), Color("ff9340")],
	]:
		_draw_peak(_world_to_canvas(mp[0]), mp[1], mp[2], mp[3])

	# Mirror Moon Lake water body + Moon Islet
	var lake_c := _world_to_canvas(Vector2(-270.0, -150.0))
	var lake_r := _world_radius_to_px(76.0)
	draw_circle(lake_c, lake_r * 1.07, Color("8cf0ff66"))
	draw_circle(lake_c, lake_r, Color("3ec2e6"))
	draw_circle(lake_c, lake_r * 0.28, Color("bfe8b0"))

	# Starlight Castle plateau rim + moat ring
	var castle_c := _world_to_canvas(Vector2(0.0, -35.0))
	draw_circle(castle_c, _world_radius_to_px(76.0), Color("b8b0f055"))
	draw_arc(castle_c, _world_radius_to_px(62.0), 0, TAU, 48, Color("58d5f0"), 4.2, true)

	# 4. Rivers & Lava River
	for rv in Layout.RIVERS:
		var pts := PackedVector2Array()
		for p in rv["points"]:
			pts.append(_world_to_canvas(p))
		draw_polyline(pts, rv["color"], maxf(2.6, rv["width"] * 0.30), true)

	# 5. Roads & Bridges
	for rd in Layout.ROADS:
		var pts := PackedVector2Array()
		for p in rd["points"]:
			pts.append(_world_to_canvas(p))
		var col := Color("fff2ca") if rd["main"] else Color("ebd8a7c4")
		var w := 3.0 if rd["main"] else 1.9
		draw_polyline(pts, Color("5c422c99"), w + 2.0, true)
		draw_polyline(pts, col, w, true)

	for br in Layout.BRIDGES:
		var bc := _world_to_canvas(br["pos"])
		draw_circle(bc, 4.4, Color("7d492c"))
		draw_circle(bc, 2.7, Color("ffd275"))

	# 6. Floating Sky Sanctuary (cloud halo + golden ring above altitude +215m)
	var sky := Layout.get_region("aetherial_sky_sanctuary")
	var sky_c := _world_to_canvas(sky["center"])
	var sky_r := _world_radius_to_px(72.0)
	draw_circle(sky_c + Vector2(0, 6), sky_r * 0.94, Color("1424423c"))
	draw_circle(sky_c, sky_r * 0.90, Color("ffffff44"))
	draw_arc(sky_c, sky_r * 0.90, 0, TAU, 36, Color("ffe78c"), 2.2, true)
	draw_circle(sky_c, sky_r * 0.56, Color("f6efffdc"))

	# 7. Region Pins + Labels
	for r in Layout.REGIONS:
		var c := _world_to_canvas(r["center"])
		var is_sel: bool = r["id"] == selected_id
		var is_hov: bool = r["id"] == hovered_id
		var pin_r := 9.0 if is_sel else (7.5 if is_hov else 6.0)
		if is_sel:
			draw_arc(c, pin_r + 5.5, 0, TAU, 28, Color("fff3a8"), 2.5, true)
		draw_circle(c, pin_r + 2.0, Color("133046"))
		draw_circle(c, pin_r, r["accent"] if is_sel else r["color"].lightened(0.25))
		draw_circle(c, pin_r * 0.42, Color("ffffff"))

		if font_bold:
			var text: String = r["name"]
			var fsize := 13 if is_sel else 12
			var tsize := font_bold.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
			var tx := c.x - tsize.x * 0.5
			var ty := c.y + pin_r + 14.0
			if r["id"] == "aetherial_sky_sanctuary":
				ty = c.y + pin_r + 13.0
			elif r["id"] == "dragonspine_mountains":
				ty = c.y - pin_r - 7.0
			var bg := Rect2(tx - 6, ty - fsize + 1, tsize.x + 12, fsize + 5)
			draw_rect(bg, Color("102c40e0") if not is_sel else Color("ffce58f5"), true)
			draw_string(font_bold, Vector2(tx, ty + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color("133046") if is_sel else Color("fffbee"))

	# 7b. Live Player Position Marker
	var pc := _world_to_canvas(player_xz)
	draw_arc(pc, 10.5, 0, TAU, 24, Color("72ffe2"), 2.4, true)
	var pfwd := Vector2(sin(player_yaw), cos(player_yaw))
	var pright := Vector2(pfwd.y, -pfwd.x)
	var parrow := PackedVector2Array([
		pc + pfwd * 8.5,
		pc - pfwd * 5.0 + pright * 5.6,
		pc - pfwd * 2.2,
		pc - pfwd * 5.0 - pright * 5.6,
	])
	draw_colored_polygon(parrow, Color("102c40"))
	draw_circle(pc, 3.6, Color("ffe266"))

	# 8. Scale bar & Compass Rose
	var scale_start := Vector2(18, map_rect.size.y - 18)
	var px_200m := _world_radius_to_px(200.0)
	draw_line(scale_start, scale_start + Vector2(px_200m, 0), Color("fffbee"), 2.8)
	draw_line(scale_start + Vector2(0, -4), scale_start + Vector2(0, 4), Color("fffbee"), 2.0)
	draw_line(scale_start + Vector2(px_200m, -4), scale_start + Vector2(px_200m, 4), Color("fffbee"), 2.0)
	if font_bold:
		draw_string(font_bold, scale_start + Vector2(4, -8), "200 m (主大陆 1000×1000m · 12×12 分块)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("fffbee"))
		draw_string(font_bold, Vector2(map_rect.size.x - 40, 26), "N ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffdf89"))

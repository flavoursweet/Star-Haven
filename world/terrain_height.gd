extends RefCounted
class_name TerrainHeight

## Deterministic continuous height, biome vertex-color, road, bridge, and slope sampler
## for the 1200m x 1200m Starling Isles open world.
## Coordinates match WorldLayout (X: West->East, Z: North->South, Y: Up, Sea Level = 0.0).

const Layout = preload("res://world/world_layout.gd")

const SEA_LEVEL := 0.0
const LAKE_WATER_Y := 9.5
const MOAT_WATER_Y := 45.5
const WINDBELL_HUB_XZ := Vector2(-145.0, 255.0)
const WINDBELL_HUB_Y := 14.0
const CASTLE_XZ := Vector2(0.0, -35.0)
const CASTLE_PLATEAU_Y := 54.0
const TOWN_XZ := Vector2(0.0, 145.0)
const TOWN_Y := 22.0
const LAKE_XZ := Vector2(-270.0, -150.0)
const VOLCANO_XZ := Vector2(290.0, -345.0)


static func _hash2(ix: int, iz: int) -> float:
	var n := sin(float(ix) * 127.1 + float(iz) * 311.7) * 43758.5453123
	return n - floorf(n)


static func noise2(x: float, z: float) -> float:
	var ix := floori(x)
	var iz := floori(z)
	var fx := x - float(ix)
	var fz := z - float(iz)
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uz := fz * fz * (3.0 - 2.0 * fz)
	var a := _hash2(ix, iz)
	var b := _hash2(ix + 1, iz)
	var c := _hash2(ix, iz + 1)
	var d := _hash2(ix + 1, iz + 1)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)


static func fbm(x: float, z: float) -> float:
	var v := 0.0
	var amp := 0.5
	var freq := 1.0
	for _i in 3:
		v += amp * (noise2(x * freq, z * freq) * 2.0 - 1.0)
		freq *= 2.05
		amp *= 0.5
	return v


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _dist_to_polyline(p: Vector2, pts: Array) -> float:
	var best := INF
	for i in range(pts.size() - 1):
		best = minf(best, _dist_to_segment(p, pts[i], pts[i + 1]))
	return best


static func _signed_dist_continent(p: Vector2) -> float:
	# Positive inside main continent polygon, negative outside.
	var poly: Array = Layout.CONTINENT_OUTLINE
	var n := poly.size()
	var inside := false
	var min_d := INF
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		min_d = minf(min_d, _dist_to_segment(p, a, b))
		if ((a.y > p.y) != (b.y > p.y)):
			var x_cross := (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x
			if p.x < x_cross:
				inside = not inside
	return min_d if inside else -min_d


static func nearest_road_info(p: Vector2) -> Vector2:
	# Returns Vector2(distance_to_centerline, road_half_width)
	var best_d := INF
	var best_w := 3.0
	for rd in Layout.ROADS:
		var d := _dist_to_polyline(p, rd["points"])
		if d < best_d:
			best_d = d
			best_w = float(rd["width"]) * 0.55
	return Vector2(best_d, best_w)


static func sample_bridge_height(x: float, z: float) -> float:
	# Returns bridge deck Y if (x, z) lies on one of the 7 bridges, else -999.0.
	var p := Vector2(x, z)
	for br in Layout.BRIDGES:
		var bc: Vector2 = br["pos"]
		var d := p.distance_to(bc)
		if d < 28.0:
			var ang: float = br["angle"]
			var rel := (p - bc).rotated(-ang)
			var half_len := 24.0 if br["name"] == "星辉吊桥" else 18.0
			var half_wid := 5.2
			if absf(rel.x) <= half_wid and absf(rel.y) <= half_len:
				var end_a := bc + Vector2(0.0, -half_len).rotated(ang)
				var end_b := bc + Vector2(0.0, half_len).rotated(ang)
				var ha := sample_ground_height(end_a.x, end_a.y)
				var hb := sample_ground_height(end_b.x, end_b.y)
				var t := clampf((rel.y + half_len) / (2.0 * half_len), 0.0, 1.0)
				var arch := sin(t * PI) * (3.2 if br["name"] == "樱溪拱桥" else 1.6)
				return maxf(lerpf(ha, hb, t) + arch, SEA_LEVEL + 2.2)
	return -999.0


static func sample_ground_height(x: float, z: float) -> float:
	var p := Vector2(x, z)

	# 1. Continent mask + organic coastline noise
	var coast_n := fbm(x * 0.0085 + 3.1, z * 0.0085 - 2.4) * 32.0
	var sd := _signed_dist_continent(p) + coast_n
	var land_mask := smoothstep(-32.0, 46.0, sd)

	# Offshore islets
	var islet_h := -12.0
	for isl in Layout.OFFSHORE_ISLETS:
		var d_isl := p.distance_to(isl["center"])
		var r_isl: float = isl["radius"]
		var m := 1.0 - smoothstep(r_isl * 0.45, r_isl * 1.25, d_isl)
		if m > 0.001:
			islet_h = maxf(islet_h, lerpf(-6.0, 7.5 + fbm(x * 0.04, z * 0.04) * 2.5, m))

	if land_mask <= 0.001 and islet_h <= -10.0:
		return -10.0

	# 2. Smooth inverse-distance weighted regional base elevation
	var elev_sum := 0.0
	var weight_sum := 0.0001
	for r in Layout.REGIONS:
		if r["is_sky"]:
			continue
		var rc: Vector2 = r["center"]
		var rr: float = r["radius"]
		var d := p.distance_to(rc) / maxf(rr, 40.0)
		var w := 1.0 / (0.18 + pow(d, 2.85))
		elev_sum += float(r["base_elevation"]) * w
		weight_sum += w
	var base_h := elev_sum / weight_sum

	# 3. Macro terrain relief (gentle south, dramatic north ridges)
	var north_factor := smoothstep(-80.0, -390.0, z)
	var ridge := absf(fbm(x * 0.009 + 11.4, z * 0.009 - 7.2))
	var hills := fbm(x * 0.016 - 4.7, z * 0.016 + 8.3)
	var h := base_h + hills * lerpf(5.5, 18.0, north_factor) + ridge * lerpf(3.0, 36.0, north_factor)

	# 4. Signature landscape sculpting
	# 4a. Starlight Castle central highland plateau + surrounding moat trough
	var d_castle := p.distance_to(CASTLE_XZ)
	var castle_flat := 1.0 - smoothstep(42.0, 56.0, d_castle)
	h = lerpf(h, CASTLE_PLATEAU_Y, castle_flat)
	# Moat ring at radius 56..72m all around the castle (crossed by Starlight Drawbridge on the south!)
	var moat_ring := exp(-pow((d_castle - 63.0) / 8.5, 2.0))
	h -= moat_ring * 15.0

	# 4b. Stardew Town gentle terrace + Royal Avenue ramp toward Castle Drawbridge
	var d_town := p.distance_to(TOWN_XZ)
	var town_flat := 1.0 - smoothstep(42.0, 82.0, d_town)
	h = lerpf(h, TOWN_Y + hills * 1.4, town_flat)
	# Smooth ramp corridor connecting Stardew Town (z=145, y=22) up to south abutment of Drawbridge (z=48, y=48)
	if z > 42.0 and z < 155.0 and absf(x) < 26.0:
		var ramp_t := clampf((145.0 - z) / 97.0, 0.0, 1.0)
		var ramp_h := lerpf(TOWN_Y, 47.0, smoothstep(0.0, 1.0, ramp_t))
		var ramp_w := 1.0 - smoothstep(8.5, 24.0, absf(x))
		h = lerpf(h, ramp_h, ramp_w * 0.85)

	# 4c. Windbell Plains starter hub (flat meadow at +14m for seamless V0.2 Windbell heritage)
	var d_wb := p.distance_to(WINDBELL_HUB_XZ)
	var wb_flat := 1.0 - smoothstep(55.0, 76.0, d_wb)
	h = lerpf(h, WINDBELL_HUB_Y, wb_flat)

	# 4d. Mirror Moon Lake depression + central Moon Islet
	var d_lake := p.distance_to(LAKE_XZ)
	var lake_bowl := 1.0 - smoothstep(55.0, 96.0, d_lake)
	h = lerpf(h, 4.2, lake_bowl)
	var moon_islet := 1.0 - smoothstep(16.0, 30.0, d_lake)
	h = lerpf(h, 13.8, moon_islet)

	# 4e. Blazing Caldera volcanic rim & glowing inner crater
	var d_volc := p.distance_to(VOLCANO_XZ)
	var rim_bump := exp(-pow((d_volc - 48.0) / 22.0, 2.0)) * 34.0
	var crater_cut := (1.0 - smoothstep(16.0, 38.0, d_volc)) * 22.0
	h += rim_bump - crater_cut

	# 4f. Coral Coast gentle sandy bay
	var d_coast := p.distance_to(Vector2(180.0, 335.0))
	var coast_flat := 1.0 - smoothstep(55.0, 115.0, d_coast)
	h = lerpf(h, 2.8 + hills * 1.2, coast_flat * 0.72)

	# 4g. Carve gentle river channels (skipping Windbell flat hub)
	if d_wb > 55.0:
		for rv in Layout.RIVERS:
			var dr := _dist_to_polyline(p, rv["points"])
			var rw: float = rv["width"]
			if dr < rw * 1.8:
				var cut := 1.0 - smoothstep(rw * 0.35, rw * 1.6, dr)
				h -= cut * (4.5 if rv["name"] != "熔岩河" else 3.2)

	# Combine coastline falloff with ocean bed and offshore islets
	var final_h := lerpf(-10.0, maxf(h, 0.8), land_mask)
	final_h = maxf(final_h, islet_h)
	return final_h


static func sample_height(x: float, z: float) -> float:
	var g := sample_ground_height(x, z)
	var b := sample_bridge_height(x, z)
	return maxf(g, b)


static func sample_normal(x: float, z: float, step: float = 1.5) -> Vector3:
	var hl := sample_ground_height(x - step, z)
	var hr := sample_ground_height(x + step, z)
	var hd := sample_ground_height(x, z - step)
	var hu := sample_ground_height(x, z + step)
	return Vector3(hl - hr, 2.0 * step, hd - hu).normalized()


static func sample_color(x: float, z: float, h: float) -> Color:
	var p := Vector2(x, z)
	# Smooth biome palette interpolation
	var r_acc := 0.0
	var g_acc := 0.0
	var b_acc := 0.0
	var w_sum := 0.0001
	for r in Layout.REGIONS:
		if r["is_sky"]:
			continue
		var rc: Vector2 = r["center"]
		var rr: float = r["radius"]
		var d := p.distance_to(rc) / maxf(rr, 40.0)
		var w := 1.0 / (0.12 + pow(d, 3.2))
		var col: Color = _biome_ground_color(r["id"])
		r_acc += col.r * w
		g_acc += col.g * w
		b_acc += col.b * w
		w_sum += w
	var base := Color(r_acc / w_sum, g_acc / w_sum, b_acc / w_sum, 1.0)

	# High alpine snow cap on peaks > 95m in north-west/north
	if h > 90.0 and x < 165.0 and z < -220.0:
		base = base.lerp(Color("edf7ff"), smoothstep(90.0, 122.0, h))
	# Volcanic glowing ash/basalt tint near caldera
	if p.distance_to(VOLCANO_XZ) < 95.0 and h > 68.0:
		base = base.lerp(Color("4c3b3d"), 0.55)

	# Castle white stone courtyard paving
	var d_castle := p.distance_to(CASTLE_XZ)
	if d_castle < 48.0:
		base = base.lerp(Color("c9c2b5"), 1.0 - smoothstep(34.0, 48.0, d_castle))

	# Stardew Town cobblestone plaza
	var d_town := p.distance_to(TOWN_XZ)
	if d_town < 44.0:
		base = base.lerp(Color("c8b38d"), (1.0 - smoothstep(26.0, 44.0, d_town)) * 0.82)

	# Warm dirt/cobble road paint along WorldLayout.ROADS
	var rinfo := nearest_road_info(p)
	if rinfo.x < rinfo.y + 3.5:
		var road_m := 1.0 - smoothstep(rinfo.y * 0.72, rinfo.y + 2.8, rinfo.x)
		var road_col := Color("cfa465") if z > -180.0 else Color("93887b")
		base = base.lerp(road_col, road_m * 0.88)

	return base


static func _biome_ground_color(region_id: String) -> Color:
	match region_id:
		"starlight_castle": return Color("5da84d")
		"stardew_town": return Color("53a342")
		"windbell_plains": return Color("479c3b")
		"glimmerwood_forest": return Color("21664c")
		"mirror_moon_lake": return Color("3a8d63")
		"sakurafall_valley": return Color("68a85a")
		"coral_coast": return Color("d4b66c")
		"starry_ruins": return Color("4c5e91")
		"everfrost_peaks": return Color("bad9ee")
		"blazing_caldera": return Color("5c352e")
		"dragonspine_mountains": return Color("595469")
		_: return Color("479c3b")


static func is_walkable_xz(x: float, z: float) -> bool:
	if absf(x) > Layout.HALF_SPAN - 12.0 or absf(z) > Layout.HALF_SPAN - 12.0:
		return false
	if sample_bridge_height(x, z) > -500.0:
		return true
	var h := sample_ground_height(x, z)
	if h < SEA_LEVEL + 0.35:
		return false
	# Prevent walking into deep Mirror Moon Lake water (except Moon Islet)
	if Vector2(x, z).distance_to(LAKE_XZ) < 76.0 and h < LAKE_WATER_Y - 0.15:
		return false
	# Prevent walking into deep Castle Moat water
	var d_c := Vector2(x, z).distance_to(CASTLE_XZ)
	if d_c > 54.0 and d_c < 71.0 and h < MOAT_WATER_Y - 0.2:
		return false
	var n := sample_normal(x, z)
	return n.y >= 0.54

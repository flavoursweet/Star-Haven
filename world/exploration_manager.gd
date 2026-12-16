extends RefCounted
class_name ExplorationManager

## Manages dense Phase 2 exploration points across the Benchmark Trio
## (Windbell Plains + Stardew Town + Starlight Castle exterior):
## - 10-20s rhythm: Starlight Mana Crystal clusters along roads & meadows
## - 30-60s rhythm: Hidden Treasure Chests & Scenic Vista Points
## All points use deterministic IDs registered in WorldRegistry for save & future multiplayer sync.

const Height = preload("res://world/terrain_height.gd")

const CHEST_SCENE_PATH := "res://assets/models/phase2/explore_chest.glb"
const CRYSTAL_SCENE_PATH := "res://assets/models/phase2/explore_crystal.glb"
const STELE_SCENE_PATH := "res://assets/models/windbell/stele.glb"
const PAINTED_SHADER = preload("res://shaders/painted.gdshader")

## Persistent exploration records. Only nearby records need a 3D node.
const POINTS := [
	{"id": "wb25_00", "kind": "chest", "region": "windbell_plains", "yaw": 0.3, "title": "钟楼背街", "reward": "守钟人每天都把钥匙藏在花盆里。","xz": Vector2(-146,238)},
	{"id": "wb25_01", "kind": "chest", "region": "windbell_plains", "yaw": 0.3, "title": "樱树小巷", "reward": "有人把粉色的耳朵画在了树干上。","xz": Vector2(-156,260)},
	{"id": "wb25_02", "kind": "chest", "region": "windbell_plains", "yaw": 0.3, "title": "红棚后巷", "reward": "果商给路过的星灵留了一篮甜梨。","xz": Vector2(-134,261)},
	{"id": "wb25_03", "kind": "chest", "region": "windbell_plains", "yaw": 0.3, "title": "西巷转角", "reward": "沿着花房的墙走，能听见风车的歌。","xz": Vector2(-167,253)},
	{"id": "wb25_04", "kind": "chest", "region": "windbell_plains", "yaw": 0.3, "title": "南门旧木箱", "reward": "箱底有一张南门落成那天的合影。","xz": Vector2(-139,281)},
	{"id": "wb25_05", "kind": "crystal", "region": "windbell_plains", "yaw": 0.3, "title": "蓝顶小屋", "reward": "发现一枚星光碎片。","xz": Vector2(-141,236)},
	{"id": "wb25_06", "kind": "crystal", "region": "windbell_plains", "yaw": 0.3, "title": "温室花露", "reward": "薄荷叶上凝着一滴青色的光。","xz": Vector2(-161,256)},
	{"id": "wb25_07", "kind": "crystal", "region": "windbell_plains", "yaw": 0.3, "title": "追球草坪", "reward": "草坪边的星晶映出了金铃的倒影。","xz": Vector2(-128,263)},
	{"id": "wb25_08", "kind": "crystal", "region": "windbell_plains", "yaw": 0.3, "title": "西街石径", "reward": "一串小脚印消失在池边。","xz": Vector2(-165,272)},
	{"id": "wb25_09", "kind": "crystal", "region": "windbell_plains", "yaw": 0.3, "title": "晨光路口", "reward": "正午，钟楼的影子会碰到这块石头。","xz": Vector2(-143,246)},
	{"id": "wb25_10", "kind": "crystal", "region": "windbell_plains", "yaw": 0.3, "title": "北坡薄荷", "reward": "风里飘着淡淡的薄荷香。","xz": Vector2(-157,236)},
	{"id": "wb25_11", "kind": "vista", "region": "windbell_plains", "yaw": 0.3, "title": "睡莲池畔", "reward": "泡泡鲸喜欢在这里吹泡泡。","xz": Vector2(-163,260)},
	{"id": "wb25_12", "kind": "vista", "region": "windbell_plains", "yaw": 0.3, "title": "金铃回廊", "reward": "传说金铃的翅膀能把愿望带到城堡。","xz": Vector2(-147,275)},
	{"id": "wb25_13", "kind": "vista", "region": "windbell_plains", "yaw": 0.3, "title": "小镇北门", "reward": "翻过缓坡就是通往星露的路。","xz": Vector2(-146,226)},
	{"id": "wb25_14", "kind": "vista", "region": "windbell_plains", "yaw": 0.3, "title": "果香长街", "reward": "一到傍晚，街角就飘来烤苹果的香味。","xz": Vector2(-133,271)},
	# --- 6 Hidden Treasure Chests ---
	{"id": "chest_wb_hill", "kind": "chest", "region": "windbell_plains", "xz": Vector2(-102.0, 232.0), "yaw": 0.6, "title": "风车坡宝箱", "reward": "星尘 ×30 · 探索经验 +50"},
	{"id": "chest_wb_bridge", "kind": "chest", "region": "windbell_plains", "xz": Vector2(-164.0, 198.0), "yaw": -0.4, "title": "溪桥秘藏宝箱", "reward": "技能残页 ×1 · 星尘 ×25"},
	{"id": "chest_town_alley", "kind": "chest", "region": "stardew_town", "xz": Vector2(31.0, 152.0), "yaw": -1.2, "title": "集市后巷宝箱", "reward": "星露果篮 ×2 · 金币 ×80"},
	{"id": "chest_town_west", "kind": "chest", "region": "stardew_town", "xz": Vector2(-34.0, 128.0), "yaw": 0.9, "title": "小镇西林宝箱", "reward": "星灵亲密糖果 ×3"},
	{"id": "chest_castle_east", "kind": "chest", "region": "starlight_castle", "xz": Vector2(26.0, -18.0), "yaw": -0.8, "title": "城堡东庭宝箱", "reward": "星辉魔晶 ×2 · 稀有蛋线索"},
	{"id": "chest_castle_west", "kind": "chest", "region": "starlight_castle", "xz": Vector2(-24.0, -14.0), "yaw": 0.8, "title": "皇家花园秘匣", "reward": "星辉探索徽章 · 星尘 ×50"},

	# --- 8 Starlight Crystal Gather Nodes (10-20s road & hill rhythm) ---
	{"id": "crystal_wb_road1", "kind": "crystal", "region": "windbell_plains", "xz": Vector2(-118.0, 238.0), "yaw": 0.2, "title": "风铃原星辉晶簇", "reward": "星辉碎晶 ×2"},
	{"id": "crystal_wb_road2", "kind": "crystal", "region": "windbell_plains", "xz": Vector2(-72.0, 196.0), "yaw": 1.1, "title": "牧场路口晶簇", "reward": "星辉碎晶 ×2"},
	{"id": "crystal_town_south", "kind": "crystal", "region": "stardew_town", "xz": Vector2(-24.0, 168.0), "yaw": 0.5, "title": "星露镇口晶簇", "reward": "星露魔尘 ×3"},
	{"id": "crystal_town_east", "kind": "crystal", "region": "stardew_town", "xz": Vector2(36.0, 126.0), "yaw": 2.0, "title": "樱路岔口晶簇", "reward": "星辉碎晶 ×2"},
	{"id": "crystal_avenue_mid", "kind": "crystal", "region": "stardew_town", "xz": Vector2(12.0, 92.0), "yaw": -0.6, "title": "皇家大道星晶", "reward": "星辉碎晶 ×3"},
	{"id": "crystal_avenue_top", "kind": "crystal", "region": "starlight_castle", "xz": Vector2(-11.0, 56.0), "yaw": 0.4, "title": "护城河畔晶簇", "reward": "纯净魔晶 ×1"},
	{"id": "crystal_castle_plaza", "kind": "crystal", "region": "starlight_castle", "xz": Vector2(14.0, -10.0), "yaw": 1.5, "title": "星辉庭院晶簇", "reward": "纯净魔晶 ×2"},
	{"id": "crystal_wb_south", "kind": "crystal", "region": "windbell_plains", "xz": Vector2(-178.0, 272.0), "yaw": 2.4, "title": "南坡风铃晶簇", "reward": "星辉碎晶 ×2"},

	# --- 4 Scenic Vista / Lore Points (30-60s POI rhythm) ---
	{"id": "vista_wb_mill", "kind": "vista", "region": "windbell_plains", "xz": Vector2(-95.0, 224.0), "yaw": 0.0, "title": "风铃原观景点", "reward": "极目北望，可见星露小镇与星辉城堡的童话轮廓！"},
	{"id": "vista_town_arch", "kind": "vista", "region": "stardew_town", "xz": Vector2(0.0, 114.0), "yaw": 0.0, "title": "星露北门星辉拱门", "reward": "沿着皇家大道一路向北，即可跨越吊桥抵达星辉城堡。"},
	{"id": "vista_castle_bridge", "kind": "vista", "region": "starlight_castle", "xz": Vector2(0.0, 38.0), "yaw": 0.0, "title": "星辉吊桥观景台", "reward": "碧蓝护城河环绕高地，远处雪山与巨龙山脉尽收眼底。"},
	{"id": "vista_castle_gate", "kind": "vista", "region": "starlight_castle", "xz": Vector2(0.0, -18.0), "yaw": 0.0, "title": "星辉城堡喷泉广场", "reward": "【箱庭预留】魔法学院、皇家图书馆与观星台将在后续开放！"},
]

var root: Node3D
var nodes: Dictionary = {}
var collected_ids: Array[String] = []
var chest_scene: PackedScene
var crystal_scene: PackedScene
var stele_scene: PackedScene
var stele_mat: ShaderMaterial


func build(parent: Node3D, registry: WorldRegistry, saved_ids: Array) -> void:
	collected_ids.clear()
	for s in saved_ids:
		if s is String and s not in collected_ids:
			collected_ids.append(s)

	chest_scene = load(CHEST_SCENE_PATH) as PackedScene
	crystal_scene = load(CRYSTAL_SCENE_PATH) as PackedScene
	stele_scene = load(STELE_SCENE_PATH) as PackedScene
	stele_mat = ShaderMaterial.new()
	stele_mat.shader = PAINTED_SHADER

	root = Node3D.new()
	root.name = "Phase2ExplorationPoints"
	parent.add_child(root)

	for pt in POINTS:
		var id: String = pt["id"]
		var xz: Vector2 = pt["xz"]
		var y := Height.sample_height(xz.x, xz.y)
		var pos := Vector3(xz.x, y, xz.y)
		var done := id in collected_ids

		registry.register_entity(id, pt["kind"], pt["region"], pos, {"state": "collected" if done else "active", "title": pt["title"]})

		nodes[id] = {"node": null, "data": pt, "pos": pos}

var nearby_ids: Array[String] = []
var last_focus := Vector3.INF
var draw_distance := 42.0

func update_area(pos: Vector3, force := false) -> void:
	if not force and last_focus.distance_squared_to(pos)<9.: return
	last_focus=pos
	nearby_ids.clear()
	for id in nodes:
		var entry: Dictionary = nodes[id]
		var loaded: bool = entry.node != null
		var range_m := draw_distance + (6. if loaded else 0.)
		if pos.distance_squared_to(entry.pos)>range_m*range_m:
			if loaded:
				entry.node.hide()
				entry.node.queue_free()
				entry.node=null
			continue
		if not loaded: entry.node = _spawn_point(entry.data,entry.pos)
		nearby_ids.append(id)

func _spawn_point(pt: Dictionary,pos: Vector3) -> Node3D:
	var id: String=pt.id
	var done := id in collected_ids
	var holder := Node3D.new()
	holder.name = "Explore_" + id
	holder.position = pos
	holder.rotation.y = float(pt["yaw"])
	root.add_child(holder)

	if pt["kind"] == "chest" and chest_scene:
		var inst := chest_scene.instantiate()
		inst.scale = Vector3.ONE * 1.15
		holder.add_child(inst)
		if done:
			var lid := inst.find_child("ChestLid", true, false)
			if lid:
				lid.rotation.x = -1.75
	elif pt["kind"] == "crystal" and crystal_scene:
		var inst := crystal_scene.instantiate()
		inst.scale = Vector3.ONE * 0.95
		holder.add_child(inst)
		if done:
			holder.visible = false
	elif pt["kind"] == "vista":
		# Carved fairytale stone vista stele (Blender GLB) cradling a floating star crystal
		if stele_scene:
			var st_inst := stele_scene.instantiate()
			for m in st_inst.find_children("*", "MeshInstance3D", true, false):
				m.material_override = stele_mat
				m.visibility_range_end = 155
			holder.add_child(st_inst)
		else:
			var post := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.bottom_radius = 0.28
			cyl.top_radius = 0.22
			cyl.height = 1.6
			post.mesh = cyl
			post.position = Vector3(0, 0.8, 0)
			holder.add_child(post)

		var gem := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.28
		sph.height = 0.64
		sph.radial_segments = 6
		sph.rings = 2
		gem.mesh = sph
		gem.position = Vector3(0, 2.05, 0)
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color("7cf5d8") if done else Color("ffdf6b")
		gmat.emission_enabled = true
		gmat.emission = gmat.albedo_color
		gmat.emission_energy_multiplier = 1.45
		gem.material_override = gmat
		gem.name = "VistaGem"
		holder.add_child(gem)

	return holder


func pick_at_screen(camera: Camera3D, screen_pos: Vector2, hero_pos: Vector3, visible_test: Callable = Callable()) -> String:
	update_area(hero_pos)
	var best_id := ""
	var best_px := 32.0
	for id in nearby_ids:
		if id in collected_ids:
			continue
		var entry: Dictionary = nodes[id]
		var kind: String = entry["data"]["kind"]
		var world_p: Vector3 = entry["pos"] + Vector3.UP * (1.58 if kind=="vista" else (.6 if kind=="chest" else .92))
		if world_p.distance_to(hero_pos) > 58.0:
			continue
		if camera.is_position_behind(world_p):
			continue
		var sp := camera.unproject_position(world_p)
		var d := sp.distance_to(screen_pos)
		if kind=="vista":
			d=minf(d,camera.unproject_position(entry["pos"]+Vector3.UP*2.05).distance_to(screen_pos))
		if d < best_px and (not visible_test.is_valid() or visible_test.call(world_p)):
			best_px = d
			best_id = id
	return best_id


func get_point_pos(id: String) -> Vector3:
	if nodes.has(id):
		return nodes[id]["pos"]
	return Vector3.ZERO


func collect_point(id: String, registry: WorldRegistry) -> Dictionary:
	if not nodes.has(id) or id in collected_ids:
		return {}
	collected_ids.append(id)
	registry.set_entity_state(id, "collected")
	var entry: Dictionary = nodes[id]
	var pt: Dictionary = entry["data"]
	var holder: Node3D = entry["node"]
	if not holder: return pt

	if pt["kind"] == "chest":
		var lid := holder.find_child("ChestLid", true, false)
		if lid:
			var tw := holder.create_tween()
			tw.tween_property(lid, "rotation:x", -1.75, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif pt["kind"] == "crystal":
		var tw := holder.create_tween()
		tw.tween_property(holder, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK)
		tw.tween_callback(holder.hide)
	elif pt["kind"] == "vista":
		var gem := holder.find_child("VistaGem", true, false) as MeshInstance3D
		if gem and gem.material_override is StandardMaterial3D:
			var sm := gem.material_override as StandardMaterial3D
			sm.albedo_color = Color("7cf5d8")
			sm.emission = Color("7cf5d8")
	return pt


func set_dusk(u: float, level: int = 1) -> void:
	if stele_mat:
		stele_mat.set_shader_parameter("dusk", u)
		stele_mat.set_shader_parameter("detail", float(level > 0))


func animate(elapsed: float) -> void:
	for id in nearby_ids:
		var entry: Dictionary = nodes[id]
		var pt: Dictionary = entry["data"]
		var holder: Node3D = entry["node"]
		if not holder.visible:
			continue
		if pt["kind"] == "crystal":
			holder.position.y = entry["pos"].y + sin(elapsed * 2.2 + entry["pos"].x * 0.1) * 0.10
		elif pt["kind"] == "vista":
			var gem := holder.find_child("VistaGem", true, false)
			if gem:
				gem.position.y = 2.05 + sin(elapsed * 2.6 + entry["pos"].z * 0.1) * 0.12
				gem.rotation.y = elapsed * 1.15 + entry["pos"].x * 0.05


func get_total_count() -> int:
	return POINTS.size()


func get_collected_count() -> int:
	return collected_ids.size()

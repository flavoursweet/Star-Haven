extends RefCounted
class_name ContinentBuilder

## Builds and streams the 1200m x 1200m Starling Isles 3D continent:
## - Single lightweight Macro Continent LOD mesh for uninterrupted 1000m horizon sightlines
## - Streamed 100m x 100m high-detail terrain chunks with StaticBody3D raycast collision,
##   fast direct-polygon NavigationRegion3D, and MultiMesh foliage per biome
## - Global stylized Ocean, Mirror Moon Lake, Castle Moat, 7 Bridges, and 12 Region Landmarks

const Layout = preload("res://world/world_layout.gd")
const Height = preload("res://world/terrain_height.gd")
const ChunkMgr = preload("res://world/chunk_manager.gd")

const TERRAIN_SHADER = preload("res://shaders/terrain_blend.gdshader")
const WATER_SHADER = preload("res://shaders/stylized_water.gdshader")
const TOON_SHADER = preload("res://shaders/toon_stylized.gdshader")

const GLB_PATHS := {
	"castle": "res://assets/models/phase2/starlight_castle.glb",
	"fountain": "res://assets/models/phase2/castle_fountain_crystal.glb",
	"drawbridge": "res://assets/models/phase2/castle_drawbridge.glb",
	"cottage_teal": "res://assets/models/phase2/town_cottage_teal.glb",
	"cottage_coral": "res://assets/models/phase2/town_cottage_coral.glb",
	"stall": "res://assets/models/phase2/town_market_stall.glb",
	"arch": "res://assets/models/phase2/town_plaza_arch.glb",
	"windmill": "res://assets/models/windbell/mill.glb",
	"outlying_mill": "res://assets/models/windbell/mill_lite.glb",
	"sails": "res://assets/models/windbell/sails.glb",
	"tree_oak": "res://assets/models/phase2/fairytale_tree_oak.glb",
	"tree_pine": "res://assets/models/phase2/fairytale_tree_pine.glb",
	"lantern": "res://assets/models/phase2/street_lantern.glb",
}

const CHUNK_SUBDIV := 16  # 16x16 quads per 100m chunk = 6.25m vertex spacing (~512 tris/chunk)

var terrain_mat: ShaderMaterial
var water_mat: ShaderMaterial
var toon_mats: Dictionary = {}
var primitive_meshes: Dictionary = {}
var glb_scenes: Dictionary = {}
var world_root: Node3D
var chunks_root: Node3D
var landmarks_root: Node3D
var sky_realm_node: Node3D
var sky_crystal_nodes: Array[Node3D] = []
var town_windmill: Node3D
var town_sails: Node3D
var windmill_blades: Array[Node3D] = []
var active_region := ""
var bridges_node: Node3D


func _init() -> void:
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = TERRAIN_SHADER
	water_mat = ShaderMaterial.new()
	water_mat.shader = WATER_SHADER


func _spawn_glb(parent: Node3D, key: String, pos: Vector3, rot_y: float = 0.0, scl: Vector3 = Vector3.ONE) -> Node3D:
	if not glb_scenes.has(key):
		var path: String = GLB_PATHS[key]
		if not ResourceLoader.exists(path): return null
		glb_scenes[key] = load(path) as PackedScene
	var inst := (glb_scenes[key] as PackedScene).instantiate() as Node3D
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = scl
	parent.add_child(inst)
	return inst


func toon_mat(hex: String, emission_hex: String = "", emission_pow: float = 0.0) -> ShaderMaterial:
	var key := hex + "|" + emission_hex + "|" + str(emission_pow)
	if not toon_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = TOON_SHADER
		m.set_shader_parameter("albedo_color", Color(hex))
		if emission_hex != "":
			m.set_shader_parameter("emission_color", Color(emission_hex))
			m.set_shader_parameter("emission_energy", emission_pow)
		toon_mats[key] = m
	return toon_mats[key]


func _box_mesh() -> BoxMesh:
	if not primitive_meshes.has("box"):
		primitive_meshes["box"] = BoxMesh.new()
	return primitive_meshes["box"]


func _cyl_mesh(r_bot: float, r_top: float, h: float, segs: int = 12) -> CylinderMesh:
	var key := "c_%s_%s_%s_%d" % [snappedf(r_bot, 0.05), snappedf(r_top, 0.05), snappedf(h, 0.05), segs]
	if not primitive_meshes.has(key):
		var m := CylinderMesh.new()
		m.bottom_radius = r_bot
		m.top_radius = r_top
		m.height = h
		m.radial_segments = segs
		primitive_meshes[key] = m
	return primitive_meshes[key]


func _sphere_mesh(segs: int = 12) -> SphereMesh:
	var key := "s_%d" % segs
	if not primitive_meshes.has(key):
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = segs
		m.rings = maxi(4, segs / 2)
		primitive_meshes[key] = m
	return primitive_meshes[key]


func _add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, scl: Vector3, hex: String, rot_y: float = 0.0, em_hex: String = "", em_pow: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scl
	mi.rotation.y = rot_y
	mi.material_override = toon_mat(hex, em_hex, em_pow)
	parent.add_child(mi)
	return mi


func build_global_world(parent: Node3D) -> Node3D:
	world_root = Node3D.new()
	world_root.name = "StarlingContinent"
	parent.add_child(world_root)

	chunks_root = Node3D.new()
	chunks_root.name = "TerrainChunks"
	world_root.add_child(chunks_root)

	landmarks_root = Node3D.new()
	landmarks_root.name = "RegionLandmarks"
	world_root.add_child(landmarks_root)

	_build_macro_continent_lod()
	_build_water_bodies()
	_build_bridges()
	load_region("windbell_plains")
	return world_root


func _build_macro_continent_lod() -> void:
	# Single 48x48 coarse mesh covering 1200x1200m, offset slightly down (-0.85m)
	# so near high-res chunks cover it cleanly while distant mountains stay visible with zero popping.
	var grid_n := 48
	var span := Layout.WORLD_SPAN
	var step := span / float(grid_n)
	var half := Layout.HALF_SPAN

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var verts: Array[Vector3] = []
	var norms: Array[Vector3] = []
	var cols: Array[Color] = []
	verts.resize((grid_n + 1) * (grid_n + 1))
	norms.resize((grid_n + 1) * (grid_n + 1))
	cols.resize((grid_n + 1) * (grid_n + 1))

	for iz in range(grid_n + 1):
		var wz := -half + float(iz) * step
		for ix in range(grid_n + 1):
			var wx := -half + float(ix) * step
			var h := Height.sample_ground_height(wx, wz)
			var idx := iz * (grid_n + 1) + ix
			verts[idx] = Vector3(wx, h - 0.85, wz)
			norms[idx] = Height.sample_normal(wx, wz, 4.0)
			cols[idx] = Height.sample_color(wx, wz, h)

	for iz in grid_n:
		for ix in grid_n:
			var i00 := iz * (grid_n + 1) + ix
			var i10 := i00 + 1
			var i01 := i00 + (grid_n + 1)
			var i11 := i01 + 1
			for idx in [i00, i10, i11, i00, i11, i01]:
				st.set_color(cols[idx])
				st.set_normal(norms[idx])
				st.add_vertex(verts[idx])

	var mi := MeshInstance3D.new()
	mi.name = "MacroContinentLOD"
	mi.mesh = st.commit()
	mi.material_override = terrain_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(mi)


func _build_water_bodies() -> void:
	# 1. Endless surrounding Ocean
	var ocean := MeshInstance3D.new()
	ocean.name = "Ocean"
	var pm := PlaneMesh.new()
	pm.size = Vector2(2200.0, 2200.0)
	pm.subdivide_width = 28
	pm.subdivide_depth = 28
	ocean.mesh = pm
	ocean.position = Vector3(0.0, Height.SEA_LEVEL, 0.0)
	ocean.material_override = water_mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(ocean)

	# 2. Mirror Moon Lake surface
	var lake := MeshInstance3D.new()
	lake.name = "MirrorMoonLakeWater"
	lake.mesh = _cyl_mesh(86.0, 86.0, 0.2, 36)
	lake.position = Vector3(Height.LAKE_XZ.x, Height.LAKE_WATER_Y, Height.LAKE_XZ.y)
	lake.material_override = water_mat
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(lake)

	# 3. Starlight Castle Moat ring
	var moat := MeshInstance3D.new()
	moat.name = "CastleMoatWater"
	var tm := TorusMesh.new()
	tm.inner_radius = 54.0
	tm.outer_radius = 72.0
	tm.rings = 40
	tm.ring_segments = 8
	moat.mesh = tm
	moat.scale = Vector3(1.0, 0.06, 1.0)
	moat.position = Vector3(Height.CASTLE_XZ.x, Height.MOAT_WATER_Y, Height.CASTLE_XZ.y)
	moat.material_override = water_mat
	moat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(moat)

	# 4. Volcanic Lava Crater Pool
	var lava := _add_mesh(
		world_root,
		_cyl_mesh(28.0, 28.0, 0.4, 24),
		Vector3(Height.VOLCANO_XZ.x, Height.sample_ground_height(Height.VOLCANO_XZ.x, Height.VOLCANO_XZ.y) + 3.2, Height.VOLCANO_XZ.y),
		Vector3.ONE,
		"ff6d29",
		0.0,
		"ff8f2e",
		2.1
	)
	lava.name = "VolcanoCalderaLava"
	lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_bridges() -> void:
	bridges_node = Node3D.new()
	bridges_node.name = "Bridges"
	world_root.add_child(bridges_node)

	for br in Layout.BRIDGES:
		var bc: Vector2 = br["pos"]
		var ang: float = br["angle"]
		var half_len := 24.0 if br["name"] == "星辉吊桥" else 18.0
		var deck_w := 8.4 if br["name"] == "星辉吊桥" else 7.2
		var by := Height.sample_bridge_height(bc.x, bc.y)

		var root := Node3D.new()
		root.name = "Bridge_" + br["name"]
		root.position = Vector3(bc.x, by, bc.y)
		root.rotation.y = -ang
		bridges_node.add_child(root)

		if br["name"] == "星辉吊桥" and ResourceLoader.exists(GLB_PATHS.drawbridge):
			_spawn_glb(root, "drawbridge", Vector3.ZERO, 0.0, Vector3.ONE)
		else:
			var deck_col := "dfd8cc" if br["name"] in ["星辉吊桥", "风铃石桥", "樱溪拱桥"] else ("52434c" if br["name"] == "熔岩黑曜桥" else "a97648")
			var rail_col := "ffd46b" if br["name"] == "星辉吊桥" else ("cf5046" if br["name"] == "樱溪拱桥" else "7d5236")
			_add_mesh(root, _box_mesh(), Vector3(0.0, -0.35, 0.0), Vector3(deck_w, 0.7, half_len * 2.0), deck_col)
			for s in [-1.0, 1.0]:
				_add_mesh(root, _box_mesh(), Vector3(s * (deck_w * 0.46), 0.75, 0.0), Vector3(0.45, 1.1, half_len * 2.0), rail_col)
				for p in [-0.85, 0.0, 0.85]:
					_add_mesh(root, _box_mesh(), Vector3(s * (deck_w * 0.46), 1.35, p * half_len), Vector3(0.75, 1.8, 0.75), rail_col)

		# Walkable static collider for raycast click targeting
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(deck_w + 0.6, 1.0, half_len * 2.0 + 2.0)
		cs.shape = shape
		cs.position = Vector3(0.0, -0.5, 0.0)
		sb.add_child(cs)
		root.add_child(sb)


# Keep a shared coarse horizon and crossing surfaces. Regional models and
# animation targets only live while their region is active.
func load_region(id: String) -> void:
	if active_region == id: return
	for node in landmarks_root.get_children():
		landmarks_root.remove_child(node)
		node.queue_free()
	glb_scenes.clear()
	windmill_blades.clear()
	sky_crystal_nodes.clear()
	sky_realm_node = null
	active_region = id
	match id:
		"windbell_plains": _build_windbell_outer_hills()
		"starlight_castle": _build_starlight_castle()
		"stardew_town": _build_stardew_town()
		"glimmerwood_forest": _build_glimmerwood_landmark()
		"mirror_moon_lake": _build_mirror_moon_landmark()
		"sakurafall_valley": _build_sakura_valley_landmark()
		"coral_coast": _build_coral_coast_landmark()
		"starry_ruins": _build_starry_ruins_landmark()
		"everfrost_peaks": _build_everfrost_landmark()
		"blazing_caldera": _build_volcano_landmark()
		"dragonspine_mountains": _build_dragonspine_landmark()
		"aetherial_sky_sanctuary": _build_sky_sanctuary_landmark()
	if id == "stardew_town":
		_spawn_glb(landmarks_root.get_child(0), "castle", Vector3(0, Height.CASTLE_PLATEAU_Y-Height.TOWN_Y, Height.CASTLE_XZ.y-Height.TOWN_XZ.y))

func update_crossings(player: Vector3, tier: int) -> void:
	for bridge in bridges_node.get_children():
		bridge.visible = player.distance_squared_to(bridge.position) < [13225., 25600., 62500.][tier]
	for key in ["MirrorMoonLakeWater","CastleMoatWater","VolcanoCalderaLava"]:
		var water := world_root.get_node(key) as Node3D
		water.visible = player.distance_squared_to(water.position) < 62500.

func _make_region_root(region_id: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Landmark_" + region_id
	n.position = pos
	landmarks_root.add_child(n)
	return n


func _build_starlight_castle() -> void:
	var pos := Vector3(Height.CASTLE_XZ.x, Height.CASTLE_PLATEAU_Y, Height.CASTLE_XZ.y)
	var root := _make_region_root("starlight_castle", pos)

	# High-craft Blender 5.3.1 Starlight Castle exterior + Courtyard Magic Fountain
	var castle := _spawn_glb(root, "castle", Vector3.ZERO, 0.0, Vector3.ONE)
	if castle:
		var fountain := _spawn_glb(root, "fountain", Vector3(0.0, 3.6, 17.5), 0.0, Vector3.ONE)
		if fountain:
			var cryst := fountain.find_child("MagicCrystal", true, false) as Node3D
			if cryst:
				sky_crystal_nodes.append(cryst)
		# Courtyard lanterns & manicured garden trees flanking the fountain plaza
		for lx in [-11.5, 11.5]:
			for lz in [10.0, 24.0]:
				_spawn_glb(root, "lantern", Vector3(lx, 3.6, lz), PI * 0.5 if lx < 0 else -PI * 0.5, Vector3.ONE)
		for gt in [Vector3(-25.0, 3.5, 16.0), Vector3(25.0, 3.5, 16.0), Vector3(-28.0, 3.5, 23.0), Vector3(28.0, 3.5, 23.0)]:
			_spawn_glb(root, "tree_oak", gt, gt.x * 0.2, Vector3.ONE * 0.92)
		return

	# Fallback procedural blockout if GLB missing
	_add_mesh(root, _cyl_mesh(44.0, 42.0, 4.0, 16), Vector3(0, 1.5, 0), Vector3.ONE, "e6e3db")


func _build_stardew_town() -> void:
	var pos := Vector3(Height.TOWN_XZ.x, Height.TOWN_Y, Height.TOWN_XZ.y)
	var root := _make_region_root("stardew_town", pos)

	# Central Star Dew Fountain (scaled Blender magic fountain)
	var town_fountain := _spawn_glb(root, "fountain", Vector3(0.0, 0.0, 0.0), 0.0, Vector3.ONE * 0.62)
	if town_fountain:
		var tc := town_fountain.find_child("MagicCrystal", true, false) as Node3D
		if tc:
			sky_crystal_nodes.append(tc)

	# North Royal Arch framing the avenue up to Starlight Castle
	var arch_y := Height.sample_ground_height(pos.x, pos.z - 31.0) - pos.y
	_spawn_glb(root, "arch", Vector3(0.0, arch_y, -31.0), 0.0, Vector3.ONE)

	# 6 High-Craft Blender Half-Timbered Fairytale Cottages & Shops around Stardew Square
	var houses := [
		[Vector3(-21, 0, -14), 0.42, "cottage_teal", 1.12],
		[Vector3(21, 0, -14), -0.42, "cottage_coral", 1.12],
		[Vector3(-26, 0, 10), 1.05, "cottage_coral", 1.02],
		[Vector3(26, 0, 10), -1.05, "cottage_teal", 1.06],
		[Vector3(-19, 0, 28), 0.55, "cottage_teal", 0.96],
		[Vector3(19, 0, 28), -0.55, "cottage_coral", 0.96],
	]
	for h in houses:
		var hp: Vector3 = h[0]
		var gy := Height.sample_ground_height(pos.x + hp.x, pos.z + hp.z) - pos.y
		_spawn_glb(root, h[2], Vector3(hp.x, gy, hp.z), float(h[1]), Vector3.ONE * float(h[3]))

	# 4 Bustling Fairytale Market Stalls around the fountain square
	for st in [
		[Vector3(-12.5, 0, 4.0), 1.35],
		[Vector3(12.5, 0, 4.0), -1.35],
		[Vector3(-11.5, 0, -12.0), 0.9],
		[Vector3(11.5, 0, -12.0), -0.9],
	]:
		var sp: Vector3 = st[0]
		var sy := Height.sample_ground_height(pos.x + sp.x, pos.z + sp.z) - pos.y
		_spawn_glb(root, "stall", Vector3(sp.x, sy, sp.z), float(st[1]), Vector3.ONE)

	# European Wrought-Iron Street Lanterns lining Stardew Plaza & Royal Avenue up to Castle Drawbridge!
	for lz: float in [-18.0, -40.0, -62.0, -82.0]:
		for sx: float in [-1.0, 1.0]:
			var lx: float = sx * 7.8
			var ly: float = Height.sample_ground_height(pos.x + lx, pos.z + lz) - pos.y
			_spawn_glb(root, "lantern", Vector3(lx, ly, lz), PI * 0.5 if sx < 0 else -PI * 0.5, Vector3.ONE)

	# Sculpted Fairytale Oak Trees framing outer town corners (keeping Royal Avenue vista crystal clear!)
	for tp: Vector3 in [Vector3(-34, 0, -24), Vector3(34, 0, -24), Vector3(-36, 0, 22), Vector3(36, 0, 22)]:
		var ty: float = Height.sample_ground_height(pos.x + tp.x, pos.z + tp.z) - pos.y
		_spawn_glb(root, "tree_oak", Vector3(tp.x, ty, tp.z), tp.x * 0.13, Vector3.ONE * 1.15)


func _build_windbell_outer_hills() -> void:
	# Detailed Blender Windmills with animated rotating sails across Windbell Plains + road lanterns
	var root := _make_region_root("windbell_plains", Vector3(Height.WINDBELL_HUB_XZ.x, 0.0, Height.WINDBELL_HUB_XZ.y))
	for cfg in [
		[Vector2(-23.0, -20.0), 0.65, 1.08],
		[Vector2(44.0, -22.0), -0.55, 1.15],
		[Vector2(18.0, -56.0), -0.25, 0.96],
	]:
		var off: Vector2 = cfg[0]
		if off.x == -23.0 and town_windmill:
			windmill_blades.append(town_sails)
			continue
		var wx: float = Height.WINDBELL_HUB_XZ.x + off.x
		var wz: float = Height.WINDBELL_HUB_XZ.y + off.y
		var wy := Height.sample_ground_height(wx, wz)
		var mill := _spawn_glb(root, "windmill" if off.x == -23.0 else "outlying_mill", Vector3(off.x, wy, off.y), float(cfg[1]), Vector3.ONE * float(cfg[2]))
		if mill:
			if off.x == -23.0: town_windmill=mill
			var bl := _spawn_glb(mill,"sails",Vector3(0,9.4,3.15),0.,Vector3.ONE)
			var timber=ShaderMaterial.new()
			timber.shader=preload("res://shaders/painted.gdshader")
			for part in mill.find_children("*","MeshInstance3D",true,false):
				part.material_override=timber
			if bl:
				windmill_blades.append(bl)
				if off.x == -23.0: town_sails=bl

	# Warm Street Lanterns guiding the road from Windbell Clearing northeast to Stardew Town
	for lpt: Vector2 in [Vector2(24.0, -16.0), Vector2(52.0, -36.0), Vector2(82.0, -58.0), Vector2(108.0, -76.0)]:
		var wx: float = Height.WINDBELL_HUB_XZ.x + lpt.x
		var wz: float = Height.WINDBELL_HUB_XZ.y + lpt.y
		var wy := Height.sample_ground_height(wx, wz)
		_spawn_glb(root, "lantern", Vector3(lpt.x, wy, lpt.y), 0.7, Vector3.ONE)


func _build_glimmerwood_landmark() -> void:
	var c := Vector2(-315.0, 60.0)
	var root := _make_region_root("glimmerwood_forest", Vector3(c.x, Height.sample_ground_height(c.x, c.y), c.y))
	# Great Luminous Ancient Mother Tree + glowing spore mushrooms
	_add_mesh(root, _cyl_mesh(5.5, 3.2, 26.0, 10), Vector3(0, 13.0, 0), Vector3.ONE, "543d36")
	for off in [Vector3(0, 27, 0), Vector3(-9, 23, 5), Vector3(9, 24, -4), Vector3(2, 22, 9)]:
		_add_mesh(root, _sphere_mesh(12), off, Vector3(10.5, 7.2, 10.5), "268068", 0.0, "34d9a8", 0.25)
	for i in 8:
		var a := i * TAU / 8.0
		var mp := Vector3(cos(a) * 16.0, 0.0, sin(a) * 16.0)
		_add_mesh(root, _cyl_mesh(0.6, 0.45, 2.4, 8), mp + Vector3(0, 1.2, 0), Vector3.ONE, "d6f2e8")
		_add_mesh(root, _sphere_mesh(10), mp + Vector3(0, 2.6, 0), Vector3(2.2, 1.1, 2.2), "52f5cc", 0.0, "61ffdb", 1.1)


func _build_mirror_moon_landmark() -> void:
	var c := Height.LAKE_XZ
	var root := _make_region_root("mirror_moon_lake", Vector3(c.x, 13.8, c.y))
	# Moon Islet Pavilion + Crescent Arch
	_add_mesh(root, _cyl_mesh(7.5, 7.0, 1.4, 12), Vector3(0, 0.7, 0), Vector3.ONE, "e0e7ec")
	for i in 6:
		var a := i * TAU / 6.0
		_add_mesh(root, _cyl_mesh(0.45, 0.45, 6.2, 8), Vector3(cos(a) * 5.2, 4.2, sin(a) * 5.2), Vector3.ONE, "f4f7fa")
	_add_mesh(root, _cyl_mesh(7.8, 0.3, 4.6, 12), Vector3(0, 9.2, 0), Vector3.ONE, "4ea8cf")
	var orb := _add_mesh(root, _sphere_mesh(12), Vector3(0, 5.2, 0), Vector3.ONE * 1.4, "d9fbff", 0.0, "9bf0ff", 1.5)
	sky_crystal_nodes.append(orb)


func _build_sakura_valley_landmark() -> void:
	var c := Vector2(235.0, 85.0)
	var root := _make_region_root("sakurafall_valley", Vector3(c.x, Height.sample_ground_height(c.x, c.y), c.y))
	# Vermilion Shrine Pavilion + Giant Cherry Trees + Hot Spring
	_add_mesh(root, _box_mesh(), Vector3(0, 2.6, 0), Vector3(11.0, 5.0, 11.0), "fff4e6")
	_add_mesh(root, _cyl_mesh(9.5, 0.5, 4.5, 4), Vector3(0, 7.2, 0), Vector3.ONE, "cc4a55", PI * 0.25)
	_add_mesh(root, _cyl_mesh(7.0, 7.0, 0.3, 16), Vector3(18.0, 0.2, 10.0), Vector3.ONE, "76e8eb", 0.0, "8af5f7", 0.45)
	for off in [Vector3(-16, 0, -10), Vector3(16, 0, -14), Vector3(-14, 0, 15)]:
		_add_mesh(root, _cyl_mesh(1.1, 0.7, 8.0, 8), off + Vector3(0, 4.0, 0), Vector3.ONE, "6b483d")
		_add_mesh(root, _sphere_mesh(10), off + Vector3(0, 9.5, 0), Vector3(6.8, 4.6, 6.8), "ffb0cb")


func _build_coral_coast_landmark() -> void:
	var c := Vector2(180.0, 335.0)
	var root := _make_region_root("coral_coast", Vector3(c.x, Height.sample_ground_height(c.x, c.y), c.y))
	# Cliffside Striped Lighthouse
	var lh := Vector3(38.0, Height.sample_ground_height(c.x + 38.0, c.y - 12.0) - root.position.y, -12.0)
	_add_mesh(root, _cyl_mesh(4.2, 2.8, 22.0, 12), lh + Vector3(0, 11.0, 0), Vector3.ONE, "fff8ec")
	_add_mesh(root, _cyl_mesh(3.7, 3.3, 4.5, 12), lh + Vector3(0, 8.0, 0), Vector3.ONE, "e05646")
	_add_mesh(root, _cyl_mesh(3.2, 2.9, 4.5, 12), lh + Vector3(0, 16.0, 0), Vector3.ONE, "e05646")
	_add_mesh(root, _cyl_mesh(2.6, 2.6, 3.2, 12), lh + Vector3(0, 23.5, 0), Vector3.ONE, "fff0a3", 0.0, "ffe378", 2.0)
	_add_mesh(root, _cyl_mesh(3.4, 0.2, 3.8, 12), lh + Vector3(0, 26.8, 0), Vector3.ONE, "d6493a")
	# Beached Fairytale Shipwreck hull
	_add_mesh(root, _box_mesh(), Vector3(-16, 1.5, 18), Vector3(13.0, 3.2, 5.2), "8c5b3b", 0.4)
	_add_mesh(root, _cyl_mesh(0.35, 0.25, 12.0, 8), Vector3(-16, 7.0, 18), Vector3.ONE, "6b432b")


func _build_starry_ruins_landmark() -> void:
	var c := Vector2(410.0, -50.0)
	var root := _make_region_root("starry_ruins", Vector3(c.x, Height.sample_ground_height(c.x, c.y), c.y))
	# Astral Stonehenge Ring + Levitating Star Portal Monolith
	for i in 10:
		var a := i * TAU / 10.0
		var ph := 12.0 + float(i % 3) * 4.5
		_add_mesh(root, _box_mesh(), Vector3(cos(a) * 22.0, ph * 0.5, sin(a) * 22.0), Vector3(2.8, ph, 2.8), "7c85b8", -a)
		_add_mesh(root, _box_mesh(), Vector3(cos(a) * 22.0, ph * 0.72, sin(a) * 22.0), Vector3(3.0, 0.7, 3.0), "8be8ff", -a, "7ce4ff", 1.2)
	var obelisk := _add_mesh(root, _cyl_mesh(0.3, 3.2, 12.0, 6), Vector3(0, 14.0, 0), Vector3.ONE, "a8d8ff", 0.0, "8ce6ff", 1.8)
	sky_crystal_nodes.append(obelisk)


func _build_everfrost_landmark() -> void:
	var c := Vector2(-250.0, -365.0)
	var root := _make_region_root("everfrost_peaks", Vector3(c.x, Height.sample_ground_height(c.x, c.y), c.y))
	# Glacial Ice Crystal Spires
	for off in [[Vector3(0, 16, 0), 5.5, 32.0], [Vector3(-15, 11, 8), 3.8, 22.0], [Vector3(14, 12, -10), 4.0, 24.0]]:
		_add_mesh(root, _cyl_mesh(off[1], 0.25, off[2], 6), off[0], Vector3.ONE, "b3ecff", 0.3, "94e4ff", 0.55)


func _build_volcano_landmark() -> void:
	var c := Height.VOLCANO_XZ
	var root := _make_region_root("blazing_caldera", Vector3(c.x, Height.sample_ground_height(c.x, c.y), c.y))
	# Obsidian Spires encircling the Caldera Rim
	for i in 7:
		var a := i * TAU / 7.0
		var r := 44.0
		var wy := Height.sample_ground_height(c.x + cos(a) * r, c.y + sin(a) * r) - root.position.y
		_add_mesh(root, _cyl_mesh(5.0, 0.4, 24.0 + float(i % 3) * 6.0, 6), Vector3(cos(a) * r, wy + 12.0, sin(a) * r), Vector3.ONE, "42323a")
		_add_mesh(root, _cyl_mesh(1.4, 0.3, 18.0, 6), Vector3(cos(a) * (r - 8.0), wy + 6.0, sin(a) * (r - 8.0)), Vector3.ONE, "ff6a26", 0.0, "ff7a29", 1.5)


func _build_dragonspine_landmark() -> void:
	var c := Vector2(20.0, -415.0)
	var root := _make_region_root("dragonspine_mountains", Vector3(c.x, Height.sample_ground_height(c.x, c.y), c.y))
	# Towering Dragon-Spine Crags & Ancient Dragon Nest Ring
	for off in [[Vector3(0, 24, -12), 14.0, 48.0], [Vector3(-28, 19, 4), 11.0, 38.0], [Vector3(26, 21, 6), 12.0, 42.0]]:
		_add_mesh(root, _cyl_mesh(off[1], 0.6, off[2], 7), off[0], Vector3.ONE, "635b73")
	_add_mesh(root, _cyl_mesh(14.0, 13.0, 2.0, 14), Vector3(0, 2.0, 18.0), Vector3.ONE, "8a7d94")


func _build_sky_sanctuary_landmark() -> void:
	var sky := Layout.get_region("aetherial_sky_sanctuary")
	var c: Vector2 = sky["center"]
	sky_realm_node = _make_region_root("aetherial_sky_sanctuary", Vector3(c.x, float(sky["base_elevation"]), c.y))

	# Main Floating Sanctuary Island (inverted crystal mountain cone + marble terrace + golden temple)
	_add_mesh(sky_realm_node, _cyl_mesh(1.2, 46.0, 34.0, 12), Vector3(0, -17.0, 0), Vector3.ONE, "b8b4d8")
	_add_mesh(sky_realm_node, _cyl_mesh(48.0, 45.0, 5.0, 16), Vector3(0, 2.5, 0), Vector3.ONE, "faf5ff")
	_add_mesh(sky_realm_node, _cyl_mesh(28.0, 26.0, 3.0, 16), Vector3(0, 6.5, 0), Vector3.ONE, "fff6da")
	# Golden Colonnade Halo + Central Spire
	for i in 12:
		var a := i * TAU / 12.0
		_add_mesh(sky_realm_node, _cyl_mesh(1.1, 1.0, 18.0, 8), Vector3(cos(a) * 22.0, 16.0, sin(a) * 22.0), Vector3.ONE, "fff8eb")
	_add_mesh(sky_realm_node, _cyl_mesh(8.0, 0.3, 32.0, 8), Vector3(0, 24.0, 0), Vector3.ONE, "ffe585", 0.0, "ffe894", 1.1)

	# 4 Orbiting Satellite Floating Islets
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		var p := Vector3(cos(a) * 74.0, -6.0 + float(i % 2) * 14.0, sin(a) * 74.0)
		_add_mesh(sky_realm_node, _cyl_mesh(0.8, 16.0, 16.0, 8), p + Vector3(0, -8.0, 0), Vector3.ONE, "c9c2e8")
		_add_mesh(sky_realm_node, _cyl_mesh(16.5, 16.0, 2.5, 10), p + Vector3(0, 1.2, 0), Vector3.ONE, "f7f2ff")


func build_chunk(coord: Vector2i, grass_density: float = 0.75) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [coord.x, coord.y]
	chunks_root.add_child(chunk)

	var x0 := float(coord.x) * ChunkMgr.CHUNK_SIZE
	var z0 := float(coord.y) * ChunkMgr.CHUNK_SIZE
	var step := ChunkMgr.CHUNK_SIZE / float(CHUNK_SUBDIV)
	var stride := CHUNK_SUBDIV + 1

	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	verts.resize(stride * stride)
	norms.resize(stride * stride)
	cols.resize(stride * stride)

	var any_land := false
	for iz in range(stride):
		var wz := z0 + float(iz) * step
		for ix in range(stride):
			var wx := x0 + float(ix) * step
			var h := Height.sample_ground_height(wx, wz)
			if h > Height.SEA_LEVEL - 1.5:
				any_land = true
			var idx := iz * stride + ix
			verts[idx] = Vector3(wx, h, wz)
			norms[idx] = Height.sample_normal(wx, wz, 2.0)
			cols[idx] = Height.sample_color(wx, wz, h)

	if not any_land:
		return chunk

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var nav_verts := PackedVector3Array()
	var nav_polys: Array[PackedInt32Array] = []

	for iz in CHUNK_SUBDIV:
		for ix in CHUNK_SUBDIV:
			var i00 := iz * stride + ix
			var i10 := i00 + 1
			var i01 := i00 + stride
			var i11 := i01 + 1

			for tri in [[i00, i10, i11], [i00, i11, i01]]:
				for k in tri:
					st.set_color(cols[k])
					st.set_normal(norms[k])
					st.add_vertex(verts[k])

				var v0 := verts[tri[0]]
				var v1 := verts[tri[1]]
				var v2 := verts[tri[2]]
				var avg_y := (v0.y + v1.y + v2.y) / 3.0
				var avg_ny := (norms[tri[0]].y + norms[tri[1]].y + norms[tri[2]].y) / 3.0
				if avg_y > Height.SEA_LEVEL + 0.35 and avg_ny >= 0.56:
					var base_i := nav_verts.size()
					nav_verts.append(v0)
					nav_verts.append(v1)
					nav_verts.append(v2)
					nav_polys.append(PackedInt32Array([base_i, base_i + 1, base_i + 2]))

	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = terrain_mat
	chunk.add_child(mi)

	# Physics trimesh for accurate 3D raycast click-to-move
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	chunk.add_child(sb)

	# Lightweight direct-polygon NavigationRegion3D (zero Recast bake stutter on WebGL 2)
	if not nav_polys.is_empty():
		var nav_mesh := NavigationMesh.new()
		nav_mesh.vertices = nav_verts
		for poly in nav_polys:
			nav_mesh.add_polygon(poly)
		var nav_reg := NavigationRegion3D.new()
		nav_reg.navigation_mesh = nav_mesh
		chunk.add_child(nav_reg)

	# Batched MultiMesh stylized trees per chunk (fast WebGL 2 Draw Calls)
	_populate_chunk_foliage(chunk, coord, x0, z0, grass_density)
	return chunk


func _populate_chunk_foliage(chunk: Node3D, coord: Vector2i, x0: float, z0: float, density: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(coord)
	var use_glb_trees := density > 0.8 and ResourceLoader.exists(GLB_PATHS.tree_oak) and Vector2(x0 + 50.0, z0 + 50.0).distance_to(Vector2(-45.0, 120.0)) < 310.0
	var attempts := int(roundf((15.0 if use_glb_trees else 28.0) * clampf(density, 0.3, 1.0)))

	var trunks: Array[Transform3D] = []
	var canopies: Array[Transform3D] = []
	var canopy_colors: Array[Color] = []

	for _i in attempts:
		var wx := x0 + rng.randf() * ChunkMgr.CHUNK_SIZE
		var wz := z0 + rng.randf() * ChunkMgr.CHUNK_SIZE
		var p2 := Vector2(wx, wz)

		# Keep starter Windbell hub, Castle courtyard, Town plaza, Royal Avenue vista, and roads clear!
		if p2.distance_to(Height.WINDBELL_HUB_XZ) < 53.0:
			continue
		if p2.distance_to(Height.CASTLE_XZ) < 82.0:
			continue
		if p2.distance_to(Height.TOWN_XZ) < 58.0:
			continue
		if absf(wx) < 22.0 and wz > -40.0 and wz < 210.0:
			continue
		var rinfo := Height.nearest_road_info(p2)
		if rinfo.x < rinfo.y + 5.5:
			continue

		var h := Height.sample_ground_height(wx, wz)
		if h < 1.8 or h > 118.0:
			continue
		if Height.sample_normal(wx, wz).y < 0.78:
			continue

		var reg := Layout.get_region_at_xz(p2)
		var rid: String = reg["id"]
		if rid in ["blazing_caldera", "dragonspine_mountains", "starry_ruins"]:
			continue

		if use_glb_trees and rid in ["windbell_plains", "stardew_town", "starlight_castle"]:
			var key := "tree_oak" if rng.randf() > 0.34 else "tree_pine"
			var sc := rng.randf_range(0.95, 1.48)
			_spawn_glb(chunk, key, Vector3(wx, h - 0.12, wz), rng.randf() * TAU, Vector3.ONE * sc)
			continue

		var s := rng.randf_range(0.85, 1.65)
		if rid == "glimmerwood_forest":
			s *= 1.55

		var t_tr := Transform3D(Basis.IDENTITY.scaled(Vector3(s, s * 1.15, s)), Vector3(wx, h + 1.9 * s, wz))
		var c_tr := Transform3D(Basis.IDENTITY.scaled(Vector3(s * 2.1, s * 1.9, s * 2.1)), Vector3(wx, h + 4.4 * s, wz))
		trunks.append(t_tr)
		canopies.append(c_tr)

		match rid:
			"sakurafall_valley":
				canopy_colors.append(Color("ffb3cd") if rng.randf() > 0.25 else Color("ff93b8"))
			"everfrost_peaks":
				canopy_colors.append(Color("c7ebff") if rng.randf() > 0.35 else Color("4a8a8e"))
			"glimmerwood_forest":
				canopy_colors.append(Color("227d6b") if rng.randf() > 0.3 else Color("3fb592"))
			"coral_coast":
				canopy_colors.append(Color("5ebd58"))
			_:
				canopy_colors.append(Color("4da852") if rng.randf() > 0.4 else Color("77c24e"))

	if trunks.is_empty():
		return

	var mm_trunk := MultiMesh.new()
	mm_trunk.transform_format = MultiMesh.TRANSFORM_3D
	mm_trunk.mesh = _cyl_mesh(0.42, 0.24, 3.8, 7)
	mm_trunk.instance_count = trunks.size()
	for i in trunks.size():
		mm_trunk.set_instance_transform(i, trunks[i])
	var mmi_t := MultiMeshInstance3D.new()
	mmi_t.multimesh = mm_trunk
	mmi_t.material_override = toon_mat("734c3b")
	chunk.add_child(mmi_t)

	var mm_canopy := MultiMesh.new()
	mm_canopy.transform_format = MultiMesh.TRANSFORM_3D
	mm_canopy.use_colors = true
	mm_canopy.mesh = _sphere_mesh(8)
	mm_canopy.instance_count = canopies.size()
	for i in canopies.size():
		mm_canopy.set_instance_transform(i, canopies[i])
		mm_canopy.set_instance_color(i, canopy_colors[i])
	var mmi_c := MultiMeshInstance3D.new()
	mmi_c.multimesh = mm_canopy
	var cmat := ShaderMaterial.new()
	cmat.shader = TOON_SHADER
	cmat.set_shader_parameter("albedo_color", Color.WHITE)
	cmat.set_shader_parameter("use_vertex_color", 1.0)
	mmi_c.material_override = cmat
	chunk.add_child(mmi_c)


func unload_chunk(_coord: Vector2i, payload) -> void:
	if payload is Node and is_instance_valid(payload):
		if payload.get_parent(): payload.get_parent().remove_child(payload)
		payload.queue_free()


func animate(elapsed: float) -> void:
	# The playable deck stays aligned with the navigation plane.
	for i in sky_crystal_nodes.size():
		var c := sky_crystal_nodes[i]
		if is_instance_valid(c):
			c.rotation.y = elapsed * 0.8 + float(i)
	for i in windmill_blades.size():
		var b := windmill_blades[i]
		if is_instance_valid(b):
			b.rotation.z = elapsed * (0.72 + float(i % 2) * 0.14)

extends RefCounted
class_name BattleStage

## Left-Right Symmetrical Lok-Kingdom-Style 3D Battle Courtyard Stage.
## Features:
## - Wide 9.2m open central spell runway (Fighter at X=-4.6, Rival at X=+4.6)
## - Smaller, crisp articulated Blender pets (~18-22% screen height) framing the arena
## - Independent per-fighter toon materials for anime Hit-Flash & Casting/Awakening Aura
## - Bespoke 3D skill animations per element/move (leaf blades, vine spears, petal cyclone,
##   leaping star kick, tidal wave rings, hydro geyser, flame darts, sky-fall meteor, barriers)
## - Tactile hit feedback: Hit-Stop, Hit-Flash, Knockback + Squash-Stretch, 3D Shockwave, Shake

const Data = preload("res://core/battle_data.gd")
const PAINTED_SHADER = preload("res://shaders/painted.gdshader")
const ARENA_GLB_PATH := "res://assets/models/windbell/battle_arena.glb"

# Positioned dead-south of Starlight Castle (0, 54..138, -35) overlooking the real 3D Castle!
const ARENA_POS := Vector3(0.0, 96.0, 118.0)
const FIGHTER_LOCAL := Vector3(-4.6, 0.08, 0.2)
const RIVAL_LOCAL := Vector3(4.6, 0.08, 0.2)
const HERO_LOCAL := Vector3(-7.45, 0.04, 1.55)
const PET_SCALE := 1.456

var root: Node3D
var arena_mat: ShaderMaterial
var arena_scene: PackedScene
var fighter: Node3D
var rival: Node3D
var sideline_hero: Node3D
var mat_fighter: ShaderMaterial
var mat_rival: ShaderMaterial
var ring_p: Node3D
var ring_e: Node3D
var shield_p: Node3D
var shield_e: Node3D
var satchel_node: Node3D
var pillar_beams: Array[MeshInstance3D] = []
var night_lights: Array[OmniLight3D] = []
var floating_motes: Array = []

var cam_time := 0.0
var cam_focus_bias := Vector3.ZERO
var cam_zoom_bias := 0.0
var shake_trauma := 0.0
var entry_progress := 0.0
var hitstop_timer := 0.0
var rival_awakened := false
var intro_active := false
var intro_cam_lock := false
var settlement_mode := ""


func open(parent: Node3D, art, chosen_id: int, opponent_id: int, has_crown: bool, dusk: float) -> void:
	close()
	root = Node3D.new()
	root.name = "StarlightBattleArena"
	root.position = ARENA_POS
	# The outdoor scene sleeps during duels. Give the arena its own castle vista.
	var vista := preload("res://assets/models/phase2/starlight_castle.glb").instantiate() as Node3D
	root.add_child(vista)
	var terrain = preload("res://world/terrain_height.gd")
	vista.position = Vector3(terrain.CASTLE_XZ.x,terrain.CASTLE_PLATEAU_Y,terrain.CASTLE_XZ.y)-ARENA_POS
	parent.add_child(root)

	if not arena_scene and ResourceLoader.exists(ARENA_GLB_PATH):
		arena_scene = load(ARENA_GLB_PATH) as PackedScene
	if not arena_mat:
		arena_mat = ShaderMaterial.new()
		arena_mat.shader = PAINTED_SHADER

	if arena_scene:
		var stage_inst := arena_scene.instantiate()
		root.add_child(stage_inst)
		for m in stage_inst.find_children("*", "MeshInstance3D", true, false):
			m.material_override = arena_mat

	# Twin Symmetrical Sky Light Pillars framing the Starlight Castle vista behind the tall turrets
	pillar_beams.clear()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.22
	beam_mesh.bottom_radius = 0.42
	beam_mesh.height = 18.0
	beam_mesh.radial_segments = 10
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color("8af4ff32")
	beam_mat.emission_enabled = true
	beam_mat.emission = Color("86f0ff")
	beam_mat.emission_energy_multiplier = 1.35
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for sx in [-5.8, 5.8, -9.6, 9.6]:
		var bz := -5.6 if absf(sx) < 7.0 else -4.1
		var bm := MeshInstance3D.new()
		bm.mesh = beam_mesh
		bm.material_override = beam_mat
		bm.position = Vector3(sx, 14.5 if absf(sx) < 7.0 else 12.6, bz)
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bm)
		pillar_beams.append(bm)

	# Symmetrical ambient floating starlight motes along the rear & flank arches (South arc kept clear!)
	floating_motes.clear()
	for i in 22:
		var t := float(i) / 21.0
		var ang := -PI * 1.06 + t * (PI * 1.12)
		var r := 7.6 + fmod(i * 1.53, 3.4)
		var base_p := Vector3(cos(ang) * r, 1.2 + fmod(i * 0.87, 3.8), sin(ang) * r * 0.72)
		var mote: Node3D = art.star(root, base_p, 0.085, "!ffe994" if i % 2 == 0 else "!8ef5ff")
		floating_motes.append([mote, base_p, ang])

	# Symmetrical nighttime warm courtyard lights
	night_lights.clear()
	for lp in [Vector3(-5.8, 4.8, 2.0), Vector3(5.8, 4.8, 2.0), Vector3(0.0, 5.2, -3.5)]:
		var ol := OmniLight3D.new()
		ol.position = lp
		ol.light_color = Color("ffd28a")
		ol.omni_range = 19.0
		ol.light_energy = 2.6 * dusk
		root.add_child(ol)
		night_lights.append(ol)

	# Spawn Articulated Blender Fighter & Rival Pets (smaller ~18-22% viewport height!)
	var p_data := Data.get_pet(chosen_id)
	var e_data := Data.get_pet(opponent_id)
	var p_col: String = Data.get_type_info(p_data["type"])["fx"]
	var e_col: String = Data.get_type_info(e_data["type"])["fx"]

	fighter = art.pet(root, chosen_id)
	fighter.position = FIGHTER_LOCAL
	fighter.rotation.y = 1.40
	fighter.scale = Vector3.ONE * PET_SCALE
	if has_crown:
		art.crown(fighter)
	mat_fighter = _clone_pet_material(art, fighter)

	rival = art.pet(root, opponent_id)
	rival.position = RIVAL_LOCAL
	rival.rotation.y = -1.40
	rival.scale = Vector3.ONE * PET_SCALE
	mat_rival = _clone_pet_material(art, rival)

	# Symmetrical animated elemental ground magic circles
	ring_p = _make_magic_circle(art, FIGHTER_LOCAL, p_col)
	ring_e = _make_magic_circle(art, RIVAL_LOCAL, e_col)

	# 3D Translucent Elemental Shield Domes
	shield_p = _make_shield_dome(art, FIGHTER_LOCAL, "!8cf6ff58")
	shield_e = _make_shield_dome(art, RIVAL_LOCAL, "!ffe08c58")

	# Sideline Hero cheering neatly on the far left flank (keeps center courtyard symmetrical!)
	sideline_hero = art.ranger(root)
	sideline_hero.position = HERO_LOCAL
	sideline_hero.rotation.y = 1.15
	sideline_hero.scale = Vector3.ONE * 0.85

	cam_time = 0.0
	entry_progress = 0.0
	cam_focus_bias = Vector3.ZERO
	cam_zoom_bias = 0.0
	shake_trauma = 0.0
	hitstop_timer = 0.0
	rival_awakened = false
	intro_active = false
	intro_cam_lock = false
	settlement_mode = ""
	set_dusk(dusk)


func _clone_pet_material(art, pet_node: Node3D) -> ShaderMaterial:
	var base_mat: ShaderMaterial = art.get_pet_mat()
	var cloned := base_mat.duplicate() as ShaderMaterial
	var model := pet_node.find_child("PetModel", true, false)
	if model:
		for m in model.find_children("*", "MeshInstance3D", true, false):
			m.material_override = cloned
	return cloned


func _make_magic_circle(art, center: Vector3, tone: String) -> Node3D:
	var holder := Node3D.new()
	holder.position = center + Vector3.UP * 0.04
	root.add_child(holder)
	art.ring(holder, Vector3.ZERO, 1.38, 0.048, tone)
	art.ring(holder, Vector3.ZERO, 1.68, 0.020, "!fff4cc")
	for k in 4:
		var a := k * PI * 0.5
		art.star(holder, Vector3(cos(a) * 1.54, 0.03, sin(a) * 1.54), 0.14, tone)
	return holder


func _make_shield_dome(art, center: Vector3, tone: String) -> Node3D:
	var holder := Node3D.new()
	holder.position = center + Vector3.UP * 0.88
	root.add_child(holder)
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.18
	sph.height = 2.05
	sph.radial_segments = 16
	sph.rings = 8
	mi.mesh = sph
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(tone.trim_prefix("!"))
	sm.emission_enabled = true
	sm.emission = Color(tone.trim_prefix("!"))
	sm.emission_energy_multiplier = 0.75
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	art.ring(holder, Vector3(0, -0.32, 0), 1.24, 0.032, "!a4fff4")
	holder.visible = false
	return holder


func set_dusk(u: float) -> void:
	if arena_mat:
		arena_mat.set_shader_parameter("dusk", u)
	if mat_fighter:
		mat_fighter.set_shader_parameter("dusk", u)
	if mat_rival:
		mat_rival.set_shader_parameter("dusk", u)
	for ol in night_lights:
		if is_instance_valid(ol):
			ol.light_energy = 2.8 * u


func sync_shields(p_shield: int, e_shield: int) -> void:
	if is_instance_valid(shield_p):
		shield_p.visible = p_shield > 0
	if is_instance_valid(shield_e):
		shield_e.visible = e_shield > 0


func pulse_camera(focus_offset: Vector3, zoom_delta: float, shake: float = 0.0) -> void:
	cam_focus_bias = focus_offset
	cam_zoom_bias = zoom_delta
	shake_trauma = maxf(shake_trauma, shake)


func cheer_hero() -> void:
	if not is_instance_valid(sideline_hero):
		return
	var tw: Tween = sideline_hero.create_tween()
	tw.tween_property(sideline_hero, "position:y", 0.44, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sideline_hero, "position:y", 0.04, 0.16).set_trans(Tween.TRANS_QUAD)


func _side_node(side: String) -> Node3D:
	return fighter if side == "player" else rival


func _side_mat(side: String) -> ShaderMaterial:
	return mat_fighter if side == "player" else mat_rival


func _side_ring(side: String) -> Node3D:
	return ring_p if side == "player" else ring_e


func _side_home(side: String) -> Vector3:
	return FIGHTER_LOCAL if side == "player" else RIVAL_LOCAL


func _make_fx_mat(hex_col: String, alpha: float = 0.85, emit_energy: float = 1.6) -> StandardMaterial3D:
	var sm := StandardMaterial3D.new()
	var c := Color(hex_col.trim_prefix("!"))
	c.a = alpha
	sm.albedo_color = c
	sm.emission_enabled = true
	sm.emission = Color(c.r, c.g, c.b, 1.0)
	sm.emission_energy_multiplier = emit_energy
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 0.99:
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return sm


func _spawn_shockwave(pos: Vector3, hex_col: String, start_r: float, end_r: float, dur: float, vertical: bool = false) -> void:
	if not is_instance_valid(root):
		return
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.72
	tm.outer_radius = 1.0
	tm.rings = 24
	tm.ring_segments = 8
	mi.mesh = tm
	var sm := _make_fx_mat(hex_col, 0.86, 1.9)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	if vertical:
		mi.rotation.z = PI * 0.5
	mi.scale = Vector3.ONE * start_r
	root.add_child(mi)
	var tw: Tween = mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * end_r, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sm, "albedo_color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(mi.queue_free)


## Step 1 of an action beat: Anticipation wind-up + caster aura + ground circle surge
func play_anticipation(art, side: String, element: String, heavy: bool) -> void:
	if not is_instance_valid(root):
		return
	var actor := _side_node(side)
	var mat := _side_mat(side)
	var circle := _side_ring(side)
	var home := _side_home(side)
	var dir_sign := -1.0 if side == "player" else 1.0
	var fx_col: String = Data.get_type_info(element)["fx"]
	var raw_col: String = Data.get_type_info(element)["color"]

	# Subtle camera focus toward the caster
	pulse_camera(Vector3(dir_sign * 1.45, 0.15, 0.0), -1.1 if heavy else -0.55, 0.0)

	# Caster wind-up crouch & lean back
	if is_instance_valid(actor):
		var tw: Tween = actor.create_tween()
		tw.set_parallel(true)
		tw.tween_property(actor, "position", home + Vector3(dir_sign * 0.45, 0.0, 0.0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(actor, "scale", Vector3(PET_SCALE * 1.16, PET_SCALE * 0.84, PET_SCALE * 1.12), 0.24).set_trans(Tween.TRANS_QUAD)

	# Caster elemental aura glow ramp
	if mat:
		mat.set_shader_parameter("aura_color", Color(raw_col))
		var mtw: Tween = root.create_tween()
		mtw.tween_method(func(v: float):
			if is_instance_valid(mat):
				mat.set_shader_parameter("aura_glow", v)
		, 0.0, 1.15 if heavy else 0.72, 0.24)
		mtw.tween_method(func(v: float):
			if is_instance_valid(mat):
				var floor_v := 0.55 if (side == "enemy" and rival_awakened) else 0.0
				mat.set_shader_parameter("aura_glow", maxf(floor_v, v))
		, 1.15 if heavy else 0.72, 0.0, 0.52).set_delay(0.35)

	# Ground magic circle surge + converging charge sparks
	if is_instance_valid(circle):
		var ctw: Tween = circle.create_tween()
		ctw.tween_property(circle, "scale", Vector3.ONE * (1.36 if heavy else 1.20), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ctw.tween_property(circle, "scale", Vector3.ONE, 0.34).set_delay(0.28)

	var spark_cnt := 10 if heavy else 6
	for j in spark_cnt:
		var a := j * TAU / float(spark_cnt)
		var start_p := home + Vector3(cos(a) * 1.75, 0.35 + fmod(j * 0.31, 1.1), sin(a) * 1.75)
		var st: Node3D = art.star(root, start_p, 0.16 if heavy else 0.12, fx_col)
		var stw: Tween = st.create_tween()
		stw.set_parallel(true)
		stw.tween_property(st, "position", home + Vector3(0.0, 0.85, 0.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		stw.tween_property(st, "scale", Vector3.ONE * 0.03, 0.28)
		stw.chain().tween_callback(st.queue_free)


## Step 2 of an action beat: Bespoke 3D skill animation across the 9.2m courtyard!
## Returns the exact flight/impact duration (in seconds) before Hit Impact fires.
func play_skill_animation(art, side: String, skill_id: String, element: String, kind: String, heavy: bool) -> float:
	if not is_instance_valid(root):
		return 0.45
	var actor := _side_node(side)
	var src := _side_home(side)
	var dst := _side_home("enemy" if side == "player" else "player")
	var fwd_sign := 1.0 if side == "player" else -1.0
	var fx_col: String = Data.get_type_info(element)["fx"]
	var raw_col: String = Data.get_type_info(element)["color"]

	# -------------------------------------------------------------------------
	# A. GUARD / SHIELD / CHARGE SKILLS (Rising Barrier + Orbiting Runes)
	# -------------------------------------------------------------------------
	if kind in ["guard", "charge"]:
		if is_instance_valid(actor):
			var atw: Tween = actor.create_tween()
			atw.set_parallel(true)
			atw.tween_property(actor, "position", src + Vector3(0.0, 0.32, 0.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			atw.tween_property(actor, "scale", Vector3.ONE * (PET_SCALE * 1.16), 0.18)
			atw.chain().set_parallel(true)
			atw.tween_property(actor, "position", src, 0.26).set_trans(Tween.TRANS_BOUNCE)
			atw.tween_property(actor, "scale", Vector3.ONE * PET_SCALE, 0.26)
		_spawn_shockwave(src + Vector3(0.0, 0.22, 0.0), raw_col, 0.45, 2.25, 0.46, false)
		_spawn_shockwave(src + Vector3(0.0, 1.05, 0.0), "fff4c2", 0.35, 1.85, 0.42, false)
		for j in 12:
			var a := j * TAU / 12.0
			var st: Node3D = art.star(root, src + Vector3(cos(a) * 1.25, 0.25, sin(a) * 1.25), 0.18, fx_col)
			var tw: Tween = st.create_tween()
			tw.set_parallel(true)
			tw.tween_property(st, "position", src + Vector3(cos(a + 1.4) * 1.45, 2.45, sin(a + 1.4) * 1.45), 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(st, "scale", Vector3.ONE * 0.02, 0.45).set_delay(0.10)
			tw.chain().tween_callback(st.queue_free)
		return 0.48

	# Lunge release pose for projectile/ranged attackers (overridden for melee leap skills below)
	var is_melee_dash := skill_id in ["starlight_kick", "pom_hop"] or (element == "flower" and heavy)
	if is_instance_valid(actor) and not is_melee_dash:
		var rtw: Tween = actor.create_tween()
		rtw.set_parallel(true)
		rtw.tween_property(actor, "position", src + Vector3(fwd_sign * 0.95, 0.28, 0.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rtw.tween_property(actor, "scale", Vector3(PET_SCALE * 0.92, PET_SCALE * 1.15, PET_SCALE * 1.08), 0.16)
		rtw.chain().set_parallel(true)
		rtw.tween_property(actor, "position", src, 0.34).set_delay(0.12).set_trans(Tween.TRANS_QUAD)
		rtw.tween_property(actor, "scale", Vector3.ONE * PET_SCALE, 0.34).set_delay(0.12)

	# -------------------------------------------------------------------------
	# B. GRASS SKILLS — Spinning Leaf Blades & Erupting Thorny Vine Cage
	# -------------------------------------------------------------------------
	if skill_id == "bramble_crush":
		# 6 dark-emerald thorny vine spears erupt upward + 2 glowing emerald energy bind rings!
		var vine_mat := _make_fx_mat("22a862", 0.96, 0.95)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.03
		cone.bottom_radius = 0.20
		cone.height = 2.7
		cone.radial_segments = 8
		_spawn_shockwave(dst + Vector3(0, 0.18, 0), "5ef295", 0.35, 2.5, 0.55, false)
		_spawn_shockwave(dst + Vector3(0, 1.15, 0), "a8ff8e", 1.85, 0.72, 0.48, false)
		for j in 6:
			var a := j * TAU / 6.0
			var vm := MeshInstance3D.new()
			vm.mesh = cone
			vm.material_override = vine_mat
			vm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vm.position = dst + Vector3(cos(a) * 1.45, -1.1, sin(a) * 1.45)
			vm.look_at_from_position(vm.position, dst + Vector3(0, 2.3, 0), Vector3.UP)
			vm.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			root.add_child(vm)
			var tw: Tween = vm.create_tween()
			tw.tween_interval(j * 0.038)
			tw.tween_property(vm, "position", dst + Vector3(cos(a) * 0.62, 0.98, sin(a) * 0.62), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(vm, "scale", Vector3(0.02, 0.02, 0.02), 0.28).set_delay(0.30)
			tw.chain().tween_callback(vm.queue_free)
		for j in 10:
			var a := j * TAU / 10.0
			var st: Node3D = art.star(root, dst + Vector3(cos(a) * 1.35, 0.25, sin(a) * 1.35), 0.18, "!8dff9e" if j % 2 == 0 else "!ffe87a")
			var stw: Tween = st.create_tween()
			stw.set_parallel(true)
			stw.tween_property(st, "position", dst + Vector3(cos(a + 1.8) * 0.85, 2.35, sin(a + 1.8) * 0.85), 0.54).set_trans(Tween.TRANS_QUAD)
			stw.tween_property(st, "scale", Vector3.ONE * 0.02, 0.45).set_delay(0.12)
			stw.chain().tween_callback(st.queue_free)
		return 0.56

	if element == "grass":
		# Spinning glowing emerald leaf crescents slicing gracefully across the 9.2m runway!
		var leaf_mesh := BoxMesh.new()
		leaf_mesh.size = Vector3(0.68, 0.08, 0.28)
		var lmat := _make_fx_mat("5ef295", 0.96, 1.5)
		var count := 6 if skill_id == "sprout_lash" else 4
		for j in count:
			var lf := MeshInstance3D.new()
			lf.mesh = leaf_mesh
			lf.material_override = lmat
			lf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var arc_z := (float(j) - float(count - 1) * 0.5) * 0.65
			var arc_y := 0.85 + absf(arc_z) * 0.35
			lf.position = src + Vector3(fwd_sign * 0.6, 0.95, arc_z * 0.25)
			root.add_child(lf)
			var mid_p := src.lerp(dst, 0.5) + Vector3(0.0, arc_y + 0.65, arc_z)
			var tw: Tween = lf.create_tween()
			tw.tween_interval(j * 0.055)
			tw.set_parallel(true)
			tw.tween_property(lf, "position", mid_p, 0.24).set_trans(Tween.TRANS_SINE)
			tw.tween_property(lf, "rotation:y", TAU * 2.5, 0.48)
			tw.chain().tween_property(lf, "position", dst + Vector3(0.0, 0.92, 0.0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(lf.queue_free)
		return 0.54

	# -------------------------------------------------------------------------
	# C. FLOWER SKILLS — Leaping Starlight Kick & Swirling Sakura Petal Cyclone
	# -------------------------------------------------------------------------
	if is_melee_dash:
		# Dramatic Lok-Kingdom acrobatic leap across the 9.2m arena with pink/gold star trail!
		var mid_air := src.lerp(dst, 0.55) + Vector3(0.0, 3.15 if heavy else 2.15, 0.0)
		var strike_pos := dst + Vector3(-fwd_sign * 1.15, 0.55, 0.0)
		if is_instance_valid(actor):
			var dtw: Tween = actor.create_tween()
			dtw.tween_property(actor, "position", mid_air, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			dtw.tween_property(actor, "position", strike_pos, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			dtw.tween_interval(0.14)
			dtw.tween_property(actor, "position", src + Vector3(0, 1.1, 0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			dtw.tween_property(actor, "position", src, 0.18).set_trans(Tween.TRANS_QUAD)
		for j in 10:
			var t := float(j) / 9.0
			var trail_p := src.lerp(mid_air, minf(1.0, t * 2.0)) if t < 0.5 else mid_air.lerp(strike_pos, (t - 0.5) * 2.0)
			var st: Node3D = art.star(root, trail_p + Vector3(0, 0.4, 0), 0.22 if heavy else 0.16, "!ffe46b" if j % 2 == 0 else fx_col)
			st.scale = Vector3.ONE * 0.01
			var stw: Tween = st.create_tween()
			stw.tween_interval(j * 0.048)
			stw.tween_property(st, "scale", Vector3.ONE, 0.08)
			stw.tween_property(st, "scale", Vector3.ONE * 0.01, 0.28)
			stw.tween_callback(st.queue_free)
		return 0.52

	if element == "flower":
		# Sweeping cherry-petal cyclone spiraling across the arena!
		var pmesh := BoxMesh.new()
		pmesh.size = Vector3(0.36, 0.06, 0.26)
		var pmat_a := _make_fx_mat("ff8fb8", 0.94, 1.45)
		var pmat_b := _make_fx_mat("ffe685", 0.94, 1.55)
		for j in 14:
			var pt := MeshInstance3D.new()
			pt.mesh = pmesh
			pt.material_override = pmat_a if j % 2 == 0 else pmat_b
			pt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ang := j * TAU / 7.0
			pt.position = src + Vector3(fwd_sign * 0.5, 0.65 + fmod(j * 0.22, 1.1), sin(ang) * 0.8)
			root.add_child(pt)
			var mid_p := src.lerp(dst, 0.52) + Vector3(0.0, 1.35 + cos(ang) * 0.95, sin(ang) * 1.45)
			var tw: Tween = pt.create_tween()
			tw.tween_interval(j * 0.028)
			tw.set_parallel(true)
			tw.tween_property(pt, "position", mid_p, 0.26).set_trans(Tween.TRANS_SINE)
			tw.tween_property(pt, "rotation", Vector3(TAU, TAU * 1.5, TAU), 0.56)
			tw.chain().tween_property(pt, "position", dst + Vector3(0, 0.95, 0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(pt.queue_free)
		return 0.60

	# -------------------------------------------------------------------------
	# D. WATER SKILLS — Sweeping Tidal Wave Rings & Spiral Aqua-Orb Volley
	# -------------------------------------------------------------------------
	if skill_id == "abyss_tide" or (element == "water" and heavy):
		# 3 giant vertical glowing hydro rings surfing across the 9.2m runway + hydro geyser at target!
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.72
		ring_mesh.outer_radius = 0.95
		ring_mesh.rings = 24
		ring_mesh.ring_segments = 8
		for j in 3:
			var wmat := _make_fx_mat("4ce0ff" if j % 2 == 0 else "8ef7ff", 0.82, 1.75)
			var wr := MeshInstance3D.new()
			wr.mesh = ring_mesh
			wr.material_override = wmat
			wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wr.position = src + Vector3(fwd_sign * 0.8, 1.05, 0.0)
			wr.rotation.z = PI * 0.5
			wr.scale = Vector3.ONE * (0.65 + j * 0.25)
			root.add_child(wr)
			var tw: Tween = wr.create_tween()
			tw.tween_interval(j * 0.085)
			tw.set_parallel(true)
			tw.tween_property(wr, "position", dst + Vector3(0.0, 1.15, 0.0), 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(wr, "scale", Vector3.ONE * (1.85 + j * 0.35), 0.44)
			tw.chain().tween_property(wmat, "albedo_color:a", 0.0, 0.14)
			tw.tween_callback(wr.queue_free)
		# Hydro geyser rising at target on arrival
		var g_mesh := CylinderMesh.new()
		g_mesh.top_radius = 0.95
		g_mesh.bottom_radius = 1.25
		g_mesh.height = 3.8
		var gmat := _make_fx_mat("6aeaff", 0.76, 1.65)
		var gey := MeshInstance3D.new()
		gey.mesh = g_mesh
		gey.material_override = gmat
		gey.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gey.position = dst + Vector3(0, 0.1, 0)
		gey.scale = Vector3(0.2, 0.01, 0.2)
		root.add_child(gey)
		var gtw: Tween = gey.create_tween()
		gtw.tween_interval(0.50)
		gtw.set_parallel(true)
		gtw.tween_property(gey, "scale", Vector3(1.15, 1.0, 1.15), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		gtw.tween_property(gey, "position:y", 1.85, 0.16)
		gtw.chain().set_parallel(true)
		gtw.tween_property(gmat, "albedo_color:a", 0.0, 0.28)
		gtw.tween_property(gey, "scale:x", 1.65, 0.28)
		gtw.tween_property(gey, "scale:z", 1.65, 0.28)
		gtw.chain().tween_callback(gey.queue_free)
		return 0.62

	if element == "water":
		# Twin-helix aqua sphere stream flying smoothly across the 9.2m runway!
		for j in 10:
			var sign_s := 1.0 if j % 2 == 0 else -1.0
			var orb: Node3D = art.orb(root, src + Vector3(fwd_sign * 0.6, 0.95, 0.0), Vector3.ONE * (0.24 if j % 3 == 0 else 0.17), "!7de8ff" if j % 2 == 0 else "!d0fbff", 10)
			var mid_p := src.lerp(dst, 0.5) + Vector3(0.0, 1.35 + sign_s * 0.55, sign_s * 0.75)
			var tw: Tween = orb.create_tween()
			tw.tween_interval(j * 0.036)
			tw.tween_property(orb, "position", mid_p, 0.24).set_trans(Tween.TRANS_SINE)
			tw.tween_property(orb, "position", dst + Vector3(0.0, 0.95, 0.0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(orb.queue_free)
		return 0.56

	if skill_id == "sword_feather_slash":
		# 剑羽狼专属「苍羽剑舞」：幻化 6 枚苍蓝冰晶剑羽横空破斩 + 交叉十字斩击波！
		_spawn_shockwave(src + Vector3(0.0, 0.25, 0.0), "72e4ff", 0.35, 2.55, 0.45, false)
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(1.15, 0.08, 0.22)
		var bmat_a := _make_fx_mat("74e6ff", 0.96, 2.2)
		var bmat_b := _make_fx_mat("fff09e", 0.96, 1.8)
		for j in 6:
			var bl := MeshInstance3D.new()
			bl.mesh = blade_mesh
			bl.material_override = bmat_a if j < 5 else bmat_b
			bl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var off_y := 0.85 + absf(float(j) - 2.5) * 0.28
			var off_z := (float(j) - 2.5) * 0.52
			bl.position = src + Vector3(fwd_sign * 0.55, off_y, off_z * 0.45)
			bl.rotation = Vector3(0.0, -off_z * 0.16, fwd_sign * 0.15)
			root.add_child(bl)
			var mid_p := src.lerp(dst, 0.46) + Vector3(0.0, off_y + 0.38, off_z)
			var tw: Tween = bl.create_tween()
			tw.tween_interval(j * 0.048)
			tw.tween_property(bl, "position", mid_p, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(bl, "rotation:x", TAU, 0.36)
			tw.tween_property(bl, "position", dst + Vector3(0.0, 0.92, 0.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(bl.queue_free)
		# Crisp cross-slash burst at target on impact
		for ang in [0.65, -0.65]:
			var sl := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.12, 2.45, 0.14)
			sl.mesh = sm
			sl.material_override = bmat_a
			sl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sl.position = dst + Vector3(0.0, 1.0, 0.0)
			sl.rotation.z = ang
			sl.scale = Vector3(1.0, 0.05, 1.0)
			root.add_child(sl)
			var stw: Tween = sl.create_tween()
			stw.tween_interval(0.42)
			stw.tween_property(sl, "scale", Vector3(1.2, 1.15, 1.2), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			stw.tween_property(sl, "scale", Vector3(0.02, 1.35, 0.02), 0.22)
			stw.tween_callback(sl.queue_free)
		return 0.54

	if element == "blade":
		var b_mesh := BoxMesh.new()
		b_mesh.size = Vector3(0.92, 0.07, 0.18)
		var b_mat := _make_fx_mat("88ebff", 0.94, 1.9)
		for j in 6:
			var s_m := MeshInstance3D.new()
			s_m.mesh = b_mesh
			s_m.material_override = b_mat
			s_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var oz := (float(j) - 2.5) * 0.45
			s_m.position = src + Vector3(fwd_sign * 0.55, 0.90 + float(j % 2) * 0.35, oz * 0.35)
			root.add_child(s_m)
			var tw: Tween = s_m.create_tween()
			tw.tween_interval(j * 0.045)
			tw.tween_property(s_m, "position", dst + Vector3(0.0, 0.95, 0.0), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(s_m, "rotation:x", TAU, 0.34)
			tw.tween_callback(s_m.queue_free)
		return 0.52

	# -------------------------------------------------------------------------
	# E0. LIGHT / WANG QIQI EXCLUSIVE — Starlight Meow Cannon & Radiant Starbeams
	# -------------------------------------------------------------------------
	if skill_id == "starlight_meow":
		# 王奇奇专属「星喵光弹」：金色喵星光环升空，5 枚大颗璀璨星芒弹跨场连轰并带回血星尘！
		_spawn_shockwave(src + Vector3(0.0, 0.25, 0.0), "ffd863", 0.35, 2.45, 0.45, false)
		_spawn_shockwave(src + Vector3(fwd_sign * 0.5, 1.05, 0.0), "fff4a8", 0.25, 1.90, 0.42, true)
		var star_mat := _make_fx_mat("ffd859", 0.98, 2.2)
		var core_sp := SphereMesh.new()
		core_sp.radius = 0.22
		core_sp.height = 0.44
		core_sp.radial_segments = 12
		core_sp.rings = 8
		for j in 5:
			var star_holder := Node3D.new()
			var ang := (float(j) - 2.0) * 0.48
			star_holder.position = src + Vector3(fwd_sign * 0.55, 0.98 + absf(ang) * 0.22, ang * 0.65)
			root.add_child(star_holder)
			var orb_m := MeshInstance3D.new()
			orb_m.mesh = core_sp
			orb_m.material_override = star_mat
			orb_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			star_holder.add_child(orb_m)
			art.star(star_holder, Vector3.ZERO, 0.34, "!fff6aa" if j % 2 == 0 else "!ffadd4")
			var mid_p := src.lerp(dst, 0.52) + Vector3(0.0, 1.48 - absf(ang) * 0.18, ang * 1.35)
			var tw: Tween = star_holder.create_tween()
			tw.tween_interval(j * 0.055)
			tw.tween_property(star_holder, "position", mid_p, 0.24).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(star_holder, "rotation:z", TAU * 1.5, 0.46)
			tw.parallel().tween_property(star_holder, "rotation:y", TAU, 0.46)
			tw.tween_property(star_holder, "position", dst + Vector3(0.0, 0.95, 0.0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(star_holder.queue_free)
		# Golden healing star motes drifting back from target to 王奇奇!
		for j in 8:
			var a := j * TAU / 8.0
			var mote: Node3D = art.star(root, dst + Vector3(cos(a) * 0.75, 0.85, sin(a) * 0.75), 0.15, "!ffe97a")
			mote.scale = Vector3.ONE * 0.05
			var mtw: Tween = mote.create_tween()
			mtw.tween_interval(0.38 + j * 0.03)
			mtw.tween_property(mote, "scale", Vector3.ONE, 0.08)
			mtw.tween_property(mote, "position", src + Vector3(0.0, 0.95, 0.0), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			mtw.tween_callback(mote.queue_free)
		return 0.56

	if element == "light":
		for j in 9:
			var a := (float(j) - 4.0) * 0.28
			var st: Node3D = art.star(root, src + Vector3(fwd_sign * 0.5, 0.92, a * 0.4), 0.22 if heavy else 0.17, "!fff099" if j % 2 == 0 else "!a8deff")
			var mid_p := src.lerp(dst, 0.5) + Vector3(0.0, 1.35 + sin(j * 1.3) * 0.35, a * 0.9)
			var tw: Tween = st.create_tween()
			tw.tween_interval(j * 0.04)
			tw.tween_property(st, "position", mid_p, 0.22).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(st, "rotation:z", TAU, 0.44)
			tw.tween_property(st, "position", dst + Vector3(0.0, 0.95, 0.0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(st.queue_free)
		return 0.54

	# -------------------------------------------------------------------------
	# E. FIRE SKILLS — Sky-Summoned Star Meteor & Blazing Flame Feather Volley
	# -------------------------------------------------------------------------
	if skill_id == "star_meteor" or (element == "fire" and heavy):
		# Giant glowing meteor summoned clearly inside the upper sky vista, plummeting diagonally onto target!
		var sky_origin := dst + Vector3(-fwd_sign * 4.8, 5.2, -0.4)
		_spawn_shockwave(sky_origin, "ff9e42", 0.35, 2.45, 0.48, false)
		var met_holder := Node3D.new()
		met_holder.position = sky_origin
		root.add_child(met_holder)
		var core_m := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.85
		sp.height = 1.70
		sp.radial_segments = 16
		sp.rings = 10
		core_m.mesh = sp
		core_m.material_override = _make_fx_mat("ff6a24", 0.98, 2.5)
		core_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		met_holder.add_child(core_m)
		var halo_m := MeshInstance3D.new()
		var sp2 := SphereMesh.new()
		sp2.radius = 1.18
		sp2.height = 2.36
		halo_m.mesh = sp2
		halo_m.material_override = _make_fx_mat("ffd866", 0.48, 2.2)
		halo_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		met_holder.add_child(halo_m)
		met_holder.scale = Vector3.ONE * 0.15
		var mtw: Tween = met_holder.create_tween()
		mtw.tween_property(met_holder, "scale", Vector3.ONE * 1.08, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		mtw.tween_property(met_holder, "position", dst + Vector3(0.0, 0.85, 0.0), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		mtw.tween_callback(met_holder.queue_free)
		# Blazing comet trail stars behind meteor
		for j in 12:
			var t := float(j) / 11.0
			var tp := sky_origin.lerp(dst + Vector3(0, 0.9, 0), t) + Vector3(0, sin(j * 1.9) * 0.22, cos(j * 2.1) * 0.22)
			var st: Node3D = art.star(root, tp, 0.26, "!ff9e38" if j % 2 == 0 else "!ffe87a")
			st.scale = Vector3.ONE * 0.01
			var stw: Tween = st.create_tween()
			stw.tween_interval(0.20 + t * 0.40)
			stw.tween_property(st, "scale", Vector3.ONE, 0.06)
			stw.tween_property(st, "scale", Vector3.ONE * 0.01, 0.30)
			stw.tween_callback(st.queue_free)
		return 0.68

	# Default Fire: Staggered blazing flame-bolt barrage streaking across the 9.2m runway!
	var dart_mesh := CylinderMesh.new()
	dart_mesh.top_radius = 0.03
	dart_mesh.bottom_radius = 0.16
	dart_mesh.height = 0.92
	dart_mesh.radial_segments = 8
	var dmat := _make_fx_mat("ff7836", 0.96, 2.0)
	for j in 7:
		var dt_m := MeshInstance3D.new()
		dt_m.mesh = dart_mesh
		dt_m.material_override = dmat
		dt_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var off_y := 0.75 + fmod(j * 0.37, 1.15)
		var off_z := (float(j % 3) - 1.0) * 0.55
		dt_m.position = src + Vector3(fwd_sign * 0.55, off_y, off_z)
		dt_m.rotation.z = -fwd_sign * PI * 0.5
		root.add_child(dt_m)
		var tw: Tween = dt_m.create_tween()
		tw.tween_interval(j * 0.048)
		tw.tween_property(dt_m, "position", dst + Vector3(0.0, 0.95, 0.0), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(dt_m.queue_free)
	return 0.54


## Step 3 of an action beat: Crisp Impact Feedback (Hit-Stop, Hit-Flash, Knockback, Shockwave, Shake)
func play_hit_impact(art, target_side: String, element: String, hp_dmg: int, broke_shield: bool, blocked: bool, mult: float, heavy: bool) -> void:
	if not is_instance_valid(root):
		return
	var target := _side_node(target_side)
	var mat := _side_mat(target_side)
	var home := _side_home(target_side)
	var push_dir := -1.0 if target_side == "player" else 1.0
	var fx_col: String = Data.get_type_info(element)["fx"]
	var raw_col: String = Data.get_type_info(element)["color"]
	var super_eff := mult > 1.05
	var big_hit := heavy or broke_shield or super_eff or hp_dmg >= 24

	# 1. Hit-Stop freeze frame (65ms normal, 95ms heavy/crit/break!)
	hitstop_timer = 0.095 if big_hit else 0.062

	# 2. Graded Camera Punch & Screen Shake
	var shake_pow := 0.52 if big_hit else (0.20 if blocked else 0.34)
	pulse_camera(Vector3(push_dir * (1.25 if big_hit else 0.7), 0.15, 0.0), -1.55 if big_hit else -0.8, shake_pow)

	# 3. Anime Hit-Flash on target's cloned toon material!
	if mat:
		var flash_col := Color("8ef8ff") if blocked else (Color("ffdfb0") if super_eff else Color("ffffff"))
		mat.set_shader_parameter("hit_color", flash_col)
		var ftw: Tween = root.create_tween()
		ftw.tween_method(func(v: float):
			if is_instance_valid(mat):
				mat.set_shader_parameter("hit_flash", v)
		, 1.0, 0.0, 0.28 if big_hit else 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# 4. Elastic Knockback + Squash-Stretch + Recoil Tilt!
	if is_instance_valid(target):
		var kb := 0.32 if blocked else (1.32 if big_hit else 0.82)
		var tilt := 0.12 if blocked else (0.34 if big_hit else 0.22)
		var ktw: Tween = target.create_tween()
		ktw.set_parallel(true)
		ktw.tween_property(target, "position", home + Vector3(push_dir * kb, 0.24 if big_hit else 0.10, 0.0), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ktw.tween_property(target, "scale", Vector3(PET_SCALE * 1.24, PET_SCALE * 0.76, PET_SCALE * 1.20), 0.10)
		ktw.tween_property(target, "rotation:z", -push_dir * tilt, 0.10)
		ktw.chain().tween_interval(0.08)
		ktw.chain().set_parallel(true)
		ktw.tween_property(target, "position", home, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		ktw.tween_property(target, "scale", Vector3.ONE * PET_SCALE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		ktw.tween_property(target, "rotation:z", 0.0, 0.26).set_trans(Tween.TRANS_QUAD)

	# 5. Expanding 3D Impact Shockwave + Radial Elemental Shards
	var hit_pt := home + Vector3(0.0, 0.95, 0.0)
	_spawn_shockwave(hit_pt, "ffdf66" if (broke_shield or super_eff) else raw_col, 0.25, 2.65 if big_hit else 1.85, 0.34, true)
	if big_hit:
		_spawn_shockwave(home + Vector3(0.0, 0.18, 0.0), raw_col, 0.35, 2.85, 0.42, false)

	var shard_cnt := 16 if big_hit else 10
	for j in shard_cnt:
		var a := j * TAU / float(shard_cnt)
		var sc_col := "!8ef8ff" if broke_shield else ("!ffe46b" if (super_eff and j % 2 == 0) else fx_col)
		var sp_node: Node3D = art.star(root, hit_pt, 0.22 if big_hit else 0.16, sc_col)
		var spread := Vector3(cos(a) * (2.2 if big_hit else 1.55), sin(a) * 1.35 + 0.45, sin(a * 1.7) * 1.15)
		var stw: Tween = sp_node.create_tween()
		stw.set_parallel(true)
		stw.tween_property(sp_node, "position", hit_pt + spread, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		stw.tween_property(sp_node, "scale", Vector3.ONE * 0.02, 0.34).set_delay(0.06)
		stw.chain().tween_callback(sp_node.queue_free)


func _make_throw_satchel(art) -> Node3D:
	var bag := Node3D.new()
	bag.name = "SummonBackpack"
	bag.scale = Vector3.ONE * 1.65
	# Explorer chestnut backpack body + caramel flap + luminous gold star clasp + glowing cyan aura halo
	art.orb(bag, Vector3.ZERO, Vector3(0.30, 0.32, 0.22), "914427", 14)
	art.orb(bag, Vector3(0.0, 0.13, 0.02), Vector3(0.31, 0.17, 0.23), "cf6d34", 14)
	art.star(bag, Vector3(0.0, 0.03, 0.21), 0.16, "!fff078")
	art.orb(bag, Vector3.ZERO, Vector3(0.42, 0.42, 0.42), "!ffe58a52", 14)
	art.ring(bag, Vector3.ZERO, 0.38, 0.034, "!8ff7ff")
	return bag


## Intro Summon Sequence (~2.08s): Close-up hero wind-up -> high glowing backpack arc -> magic pillar burst -> pet leaps out!
func play_intro_summon(art, chosen_id: int, swapping: bool=false) -> float:
	if not is_instance_valid(root) or not is_instance_valid(fighter):
		return 0.0
	intro_active = true
	intro_cam_lock = true
	settlement_mode = ""
	entry_progress = 1.0

	# Only the opening throw introduces both pets.
	if not swapping and is_instance_valid(rival):
		rival.position = RIVAL_LOCAL + Vector3(1.2, 1.35, 0.0)
		rival.scale = Vector3.ONE * (PET_SCALE * 0.85)
		var rtw := rival.create_tween()
		rtw.set_parallel(true)
		rtw.tween_property(rival, "position", RIVAL_LOCAL, 0.50).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		rtw.tween_property(rival, "scale", Vector3.ONE * PET_SCALE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Hide fighter pet inside backpack until the summon burst!
	fighter.visible = false
	fighter.position = FIGHTER_LOCAL + Vector3(0.0, 0.25, 0.0)
	fighter.scale = Vector3.ONE * 0.05
	fighter.rotation = Vector3(0.0, 1.40, 0.0)
	if is_instance_valid(ring_p):
		ring_p.scale = Vector3.ONE * 0.25

	# Zoom gently toward left flank (Hero + Left Summon Circle) and HOLD lock during throw!
	pulse_camera(Vector3(-3.85, 0.25, 0.65), -4.1, 0.0)

	# Clear hero wind-up: hold glowing satchel high overhead, then launch forward!
	var hold_pt := HERO_LOCAL + Vector3(-0.08, 1.82, 0.05)
	var throw_pt := HERO_LOCAL + Vector3(0.65, 1.42, 0.15)
	var land_pt := FIGHTER_LOCAL + Vector3(0.0, 0.34, 0.0)
	if is_instance_valid(sideline_hero):
		var htw := sideline_hero.create_tween()
		htw.tween_property(sideline_hero, "rotation:z", 0.28, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		htw.tween_property(sideline_hero, "position:y", 0.48, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		htw.parallel().tween_property(sideline_hero, "rotation:z", -0.32, 0.18)
		htw.tween_property(sideline_hero, "position:y", 0.04, 0.22).set_trans(Tween.TRANS_QUAD)
		htw.parallel().tween_property(sideline_hero, "rotation:z", 0.0, 0.22)

	# Thrown luminous backpack/satchel: visible in hero hand for 0.34s -> crisp 0.72s parabolic arc!
	if is_instance_valid(satchel_node):
		satchel_node.queue_free()
	satchel_node = _make_throw_satchel(art)
	satchel_node.position = hold_pt
	root.add_child(satchel_node)

	var p_data := Data.get_pet(chosen_id)
	var fx_col: String = Data.get_type_info(p_data["type"])["fx"]
	var raw_col: String = Data.get_type_info(p_data["type"])["color"]

	var bag_tw := satchel_node.create_tween()
	# Raise gently during wind-up so player sees the glowing backpack clearly
	bag_tw.tween_property(satchel_node, "position", throw_pt, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	bag_tw.parallel().tween_property(satchel_node, "rotation:z", 0.65, 0.34)
	# Graceful high parabolic throw arc across to the summon circle (0.72s)
	bag_tw.tween_method(func(u: float):
		if not is_instance_valid(satchel_node):
			return
		var xz := throw_pt.lerp(land_pt, u)
		xz.y += sin(u * PI) * 2.75
		satchel_node.position = xz
		satchel_node.rotation = Vector3(u * TAU * 1.6, u * TAU * 1.1, u * TAU * 2.4)
	, 0.0, 1.0, 0.72).set_trans(Tween.TRANS_LINEAR)

	# Dense bright golden & elemental starlight trail along the whole flight arc
	for k in 10:
		var delay := 0.36 + float(k) * 0.068
		var frac := float(k + 1) / 11.0
		var tp := throw_pt.lerp(land_pt, frac) + Vector3(0.0, sin(frac * PI) * 2.75, 0.0)
		var spark: Node3D = art.star(root, tp, 0.22, "!ffe678" if k % 2 == 0 else fx_col)
		spark.visible = false
		var stw := spark.create_tween()
		stw.tween_interval(delay)
		stw.tween_callback(spark.show)
		stw.tween_property(spark, "scale", Vector3.ONE * 0.02, 0.38)
		stw.tween_callback(spark.queue_free)

	# At t=1.06s: Backpack hits magic circle -> tall light pillar + star burst + camera glides out + pet leaps high!
	bag_tw.tween_callback(func():
		if is_instance_valid(satchel_node):
			satchel_node.queue_free()
			satchel_node = null
		if not is_instance_valid(root):
			return
		intro_cam_lock = false
		pulse_camera(Vector3(-2.1, 0.30, 0.0), -1.6, 0.28)
		_spawn_shockwave(FIGHTER_LOCAL + Vector3(0.0, 0.22, 0.0), "ffe46b", 0.35, 3.3, 0.52, false)
		_spawn_shockwave(FIGHTER_LOCAL + Vector3(0.0, 0.85, 0.0), raw_col, 0.28, 2.7, 0.46, true)

		# Rising translucent summon pillar of light
		var pillar_m := CylinderMesh.new()
		pillar_m.top_radius = 0.85
		pillar_m.bottom_radius = 1.25
		pillar_m.height = 5.2
		pillar_m.radial_segments = 14
		var pillar := MeshInstance3D.new()
		pillar.mesh = pillar_m
		pillar.material_override = _make_fx_mat(raw_col, 0.48, 2.0)
		pillar.position = FIGHTER_LOCAL + Vector3(0.0, 2.6, 0.0)
		pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(pillar)
		var ptw := pillar.create_tween()
		ptw.set_parallel(true)
		ptw.tween_property(pillar, "scale", Vector3(0.15, 1.35, 0.15), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ptw.tween_property(pillar.material_override, "albedo_color:a", 0.0, 0.45)
		ptw.chain().tween_callback(pillar.queue_free)

		for j in 18:
			var a := j * TAU / 18.0
			var sp: Node3D = art.star(root, FIGHTER_LOCAL + Vector3(0.0, 0.65, 0.0), 0.26, "!ffe67a" if j % 2 == 0 else fx_col)
			var dst := FIGHTER_LOCAL + Vector3(cos(a) * 2.8, 1.1 + absf(sin(a * 2.0)) * 1.9, sin(a) * 2.8)
			var tws := sp.create_tween()
			tws.set_parallel(true)
			tws.tween_property(sp, "position", dst, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tws.tween_property(sp, "scale", Vector3.ONE * 0.02, 0.42).set_delay(0.14)
			tws.chain().tween_callback(sp.queue_free)
		if is_instance_valid(ring_p):
			ring_p.create_tween().tween_property(ring_p, "scale", Vector3.ONE, 0.40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if is_instance_valid(fighter):
			fighter.visible = true
			fighter.position = FIGHTER_LOCAL + Vector3(0.0, 0.30, 0.0)
			fighter.scale = Vector3.ONE * 0.12
			var ftw := fighter.create_tween()
			ftw.tween_property(fighter, "position:y", FIGHTER_LOCAL.y + 2.35, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			ftw.parallel().tween_property(fighter, "scale", Vector3(PET_SCALE * 0.88, PET_SCALE * 1.26, PET_SCALE * 0.88), 0.28)
			ftw.parallel().tween_property(fighter, "rotation:y", 1.40 + TAU, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			ftw.tween_property(fighter, "position:y", FIGHTER_LOCAL.y, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			ftw.parallel().tween_property(fighter, "scale", Vector3(PET_SCALE * 1.26, PET_SCALE * 0.76, PET_SCALE * 1.26), 0.24)
			ftw.tween_property(fighter, "scale", Vector3.ONE * PET_SCALE, 0.30).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			ftw.parallel().tween_property(fighter, "rotation:y", 1.40, 0.01)
			ftw.tween_callback(func(): intro_active = false)
	)
	return 2.08


## Victory Settlement 3D Celebration: Fighter & Hero leap joyfully, Rival droops dizzy, confetti sparkles!
func play_victory_pose(art) -> void:
	if not is_instance_valid(root):
		return
	settlement_mode = "victory"
	pulse_camera(Vector3(-2.1, 0.32, 0.0), -2.2, 0.18)

	if is_instance_valid(rival):
		var rtw := rival.create_tween()
		rtw.set_parallel(true)
		rtw.tween_property(rival, "scale", Vector3(PET_SCALE * 0.85, PET_SCALE * 0.62, PET_SCALE * 0.85), 0.42).set_trans(Tween.TRANS_QUAD)
		rtw.tween_property(rival, "rotation:z", 0.38, 0.42)
		rtw.tween_property(rival, "position:y", RIVAL_LOCAL.y - 0.06, 0.42)
		if is_instance_valid(mat_rival):
			mat_rival.set_shader_parameter("aura_glow", 0.0)
	if is_instance_valid(ring_e):
		ring_e.create_tween().tween_property(ring_e, "scale", Vector3.ONE * 0.35, 0.45)

	if is_instance_valid(fighter):
		if is_instance_valid(mat_fighter):
			mat_fighter.set_shader_parameter("aura_color", Color("ffd95e"))
			mat_fighter.set_shader_parameter("aura_glow", 0.65)
		var ftw := fighter.create_tween()
		# First joyful victory leap + spin!
		ftw.tween_property(fighter, "position:y", FIGHTER_LOCAL.y + 1.35, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ftw.parallel().tween_property(fighter, "rotation:y", 1.40 + TAU, 0.40).set_trans(Tween.TRANS_QUAD)
		ftw.parallel().tween_property(fighter, "scale", Vector3(PET_SCALE * 0.94, PET_SCALE * 1.16, PET_SCALE * 0.94), 0.22)
		ftw.tween_property(fighter, "position:y", FIGHTER_LOCAL.y, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		# Second cheerful bounce!
		ftw.tween_property(fighter, "position:y", FIGHTER_LOCAL.y + 0.85, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ftw.parallel().tween_property(fighter, "scale", Vector3.ONE * (PET_SCALE * 1.06), 0.18)
		ftw.tween_property(fighter, "position:y", FIGHTER_LOCAL.y, 0.20).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		ftw.parallel().tween_property(fighter, "scale", Vector3.ONE * PET_SCALE, 0.22)
		ftw.parallel().tween_property(fighter, "rotation:y", 1.40, 0.01)

	if is_instance_valid(sideline_hero):
		var htw := sideline_hero.create_tween()
		for _i in 2:
			htw.tween_property(sideline_hero, "position:y", 0.62, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			htw.tween_property(sideline_hero, "position:y", 0.04, 0.18).set_trans(Tween.TRANS_QUAD)

	_spawn_shockwave(FIGHTER_LOCAL + Vector3(0.0, 0.25, 0.0), "ffe266", 0.35, 3.4, 0.55, false)
	for j in 20:
		var a := j * TAU / 20.0
		var col: String = ["!ffe46b", "!8ef8ff", "!ffacd0", "!7dffc3"][j % 4]
		var st: Node3D = art.star(root, FIGHTER_LOCAL + Vector3(0.0, 0.9, 0.0), 0.24, col)
		var dst := FIGHTER_LOCAL + Vector3(cos(a) * (1.8 + fmod(j * 0.7, 1.8)), 1.6 + absf(sin(a * 3.0)) * 2.2, sin(a) * (1.8 + fmod(j * 0.5, 1.4)))
		var tws := st.create_tween()
		tws.set_parallel(true)
		tws.tween_property(st, "position", dst, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tws.tween_property(st, "scale", Vector3.ONE * 0.02, 0.52).set_delay(0.28)
		tws.chain().tween_callback(st.queue_free)


## Defeat Settlement 3D Pose: Fighter slumps softly, Hero leans sympathetically, Rival bounces!
func play_defeat_pose(art) -> void:
	if not is_instance_valid(root):
		return
	settlement_mode = "defeat"
	pulse_camera(Vector3(-2.0, -0.05, 0.0), -1.8, 0.15)

	if is_instance_valid(fighter):
		var ftw := fighter.create_tween()
		ftw.set_parallel(true)
		ftw.tween_property(fighter, "scale", Vector3(PET_SCALE * 1.12, PET_SCALE * 0.72, PET_SCALE * 1.12), 0.45).set_trans(Tween.TRANS_QUAD)
		ftw.tween_property(fighter, "rotation:z", -0.34, 0.45)
		ftw.tween_property(fighter, "position:y", FIGHTER_LOCAL.y - 0.05, 0.45)
		if is_instance_valid(mat_fighter):
			mat_fighter.set_shader_parameter("aura_glow", 0.0)
	if is_instance_valid(ring_p):
		ring_p.create_tween().tween_property(ring_p, "scale", Vector3.ONE * 0.28, 0.45)

	if is_instance_valid(sideline_hero):
		var htw := sideline_hero.create_tween()
		htw.set_parallel(true)
		htw.tween_property(sideline_hero, "rotation:z", -0.22, 0.35)
		htw.tween_property(sideline_hero, "position:x", HERO_LOCAL.x + 0.45, 0.35)

	if is_instance_valid(rival):
		var rtw := rival.create_tween()
		rtw.tween_property(rival, "position:y", RIVAL_LOCAL.y + 0.65, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		rtw.tween_property(rival, "position:y", RIVAL_LOCAL.y, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	for j in 8:
		var a := j * TAU / 8.0
		var puff: Node3D = art.star(root, FIGHTER_LOCAL + Vector3(cos(a) * 0.55, 0.65, sin(a) * 0.55), 0.15, "!b5d6eb")
		var twp := puff.create_tween()
		twp.set_parallel(true)
		twp.tween_property(puff, "position:y", 1.75 + (j % 3) * 0.25, 0.65)
		twp.tween_property(puff, "scale", Vector3.ONE * 0.02, 0.55).set_delay(0.15)
		twp.chain().tween_callback(puff.queue_free)


func play_phase2_nova(art) -> void:
	if not is_instance_valid(root):
		return
	rival_awakened = true
	var blade=BoxMesh.new()
	blade.size=Vector3(.075,1.65,.12)
	var glow=_make_fx_mat("62dfff",.95,2.)
	for i in 8:
		var angle=i*TAU/8.
		var dir=Vector3(cos(angle),0,sin(angle))
		var shard=MeshInstance3D.new()
		shard.mesh=blade
		shard.material_override=glow
		shard.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(shard)
		shard.position=RIVAL_LOCAL+dir*2.2+Vector3.UP*.4
		shard.rotation.z=cos(angle)*.42
		var charge=shard.create_tween()
		charge.tween_property(shard,"position",RIVAL_LOCAL+dir*.85+Vector3.UP*1.5,.46)
		charge.tween_property(shard,"position:y",3.4,.36)
		charge.parallel().tween_property(shard,"scale",Vector3.ONE*.01,.36)
		charge.tween_callback(shard.queue_free)
	pulse_camera(Vector3(2.2, 0.35, 0.0), -2.6, 0.55)
	if mat_rival:
		mat_rival.set_shader_parameter("aura_color", Color("59cfff"))
		mat_rival.set_shader_parameter("aura_glow", 0.72)
	_spawn_shockwave(RIVAL_LOCAL + Vector3(0, 0.28, 0), "379fff", 0.4, 3.8, 0.55, false)
	_spawn_shockwave(RIVAL_LOCAL + Vector3(0, 1.10, 0), "a4faff", 0.3, 3.2, 0.48, true)
	for j in 18:
		var a := j * TAU / 18.0
		var st: Node3D = art.star(root, RIVAL_LOCAL + Vector3(0, 1.0, 0), 0.26, "!45baff" if j % 2 == 0 else "!dcffff")
		var tw: Tween = st.create_tween()
		tw.set_parallel(true)
		tw.tween_property(st, "position", RIVAL_LOCAL + Vector3(cos(a) * 3.4, 0.9 + absf(sin(a * 2.0)) * 2.3, sin(a) * 3.4), 0.54).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(st, "scale", Vector3.ONE * 0.02, 0.48).set_delay(0.14)
		tw.chain().tween_callback(st.queue_free)


func update(camera: Camera3D, elapsed: float, dt: float) -> void:
	if not is_instance_valid(root):
		return
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - dt)
		# Keep camera shake alive during hit-stop for visceral crunch!
		var s_hs := shake_trauma * shake_trauma * 0.48
		var hs_off := Vector3(sin(elapsed * 73.0) * s_hs, cos(elapsed * 81.0) * s_hs * 0.75, 0.0)
		var base_cam_hs := ARENA_POS + Vector3(0.0, 4.35, 14.8 + cam_zoom_bias) + hs_off
		var base_look_hs := ARENA_POS + Vector3(0.0, 1.75, -0.6) + cam_focus_bias + hs_off * 0.5
		camera.fov = 44.0
		camera.position = base_cam_hs
		camera.look_at(base_look_hs)
		return

	cam_time += dt
	entry_progress = minf(1.0, entry_progress + dt * 2.0)
	var ease_in := 1.0 - pow(1.0 - entry_progress, 3.0)

	# Smoothly decay dynamic camera focus, zoom & shake (hold steady during throw wind-up!)
	if not intro_cam_lock:
		cam_focus_bias = cam_focus_bias.lerp(Vector3.ZERO, minf(1.0, dt * 2.8))
		cam_zoom_bias = lerpf(cam_zoom_bias, 0.0, minf(1.0, dt * 2.8))
	shake_trauma = maxf(0.0, shake_trauma - dt * 1.85)
	var shake_off := Vector3.ZERO
	if shake_trauma > 0.001:
		var s := shake_trauma * shake_trauma * 0.44
		shake_off = Vector3(sin(elapsed * 61.0) * s, cos(elapsed * 67.0) * s * 0.72, 0.0)

	# Wide symmetrical Lok-Kingdom camera framing both pets (~18-22% height) & Starlight Castle dead-center!
	var breathe := Vector3(sin(cam_time * 0.55) * 0.32, cos(cam_time * 0.46) * 0.10, 0.0)
	var start_off := Vector3(0.0, 3.4, 5.2) * (1.0 - ease_in)
	var base_cam := ARENA_POS + Vector3(0.0, 4.35, 14.8 + cam_zoom_bias) + breathe + start_off + shake_off
	var base_look := ARENA_POS + Vector3(0.0, 1.75, -0.6) + cam_focus_bias + shake_off * 0.5
	camera.fov = 44.0
	camera.position = base_cam
	camera.look_at(base_look)

	# Rotate elemental ground magic circles, animate motes, shield domes & sideline hero
	if is_instance_valid(ring_p):
		ring_p.rotation.y = elapsed * 0.65
	if is_instance_valid(ring_e):
		ring_e.rotation.y = -elapsed * 0.65
	for m in floating_motes:
		var node: Node3D = m[0]
		if is_instance_valid(node):
			var bp: Vector3 = m[1]
			var ph: float = m[2]
			node.position = bp + Vector3(0.0, sin(elapsed * 1.5 + ph) * 0.35, 0.0)
			node.rotation.y = elapsed * 1.3 + ph
	for sh in [shield_p, shield_e]:
		if is_instance_valid(sh) and sh.visible:
			sh.rotation.y = elapsed * 1.2
			sh.scale = Vector3.ONE * (1.0 + sin(elapsed * 4.0) * 0.035)
	if is_instance_valid(sideline_hero):
		sideline_hero.get_child(1).position.y = 0.025 * sin(elapsed * 3.0)


func close() -> void:
	if is_instance_valid(satchel_node):
		satchel_node.queue_free()
	if is_instance_valid(root):
		root.queue_free()
	root = null
	fighter = null
	rival = null
	sideline_hero = null
	satchel_node = null
	mat_fighter = null
	mat_rival = null
	ring_p = null
	ring_e = null
	shield_p = null
	shield_e = null
	pillar_beams.clear()
	night_lights.clear()
	floating_motes.clear()
	rival_awakened = false
	intro_active = false
	intro_cam_lock = false
	settlement_mode = ""

func replace_pet(art,k,crowned,dusk):
	fighter.hide()
	fighter.queue_free()
	fighter=art.pet(root,k)
	fighter.position=FIGHTER_LOCAL
	fighter.rotation.y=1.4
	fighter.scale=Vector3.ONE*PET_SCALE
	if crowned: art.crown(fighter)
	mat_fighter=_clone_pet_material(art,fighter)
	mat_fighter.set_shader_parameter("dusk",dusk)
	ring_p.queue_free()
	ring_p=_make_magic_circle(art,FIGHTER_LOCAL,Data.get_type_info(Data.get_pet(k).type).fx)

func throw_ball(art,key):
	var ball=art.joint(root)
	var color={"ball1":"f05a44","ball2":"4da9da","ball3":"ffbe32"}[key]
	art.orb(ball,Vector3.ZERO,Vector3.ONE*.39,color)
	art.orb(ball,Vector3.ZERO,Vector3(.41,.12,.41),"!fff4cd")
	var origin=FIGHTER_LOCAL+Vector3.UP*2.
	var dest=RIVAL_LOCAL+Vector3.UP*1.3
	ball.position=origin
	var tw=ball.create_tween()
	tw.tween_method(func(t):
		ball.position=origin.lerp(dest,t)+Vector3.UP*12.*t*(1.-t)
		ball.rotation.z=t*TAU
	,0.,1.,.62)
	tw.tween_property(ball,"scale",Vector3.ONE*2.3,.12)
	tw.tween_property(ball,"scale",Vector3.ONE*.01,.16)
	tw.tween_callback(ball.queue_free)


func escape_ball(art):
	var center=RIVAL_LOCAL+Vector3.UP*1.15
	_spawn_shockwave(center,"ff9566",.15,2.6,.42,true)
	_spawn_shockwave(center,"fff4c4",.35,2.3,.32,false)
	for i in 12:
		var angle=TAU*i/12.
		var spark=art.star(root,center,.18,"!ffad57" if i%2 else "!fff1b8")
		var dest=center+Vector3(cos(angle)*1.6,sin(angle)*1.18+.4,.5)
		var tw=spark.create_tween().set_parallel()
		tw.tween_property(spark,"position",dest,.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(spark,"scale",Vector3.ONE*.01,.26).set_delay(.18)
		tw.chain().tween_callback(spark.queue_free)
	var jump=rival.create_tween()
	jump.tween_property(rival,"position:y",RIVAL_LOCAL.y+.75,.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump.tween_property(rival,"position:y",RIVAL_LOCAL.y,.27).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

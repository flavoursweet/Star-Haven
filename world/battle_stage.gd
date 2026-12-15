extends RefCounted
class_name BattleStage

## Independent floating 3D Dreamy Starlight Arena overlooking Starlight Castle.
## Manages arena geometry, light pillars, sideline cheering hero, shield domes,
## dynamic breathing/action camera, screen shake, and elemental 3D VFX.

const Data = preload("res://core/battle_data.gd")
const PAINTED_SHADER = preload("res://shaders/painted.gdshader")
const ARENA_GLB_PATH := "res://assets/models/windbell/battle_arena.glb"

# Positioned south of Starlight Castle (0, 54..138, -35) high in the open sky
# so looking North (-Z) frames the real Castle, Snow Peaks, Dragonspine & Sky Sanctuary!
const ARENA_POS := Vector3(0.0, 96.0, 118.0)
const FIGHTER_LOCAL := Vector3(-2.45, 0.0, 0.35)
const RIVAL_LOCAL := Vector3(2.45, 0.0, 0.35)
const HERO_LOCAL := Vector3(-4.55, 0.0, 2.05)

var root: Node3D
var arena_mat: ShaderMaterial
var arena_scene: PackedScene
var fighter: Node3D
var rival: Node3D
var sideline_hero: Node3D
var shield_p: Node3D
var shield_e: Node3D
var pillar_beams: Array[MeshInstance3D] = []
var night_lights: Array[OmniLight3D] = []
var floating_motes: Array = []

var cam_time := 0.0
var cam_focus_bias := Vector3.ZERO
var cam_zoom_bias := 0.0
var shake_trauma := 0.0
var entry_progress := 0.0


func open(parent: Node3D, art, chosen_id: int, opponent_id: int, has_crown: bool, dusk: float) -> void:
	close()
	root = Node3D.new()
	root.name = "StarlightBattleArena"
	root.position = ARENA_POS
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

	# 6 Luminous Vertical Sky Light Pillars rising from the colonnade crystals
	pillar_beams.clear()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.24
	beam_mesh.bottom_radius = 0.42
	beam_mesh.height = 18.0
	beam_mesh.radial_segments = 10
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color("7ef2ff38")
	beam_mat.emission_enabled = true
	beam_mat.emission = Color("7eefff")
	beam_mat.emission_energy_multiplier = 1.4
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for a in [-PI * 0.80, -PI * 0.65, -PI * 0.35, -PI * 0.20, PI * 0.08, PI * 0.92]:
		var bm := MeshInstance3D.new()
		bm.mesh = beam_mesh
		bm.material_override = beam_mat
		bm.position = Vector3(cos(a) * 7.85, 13.8, sin(a) * 7.85)
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bm)
		pillar_beams.append(bm)

	# Ambient floating golden starlight motes around the rear & flank arena arcs (keep South camera arc clear)
	floating_motes.clear()
	for i in 22:
		var ang := -PI * 1.12 + float(i) * (PI * 1.24) / 21.0
		var r := 5.6 + fmod(i * 1.37, 2.5)
		var base_p := Vector3(cos(ang) * r, 0.9 + fmod(i * 0.83, 3.6), sin(ang) * r)
		var mote = art.star(root, base_p, 0.075, "!ffe994" if i % 2 == 0 else "!8ef5ff")
		floating_motes.append([mote, base_p, ang])

	# Nighttime warm arena rim lights
	night_lights.clear()
	for lp in [Vector3(-4.2, 4.5, 3.5), Vector3(4.2, 4.5, 3.5)]:
		var ol := OmniLight3D.new()
		ol.position = lp
		ol.light_color = Color("ffcf80")
		ol.omni_range = 16.0
		ol.light_energy = 2.6 * dusk
		root.add_child(ol)
		night_lights.append(ol)

	# Spawn Fighter & Rival Pets with element-tinted duel rings & Shield Domes
	var p_data := Data.get_pet(chosen_id)
	var e_data := Data.get_pet(opponent_id)
	var p_col: String = Data.get_type_info(p_data["type"])["fx"]
	var e_col: String = Data.get_type_info(e_data["type"])["fx"]

	fighter = art.pet(root, chosen_id)
	fighter.position = FIGHTER_LOCAL
	fighter.rotation.y = 0.88
	fighter.scale = Vector3.ONE * 1.56
	if has_crown:
		art.crown(fighter)

	rival = art.pet(root, opponent_id)
	rival.position = RIVAL_LOCAL
	rival.rotation.y = -0.88
	rival.scale = Vector3.ONE * 1.56

	for entry in [[FIGHTER_LOCAL, p_col], [RIVAL_LOCAL, e_col]]:
		var pos: Vector3 = entry[0]
		var c: String = entry[1]
		art.ring(root, pos + Vector3.UP * 0.095, 1.32, 0.042, c)
		art.ring(root, pos + Vector3.UP * 0.095, 1.48, 0.018, "!fff4cc")

	shield_p = _make_shield_dome(art, FIGHTER_LOCAL, "!8cf6ff55")
	shield_e = _make_shield_dome(art, RIVAL_LOCAL, "!ffe08c55")

	# Spawn Sideline Hero cheering/commanding beside our Fighter!
	sideline_hero = art.explorer(root)
	sideline_hero.position = HERO_LOCAL
	sideline_hero.rotation.y = 1.05
	sideline_hero.scale = Vector3.ONE * 0.92

	cam_time = 0.0
	entry_progress = 0.0
	cam_focus_bias = Vector3.ZERO
	cam_zoom_bias = 0.0
	shake_trauma = 0.0
	set_dusk(dusk)


func _make_shield_dome(art, center: Vector3, tone: String) -> Node3D:
	var holder := Node3D.new()
	holder.position = center + Vector3.UP * 0.95
	root.add_child(holder)
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.25
	sph.height = 2.2
	sph.radial_segments = 16
	sph.rings = 8
	mi.mesh = sph
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(tone.trim_prefix("!"))
	sm.emission_enabled = true
	sm.emission = Color(tone.trim_prefix("!"))
	sm.emission_energy_multiplier = 0.7
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	art.ring(holder, Vector3(0, -0.35, 0), 1.32, 0.032, "!a4fff4")
	holder.visible = false
	return holder


func set_dusk(u: float) -> void:
	if arena_mat:
		arena_mat.set_shader_parameter("dusk", u)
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
	var tw := sideline_hero.create_tween()
	tw.tween_property(sideline_hero, "position:y", 0.42, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sideline_hero, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_QUAD)


func play_elemental_vfx(art, element: String, from_side: String, kind: String) -> void:
	if not is_instance_valid(root):
		return
	var fx_col: String = Data.get_type_info(element)["fx"]
	var src := FIGHTER_LOCAL if from_side == "player" else RIVAL_LOCAL
	var dst := RIVAL_LOCAL if from_side == "player" else FIGHTER_LOCAL

	if kind in ["guard", "charge"]:
		for j in 10:
			var a := j * TAU / 10.0
			var st: Node3D = art.star(root, src + Vector3(cos(a) * 1.15, 0.35, sin(a) * 1.15), 0.18, fx_col)
			var tw: Tween = st.create_tween()
			tw.set_parallel(true)
			tw.tween_property(st, "position:y", 2.35, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(st, "scale", Vector3.ONE * 0.02, 0.36).set_delay(0.1)
			tw.chain().tween_callback(st.queue_free)
		return

	# Elemental projectile stream + radial burst at target
	for j in 12:
		var a := j * TAU / 12.0
		var spread := Vector3(0.0, sin(a) * 0.55, cos(a) * 0.45)
		var orb: Node3D = art.orb(root, src + Vector3(0, 1.05, 0) + spread * 0.4, Vector3.ONE * 0.16, fx_col, 8)
		var tw: Tween = orb.create_tween()
		tw.tween_interval(j * 0.012)
		tw.tween_property(orb, "position", dst + Vector3(0, 1.05, 0) + spread * 0.3, 0.18).set_trans(Tween.TRANS_QUAD)
		tw.set_parallel(true)
		tw.tween_property(orb, "position", dst + Vector3(0, 1.15, 0) + Vector3(cos(a), sin(a), 0.25) * 1.55, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(orb, "scale", Vector3.ONE * 0.01, 0.24)
		tw.chain().tween_callback(orb.queue_free)


func play_phase2_nova(art) -> void:
	if not is_instance_valid(root):
		return
	pulse_camera(Vector3(1.2, 0.4, 0.0), -1.6, 0.45)
	for j in 16:
		var a := j * TAU / 16.0
		var st: Node3D = art.star(root, RIVAL_LOCAL + Vector3(0, 1.0, 0), 0.24, "!ff9c42" if j % 2 == 0 else "!ffe878")
		var tw: Tween = st.create_tween()
		tw.set_parallel(true)
		tw.tween_property(st, "position", RIVAL_LOCAL + Vector3(cos(a) * 2.8, 0.8 + absf(sin(a * 2.0)) * 1.9, sin(a) * 2.8), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(st, "scale", Vector3.ONE * 0.02, 0.42).set_delay(0.12)
		tw.chain().tween_callback(st.queue_free)


func update(camera: Camera3D, elapsed: float, dt: float) -> void:
	if not is_instance_valid(root):
		return
	cam_time += dt
	entry_progress = minf(1.0, entry_progress + dt * 2.4)
	var ease_in := 1.0 - pow(1.0 - entry_progress, 3.0)

	# Decay camera offsets & screen shake smoothly
	cam_focus_bias = cam_focus_bias.lerp(Vector3.ZERO, minf(1.0, dt * 5.0))
	cam_zoom_bias = lerpf(cam_zoom_bias, 0.0, minf(1.0, dt * 5.0))
	shake_trauma = maxf(0.0, shake_trauma - dt * 1.9)
	var shake_off := Vector3.ZERO
	if shake_trauma > 0.001:
		var s := shake_trauma * shake_trauma * 0.36
		shake_off = Vector3(sin(elapsed * 57.0) * s, cos(elapsed * 63.0) * s * 0.7, 0.0)

	var breathe := Vector3(sin(cam_time * 0.65) * 0.38, cos(cam_time * 0.52) * 0.12, 0.0)
	var start_off := Vector3(0.0, 3.2, 4.5) * (1.0 - ease_in)
	var base_cam := ARENA_POS + Vector3(0.0, 3.25, 9.4 + cam_zoom_bias) + breathe + start_off + shake_off
	var base_look := ARENA_POS + Vector3(0.0, 1.38, -0.5) + cam_focus_bias + shake_off * 0.5
	camera.fov = 45.0
	camera.position = base_cam
	camera.look_at(base_look)

	# Animate arena motes, shield rings & sideline hero idle breath
	for m in floating_motes:
		var node: Node3D = m[0]
		if is_instance_valid(node):
			var bp: Vector3 = m[1]
			var ph: float = m[2]
			node.position = bp + Vector3(0.0, sin(elapsed * 1.7 + ph) * 0.35, 0.0)
			node.rotation.y = elapsed * 1.4 + ph
	for sh in [shield_p, shield_e]:
		if is_instance_valid(sh) and sh.visible:
			sh.rotation.y = elapsed * 1.2
			sh.scale = Vector3.ONE * (1.0 + sin(elapsed * 4.0) * 0.035)
	if is_instance_valid(sideline_hero):
		sideline_hero.get_child(1).position.y = 0.025 * sin(elapsed * 3.0)


func close() -> void:
	if is_instance_valid(root):
		root.queue_free()
	root = null
	fighter = null
	rival = null
	sideline_hero = null
	shield_p = null
	shield_e = null
	pillar_beams.clear()
	night_lights.clear()
	floating_motes.clear()

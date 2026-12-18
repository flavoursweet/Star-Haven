extends Node3D

const Art=preload("res://town.gd")
const HUD=preload("res://ui.gd")
const QualityMgr=preload("res://core/quality_manager.gd")
const Registry=preload("res://core/world_registry.gd")
const TouchInput=preload("res://core/touch_camera_input.gd")
const ChunkMgr=preload("res://world/chunk_manager.gd")
const WorldLayoutData=preload("res://world/world_layout.gd")
const TerrainH=preload("res://world/terrain_height.gd")
const Continent=preload("res://world/continent_builder.gd")
const ExploreMgr=preload("res://world/exploration_manager.gd")
const BattleEngineCls=preload("res://core/battle_engine.gd")
const BattleStageCls=preload("res://world/battle_stage.gd")
const BgmMgrCls=preload("res://core/bgm_manager.gd")

const WINDBELL_ORIGIN=Vector3(-145.0,14.0,255.0)
const SPAWNS=[Vector3.ZERO,Vector3(-1.44,0,4.28),Vector3(-14.1,0,14.87),Vector3(13,0,3)]
const WILD_IDS=preload("res://core/battle_data.gd").WILD_IDS
const EXTRA_SPAWNS={
	8: Vector3(-12.5,0.0,-13.5),
	9: Vector3(-16.1,0.24,9.6),
	10: Vector3(-4.2,0.0,12.6),
	11: Vector3(14.8,0.0,13.4),
	12: Vector3(2.8,0.0,-5.8),
	13: Vector3(-19.2,0.28,8.2),
}
const EXTRA_YAW={8:0.55, 9:0.75, 10:-0.35, 11:-1.85, 12:-0.42, 13:0.35}
const PATTERNS=[[],[2,5,2,3],[5,3,2,6],[3,6,4,5]]
const RADIUS=47.

var env=Environment.new()
var sun=DirectionalLight3D.new()
var sky_mat=ShaderMaterial.new()
var art=Art.new()
var leisure=preload("res://world/leisure.gd").new()
var life=preload("res://world/town_life.gd").new()
var ui=HUD.new()
var quality=QualityMgr.new()
var registry=Registry.new()
var touch_input=TouchInput.new()
var chunks=ChunkMgr.new()
var continent=Continent.new()
var explore=ExploreMgr.new()
var legacy_backup_pending=false
var growth=preload("res://core/growth.gd").new()
var training=preload("res://ui/training.gd").new()
var retreated=false
var payout=""
var battle_rewards=[]
var battle_coins=0
var battle_book=""
var album_new=false
var tickets_unlocked=false
var caught_pet={}
var story=preload("res://core/story6.gd").new()
var battle_engine=BattleEngineCls.new()
var battle_stage=BattleStageCls.new()
var bgm=BgmMgrCls.new()
var camera=Camera3D.new()
var windbell_hub:Node3D
var hero:Node3D
var buddy:Node3D
var wild=[null]
var wild_map:Dictionary={}
var arena:Node3D
var marker:Node3D
var elapsed=0.0
var wave=0.0
const DEFAULT_ORBIT=0.066
const DEFAULT_PITCH=0.36
const DEFAULT_ZOOM=11.4
var orbit=DEFAULT_ORBIT
var pitch=DEFAULT_PITCH
var zoom=DEFAULT_ZOOM
var focus=Vector3.ZERO
var route=[]
var target_id=0
var mode="island"
var chosen=0
var friends=[0]
var opponent=1
var hp=12
var enemy_hp=12
var turn=0
var charge=0
var notice=0.0
var sound_on=true
var slots=preload("res://core/save_slots.gd").new()
var saves=preload("res://ui/save_menu.gd").new()
var managed_save=false
var save_path="user://friends.cfg"
var found=[]
const FESTIVAL_PRIZE={"star":1,"gold":100}
var festival_paid=false
var lit=false
var night=false
var lighting=0.0
var goal=-1
var migrating=false
var audio_cache={}
var busy=false
var battle_seq_id:int=0
var fighter:Node3D
var rival:Node3D
var grid=AStarGrid2D.new()
var current_region_id="windbell_plains"
var region_check_timer=0.0
var fps_ui_timer=0.0
var on_sky_realm=false
var explore_target_id=""
var saved_explore=[]
var fading=false
var chunk_tier=-1
var crossing_clock=0.
var outside_paused=false
var exit_margin=0.035
var opening_duel:bool=false
var fresh_start:bool=false


func wb_world(local_pos:Vector3)->Vector3:
	return WINDBELL_ORIGIN+local_pos


func get_player_xz()->Vector2:
	return Vector2(hero.position.x,hero.position.z) if hero else Vector2(WINDBELL_ORIGIN.x,WINDBELL_ORIGIN.z)


func _ready():
	if DisplayServer.get_name()!="headless":
		get_window().min_size=Vector2i(960,540)
	var pending_opening:=false
	var tree:=get_tree()
	if tree and tree.has_meta("windbell_fresh_start"):
		fresh_start=bool(tree.get_meta("windbell_fresh_start"))
		tree.remove_meta("windbell_fresh_start")
	if tree and tree.has_meta("windbell_opening_duel"):
		pending_opening=bool(tree.get_meta("windbell_opening_duel"))
		tree.remove_meta("windbell_opening_duel")
	growth.setup(life.journal)
	managed_save=save_path=="user://friends.cfg"
	if managed_save:
		slots.startup()
		save_path=slots.path(slots.active)
	if not slots.blocked and not fresh_start: restore()
	setup_light()
	quality.apply(get_viewport(),sun,env)
	continent.build_global_world(self)
	windbell_hub=Node3D.new()
	windbell_hub.name="WindbellFestivalHub"
	windbell_hub.position=WINDBELL_ORIGIN+Vector3(0,0.08,0)
	add_child(windbell_hub)
	art.mill_model=continent.town_windmill
	art.park(windbell_hub,true)
	continent.town_windmill.reparent(art.street,true)
	register_world_entities()
	explore.build(self,registry,saved_explore)
	build_grid()
	hero=art.ranger(self,true)
	art.dress(hero,life.journal.winter.worn)
	if life.journal.winter.phase>=life.journal.winter.REPORT:
		art.show_present(hero,life.journal.winter.gift)
	hero.position=wb_world(Vector3(-1.42,0,10.58))
	hero.position.y=sample_stand_y(hero.position.x,hero.position.z)
	hero.rotation.y=PI-.27
	for i in range(1,4):
		var w=art.pet(self,i)
		w.position=wb_world(SPAWNS[i])
		w.position.y=sample_stand_y(w.position.x,w.position.z)
		w.rotation.y=-SPAWNS[i].x*0.112
		wild.append(w)
		wild_map[i]=w
	for k in [8,9,10,11,12,13]:
		var w=art.pet(self,k)
		var lp:Vector3=EXTRA_SPAWNS[k]
		if k in [9,13]:
			w.position=wb_world(lp)
			w.get_child(0).visible=false
		else:
			if not walkable_local(lp):
				var cell_pt=nearest_cell(lp)
				if cell_pt!=null:
					lp=local_point(cell_pt)
			w.position=wb_world(lp)
			w.position.y=sample_stand_y(w.position.x,w.position.z)
		w.rotation.y=float(EXTRA_YAW.get(k,0.0))
		wild_map[k]=w
		registry.register_entity("windbell_wild_%d"%k,"wild_pet","windbell_plains",w.position,{"pet_id":k})
	art.walks_setup(self)
	marker=art.joint(self)
	art.ring(marker,Vector3.UP*0.12,0.42,0.045,"!fff3ad")
	art.star(marker,Vector3.UP*0.35,0.2,"!fffce9")
	marker.hide()
	add_child(camera)
	camera.current=true
	camera.fov=55
	if quality.touch_device: pitch=.485
	camera.near=0.35
	camera.far=1900.0
	add_child(ui)
	ui.build(self)
	leisure.g=self
	life.setup(self)
	training.setup(self)
	new_buddy()
	focus=hero.position+Vector3.UP*1.5
	update_view(0.0)
	update_tags()
	lighting=1.0 if night else 0.0
	apply_light()
	refresh_quest()
	ui.refresh_quality(quality.get_tier_label())
	ui.refresh_explore(explore.get_collected_count(),explore.get_total_count())
	ui.refresh_currency(life.journal.gold,life.journal.star_coins)
	_update_current_region(true)
	ui.update_minimap(get_player_xz(),hero.rotation.y,orbit)
	if migrating:
		if save_game(): info("上次结识的伙伴也来参加星灵群岛冒险了。",3.0)
	if managed_save:
		saves.setup(self)
		if slots.message: info(slots.message,6.)
		if not slots.blocked and (fresh_start or not FileAccess.file_exists(save_path)): save_game()
	if lit and not festival_paid and not slots.blocked: award_festival()
	bgm.setup(self)
	_handle_capture_args()
	if pending_opening and DisplayServer.get_name()!="headless":
		start_opening_duel.call_deferred()


func sample_stand_y(x:float,z:float)->float:
	if on_sky_realm:
		var sky=WorldLayoutData.get_region("aetherial_sky_sanctuary")
		if Vector2(x,z).distance_to(sky["center"])<52.0:
			return float(sky["base_elevation"])+5.0
	if Vector2(x,z).distance_to(TerrainH.WINDBELL_HUB_XZ)<46: return 14.08
	return TerrainH.sample_height(x,z)


func _sync_stream_chunks(immediate:bool=false):
	var cfg=quality.get_preset()
	if chunk_tier!=quality.current_tier:
		chunks.release_all(continent.unload_chunk)
		chunk_tier=quality.current_tier
		explore.draw_distance=[19.,34.,60.][chunk_tier]
		immediate=true
	explore.update_area(hero.position,immediate)
	if immediate: continent.update_crossings(hero.position,chunk_tier)
	chunks.update_focus(hero.position,cfg["chunk_radius"],continent.unload_chunk)
	var budget=9 if immediate and not quality.touch_device else 1
	chunks.step_budgeted_loads(budget,func(coord:Vector2i): return continent.build_chunk(coord,cfg["grass_density"]))


func register_world_entities():
	registry.mark_region_discovered("windbell_plains")
	for j in art.SEEDS.size():
		registry.register_entity("windbell_bell_%d"%j,"collectible","windbell_plains",wb_world(art.SEEDS[j]),{"state":"collected" if j in found else "active"})
	registry.register_entity("windbell_lantern_sign","interactable","windbell_plains",wb_world(art.PORCH),{"state":"lit" if lit else "active"})
	for i in range(1,4):
		registry.register_entity("windbell_wild_%d"%i,"wild_pet","windbell_plains",wb_world(SPAWNS[i]),{"pet_id":i})
	for i in art.LOCALS.size():
		registry.register_entity("town_pal_%02d"%i,"town_pet","windbell_plains",art.residents[i].global_position,{"pet_id":art.LOCALS[i][0]})
	for r in WorldLayoutData.REGIONS:
		var rc:Vector2=r["center"]
		registry.register_entity("waypoint_"+r["id"],"waypoint",r["id"],Vector3(rc.x,r["base_elevation"],rc.y),{"name":r["name"]})


func _handle_capture_args():
	var args=OS.get_cmdline_user_args()
	var caps={}
	for a in args:
		for key in ["world","town","castle","plains","map"]:
			var prefix="--capture-"+key+"="
			if a.begins_with(prefix):
				caps[key]=a.trim_prefix(prefix)
	if caps.is_empty(): return
	_run_captures.call_deferred(caps)


func _run_captures(caps:Dictionary):
	for _i in 10:
		_sync_stream_chunks(true)
		await get_tree().process_frame
	if caps.has("world"):
		orbit=-0.52
		pitch=0.28
		zoom=17.0
		update_view(1.0)
		for _i in 4: await get_tree().process_frame
		var img=get_viewport().get_texture().get_image()
		if img: img.save_png(caps["world"])
	if caps.has("town"):
		teleport_to_region("stardew_town",true)
		for _i in 10:
			_sync_stream_chunks(true)
			await get_tree().process_frame
		orbit=0.05
		pitch=0.14
		zoom=19.0
		update_view(1.0)
		for _i in 4: await get_tree().process_frame
		var img_t=get_viewport().get_texture().get_image()
		if img_t: img_t.save_png(caps["town"])
	if caps.has("castle"):
		teleport_to_region("starlight_castle",true)
		for _i in 10:
			_sync_stream_chunks(true)
			await get_tree().process_frame
		mode="preview"
		camera.position=Vector3(-18.0,64.0,98.0)
		camera.look_at(Vector3(0.0,78.0,-26.0))
		for _i in 4: await get_tree().process_frame
		var img_c=get_viewport().get_texture().get_image()
		if img_c: img_c.save_png(caps["castle"])
		mode="island"
	if caps.has("plains"):
		hero.position=Vector3(-108.0,TerrainH.sample_height(-108.0,236.0),236.0)
		hero.rotation.y=-2.4
		buddy.position=hero.position+Vector3(-1.4,0,0.8)
		buddy.position.y=TerrainH.sample_height(buddy.position.x,buddy.position.z)
		_sync_stream_chunks(true)
		_update_current_region(true)
		for _i in 8: await get_tree().process_frame
		orbit=-0.58
		pitch=0.14
		zoom=14.5
		update_view(1.0)
		ui.update_minimap(get_player_xz(),hero.rotation.y,orbit)
		for _i in 4: await get_tree().process_frame
		var img_p=get_viewport().get_texture().get_image()
		if img_p: img_p.save_png(caps["plains"])
	if caps.has("map"):
		open_world_map()
		for _i in 4: await get_tree().process_frame
		var img2=get_viewport().get_texture().get_image()
		if img2: img2.save_png(caps["map"])
	get_tree().quit(0)


func setup_light():
	env.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	sky_mat.shader=preload("res://shaders/sky.gdshader")
	sky.sky_material=sky_mat
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=0.92
	env.ambient_light_color=Color("cbe2ff")
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.2
	env.fog_enabled=true
	env.fog_light_color=Color("b9e4f5")
	env.fog_sky_affect=0.22
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=120.0
	env.fog_depth_end=760.0
	env.fog_depth_curve=1.18
	env.fog_density=0.74
	env.glow_enabled=true
	env.glow_intensity=0.30
	env.glow_bloom=0.0
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	add_child(sun)
	sun.rotation_degrees=Vector3(-47,37,0)
	sun.light_color=Color("fff2d9")
	sun.light_energy=1.95
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=64
	sun.shadow_opacity=.72
	sun.light_angular_distance=2.0
	sun.shadow_blur=1.4
	sun.shadow_normal_bias=1.6


func restore():
	var c=ConfigFile.new()
	if c.load(save_path)!=OK:
		if save_path!="user://friends.cfg": return
		var home=OS.get_user_data_dir().get_base_dir()
		var previous=home.path_join("StarlingIsles25/friends.cfg")
		if not FileAccess.file_exists(previous): previous=home.path_join("StarlingIsles02/friends.cfg")
		if not FileAccess.file_exists(previous): previous=home.path_join("StarlingIsles/friends.cfg")
		if not FileAccess.file_exists(previous) or c.load(previous)!=OK: return
		migrating=true
	legacy_backup_pending=save_path=="user://friends.cfg" and not c.has_section("growth") and FileAccess.file_exists(save_path)
	life.restore(c)
	story.restore(c)
	var items=c.get_value("festival","bells",[])
	if items is Array:
		for j in items:
			if j is int and j in [0,1,2] and j not in found: found.append(j)
	lit=found.size()==3 and c.get_value("festival","lit",false)==true
	festival_paid=c.get_value("festival","paid",false)==true
	night=lit and c.get_value("festival","night",false)==true
	var stored=c.get_value("island","friends",[])
	if stored is Array:
		for k in stored:
			if k is int and k in WILD_IDS and k not in friends: friends.append(k)
	var selected=c.get_value("island","active",0)
	growth.restore(c,friends,selected)
	# Some older slots recorded ownership only in the roster.
	for pet in growth.pets.values():
		if pet.kind in WILD_IDS and pet.kind not in friends: friends.append(pet.kind)
	chosen=growth.captain().kind
	sound_on=c.get_value("island","sound",true)==true
	var saved_tier=c.get_value("display","quality",quality.get_default_tier())
	if saved_tier is int: quality.current_tier=clampi(saved_tier,0,2)
	else: quality.current_tier=quality.get_default_tier()
	var exp_arr=c.get_value("world","explore_collected",[])
	if exp_arr is Array: saved_explore=exp_arr


func album_count():
	var total=0
	for k in WILD_IDS:
		if k in friends: total+=1
	return total

func claim_album():
	var j=life.journal
	if j.album_paid or album_count()!=WILD_IDS.size(): return false
	j.album_paid=true
	j.gold+=j.ALBUM_PRIZE.gold
	j.star_coins+=j.ALBUM_PRIZE.star
	if save_game(false):
		ui.tasks.refresh(self)
		return true
	j.album_paid=false
	j.gold-=j.ALBUM_PRIZE.gold
	j.star_coins-=j.ALBUM_PRIZE.star
	return false

func save_game(refresh_tasks=true):
	if refresh_tasks and ui and ui.quest: ui.tasks.refresh(self)
	if legacy_backup_pending:
		var backup="user://friends_before_growth.cfg"
		if not FileAccess.file_exists(backup) and DirAccess.copy_absolute(save_path,backup)!=OK:
			info("备份旧存档失败，未覆盖旧进度。",6.)
			return false
		legacy_backup_pending=false
	var c=ConfigFile.new()
	growth.store(c)
	story.store(c)
	life.journal.store_in(c)
	c.set_value("festival","bells",found)
	c.set_value("festival","lit",lit)
	c.set_value("festival","paid",festival_paid)
	c.set_value("festival","night",night)
	c.set_value("island","friends",friends)
	c.set_value("island","active",growth.captain().kind)
	c.set_value("island","sound",sound_on)
	c.set_value("display","quality",quality.current_tier)
	c.set_value("world","explore_collected",explore.collected_ids)
	var ok=false
	if managed_save:
		ok=not slots.blocked and slots.write(slots.active,c)
	else:
		ok=c.save(save_path)==OK
	if not ok:
		info("本地存档未能写入，请检查目录权限。",6.0)
		return false
	ui.refresh_currency(life.journal.gold,life.journal.star_coins)
	return true


func new_buddy():
	leisure.cancel()
	if buddy: buddy.queue_free()
	life.trail.clear()
	life.trail_timer=0.
	buddy=art.pet(self,life.current_pet())
	buddy.scale=Vector3.ONE*0.878
	var bp=hero.position+Vector3(1.29,0,.36)
	if hero.position.distance_to(WINDBELL_ORIGIN)<43 and not walkable_local(bp-WINDBELL_ORIGIN):
		bp=hero.position
	bp.y=sample_stand_y(bp.x,bp.z)
	buddy.position=bp
	buddy.rotation.y=0.22
	if lit: art.crown(buddy)
	ui.refresh()
	for k in WILD_IDS:
		var wn:Node3D=wild_map.get(k)
		if wn:
			wn.visible=windbell_hub.visible and growth.available(k)
		if ui.pet_tags.has(k):
			ui.pet_tags[k].visible=wn!=null and wn.visible


func info(msg,seconds=2.4):
	ui.toast.text=msg
	ui.toast.get_parent().show()
	notice=seconds


func chime(freq):
	if not sound_on or AudioServer.get_driver_name()=="Dummy": return
	if not audio_cache.has(freq):
		var wav=AudioStreamWAV.new()
		wav.mix_rate=22050
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		var samples=PackedByteArray()
		samples.resize(12000)
		for i in 6000:
			var t=i/22050.0
			var phase=TAU*freq*t
			var env_v=minf(1,t*94)*exp(-17*t)
			samples.encode_s16(2*i,roundi(4300*env_v*(sin(phase)+0.21*sin(phase*2.003))))
		wav.data=samples
		audio_cache[freq]=wav
	var player=AudioStreamPlayer.new()
	add_child(player)
	player.stream=audio_cache[freq]
	player.finished.connect(player.queue_free)
	player.play()


func sfx_impact(kind:String):
	if not sound_on or AudioServer.get_driver_name()=="Dummy": return
	var key="sfx_"+kind
	if not audio_cache.has(key):
		var wav=AudioStreamWAV.new()
		wav.mix_rate=22050
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		var n_samp=7000 if kind in ["heavy","break"] else 4800
		var samples=PackedByteArray()
		samples.resize(n_samp*2)
		var rng_s=RandomNumberGenerator.new()
		rng_s.seed=909
		for i in n_samp:
			var t=float(i)/22050.0
			var v=0.0
			if kind=="dice":
				v=exp(-58.0*t)*(sin(TAU*976.0*t)*.65+sin(TAU*1724.0*t)*.42+rng_s.randf_range(-.6,.6))
			elif kind=="hit":
				var f=lerpf(210.0,62.0,minf(1.0,t*14.0))
				v=exp(-22.0*t)*(sin(TAU*f*t)*0.78+rng_s.randf_range(-0.35,0.35)*exp(-48.0*t))
			elif kind=="heavy":
				var f=lerpf(165.0,44.0,minf(1.0,t*10.0))
				v=exp(-12.5*t)*(sin(TAU*f*t)*0.85+0.35*sin(TAU*f*2.02*t)+rng_s.randf_range(-0.45,0.45)*exp(-30.0*t))
			elif kind=="break":
				v=exp(-16.0*t)*(sin(TAU*1340.0*t)*0.45+sin(TAU*890.0*t)*0.35+rng_s.randf_range(-0.6,0.6)*exp(-24.0*t))
			else:
				v=exp(-11.0*t)*(sin(TAU*587.0*t)*0.45+sin(TAU*880.0*t)*0.40+sin(TAU*1175.0*t)*0.22)
			samples.encode_s16(2*i,clampi(roundi(v*6400.0),-30000,30000))
		wav.data=samples
		audio_cache[key]=wav
	var player=AudioStreamPlayer.new()
	add_child(player)
	player.stream=audio_cache[key]
	player.finished.connect(player.queue_free)
	player.play()


func sfx_battle_cue(kind:String):
	if not sound_on or AudioServer.get_driver_name()=="Dummy": return
	var key="cue_"+kind
	if not audio_cache.has(key):
		var rate:=22050
		var dur:=0.26 if kind=="throw" else (0.48 if kind=="summon" else (0.96 if kind=="victory" else (0.86 if kind=="defeat" else 0.56)))
		var n_samp:=int(round(dur*rate))
		var wav:=AudioStreamWAV.new()
		wav.mix_rate=rate
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		var samples:=PackedByteArray()
		samples.resize(n_samp*2)
		var rng_c:=RandomNumberGenerator.new()
		rng_c.seed=7312
		for i in n_samp:
			var t:=float(i)/float(rate)
			var v:=0.0
			if kind=="throw":
				var f:=lerpf(210.0,680.0,minf(1.0,t/0.22))
				var env_w:=sin(PI*minf(1.0,t/0.25))
				v=env_w*(sin(TAU*f*t)*0.45+rng_c.randf_range(-0.35,0.35)*0.45)
			elif kind=="blade_charge":
				var phase:=TAU*(250.*t+650.*t*t)
				v=sin(PI*t/dur)*(.40*sin(phase)+.22*sin(phase*1.5)+.10*sin(phase*3.))
			elif kind=="summon":
				var notes:=[523.25,659.25,783.99,1046.50]
				for ni in notes.size():
					var nt:=t-float(ni)*0.055
					if nt>0.0:
						var e:=minf(1.0,nt*90.0)*exp(-nt*8.5)
						v+=e*(sin(TAU*notes[ni]*nt)*0.42+0.18*sin(TAU*notes[ni]*2.0*nt))
			elif kind=="victory":
				var seq:=[[0.0,392.0,0.14],[0.12,523.25,0.14],[0.24,659.25,0.14],[0.38,783.99,0.52]]
				for item in seq:
					var st:float=item[0]
					var freq_v:float=item[1]
					var hold:float=item[2]
					if t>=st:
						var nt:=t-st
						var e:=minf(1.0,nt*70.0)*exp(-nt*(12.0 if hold<0.2 else 3.6))
						v+=e*(sin(TAU*freq_v*nt)*0.45+0.24*sin(TAU*freq_v*2.0*nt)+0.10*sin(TAU*freq_v*3.0*nt))
				if t>=0.38:
					var ct:=t-0.38
					v+=minf(1.0,ct*70.0)*exp(-ct*3.2)*sin(TAU*1046.50*ct)*0.32
			elif kind=="defeat":
				var seq_d:=[[0.0,329.63],[0.17,293.66],[0.34,261.63],[0.52,220.00]]
				for item in seq_d:
					var st:float=item[0]
					var freq_d:float=item[1]
					if t>=st:
						var nt:=t-st
						var e:=minf(1.0,nt*55.0)*exp(-nt*5.2)
						v+=e*(sin(TAU*freq_d*nt)*0.55+0.15*sin(TAU*freq_d*2.0*nt))
			else:
				# "loot" sparkling reward chime
				var lnotes:=[659.25,830.61,987.77,1318.51]
				for li in lnotes.size():
					var nt:=t-float(li)*0.07
					if nt>0.0:
						var e:=minf(1.0,nt*80.0)*exp(-nt*7.8)
						v+=e*(sin(TAU*lnotes[li]*nt)*0.44+0.20*sin(TAU*lnotes[li]*2.0*nt))
			samples.encode_s16(2*i,clampi(roundi(v*5800.0),-30000,30000))
		wav.data=samples
		audio_cache[key]=wav
	var player:=AudioStreamPlayer.new()
	add_child(player)
	player.stream=audio_cache[key]
	player.finished.connect(player.queue_free)
	player.play()


func sound_switch():
	sound_on=not sound_on
	bgm.notify_user_gesture()
	bgm.tick(0.25,sound_on,mode,current_region_id,hero.position.distance_to(WINDBELL_ORIGIN))
	ui.mute.text="音效  开" if sound_on else "音效  关"
	chime(880)
	save_game()


func cycle_quality():
	quality.cycle_tier(get_viewport(),sun,env)
	apply_light()
	ui.refresh_quality(quality.get_tier_label())
	chime(659)
	info("画质已切换为：%s（WebGL 2 兼容渲染）"%quality.get_tier_label(),2.0)
	save_game()


func open_world_map():
	if mode=="world_map":
		close_book()
		return
	if mode!="island": return
	mode="world_map"
	touch_input.reset()
	if ui.joystick: ui.joystick.reset()
	notice=0
	chime(698)
	ui.world_map_modal()


func castle_locked(id):
	return id=="starlight_castle" and not life.journal.gate_pass

func blocked_by_gate(pos):
	if life.journal.gate_pass or on_sky_realm or current_region_id=="starlight_castle": return false
	if not castle_locked(WorldLayoutData.get_region_at_xz(Vector2(pos.x,pos.z)).id): return false
	if notice<=0: info("通过小剑的出镇考核后可进入星辉城堡。",2.4)
	return true

func request_teleport(region_id:String):
	if fading or mode!="world_map" or castle_locked(region_id): return
	close_book()
	_crossfade(region_id,true)

func _crossfade(id:String,warp:bool):
	if fading: return
	if DisplayServer.get_name()=="headless":
		if warp: teleport_to_region(id)
		else: _activate_region(id,false)
		return
	fading=true
	touch_input.reset()
	if ui.joystick: ui.joystick.reset()
	var curtain=ui.panel(ui.base,0,0,1280,720,"102c42",0)
	ui.full_width(curtain,true)
	curtain.mouse_filter=Control.MOUSE_FILTER_STOP
	curtain.modulate.a=0.
	ui.label(curtain,WorldLayoutData.get_region(id)["name"],0,297,1280,104,34,"fff0ba",true)
	var tw=create_tween()
	tw.tween_property(curtain,"modulate:a",1.,.18)
	await tw.finished
	if warp: teleport_to_region(id)
	else: _activate_region(id,false)
	# Prioritize the nearest terrain under the curtain on touch devices.
	if quality.touch_device:
		for i in 3:
			await get_tree().process_frame
			_sync_stream_chunks()
	await get_tree().process_frame
	var reveal=create_tween()
	reveal.tween_property(curtain,"modulate:a",0.,.24)
	await reveal.finished
	curtain.queue_free()
	fading=false

func set_outside_paused(paused:bool):
	outside_paused=paused
	continent.world_root.visible=not paused
	explore.root.visible=not paused
	windbell_hub.visible=not paused and current_region_id=="windbell_plains"
	for k in WILD_IDS:
		if wild_map.has(k):
			wild_map[k].visible=windbell_hub.visible and growth.available(k)
	if paused:
		leisure.cancel()
		marker.hide()

func _activate_region(id:String,silent:bool):
	if continent.active_region!=id:
		# Keep overlapping road chunks when walking through a boundary.
		# update_focus releases everything outside the new radius on a warp.
		continent.load_region(id)
	current_region_id=id
	set_outside_paused(false)
	_sync_stream_chunks(true)
	var data=WorldLayoutData.get_region(id)
	ui.set_region_display(data["name"],data["level_range"])
	var newly=registry.mark_region_discovered(id)
	if newly and not silent:
		chime(988)
		info("发现新区域  ·  "+data["name"],3.)
	update_view(0.)
	update_tags()

func teleport_to_region(region_id:String,silent:bool=false):
	if not silent and castle_locked(region_id): return
	var r=WorldLayoutData.get_region(region_id)
	var dest_xz:Vector2=r["center"]
	var view_orbit=0.0
	on_sky_realm=(region_id=="aetherial_sky_sanctuary")
	match region_id:
		"starlight_castle":
			dest_xz=Vector2(0.0,44.0)
			view_orbit=0.0
		"stardew_town":
			dest_xz=Vector2(0.0,174.0)
			view_orbit=0.0
		"windbell_plains":
			dest_xz=Vector2(WINDBELL_ORIGIN.x-1.42,WINDBELL_ORIGIN.z+10.58)
			view_orbit=.066
		"blazing_caldera":
			# The inner rim faces a steep slope. Arrive on the open southern approach.
			dest_xz=Vector2(290.,-261.)
		"mirror_moon_lake":
			dest_xz=Vector2(-270.0,-142.0)
			view_orbit=0.25
		"aetherial_sky_sanctuary":
			dest_xz=Vector2(0.0,-202.0)
			view_orbit=0.0
		_:
			dest_xz=r["center"]+Vector2(0.0,28.0)
			view_orbit=0.0

	var dest_y=sample_stand_y(dest_xz.x,dest_xz.y)
	route.clear()
	target_id=0
	goal=-1
	marker.hide()
	hero.position=Vector3(dest_xz.x,dest_y,dest_xz.y)
	life.trail.clear()
	life.trail_timer=0.
	hero.rotation.y=PI
	var bp=hero.position+Vector3(1.29,0,.36)
	if hero.position.distance_to(WINDBELL_ORIGIN)<43 and not walkable_local(bp-WINDBELL_ORIGIN):
		bp=hero.position
	bp.y=sample_stand_y(bp.x,bp.z)
	buddy.position=bp
	orbit=view_orbit
	pitch=0.26
	zoom=17.5
	clear_intent()
	if region_id=="windbell_plains":
		pitch=.485 if quality.touch_device else DEFAULT_PITCH
		zoom=DEFAULT_ZOOM
	focus=hero.position+Vector3.UP*1.8
	if mode=="world_map": close_book()
	_activate_region(region_id,true)
	update_view(1.0)
	update_tags()
	ui.update_minimap(get_player_xz(),hero.rotation.y,orbit)
	if not silent:
		chime(880)
		info("已抵达「%s」 · %s"%[r["name"],r["level_range"]],2.8)


func _update_current_region(silent:bool=false):
	var r:Dictionary
	if on_sky_realm:
		r=WorldLayoutData.get_region("aetherial_sky_sanctuary")
	else:
		r=WorldLayoutData.get_region_at_xz(get_player_xz())
	var rid:String=r["id"]
	if silent:
		_activate_region(rid,true)
	elif rid!=current_region_id and not fading:
		# Hysteresis keeps returning across the same border from flashing the screen.
		var current=WorldLayoutData.get_region(current_region_id)
		var old_score=get_player_xz().distance_to(current.center)/current.radius
		var new_score=get_player_xz().distance_to(r.center)/r.radius
		if old_score-new_score>exit_margin: _crossfade(rid,false)


func reset_view():
	orbit=DEFAULT_ORBIT
	pitch=.485 if quality.touch_device else DEFAULT_PITCH
	zoom=DEFAULT_ZOOM
	chime(523)


func update_view(dt):
	var shoulder=1.-smoothstep(.17,.49,pitch)
	var target_focus=hero.position+leisure.focus_offset+Vector3.UP*(1.35+shoulder*1.42)+Vector3(cos(orbit),0,-sin(orbit))*shoulder*1.37
	focus=focus.lerp(target_focus,1.0 if dt<=0.0 else 1.0-exp(-7.5*dt))
	var dir=Vector3(sin(orbit)*cos(pitch),sin(pitch),cos(orbit)*cos(pitch))
	var cam_pos=focus+dir*zoom
	if not on_sky_realm:
		var ground_under_cam=TerrainH.sample_height(cam_pos.x,cam_pos.z)+1.15
		if cam_pos.y<ground_under_cam:
			cam_pos.y=ground_under_cam
	camera.position=cam_pos
	camera.look_at(focus)
	update_occlusion(dt)

func _place_overhead_tag(tag:Control, world_pos:Vector3, w:float, placed:Array)->bool:
	if not camera.is_position_in_frustum(world_pos) or not unobstructed(world_pos):
		tag.visible=false
		return false
	tag.visible=true
	var q=camera.unproject_position(world_pos)-ui.base.position
	var p2=Vector2(clampf(q.x-w*0.5,12.0,1268.0-w),clampf(q.y-42.0,104.0,602.0))
	# Leave the left HUD / quest card and right minimap fully tappable.
	if p2.y<254.0 and p2.x>1082.0-w: p2.x=1082.0-w
	if (p2.y<184.0 or (ui.touch_ui_active and 390<p2.y and p2.y<504)) and p2.x<324.0: p2.x=324.0
	for _attempt in 4:
		var overlaps=false
		for prev in placed:
			if absf(prev.x-p2.x)<maxf(118.0,w+4.0) and absf(prev.y-p2.y)<38.0:
				overlaps=true
				break
		if not overlaps: break
		p2.y+=40.0 if q.y<375.0 else -40.0
	p2.y=clampf(p2.y,104.0,602.0)
	placed.append(p2)
	tag.position=p2
	return true


func update_tags():
	var near_wb=hero.position.distance_to(WINDBELL_ORIGIN)<42.0
	var placed=[]
	var sign_pos=wb_world(art.PORCH)+Vector3.UP*1.82
	ui.sign.visible=near_wb and found.size()==3 and not lit and unobstructed(sign_pos) and camera.is_position_in_frustum(sign_pos)
	if ui.sign.visible:
		var pos=camera.unproject_position(sign_pos)-ui.base.position
		ui.sign.position=Vector2(clampf(pos.x-57,15,1150),clampf(pos.y-32,118,554))
		placed.append(ui.sign.position)
	for k in WILD_IDS:
		var wn:Node3D=wild_map.get(k)
		var tag:Button=ui.pet_tags.get(k)
		if not wn or not tag: continue
		var h_off:=2.55 if k==10 else (2.15 if k==8 else (2.02 if k==1 else 1.72))
		var p=wn.position+Vector3.UP*h_off
		if not near_wb or not wn.visible or hero.position.distance_to(p)>22.0:
			tag.visible=false
			continue
		if _place_overhead_tag(tag,p,tag.size.x,placed):
			tag.modulate=Color("fff4ad") if target_id==k else Color.WHITE
	if ui.xiaojian_tag:
		var xnode:Node3D=art.rival_trainer
		if xnode and near_wb and xnode.is_visible_in_tree():
			var xp:Vector3=xnode.global_position+Vector3.UP*2.12
			if hero.position.distance_to(xp)<=18.0 and _place_overhead_tag(ui.xiaojian_tag,xp,ui.xiaojian_tag.size.x,placed):
				var near_x:=hero.position.distance_to(xnode.global_position)<2.8
				ui.xiaojian_tag.text=("     小剑 · E" if (near_x and not ui.touch_ui_active) else "     小剑")
				ui.xiaojian_tag.modulate=Color("ffdf85") if near_x else Color.WHITE
			else:
				ui.xiaojian_tag.visible=false
		else:
			ui.xiaojian_tag.visible=false

	# Floating overhead signs for NPCs (小莹/小敏/小翔/小奇), visitor pets, doors, market & leisure!
	var candidates:Array=[]
	for id in ui.town_signs.keys():
		var sbtn:Button=ui.town_signs[id]
		if not near_wb or leisure.active:
			sbtn.visible=false
			continue
		if id<4 and not life.guests[id].visible:
			sbtn.visible=false
			continue
		var wp:Vector3=life.target_pos(id)
		var y_off:=2.12 if (id>=4 and id<=7) else (2.40 if id in [9,10,11,15] else (1.85 if id==12 else 1.48))
		var anchor:=wp+Vector3.UP*y_off
		var dist:=hero.position.distance_to(wp)
		var max_r:=18.0 if (id>=4 and id<=7) else 15.0
		if dist>max_r:
			sbtn.visible=false
			continue
		candidates.append([dist,id,sbtn,anchor])
	candidates.sort_custom(func(a,b): return a[0]<b[0])
	for item in candidates:
		var id:int=item[1]
		var sbtn:Button=item[2]
		var anchor:Vector3=item[3]
		var is_near:bool=(life.nearby==id)
		var base_txt:String=life.caption(id)
		sbtn.text=("%s · E"%base_txt) if (is_near and not ui.touch_ui_active) else base_txt
		var w:float=clampf(float(sbtn.text.length())*15.0+26.0,96.0,164.0)
		sbtn.size.x=w
		if _place_overhead_tag(sbtn,anchor,w,placed):
			if is_near:
				sbtn.modulate=Color("ffdf85")
			elif life.approach_id==id:
				sbtn.modulate=Color("b6fff2")
			else:
				sbtn.modulate=Color.WHITE


const SCALE=3.0
const LIMIT=144
var obscured:Array[RID]=[]
var last_occlusion_camera=Vector3.INF
var last_occlusion_hero=Vector3.INF
var occlusion_time=0.
var prop_hide_hold:Dictionary={}
var stop_id=-1
var visit_pet=-1
var approach_xiaojian_flag:bool=false

func cell(p):
	return Vector2i(roundi(p.x*SCALE),roundi(p.z*SCALE))

func local_point(c):
	return Vector3(c.x/SCALE,0,c.y/SCALE)

func walkable_local(p):
	return grid.is_in_boundsv(cell(p)) and not grid.is_point_solid(cell(p))

func build_grid():
	grid.region=Rect2i(-LIMIT,-LIMIT,2*LIMIT+1,2*LIMIT+1)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for b in art.bounds:
		var c=Vector2i((b[0]*SCALE).round())
		var half=b[1]+Vector2.ONE*.47
		var r=ceili(half.length()*SCALE)+1
		for i in range(-r,r+1):
			for j in range(-r,r+1):
				var index=c+Vector2i(i,j)
				var delta=(Vector2(index)/SCALE-b[0]).rotated(b[2]).abs()
				if delta.x<half.x and delta.y<half.y and grid.is_in_boundsv(index):
					grid.set_point_solid(index)

func clear_line_local(a,b):
	# Every cell crossed by the segment, including both sides of a corner.
	var cur=cell(a)
	var dest=cell(b)
	var p=Vector2(a.x,a.z)*SCALE
	var d=Vector2(b.x-a.x,b.z-a.z)*SCALE
	var step=Vector2i(signi(dest.x-cur.x),signi(dest.y-cur.y))
	var gap=Vector2(1./maxf(.00001,absf(d.x)),1./maxf(.00001,absf(d.y)))
	var edge=(Vector2(cur)+Vector2(step)*.5-p).abs()*gap
	while cur!=dest:
		if dest.x!=cur.x and (dest.y==cur.y or edge.x<edge.y):
			if absf(edge.x-edge.y)<.0001 and grid.is_point_solid(cur+Vector2i(0,step.y)): return false
			cur.x+=step.x
			edge.x+=gap.x
		else:
			if absf(edge.x-edge.y)<.0001 and grid.is_point_solid(cur+Vector2i(step.x,0)): return false
			cur.y+=step.y
			edge.y+=gap.y
		if grid.is_point_solid(cur): return false
	return true

func nearest_cell(p):
	var origin=cell(p)
	if not grid.is_point_solid(origin): return origin
	for r in range(1,23):
		var best=null
		var cost=INF
		for i in range(-r,r+1):
			for s in [-1,1]:
				for c in [origin+Vector2i(i,s*r),origin+Vector2i(s*r,i)]:
					if not grid.is_in_boundsv(c) or grid.is_point_solid(c): continue
					var score=local_point(c).distance_to(p)+.015*wb_world(local_point(c)).distance_to(hero.position)
					if score<cost:
						cost=score
						best=c
		if best!=null: return best
	return null

func town_path(a,b):
	var start=nearest_cell(a)
	var end=nearest_cell(b)
	if start==null or end==null: return []
	var path=grid.get_id_path(start,end)
	if path.is_empty(): return []
	var result=[]
	var last=local_point(start)
	if a.distance_to(last)>.005: result.append(wb_world(last))
	for i in range(1,path.size()):
		if not clear_line_local(last,local_point(path[i])):
			last=local_point(path[i-1])
			result.append(wb_world(last))
	result.append(wb_world(local_point(end)))
	return result

# Route the part of any long walk that crosses the town through its obstacle grid.
func bypass_town():
	var result=[]
	var prev=hero.position
	for point in route:
		# Ignore terrain-only navigation waypoints inside town. Their sampled
		# coordinates can be inside houses or differ from the snapped endpoint.
		var local=point-WINDBELL_ORIGIN
		if point!=route.back() and maxf(absf(local.x),absf(local.z))<47.: continue
		var a=prev-WINDBELL_ORIGIN
		var b=point-WINDBELL_ORIGIN
		a.y=0
		b.y=0
		var area=AABB(Vector3(-47,-1,-47),Vector3(94,2,94))
		var enter=a if area.has_point(a) else area.intersects_segment(a,b)
		if enter!=null:
			var leave=b if area.has_point(b) else area.intersects_segment(b,a)
			if leave==null: break
			if enter!=a: result.append(wb_world(enter))
			var segment=town_path(enter,leave)
			if segment.is_empty(): break
			result.append_array(segment)
			if leave!=b: result.append(point)
		else: result.append(point)
		prev=point
	route=result

func update_occlusion(dt:float=0.0):
	art.street.visible=windbell_hub.visible and hero.position.distance_to(WINDBELL_ORIGIN)<135.
	art.creatures.visible=windbell_hub.visible and hero.position.distance_to(WINDBELL_ORIGIN)<88.
	if continent.sky_realm_node:
		continent.sky_realm_node.visible=camera.position.distance_to(continent.sky_realm_node.global_position)<420.
	if art.creatures.visible: art.update_actor_detail(hero.position,dt)
	occlusion_time+=dt
	if dt>0 and occlusion_time<.1 and last_occlusion_camera.distance_squared_to(camera.position)<.0001 and last_occlusion_hero.distance_squared_to(hero.position)<.0001: return
	last_occlusion_camera=camera.position
	last_occlusion_hero=hero.position
	var hold_step=occlusion_time
	occlusion_time=0.
	obscured.clear()
	var hit_props:Dictionary={}
	if art.creatures.visible:
		var shoulder=Vector3(cos(orbit),0,-sin(orbit))*.51
		for offset in [Vector3.UP*.64,Vector3.UP*1.92+shoulder,Vector3.UP*1.92-shoulder,Vector3.UP*2.34]:
			for i in 10:
				var ray=PhysicsRayQueryParameters3D.create(hero.position+offset,camera.position,12,obscured)
				ray.hit_from_inside=true
				var h=get_world_3d().direct_space_state.intersect_ray(ray)
				if h.is_empty(): break
				obscured.append(h.rid)
				if h.collider in art.props:
					hit_props[art.props[h.collider]]=true
	# Clean instant hide + short un-hide hysteresis prevents edge-boundary flicker
	# without screen-door dithering curtains over foreground canopies/roofs.
	var snap:bool=(dt<=0.0 or dt>=0.5)
	for prop in hit_props.keys():
		if is_instance_valid(prop):
			prop.visible=false
			prop_hide_hold[prop]=0.28
	var to_show=[]
	for prop in prop_hide_hold.keys():
		if not is_instance_valid(prop):
			to_show.append(prop)
			continue
		if hit_props.has(prop):
			continue
		if snap:
			prop.visible=true
			to_show.append(prop)
		else:
			var left:float=float(prop_hide_hold[prop])-hold_step
			if left<=0.0:
				prop.visible=true
				to_show.append(prop)
			else:
				prop_hide_hold[prop]=left
	for p in to_show: prop_hide_hold.erase(p)

func unobstructed(point):
	if camera.is_position_behind(point): return false
	if hero.position.distance_to(WINDBELL_ORIGIN)>96: return true
	var r=PhysicsRayQueryParameters3D.create(camera.position,point,12,obscured)
	return get_world_3d().direct_space_state.intersect_ray(r).is_empty()

func clear_intent():
	leisure.cancel()
	life.approach_id=-1
	goal=-1
	target_id=0
	stop_id=-1
	visit_pet=-1
	approach_xiaojian_flag=false
	explore_target_id=""
	route.clear()
	marker.hide()

func notes():
	if mode not in ["guide","island"]: return
	mode="notes"
	touch_input.reset()
	if ui.joystick: ui.joystick.reset()
	notice=0
	ui.town_notes()

func guide_from_bag():
	life.pages.close()
	guide()

func guide():
	if mode!="island": return
	notice=0
	mode="guide"
	touch_input.reset()
	if ui.joystick: ui.joystick.reset()
	ui.town_guide()

func visit(i):
	if mode=="guide": close_book()
	if mode!="island": return
	if i==10:
		life.approach(15)
		return
	if hero.position.distance_to(WINDBELL_ORIGIN)>46: teleport_to_region("windbell_plains",true)
	clear_intent()
	navigate(wb_world(art.STOPS[i][1]))
	stop_id=i
	info("正在前往  ·  "+art.STOPS[i][0])

func greet(i):
	clear_intent()
	navigate(art.residents[i].global_position)
	visit_pet=i

func town_click(pos):
	if life.hit(pos): return true
	for i in art.residents.size():
		var pt=art.residents[i].global_position+Vector3.UP*.54
		if pt.distance_to(hero.position)>16 or not unobstructed(pt): continue
		var sp=camera.unproject_position(pt)
		if sp.distance_to(pos)<maxf(18,sp.distance_to(camera.unproject_position(pt+Vector3.UP*.55))):
			greet(i)
			return true
	var from=camera.project_ray_origin(pos)
	var ray=PhysicsRayQueryParameters3D.create(from,from+camera.project_ray_normal(pos)*62,4,obscured)
	var hit=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty(): return false
	if hit.collider.has_meta("stop"):
		visit(hit.collider.get_meta("stop"))
	else:
		clear_intent()
		navigate(hit.position+hit.normal*.79)
	return true


func navigate(dest:Vector3,silent=false):
	goal=-1
	if on_sky_realm:
		var sky=WorldLayoutData.get_region("aetherial_sky_sanctuary")
		var rel=Vector2(dest.x,dest.z)-sky["center"]
		if rel.length()>44.0:
			rel=rel.normalized()*44.0
		var clamped=Vector3(sky["center"].x+rel.x,float(sky["base_elevation"])+5.0,sky["center"].y+rel.y)
		route=[clamped]
		marker.position=clamped
		marker.show()
		if not silent: chime(660)
		return

	var a=hero.position-WINDBELL_ORIGIN
	var b=dest-WINDBELL_ORIGIN
	a.y=0
	b.y=0
	if grid.is_in_boundsv(cell(a)) and grid.is_in_boundsv(cell(b)):
		route=town_path(a,b)
		if route.is_empty():
			marker.hide()
			if not silent: info("这里走不到，试试旁边的路。")
			return
		marker.position=route.back()+Vector3.UP*.08
		marker.show()
		if not silent: chime(660)
		return

	# Open-world 1000m 3D Navigation (chunked NavigationRegion3D + walkable terrain fallback)
	if not TerrainH.is_walkable_xz(dest.x,dest.z):
		if not silent: info("前方是水域或陡崖，请沿道路或桥梁通行。",2.0)
		return
	dest.y=sample_stand_y(dest.x,dest.z)
	route.clear()

	var nav_map=get_world_3d().navigation_map
	var nav_path=NavigationServer3D.map_get_path(nav_map,hero.position,dest,true)
	if nav_path.size()>=2 and nav_path[nav_path.size()-1].distance_to(dest)<16.0:
		for i in range(1,nav_path.size()):
			var wp=nav_path[i]
			wp.y=sample_stand_y(wp.x,wp.z)
			route.append(wp)
	else:
		# Smooth terrain-sampled multi-step path when clicking distant mountains or bridges
		var dist_2d=Vector2(hero.position.x,hero.position.z).distance_to(Vector2(dest.x,dest.z))
		var segs=clampi(ceili(dist_2d/8.0),1,24)
		for s in range(1,segs+1):
			var wp=hero.position.lerp(dest,float(s)/float(segs))
			wp.y=sample_stand_y(wp.x,wp.z)
			route.append(wp)

	bypass_town()
	marker.position=dest
	marker.show()
	if not silent: chime(660)


func approach_xiaojian():
	if mode!="island" or not art.rival_trainer: return
	if hero.position.distance_to(WINDBELL_ORIGIN)>46.0: teleport_to_region("windbell_plains",true)
	notice=0
	clear_intent()
	approach_xiaojian_flag=true
	navigate(art.rival_trainer.global_position)


func approach(k):
	if mode!="island" or not wild_map.has(k) or not wild_map[k].visible: return
	notice=0
	clear_intent()
	target_id=k
	navigate(wild_map[k].position)


func _raycast_world(screen_pos:Vector2):
	var from=camera.project_ray_origin(screen_pos)
	var dir=camera.project_ray_normal(screen_pos)
	if on_sky_realm:
		var sky=WorldLayoutData.get_region("aetherial_sky_sanctuary")
		var plane_y=float(sky["base_elevation"])+5.0
		return Plane(Vector3.UP,plane_y).intersects_ray(from,dir)
	var query=PhysicsRayQueryParameters3D.create(from,from+dir*1200.0,1)
	var hit=get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return hit["position"]
	# Fallback analytical ray-march against continuous TerrainHeight for distant clicks
	var t=6.0
	while t<750.0:
		var pt=from+dir*t
		if pt.y<=TerrainH.sample_height(pt.x,pt.z):
			return Vector3(pt.x,TerrainH.sample_height(pt.x,pt.z),pt.z)
		t+=maxf(2.5,t*0.035)
	return null


func click_at(pos,is_hold=false):
	var near_wb=hero.position.distance_to(WINDBELL_ORIGIN)<38.0
	if not is_hold:
		var exp_hit=explore.pick_at_screen(camera,pos,hero.position,unobstructed)
		if exp_hit!="":
			clear_intent()
			target_id=0
			goal=-1
			explore_target_id=exp_hit
			navigate(explore.get_point_pos(exp_hit))
			return
	if not is_hold and near_wb:
		for j in 3:
			if j in found: continue
			var center=art.bells[j].get_child(0).global_position
			if not unobstructed(center): continue
			var q=camera.unproject_position(center)
			if q.distance_to(pos)<maxf(21,q.distance_to(camera.unproject_position(center+Vector3.UP*0.46))):
				track(j)
				return
		var porch_p=wb_world(art.PORCH)+Vector3.UP*1.17
		if unobstructed(porch_p) and camera.unproject_position(porch_p).distance_to(pos)<30:
			if found.size()==3 and not lit: track(3)
			else: open_quest()
			return
		for k in WILD_IDS:
			var wn:Node3D=wild_map.get(k)
			if not wn or not wn.visible: continue
			var wp=wn.position+Vector3.UP*(1.15 if k==10 else (0.95 if k==8 else 0.7))
			if not unobstructed(wp): continue
			var v=camera.unproject_position(wp)
			var reach=v.distance_to(camera.unproject_position(wp+Vector3.UP*(1.15 if k in [8,10] else 0.78)))
			if pos.distance_to(v)<reach+10:
				approach(k)
				return
		for partner in [art.rival_trainer, art.rival_wolf]:
			if partner and partner.is_visible_in_tree():
				var xwp:Vector3=partner.global_position+Vector3.UP*0.85
				if unobstructed(xwp):
					var xv:Vector2=camera.unproject_position(xwp)
					var xreach:float=xv.distance_to(camera.unproject_position(xwp+Vector3.UP*0.85))
					if pos.distance_to(xv)<xreach+10.0:
						approach_xiaojian()
						return
		if not is_hold and town_click(pos): return
	var dest=_raycast_world(pos)
	if dest!=null:
		clear_intent()
		explore_target_id=""
		notice=0
		navigate(dest,is_hold)


func _orbit_delta(d_orbit:float,d_pitch:float):
	orbit+=d_orbit
	pitch=clampf(pitch+d_pitch,.095,1.05)


func _zoom_delta(d_zoom:float):
	zoom=clampf(zoom+d_zoom,7.2,42.0)


func _unhandled_input(e):
	if fading: return
	# Retain touch-to-mouse emulation on UI buttons only.
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION: return
	if mode=="room":
		life.rooms.input(e)
		return
	if mode=="town_page":
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE: life.pages.close()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_B and mode=="island": life.pages.bag()
		if e.keycode==KEY_ESCAPE:
			if mode in ["book","quest","world_map","guide","notes"]: close_book()
			elif mode in ["duel","result"]:
				if mode=="duel" and ui.overlay.visible: ui.overlay.hide()
				elif mode=="duel": retreat()
				else: return_home()
			else: reset_view()
		elif e.keycode==KEY_M:
			if mode in ["island","world_map"]: open_world_map()
		elif e.keycode in [KEY_E,KEY_F,KEY_SPACE]:
			if mode=="island": interact_nearest()
	if mode!="island": return
	if e is InputEventScreenTouch and DisplayServer.get_name()!="headless" and not ui.touch_ui_active:
		ui.set_touch_mode(true)
	if ui.joystick and ui.joystick.handle_touch_event(e):
		return
	touch_input.handle_event(e,click_at,_orbit_delta,_zoom_delta)


func interact_nearest():
	if life.interact(): return
	var near_wb=hero.position.distance_to(WINDBELL_ORIGIN)<46.0
	if near_wb:
		if found.size()==3 and not lit and hero.position.distance_to(goal_position(3))<3.2:
			goal=3
			collect()
			return
		for k in WILD_IDS:
			var wn:Node3D=wild_map.get(k)
			var use_reach:=4.2 if k in [9,13] else 3.6
			if wn and wn.visible and hero.position.distance_to(wn.position)<use_reach:
				start_duel(k)
				return
		if art.rival_trainer and art.rival_trainer.is_visible_in_tree() and hero.position.distance_to(art.rival_trainer.global_position)<2.8:
			life.pages.xiaojian_talk()
			return
		for i in art.residents.size():
			if hero.position.distance_to(art.residents[i].global_position)<2.8:
				info(art.LOCALS[i][3],3.4)
				chime(988)
				return
	for id in explore.nodes.keys():
		if id in explore.collected_ids: continue
		if hero.position.distance_to(explore.get_point_pos(id))<3.4:
			_collect_explore_id(id)
			return


func _collect_explore_id(id:String):
	var pt=explore.collect_point(id,registry)
	if not pt.is_empty():
		chime(1047 if pt["kind"]=="chest" else 880)
		var coins=60 if pt.kind=="chest" else 20
		life.journal.gold+=coins
		var book="  "+growth.item_name(growth.reward_book(explore.get_collected_count())) if pt.kind=="chest" else ""
		info("%s   ·   金币 +%d%s"%[pt.title,coins,book],3.2)
		ui.refresh_explore(explore.get_collected_count(),explore.get_total_count())
		save_game()


func _read_manual_input()->Vector2:
	var ix:=0.0
	var iz:=0.0
	if DisplayServer.get_name()!="headless":
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): ix+=1.0
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): ix-=1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): iz+=1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): iz-=1.0
	var v:=Vector2(ix,iz)
	if ui.joystick and ui.joystick.output.length()>0.01:
		v+=ui.joystick.output
	if v.length()>1.0:
		v=v.normalized()
	return v


func _can_stand_xz(pos:Vector3)->bool:
	if on_sky_realm:
		var sky=WorldLayoutData.get_region("aetherial_sky_sanctuary")
		return Vector2(pos.x,pos.z).distance_to(sky["center"])<=44.0
	var local=pos-WINDBELL_ORIGIN
	if maxf(absf(local.x),absf(local.z))<47.0:
		return walkable_local(local)
	return TerrainH.is_walkable_xz(pos.x,pos.z)


func _step_manual_move(inp:Vector2, dt:float)->bool:
	var fwd:=Vector3(-sin(orbit),0.0,-cos(orbit))
	var right:=Vector3(cos(orbit),0.0,-sin(orbit))
	var move_dir:=(right*inp.x+fwd*inp.y)
	var mag:=minf(1.0,move_dir.length())
	if mag<0.05: return false
	move_dir=move_dir.normalized()
	var in_clearing:=hero.position.distance_to(WINDBELL_ORIGIN)<47.0
	var sprint:=(DisplayServer.get_name()!="headless" and Input.is_physical_key_pressed(KEY_SHIFT))
	var speed:=(5.6 if in_clearing else 9.2)*(1.42 if sprint else 1.0)*mag
	var step_v:=move_dir*speed*dt
	var cur:=Vector3(hero.position.x,0.0,hero.position.z)
	var chosen_pos:=Vector3.ZERO
	var moved:=false
	# Smooth wall-sliding: try full step, then X-slide, Z-slide, and gentle ±35° deflection
	var candidates:Array[Vector3]=[
		cur+step_v,
		cur+Vector3(step_v.x,0.0,0.0),
		cur+Vector3(0.0,0.0,step_v.z),
		cur+step_v.rotated(Vector3.UP,0.60)*0.82,
		cur+step_v.rotated(Vector3.UP,-0.60)*0.82,
	]
	for cand in candidates:
		if cand.distance_to(cur)>0.0005 and _can_stand_xz(cand):
			chosen_pos=cand
			moved=true
			break
	hero.rotation.y=lerp_angle(hero.rotation.y,atan2(move_dir.x,move_dir.z),1.0-exp(-16.0*dt))
	if moved and blocked_by_gate(chosen_pos): return false
	if moved:
		chosen_pos.y=sample_stand_y(chosen_pos.x,chosen_pos.z)
		hero.position=chosen_pos
		wave+=dt*((19.0 if sprint else 15.0) if in_clearing else (22.0 if sprint else 17.5))
		_check_proximity_pickups()
	return moved


func _check_proximity_pickups():
	var near_wb:=hero.position.distance_to(WINDBELL_ORIGIN)<46.0
	if near_wb:
		for j in 3:
			if j in found: continue
			if hero.position.distance_to(goal_position(j))<1.35:
				goal=j
				collect()
				return
		if found.size()==3 and not lit and hero.position.distance_to(goal_position(3))<1.65:
			goal=3
			collect()
			return
	for id in explore.nodes.keys():
		if id in explore.collected_ids: continue
		if hero.position.distance_to(explore.get_point_pos(id))<1.95:
			_collect_explore_id(id)
			return


func _input(e):
	if e is InputEventScreenTouch and e.pressed and mode=="duel" and not ui.touch_ui_active: ui.set_touch_mode(true)
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed) or (e is InputEventKey and e.pressed):
		bgm.notify_user_gesture()
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		touch_input.left_held=false

func _process(dt):
	if mode=="island": ui.tasks.tick(self,dt)
	bgm.tick(dt,sound_on,mode,current_region_id,hero.position.distance_to(WINDBELL_ORIGIN))
	if mode!="island": leisure.cancel()
	elapsed+=dt
	if fading: return
	if not outside_paused and mode=="island":
		if windbell_hub.visible: art.animate(elapsed,dt)
		else:
			art.blink(elapsed)
			art.animate_pets(elapsed)
		continent.animate(elapsed)
		explore.animate(elapsed)
		crossing_clock+=dt
		if crossing_clock>=.45:
			crossing_clock=0.
			if windbell_hub.visible:
				for k in WILD_IDS: wild_map[k].visible=growth.available(k)
			continent.update_crossings(hero.position,quality.current_tier)
	elif mode in ["duel","result","room"]:
		art.blink(elapsed)
		art.animate_pets(elapsed)
	var desired=1.0 if night else 0.0
	if lighting!=desired:
		lighting=move_toward(lighting,desired,dt*0.64)
		apply_light()
	notice-=dt
	if notice<=0: ui.toast.get_parent().hide()
	if OS.has_feature("web"):
		fps_ui_timer+=dt
		if fps_ui_timer>=0.5:
			if mode=="island": quality.adapt(get_viewport(),int(Engine.get_frames_per_second()),fps_ui_timer)
			fps_ui_timer=0.0
			ui.refresh_quality(quality.get_tier_label(),int(Engine.get_frames_per_second()))
	if mode=="room": life.rooms.tick(dt)
	if mode=="island":
		var event_msg=art.pond_visit(hero.position-WINDBELL_ORIGIN,dt,night) if windbell_hub.visible else ""
		if event_msg!="" and notice<=0: info(event_msg,3.)
		touch_input.tick_hold(dt,click_at)
		move_hero(dt)
		if mode!="island": return
		if windbell_hub.visible: art.promenade(self,minf(dt,.091))
		life.tick(minf(dt,.09))
		if mode!="island": return
		_sync_stream_chunks(false)
		region_check_timer+=dt
		if region_check_timer>=0.25:
			region_check_timer=0.0
			_update_current_region(false)
		if mode=="island":
			update_view(dt)
			update_tags()
			ui.update_minimap(get_player_xz(),hero.rotation.y,orbit)
	for i in range(1,4):
		if not wild[i].visible or (10+i<art.walks.size() and not art.walks[10+i].path.is_empty()): continue
		wild[i].get_child(1).position.y=0.616+0.062*sin(elapsed*2.83+i)
		wild[i].get_child(1).rotation.z=0.064*sin(elapsed*1.78+i)
	for k in [8,9,10,11,12,13]:
		var wn:Node3D=wild_map.get(k)
		if wn and wn.visible:
			if k in [9,13]:
				wn.get_child(1).position.y=0.58+0.055*sin(elapsed*2.4+k)
			elif target_id==k:
				var look_d=hero.position-wn.position
				wn.rotation.y=lerp_angle(wn.rotation.y,atan2(look_d.x,look_d.z),minf(1.0,dt*5.0))
	if mode in ["duel","result"]:
		battle_stage.update(camera,elapsed,dt)
		if mode=="duel" and not busy: ui.position_intent()
		if battle_stage.hitstop_timer<=0.0 and not battle_stage.intro_active and battle_stage.settlement_mode=="":
			if is_instance_valid(fighter):
				fighter.get_child(1).position.y=0.58+0.065*sin(elapsed*3.2)
			if is_instance_valid(rival):
				rival.get_child(1).position.y=0.58+0.065*sin(elapsed*3.2+2.0)


func move_hero(dt):
	var manual_inp:=_read_manual_input()
	var moving:=false
	if manual_inp.length()>0.08:
		if leisure.active or life.approach_id>=0 or not route.is_empty() or target_id!=0 or stop_id>=0 or visit_pet>=0 or explore_target_id!="":
			clear_intent()
		moving=_step_manual_move(manual_inp,dt)
	elif not route.is_empty():
		moving=true
		var next_pt:Vector3=route[0]
		var d_xz=Vector3(next_pt.x-hero.position.x,0.0,next_pt.z-hero.position.z)
		if d_xz.length()>0.01:
			hero.rotation.y=lerp_angle(hero.rotation.y,atan2(d_xz.x,d_xz.z),1-exp(-16*dt))
		var in_clearing=hero.position.distance_to(WINDBELL_ORIGIN)<47.0
		var speed=4.8 if in_clearing else 8.4
		var next_pos=Vector3(hero.position.x,0,hero.position.z).move_toward(Vector3(next_pt.x,0,next_pt.z),dt*speed)
		if blocked_by_gate(next_pos) or (in_clearing and not walkable_local(next_pos-WINDBELL_ORIGIN)) or (not on_sky_realm and not in_clearing and not TerrainH.is_walkable_xz(next_pos.x,next_pos.z)):
			route.clear()
			marker.hide()
			moving=false
		else:
			next_pos.y=sample_stand_y(next_pos.x,next_pos.z)
			hero.position=next_pos
			if Vector2(hero.position.x,hero.position.z).distance_to(Vector2(next_pt.x,next_pt.z))<0.001:
				route.pop_front()
		if stop_id>=0 and hero.position.distance_to(wb_world(art.STOPS[stop_id][1]))<.39:
			info(art.STOPS[stop_id][0]+"  ·  "+art.STOPS[stop_id][2],4.5)
			chime(784)
			clear_intent()
		if visit_pet>=0 and hero.position.distance_to(art.residents[visit_pet].global_position)<1.38:
			info(art.LOCALS[visit_pet][3],3.4)
			chime(988)
			clear_intent()
		if target_id and wild_map.has(target_id):
			var reach_d:=3.35 if target_id in [9,13] else 1.85
			if hero.position.distance_to(wild_map[target_id].position)<reach_d:
				start_duel(target_id)
				return
		if target_id and route.is_empty(): target_id=0
		if approach_xiaojian_flag and art.rival_trainer and hero.position.distance_to(art.rival_trainer.global_position)<2.15:
			clear_intent()
			life.pages.xiaojian_talk()
			return
		if goal>=0 and hero.position.distance_to(goal_position(goal))<1.15:
			collect()
		if explore_target_id!="" and hero.position.distance_to(explore.get_point_pos(explore_target_id))<2.6:
			var eid:String=explore_target_id
			explore_target_id=""
			route.clear()
			marker.hide()
			_collect_explore_id(eid)
		if route.is_empty(): marker.hide()
		wave+=dt*(14.0 if in_clearing else 17.0)
		marker.scale=Vector3.ONE*(1+0.144*sin(elapsed*6.0))
	art.stride(hero,wave,moving,elapsed)
	if not leisure.active or not leisure.playing: life.follow(dt,moving)
	leisure.tick(dt)


func book():
	if mode!="island": return
	mode="book"
	touch_input.reset()
	if ui.joystick: ui.joystick.reset()
	notice=0
	chime(784)
	ui.collection()


func close_book():
	ui.overlay.hide()
	touch_input.reset()
	if ui.joystick: ui.joystick.reset()
	mode="island"


func choose(k):
	var found_id=0
	for id in growth.pets:
		if growth.pets[id].kind==k:
			found_id=id
			break
	if not found_id: return
	growth.lead(found_id)
	chosen=k
	life.journal.companion=-1
	life.refresh()
	goal=-1
	close_book()
	route.clear()
	target_id=0
	marker.hide()
	new_buddy()
	chime(988)
	info("现在和"+ui.pet_name(k)+"一起探险。")
	save_game()


func max_enemy():
	return int(battle_engine.enemy.get("max_hp",62))


func attack():
	var mv=battle_engine.get_enemy_intent()
	return int(mv.get("est_dmg",0))


func power():
	return battle_engine.damage(battle_engine.player,battle_engine.enemy,battle_engine.player.skills[2])


func _sync_battle_mirrors():
	hp=int(battle_engine.player.get("hp",0))
	enemy_hp=int(battle_engine.enemy.get("hp",0))
	turn=battle_engine.turn
	charge=battle_engine.energy


var gate_challenge:
	get: return battle_engine.gate
var gate_rewards={}
var gate_saved=true

func challenge_xiaojian():
	if life.journal.gate_pass or mode not in ["island","town_page"]: return
	close_book()
	start_duel(15,false,true)

func retry_gate():
	if mode!="result" or busy or not gate_challenge or life.journal.gate_pass: return
	return_home()
	challenge_xiaojian()

func preview_duel(k:int):
	close_book()
	start_duel(k,true)


func _heal_team_full():
	for p in growth.pets.values():
		p.hp=growth.D.get_pet(p.kind,p.level).hp

func start_opening_duel():
	if mode!="island": return
	opening_duel=true
	start_duel(15,false)
	if mode=="duel":
		ui.duel_update("王城门前初战 · 对手：小剑的剑羽狼（Lv.30）")


func finish_opening_duel():
	if busy or mode not in ["result","duel"]: return
	opening_duel=false
	fresh_start=false
	_heal_team_full()
	return_home()
	save_game()
	ui.tasks.events.append(["接到任务","点亮图鉴"])
	info("小奇捎来口信，集齐镇上的星灵有重奖！去南门找他聊聊。",5.0)


func start_duel(k,trial=false,challenge=false,elite=false):
	if mode!="island" or (not trial and not challenge and not elite and not growth.available(k)): return
	if challenge and (k!=15 or life.journal.gate_pass): return
	gate_rewards={}
	gate_saved=true
	retreated=false
	ui.battle_log.clear()
	battle_engine.begin(growth,k,trial,challenge,elite)
	if battle_engine.player.hp<=0:
		info("伙伴们都需要休息，去爪印诊所找药店老板。")
		return
	payout=""
	chosen=battle_engine.player.id
	clear_intent()
	battle_seq_id+=1
	var my_seq:int=battle_seq_id
	opponent=k
	mode="duel"
	busy=false
	target_id=0
	notice=0
	route.clear()
	marker.hide()
	hero.hide()
	buddy.hide()
	for wid in WILD_IDS:
		if wild_map.has(wid): wild_map[wid].hide()
	art.npc.hide()
	touch_input.reset()
	if ui.joystick: ui.joystick.reset()
	for bell in art.bells: bell.hide()
	art.creatures.hide()
	for prop in prop_hide_hold.keys():
		if is_instance_valid(prop): prop.visible=true
	prop_hide_hold.clear()
	_sync_battle_mirrors()
	battle_stage.open(self,art,chosen,k,lit,smoothstep(0,1,lighting))
	arena=battle_stage.root
	fighter=battle_stage.fighter
	rival=battle_stage.rival
	battle_stage.sync_shields(battle_engine.player["shield"],battle_engine.enemy["shield"])
	env.fog_depth_begin=240.0
	set_outside_paused(true)
	battle_stage.update(camera,elapsed,0.5)
	bgm.notify_user_gesture()
	bgm.reset_battle_track()
	ui.duel()
	ui.duel_update("每轮 3 星能，可连续出招。点结束回合后对方行动。")
	if DisplayServer.get_name()=="headless":
		chime(494)
		return
	busy=true
	ui.set_controls_locked(true)
	_play_duel_intro(my_seq)


func _play_duel_intro(my_seq:int,swapping=false):
	var p_data:Dictionary=BattleEngineCls.Data.get_pet(chosen)
	var ti:Dictionary=BattleEngineCls.Data.get_type_info(p_data["type"])
	if is_instance_valid(battle_stage.fighter):
		battle_stage.fighter.visible=false
	# Wait 2 rendered frames + brief settle so stage/shader upload hitch never swallows the throw!
	await get_tree().process_frame
	await get_tree().process_frame
	if battle_seq_id!=my_seq or mode!="duel": return
	ui.show_move_banner("去吧，%s！准备战斗！"%p_data["name"],ti["color"],1.65)
	battle_stage.play_intro_summon(art,chosen,swapping)
	await get_tree().create_timer(0.32).timeout
	if battle_seq_id!=my_seq or mode!="duel": return
	sfx_battle_cue("throw")
	await get_tree().create_timer(0.74).timeout
	if battle_seq_id!=my_seq or mode!="duel": return
	sfx_battle_cue("summon")
	await get_tree().create_timer(1.06).timeout
	if battle_seq_id!=my_seq or mode!="duel": return
	busy=false
	ui.set_controls_locked(false)


func switch_pet(id):
	if busy or mode!="duel" or not battle_engine.switch_to(id): return
	ui.overlay.hide()
	chosen=battle_engine.player.id
	battle_stage.replace_pet(art,chosen,lit,lighting)
	fighter=battle_stage.fighter
	_sync_battle_mirrors()
	battle_stage.sync_shields(battle_engine.player.shield,battle_engine.enemy.shield)
	ui.battle.hide()
	ui.battle.queue_free()
	ui.duel()
	ui.duel_update("换上 "+ui.pet_name(chosen))
	if DisplayServer.get_name()!="headless":
		busy=true
		battle_seq_id+=1
		ui.set_controls_locked(true)
		_play_duel_intro(battle_seq_id,true)

func end_turn():
	if busy or mode!="duel" or ui.overlay.visible: return
	play_result(battle_engine.end_turn())

func can_item(key):
	return not busy and mode=="duel" and growth.stock.get(key,0)>0 and battle_engine.can_item(key)

func use_item(key):
	if not can_item(key): return
	ui.overlay.hide()
	growth.stock[key]-=1
	var b=battle_engine
	var chance=growth.catch_chance(key,b.enemy.hp,b.enemy.max_hp) if key.begins_with("ball") else 0
	var result=b.item_turn(key,growth.ITEMS[key][2],growth.rng.randi_range(1,100)<=chance)
	if chance and DisplayServer.get_name()!="headless":
		busy=true
		var seq=battle_seq_id
		ui.set_controls_locked(true)
		ui.show_move_banner("抛出"+growth.item_name(key)+"！","ffdc73",.47)
		sfx_battle_cue("throw")
		battle_stage.throw_ball(art,key)
		await get_tree().create_timer(.95).timeout
		if seq!=battle_seq_id or mode!="duel": return
		if not b.captured:
			battle_stage.escape_ball(art)
			ui.show_move_banner("捕获失败，%s挣脱了！"%ui.pet_name(opponent),"ff9668",.9)
			chime(494)
			await get_tree().create_timer(.14).timeout
			if seq!=battle_seq_id or mode!="duel": return
			chime(330)
			await get_tree().create_timer(.38).timeout
			if seq!=battle_seq_id or mode!="duel": return
	play_result(result)

func act(index):
	if busy or mode!="duel" or ui.overlay.visible or not battle_engine.can_cast(index): return
	play_result(battle_engine.execute_turn(index))

func play_result(res):
	busy=true
	if not res.get("ok",false):
		busy=false
		return

	ui.record_actions(res)
	# Headless regression tests (check.gd) resolve deterministically without async animation wait
	if DisplayServer.get_name()=="headless":
		_sync_battle_mirrors()
		battle_stage.sync_shields(battle_engine.player["shield"],battle_engine.enemy["shield"])
		ui.duel_update(res["summary"],false)
		finish_turn()
		return

	battle_seq_id+=1
	var my_seq:int=battle_seq_id
	ui.set_controls_locked(true)
	ui.apply_snapshot(res["pre_snap"],false)
	_play_turn_beats(res,my_seq)


func _play_turn_beats(res:Dictionary, my_seq:int):
	var beats:Array=res.get("beats",[])
	for b_idx in beats.size():
		if battle_seq_id!=my_seq or mode!="duel": return
		var beat:Dictionary=beats[b_idx]
		var btype:String=beat.get("beat_type","")
		var snap:Dictionary=beat.get("snap",{})

		if btype=="action":
			var side:String=beat["side"]
			var elem:String=beat["element"]
			var kind:String=beat["kind"]
			var heavy:bool=bool(beat.get("heavy",false))
			var ti:Dictionary=BattleEngineCls.Data.get_type_info(elem)

			# 1. Anticipation wind-up + Move Banner (~0.36s)
			ui.show_move_banner("%s 使出了「%s」！"%[beat["actor_name"],beat["skill_name"]],ti["color"],0.92)
			battle_stage.play_anticipation(art,side,elem,heavy)
			if side=="player": battle_stage.cheer_hero()
			chime(587 if side=="player" else 440)
			await get_tree().create_timer(0.36).timeout
			if battle_seq_id!=my_seq or mode!="duel": return

			# 2. Bespoke 3D Skill Animation flying across the wide symmetrical arena (~0.52-0.68s)
			var flight_dur:float=battle_stage.play_skill_animation(art,side,beat["skill_id"],elem,kind,heavy)
			chime(784 if heavy else 659)
			await get_tree().create_timer(flight_dur).timeout
			if battle_seq_id!=my_seq or mode!="duel": return

			# 3. Exact Impact Feedback (Hit-Stop, Hit-Flash, Knockback, Shockwave, SFX, Trailing HP Drain!)
			var hit_ev:Dictionary=beat.get("hit",{})
			if not hit_ev.is_empty():
				var t_side:String=hit_ev["side"]
				var hp_d:int=int(hit_ev["hp_dmg"])
				var sh_d:int=int(hit_ev["shield_dmg"])
				var broke:bool=bool(hit_ev["broke_shield"])
				var blocked:bool=(hp_d==0 and sh_d>0 and not broke)
				var mult:float=float(hit_ev["mult"])
				battle_stage.play_hit_impact(art,t_side,elem,hp_d,broke,blocked,mult,heavy)
				if broke: sfx_impact("break")
				elif blocked: sfx_impact("shield")
				elif heavy or mult>1.05 or hp_d>=24: sfx_impact("heavy")
				else: sfx_impact("hit")
			else:
				sfx_impact("shield")

			battle_stage.sync_shields(int(snap["p_shield"]),int(snap["e_shield"]))
			ui.apply_snapshot(snap,true)
			_spawn_beat_popups(beat.get("events",[]))

			# Breathing pause so player clearly reads impact & HP drain before next actor moves!
			await get_tree().create_timer(0.50).timeout
			if battle_seq_id!=my_seq or mode!="duel": return

		elif btype=="phase2":
			ui.show_move_banner("剑羽觉醒  ·  格挡 +%d    力量 +2"%battle_engine.enemy.def,"79dcff",1.2)
			battle_stage.play_phase2_nova(art)
			sfx_battle_cue("blade_charge")
			chime(880)
			battle_stage.sync_shields(int(snap["p_shield"]),int(snap["e_shield"]))
			ui.apply_snapshot(snap,true)
			ui.popup_number(true,"苍羽剑舞蓄力","8eefff",0.05,0.0,true)
			await get_tree().create_timer(1.1).timeout
			if battle_seq_id!=my_seq or mode!="duel": return

		elif btype=="eot":
			battle_stage.sync_shields(int(snap["p_shield"]),int(snap["e_shield"]))
			ui.apply_snapshot(snap,true)
			_spawn_beat_popups(beat.get("events",[]))
			chime(523)
			await get_tree().create_timer(0.45).timeout
			if battle_seq_id!=my_seq or mode!="duel": return

	_sync_battle_mirrors()
	ui.duel_update(res["summary"],true)
	finish_turn()
	if mode=="duel":
		ui.set_controls_locked(false)


func _spawn_beat_popups(evs:Array):
	var p_stack:=0.0
	var e_stack:=0.0
	for ev in evs:
		match ev["type"]:
			"shield":
				var is_e:bool=ev["side"]=="enemy"
				ui.popup_number(is_e,"格挡 +%d"%ev["amount"],"8ef4ff",0.02,e_stack if is_e else p_stack,false)
				if is_e: e_stack+=44.0
				else: p_stack+=44.0
			"hit":
				var is_e:bool=ev["side"]=="enemy"
				var total_d:int=int(ev["hp_dmg"])+int(ev["shield_dmg"])
				var mult:float=float(ev["mult"])
				var word:=""
				var col:="fff6d7" if is_e else "ffae85"
				var is_big:=false
				if ev["broke_shield"]:
					word="破防 −%d"%int(ev["hp_dmg"])
					col="ffdc6e"
					is_big=true
				elif int(ev["hp_dmg"])==0 and int(ev["shield_dmg"])>0:
					word="格挡"
					col="8ffff0"
				else:
					var prefix:="暴击 " if mult>1.05 else ""
					word="%s−%d"%[prefix,int(ev["hp_dmg"])]
					if mult>1.05:
						col="ffd859" if is_e else "ff7e66"
						is_big=true
					elif int(ev["hp_dmg"])>=24:
						is_big=true
				ui.popup_number(is_e,word,col,0.0,e_stack if is_e else p_stack,is_big)
				if is_e: e_stack+=48.0
				else: p_stack+=48.0
			"popup":
				var is_e:bool=ev["side"]=="enemy"
				ui.popup_number(is_e,ev["text"],ev["color"],0.08,e_stack if is_e else p_stack,false)
				if is_e: e_stack+=42.0
				else: p_stack+=42.0


func persist_hp():
	if battle_engine.preview: return
	for uid in battle_engine.party:
		growth.pets[uid].hp=battle_engine.party[uid].hp

func settle():
	battle_rewards.clear()
	battle_coins=0
	battle_book=""
	caught_pet={}
	album_new=false
	tickets_unlocked=false
	var b=battle_engine
	if gate_challenge:
		var j=life.journal
		if b.won and not j.gate_pass:
			j.gate_pass=true
			if j.winter.defeat_boss(j): gate_rewards["star"]=1
			gate_rewards["gold"]=200
			gate_rewards["fruit3"]=2
			j.gold+=gate_rewards.gold
			growth.stock.fruit3=growth.stock.get("fruit3",0)+gate_rewards.fruit3
		elif not b.won and not retreated:
			for uid in growth.team:
				var pet=growth.pets[uid]
				pet.hp=growth.D.get_pet(pet.kind,pet.level).hp
		return
	if opening_duel:
		if b.won:
			payout="居然挡住了 30 级剑羽狼！"
		else:
			_heal_team_full()
			payout="不敌 Lv.30 剑羽狼，小剑收剑停手"
		return
	if b.preview:
		payout="试演结束 · 不消耗生命，也不发放奖励"
		return
	if b.won:
		var logs=[]
		for uid in b.participants:
			var p=growth.pets[uid]
			var xp=growth.D.reward(p.level,b.enemy.level)
			if b.captured: xp=maxi(1,roundi(xp*.75))
			var reward={"kind":p.kind,"level":p.level,"xp":p.xp,"gain":xp,"skill":""}
			var known_count=p.known.size()
			var learned=growth.gain(p,xp)
			reward.note=learned
			reward.hp=p.hp
			reward.max_hp=growth.D.get_pet(p.kind,p.level).hp
			if p.known.size()>known_count: reward.skill=p.known.back()
			battle_rewards.append(reward)
			logs.append("%s #%d  经验 +%d  Lv.%d  %s"%[ui.pet_name(p.kind),uid,xp,p.level,learned])
		if b.captured:
			var pet=growth.capture(opponent,b.enemy.level)
			caught_pet=pet
			if not b.elite: tickets_unlocked=story.report_capture(opponent,Time.get_date_string_from_system())
			if opponent in WILD_IDS and opponent not in friends:
				friends.append(opponent)
				album_new=true
			logs.push_front("%s · Lv.%d · #%d  %s"%[growth.D.QUALITY[pet.q],pet.level,pet.uid,"已入队" if pet.uid in growth.team else "已送到仓库"])
		growth.wins+=1
		growth.rotation+=1
		if b.elite: battle_book=growth.reward_book(growth.rotation,true)
		else: growth.reroll(opponent,20)
		var coins=clampi(2+ceili(b.enemy.level*.4),3,8)
		if b.elite: coins+=8
		battle_coins=coins
		life.journal.gold+=coins
		var task=story.wild_win(opponent) if not b.elite else "  "+growth.item_name(battle_book)
		logs.append("金币 +%d%s"%[coins,task])
		payout="\n".join(logs)
	elif b.party.values().all(func(u): return u.hp<=0):
		growth.revive_after_wipe()
		payout="全军覆没，全体星灵已恢复至至少半血"
	else:
		payout="已保留撤退时的生命值"
	life.pages.refresh_story()

func retreat():
	if busy or mode!="duel" or battle_engine.finished or opening_duel: return
	ui.overlay.hide()
	retreated=true
	battle_engine.finished=true
	battle_engine.won=false
	battle_engine.captured=false
	finish_turn()

func finish_turn():
	persist_hp()
	if battle_engine.finished:
		var won=battle_engine.won
		var fresh=battle_engine.captured
		var full=false
		settle()
		if not battle_engine.preview: gate_saved=save_game()
		mode="result"
		if DisplayServer.get_name()=="headless":
			busy=false
			ui.result(won,full,fresh)
			chime(1175 if won else 262)
			return
		busy=true
		ui.set_controls_locked(true)
		battle_seq_id+=1
		_play_settlement_sequence(won,full,fresh,battle_seq_id)
		return
	busy=false
	if not battle_engine.preview: save_game()
	if battle_engine.player.hp<=0: training.battle_menu("swap")


func _play_settlement_sequence(won:bool, full:bool, fresh:bool, my_seq:int):
	if won:
		battle_stage.play_victory_pose(art)
		sfx_battle_cue("victory")
		ui.show_move_banner("★ 战斗胜利！%s 欢呼雀跃！"%ui.pet_name(chosen),"ffd859",1.10)
		await get_tree().create_timer(1.02).timeout
		if battle_seq_id!=my_seq or mode!="result": return
	else:
		battle_stage.play_defeat_pose(art)
		sfx_battle_cue("defeat")
		ui.show_move_banner("收队，先回去休整一下！" if retreated else "惜败，整备后再来挑战！","ff9b85",1.05)
		await get_tree().create_timer(0.95).timeout
		if battle_seq_id!=my_seq or mode!="result": return
	busy=false
	ui.result(won,full,fresh)


func retry():
	if busy: return
	return_home()
	start_duel(opponent,false,false,battle_engine.elite)


func take_friend():
	return_home()
	choose(opponent)


func return_home():
	if busy or mode not in ["result","duel"]: return
	if mode=="duel" and not battle_engine.preview:
		persist_hp()
		save_game()
	chosen=growth.captain().kind
	battle_seq_id+=1
	busy=false
	mode="island"
	battle_stage.close()
	set_outside_paused(false)
	arena=null
	fighter=null
	rival=null
	env.fog_depth_begin=120.0
	ui.overlay.hide()
	ui.battle.queue_free()
	ui.world.show()
	hero.show()
	camera.fov=55
	art.creatures.show()
	art.npc.show()
	refresh_quest()
	new_buddy()
	focus=hero.position+Vector3.UP*1.55
	update_view(0.0)
	update_tags()


func finish_chapter1_to_title():
	if busy or mode not in ["result","duel"]: return
	gate_saved=save_game()
	battle_seq_id+=1
	busy=false
	battle_stage.close()
	set_outside_paused(false)
	if is_instance_valid(ui.battle): ui.battle.queue_free()
	ui.overlay.hide()
	get_tree().change_scene_to_file("res://title.tscn")

func apply_light():
	var u=smoothstep(0,1,lighting)
	sun.light_energy=lerpf(1.13,0.55,u)
	sun.light_color=Color("fff2d9").lerp(Color("b2c7ff"),u)
	env.ambient_light_color=Color("e1dfff").lerp(Color("7985cf"),u)
	env.ambient_light_energy=lerpf(0.66,0.42,u)
	sky_mat.set_shader_parameter("night",u)
	env.fog_light_color=Color("b9e4f5").lerp(Color("534a91"),u)
	env.glow_enabled=quality.get_preset()["glow_enabled"] and not quality.touch_device
	env.glow_intensity=lerpf(0.30,0.88,u)
	art.glow_paint.emission_energy_multiplier=lerpf(0.39,4.6,u)
	art.detail_level(quality.current_tier,u)
	explore.set_dusk(u,quality.current_tier)
	battle_stage.set_dusk(u)
	for lamp in art.lanterns: lamp.light_energy=3.04*u
	art.light_festival(u)


func refresh_quest():
	life.refresh()
	for i in 3: art.bells[i].visible=i not in found
	ui.quest_text(found.size(),lit,night)


func open_quest():
	if mode!="island": return
	notice=0
	mode="quest"
	ui.journal(found)
	chime(523)

func toggle_festival():
	if lit and mode=="quest":
		close_book()
		night=not night
		chime(784 if night else 523)
		refresh_quest()
		save_game()



func goal_position(i):
	return wb_world(art.PORCH+Vector3(0.23,0,0.38)) if i==3 else wb_world(art.SEEDS[i])


func track(i):
	if mode=="quest": close_book()
	if mode!="island" or lit or i in found or (i==3 and found.size()<3): return
	if hero.position.distance_to(WINDBELL_ORIGIN)>45.0:
		teleport_to_region("windbell_plains",true)
	clear_intent()
	notice=0
	navigate(goal_position(i))
	if not route.is_empty(): goal=i


func award_festival():
	if not lit or festival_paid: return
	var j=life.journal
	j.gold+=FESTIVAL_PRIZE.gold
	j.star_coins+=FESTIVAL_PRIZE.star
	festival_paid=true
	if save_game():
		ui.festival_reward(FESTIVAL_PRIZE)
	else:
		festival_paid=false
		j.gold-=FESTIVAL_PRIZE.gold
		j.star_coins-=FESTIVAL_PRIZE.star

func collect():
	var k=goal
	goal=-1
	route.clear()
	marker.hide()
	if k==3:
		if lit or found.size()!=3: return
		lit=true
		night=true
		registry.set_entity_state("windbell_lantern_sign","lit")
		art.crown(buddy)
		info("风灯节开始了！获得星冠，左下角可切换昼夜。",5.0)
		for i in 5: get_tree().create_timer(0.16*i).timeout.connect(chime.bind([523,659,784,988,1047][i]))
	elif k>=0 and k not in found:
		found.append(k)
		registry.set_entity_state("windbell_bell_%d"%k,"collected")
		chime([659,784,988][found.size()-1])
		info("三枚风铃，终于凑齐了。" if found.size()==3 else "拾起一枚风铃     %d / 3"%found.size(),2.6)
	else: return
	refresh_quest()
	if k==3 and not festival_paid: award_festival()
	else: save_game()



func find_pet(k):
	close_book()
	if hero.position.distance_to(WINDBELL_ORIGIN)>46: teleport_to_region("windbell_plains",true)
	approach(k)

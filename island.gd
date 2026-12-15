extends Node3D

const Art=preload("res://festival.gd")
const HUD=preload("res://ui.gd")
const SPAWNS=[Vector3.ZERO,Vector3(-4.34,0,0.48),Vector3(0.52,0,-4.12),Vector3(4.29,0,0.27)]
const PATTERNS=[[],[2,5,2,3],[5,3,2,6],[3,6,4,5]]
const RADIUS=9.4
var env=Environment.new()
var sun=DirectionalLight3D.new()
var sky_mat=ProceduralSkyMaterial.new()
var art=Art.new()
var ui=HUD.new()
var camera=Camera3D.new()
var hero:Node3D
var buddy:Node3D
var wild=[null]
var arena:Node3D
var marker:Node3D
var elapsed=0.0
var wave=0.0
var orbit=0.0
var pitch=0.47
var zoom=14.15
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
var save_path="user://friends.cfg"
var found=[]
var lit=false
var night=false
var lighting=0.0
var goal=-1
var migrating=false
var audio_cache={}
var busy=false
var fighter:Node3D
var rival:Node3D
var grid=AStarGrid2D.new()

func _ready():
	if DisplayServer.get_name()!="headless":
		get_window().min_size=Vector2i(960,540)
	restore()
	setup_light()
	art.park(self)
	build_grid()
	hero=art.explorer(self)
	hero.position=Vector3(0.41,0,2.58)
	hero.rotation.y=-0.36
	for i in range(1,4):
		var w=art.pet(self,i)
		w.position=SPAWNS[i]
		w.rotation.y=-SPAWNS[i].x*0.112
		wild.append(w)
	marker=art.joint(self)
	art.ring(marker,Vector3.UP*0.068,0.336,0.035,"!fff3ad")
	art.star(marker,Vector3.UP*0.25,0.163,"!fffce9")
	marker.hide()
	add_child(camera)
	camera.current=true
	camera.fov=39
	add_child(ui)
	ui.build(self)
	new_buddy()
	focus=hero.position*0.57+Vector3.UP*1.12
	update_view(0)
	update_tags()
	lighting=1.0 if night else 0.0
	apply_light()
	refresh_quest()
	if migrating:
		if save_game(): info("上次结识的伙伴也来参加风灯节了。",3.0)

func setup_light():
	env.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	var mat=sky_mat
	mat.sky_top_color=Color("46b7fa")
	mat.sky_horizon_color=Color("a9efff")
	mat.sky_curve=0.26
	mat.ground_horizon_color=Color("a9efff")
	mat.ground_bottom_color=Color("59bfef")
	mat.ground_curve=0.38
	mat.sun_angle_max=0.0
	sky.sky_material=mat
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=0.84
	env.ambient_light_color=Color("c3dafa")
	env.ssao_enabled=true
	env.ssao_radius=0.88
	env.ssao_intensity=2.6
	env.ssao_power=1.6
	env.ssao_light_affect=0.66
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.4
	env.fog_enabled=true
	env.fog_light_color=Color("acdcef")
	env.fog_sky_affect=0.16
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=19
	env.fog_depth_end=51
	env.fog_depth_curve=1.28
	env.fog_density=0.9
	env.glow_enabled=true
	env.glow_intensity=0.34
	env.glow_bloom=0.0
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	add_child(sun)
	sun.rotation_degrees=Vector3(-39, 48, 0)
	sun.light_color=Color("fff2d9")
	sun.light_energy=2.05
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=36
	sun.shadow_opacity=0.86
	sun.light_angular_distance=2.3
	sun.shadow_blur=1.6

func restore():
	var c=ConfigFile.new()
	if c.load(save_path)!=OK:
		if save_path!="user://friends.cfg": return
		var previous=OS.get_user_data_dir().get_base_dir().path_join("StarlingIsles/friends.cfg")
		if not FileAccess.file_exists(previous) or c.load(previous)!=OK: return
		migrating=true
	var items=c.get_value("festival","bells",[])
	if items is Array:
		for j in items:
			if j is int and j in [0,1,2] and j not in found: found.append(j)
	lit=found.size()==3 and c.get_value("festival","lit",false)==true
	night=lit and c.get_value("festival","night",false)==true
	var stored=c.get_value("island","friends",[])
	if stored is Array:
		for k in stored:
			if k is int and k in [1,2,3] and k not in friends: friends.append(k)
	var selected=c.get_value("island","active",0)
	if selected in friends: chosen=selected
	sound_on=c.get_value("island","sound",true)==true

func save_game():
	var c=ConfigFile.new()
	c.set_value("festival","bells",found)
	c.set_value("festival","lit",lit)
	c.set_value("festival","night",night)
	c.set_value("island","friends",friends)
	c.set_value("island","active",chosen)
	c.set_value("island","sound",sound_on)
	if c.save(save_path)!=OK:
		info("本地存档未能写入，请检查目录权限。",6.0)
		return false
	return true

func new_buddy():
	if buddy: buddy.queue_free()
	buddy=art.pet(self,chosen)
	buddy.scale=Vector3.ONE*0.878
	buddy.position=(hero.position+Vector3(-1.14,0,0.43)).limit_length(7.16)
	buddy.rotation.y=0.22
	if lit: art.crown(buddy)
	ui.refresh()
	for i in range(1,4):
		wild[i].visible=(i not in friends or (friends.size()==4 and i!=chosen))
		ui.tags[i-1].visible=wild[i].visible
		if i in friends: ui.tags[i-1].text="    切磋"

func info(msg,seconds=2.2):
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
			var env=minf(1,t*94)*exp(-17*t)
			samples.encode_s16(2*i,roundi(4300*env*(sin(phase)+0.21*sin(phase*2.003))))
		wav.data=samples
		audio_cache[freq]=wav
	var player=AudioStreamPlayer.new()
	add_child(player)
	player.stream=audio_cache[freq]
	player.finished.connect(player.queue_free)
	player.play()

func sound_switch():
	sound_on=not sound_on
	ui.mute.text="音效  开" if sound_on else "音效  关"
	chime(880)
	save_game()

func reset_view():
	orbit=0.0
	pitch=0.47
	zoom=14.15
	chime(523)

func update_view(dt):
	var follow=lerpf(0.96,0.57,smoothstep(8.0,14.15,zoom))
	focus=focus.lerp(hero.position*follow+Vector3.UP*1.12,1-exp(-6*dt))
	var dir=Vector3(sin(orbit)*cos(pitch),sin(pitch),cos(orbit)*cos(pitch))
	camera.position=focus+dir*zoom
	camera.look_at(focus)
	# Lower near-side scenery when it would cover the playable area.
	for entry in art.tall:
		var t=entry[0]
		var along=(t.position-focus).dot(Vector3(sin(orbit),0,cos(orbit)))
		var near=smoothstep(3.4,6.6,along)
		var shrink=lerpf(1.0,0.21,near)
		t.scale=Vector3.ONE*entry[1]*shrink

func update_tags():
	var placed=[]
	ui.sign.visible=found.size()==3 and not lit
	if ui.sign.visible:
		var pos=camera.unproject_position(art.PORCH+Vector3.UP*1.82)
		ui.sign.position=Vector2(clampf(pos.x-57,15,1150),clampf(pos.y-32,118,554))
		placed.append(ui.sign.position)
	for i in range(1,4):
		if not wild[i].visible: continue
		var tag=ui.tags[i-1]
		var p=wild[i].position+Vector3.UP*(2.02 if i==1 else 1.66)
		var q=camera.unproject_position(p)
		var p2=Vector2(clampf(q.x-57,12,1154),clampf(q.y-44,112,603))
		for attempt in 4:
			var overlaps=false
			for prev in placed:
				if absf(prev.x-p2.x)<119 and absf(prev.y-p2.y)<40: overlaps=true
			if not overlaps: break
			p2.y+=42 if q.y<375 else -42
		placed.append(p2)
		tag.position=p2
		tag.modulate=Color("fff4ad") if target_id==i else Color.WHITE

func cell(p):
	return Vector2i(roundi(p.x*5),roundi(p.z*5))

func walkable(p):
	if p.length()>RADIUS: return false
	for obstacle in art.obstacles:
		if p.distance_to(Vector3(obstacle.x,0,obstacle.z))<obstacle.y: return false
	return true

func build_grid():
	grid.region=Rect2i(-49,-49,99,99)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for i in range(-49,50):
		for j in range(-49,50):
			grid.set_point_solid(Vector2i(i,j),not walkable(Vector3(i,0,j)/5.0))

func clear_line(a,b):
	var steps=ceili(a.distance_to(b)/0.08)+1
	for j in range(1,steps+1):
		if not walkable(a.lerp(b,j/float(steps))): return false
	return true

func navigate(dest):
	goal=-1
	dest=dest.limit_length(RADIUS-0.18)
	for o in art.obstacles:
		var center=Vector3(o.x,0,o.z)
		if dest.distance_to(center)<o.y+0.1:
			dest=center+(hero.position-center).normalized()*(o.y+0.17)
			dest=dest.limit_length(RADIUS-0.18)
	route.clear()
	if not clear_line(hero.position,dest):
		var pts=grid.get_id_path(nearest_cell(hero.position),nearest_cell(dest),true)
		var last=hero.position
		for i in range(1,pts.size()):
			var p=Vector3(pts[i].x,0,pts[i].y)/5.0
			if not clear_line(last,p):
				last=Vector3(pts[i-1].x,0,pts[i-1].y)/5.0
				route.append(last)
		if not clear_line(last,dest):
			info("前面走不通，试试旁边的草地。")
			target_id=0
			marker.hide()
			route.clear()
			return
	route.append(dest)
	marker.position=dest
	marker.show()
	chime(660)

func approach(k):
	if mode!="island" or not wild[k].visible: return
	notice=0
	target_id=k
	navigate(SPAWNS[k])

func click_at(pos):
	for j in 3:
		if j in found: continue
		var center=art.bells[j].get_child(0).global_position
		var q=camera.unproject_position(center)
		if q.distance_to(pos)<maxf(21,q.distance_to(camera.unproject_position(center+Vector3.UP*0.46))):
			track(j)
			return
	if camera.unproject_position(art.PORCH+Vector3.UP*1.17).distance_to(pos)<30:
		if found.size()==3 and not lit: track(3)
		else: open_quest()
		return
	for k in range(1,4):
		if not wild[k].visible: continue
		var v=camera.unproject_position(SPAWNS[k]+Vector3.UP*0.7)
		var reach=v.distance_to(camera.unproject_position(SPAWNS[k]+Vector3.UP*1.48))
		if pos.distance_to(v)<reach+8:
			approach(k)
			return
	var dest=Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(pos),camera.project_ray_normal(pos))
	if dest!=null and dest.length()<12.2:
		target_id=0
		notice=0
		navigate(dest)

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if mode in ["book","quest"]: close_book()
			elif mode in ["duel","result"]: return_home()
			else: reset_view()
	if mode!="island": return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		orbit-=e.relative.x*0.008
		pitch=clampf(pitch+e.relative.y*0.005,0.32,1.037)
	if e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT: click_at(e.position)
			MOUSE_BUTTON_WHEEL_UP: zoom=maxf(8.0,zoom-0.83)
			MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(22.0,zoom+0.83)

func _process(dt):
	elapsed+=dt
	art.animate(elapsed,dt)
	var desired=1.0 if night else 0.0
	if lighting!=desired:
		lighting=move_toward(lighting,desired,dt*0.64)
		apply_light()
	notice-=dt
	if notice<=0: ui.toast.get_parent().hide()
	if mode=="island":
		move_hero(dt)
		if mode=="island":
			update_view(dt)
			update_tags()
	for i in range(1,4):
		wild[i].get_child(1).position.y=0.616+0.062*sin(elapsed*2.83+i)
		wild[i].get_child(1).rotation.z=0.064*sin(elapsed*1.78+i)
	if mode in ["duel","result"]:
		fighter.get_child(1).position.y=0.622+0.079*sin(elapsed*3.7)
		rival.get_child(1).position.y=0.622+0.079*sin(elapsed*3.7+2)

func move_hero(dt):
	var moving=not route.is_empty()
	var body=hero.get_child(1)
	if moving:
		var d=route[0]-hero.position
		hero.rotation.y=lerp_angle(hero.rotation.y,atan2(d.x,d.z),1-exp(-16*dt))
		hero.position=hero.position.move_toward(route[0],dt*4.33)
		if hero.position.distance_to(route[0])<0.012: route.pop_front()
		if target_id and hero.position.distance_to(SPAWNS[target_id])<1.42:
			start_duel(target_id)
			return
		if goal>=0 and hero.position.distance_to(goal_position(goal))<0.89:
			collect()
		if route.is_empty(): marker.hide()
		wave+=dt*14
		marker.scale=Vector3.ONE*(1+0.144*sin(elapsed*6.0))
	body.position.y=abs(sin(wave))*0.09 if moving else 0.015*sin(elapsed*2.4)
	for i in 2:
		body.get_child(i).rotation.x=sin(wave)*0.697*(1 if i==0 else -1) if moving else 0.0
	var diff=hero.position-buddy.position
	if diff.length()>1.39:
		buddy.position=buddy.position.move_toward(hero.position,minf(dt*4.85,diff.length()-1.23))
		buddy.rotation.y=lerp_angle(buddy.rotation.y,atan2(diff.x,diff.z),1-exp(-10*dt))
	else:
		buddy.rotation.y=lerp_angle(buddy.rotation.y,orbit,1-exp(-2*dt))
	buddy.get_child(1).position.y=0.61+abs(sin(elapsed*(7 if moving else 2.5)))*(0.265 if moving else 0.114)

func book():
	if mode!="island": return
	mode="book"
	notice=0
	chime(784)
	ui.collection()

func close_book():
	ui.overlay.hide()
	mode="island"

func choose(k):
	if k not in friends: return
	chosen=k
	goal=-1
	close_book()
	route.clear()
	target_id=0
	marker.hide()
	new_buddy()
	chime(988)
	info("现在和"+ui.NAMES[k]+"一起探险。")
	save_game()

func max_enemy():
	return [0,10,13,16][opponent]

func attack():
	var pattern=PATTERNS[opponent]
	return pattern[turn%pattern.size()]

func power():
	return [6,6,7,8][chosen]

func start_duel(k):
	opponent=k
	mode="duel"
	busy=false
	target_id=0
	notice=0
	route.clear()
	marker.hide()
	hero.hide()
	buddy.hide()
	for i in range(1,4): wild[i].hide()
	art.npc.hide()
	for bell in art.bells: bell.hide()
	arena=art.joint(self)
	fighter=art.pet(arena,chosen)
	if lit: art.crown(fighter)
	rival=art.pet(arena,k)
	for j in 2:
		var f=fighter if j==0 else rival
		f.position=Vector3(-2.16 if j==0 else 2.16,0,0)
		f.rotation.y=0.798 if j==0 else -0.798
		f.scale=Vector3.ONE*1.52
		var color="!bbfff1" if j==0 else "!ffeda6"
		art.ring(arena,f.position+Vector3.UP*0.074,1.21,0.038,color)
		art.ring(arena,f.position+Vector3.UP*0.074,1.33,0.014,color)
	for item in art.tall: item[0].scale=Vector3.ONE*item[1]
	camera.position=Vector3(0,3.17,7.66)
	camera.look_at(Vector3(0,1.1,0))
	hp=12
	enemy_hp=max_enemy()
	turn=0
	charge=0
	ui.duel()
	ui.duel_update("留意对手的下一击，重击时用守护")
	chime(494)

func act(index):
	if busy or mode!="duel" or (index==2 and charge<2): return
	busy=true
	var old_hp=hp
	var outgoing=[3,0,power()][index]
	var incoming=0 if index==1 else attack()
	charge=mini(3,charge+[1,2,-2][index])
	enemy_hp=maxi(0,enemy_hp-outgoing)
	if index==2 and chosen<2: hp=mini(12,hp+3+chosen)
	if hp>old_hp: ui.popup_number(false,"+%d"%(hp-old_hp),"9affc3",0.0)
	if outgoing: ui.popup_number(true,"−%d"%outgoing,"ffdc6e" if index==2 else "fff6d7",0.137)
	if enemy_hp>0:
		hp=maxi(0,hp-incoming)
		ui.popup_number(false,"−%d"%incoming if incoming else "格挡","ffae85" if incoming else "8ffff0",0.47)
	turn+=1
	if enemy_hp==0: incoming=0
	var msg="造成 %d 伤害，受到 %d 伤害"%[outgoing,incoming] if index!=1 else "守护成功，挡住了全部伤害"
	ui.duel_update(msg)
	chime([440,740,1047][index])
	var tw=create_tween()
	var spark_color=["!fff4c3","!9effe8","!ffd64a"][index]
	var burst_at=fighter if index==1 else rival
	if index==2: art.burst(arena,chosen)
	var strength=0.5 if index==0 else 1.02
	for j in 8:
		var angle=j*TAU/8
		var delta=Vector3(cos(angle),sin(angle),0)
		var fx=art.star(arena,burst_at.position+Vector3(0,1,0.76)+delta*0.44,0.18*strength,spark_color)
		fx.scale=Vector3.ONE*0.01
		var anim=fx.create_tween()
		anim.tween_interval(0.105)
		anim.tween_property(fx,"scale",Vector3.ONE,0.065)
		anim.set_parallel(true)
		anim.tween_property(fx,"position",fx.position+delta*strength,0.268).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		anim.tween_property(fx,"scale",Vector3.ONE*0.01,0.26).set_delay(0.08)
		anim.chain().tween_callback(fx.queue_free)
	if index!=1:
		tw.tween_property(fighter,"position",Vector3(-0.69,0.45,0),0.145).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(fighter,"position",Vector3(-2.16,0,0),0.185)
	else:
		tw.tween_property(fighter,"scale",Vector3(1.79,1.13,1.79),0.13)
		tw.tween_property(fighter,"scale",Vector3.ONE*1.52,0.16)
	if enemy_hp>0:
		tw.tween_property(rival,"position",Vector3(0.89,0.33,0),0.14)
		tw.tween_property(rival,"position",Vector3(2.16,0,0),0.144)
	tw.tween_interval(0.19)
	tw.tween_callback(finish_turn)

func finish_turn():
	busy=false
	if hp==0 or enemy_hp==0:
		mode="result"
		var won=enemy_hp==0
		var fresh=opponent not in friends
		if won and fresh:
			friends.append(opponent)
			save_game()
		ui.result(won,won and fresh and friends.size()==4,fresh)
		chime(1175 if won else 262)

func retry():
	if busy: return
	return_home()
	start_duel(opponent)

func take_friend():
	return_home()
	choose(opponent)

func return_home():
	if busy or mode not in ["result","duel"]: return
	mode="island"
	arena.queue_free()
	ui.overlay.hide()
	ui.battle.queue_free()
	ui.world.show()
	hero.show()
	art.npc.show()
	refresh_quest()
	new_buddy()
	focus=hero.position*0.57+Vector3.UP*1.12
	update_view(0)
	update_tags()
	if friends.size()==4: info("已集齐所有星灵。点击岛上的伙伴可以再次切磋。")


func apply_light():
	var u=smoothstep(0,1,lighting)
	sun.light_energy=lerpf(2.05,0.72,u)
	sun.light_color=Color("fff2d9").lerp(Color("b2c7ff"),u)
	env.ambient_light_color=Color("c3dafa").lerp(Color("7985cf"),u)
	env.ambient_light_energy=lerpf(0.84,0.63,u)
	sky_mat.sky_top_color=Color("46b7fa").lerp(Color("161747"),u)
	sky_mat.sky_horizon_color=Color("a9efff").lerp(Color("674e9b"),u)
	sky_mat.ground_horizon_color=sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color=Color("59bfef").lerp(Color("132e75"),u)
	env.fog_light_color=Color("acdcef").lerp(Color("534a91"),u)
	env.glow_intensity=lerpf(0.34,0.94,u)
	art.glow_paint.emission_energy_multiplier=lerpf(0.39,4.6,u)
	for lamp in art.lanterns: lamp.light_energy=3.86*u
	art.light_festival(u)

func refresh_quest():
	for i in 3: art.bells[i].visible=i not in found
	ui.quest_text(found.size(),lit,night)

func open_quest():
	if mode!="island": return
	if lit:
		night=not night
		chime(784 if night else 523)
		refresh_quest()
		save_game()
		return
	notice=0
	mode="quest"
	ui.journal(found)
	chime(523)

func goal_position(i):
	return art.PORCH+Vector3(0.23,0,0.38) if i==3 else art.SEEDS[i]

func track(i):
	if mode=="quest": close_book()
	if mode!="island" or lit or i in found or (i==3 and found.size()<3): return
	target_id=0
	notice=0
	navigate(goal_position(i))
	if not route.is_empty(): goal=i

func collect():
	var k=goal
	goal=-1
	route.clear()
	marker.hide()
	if k==3:
		lit=true
		night=true
		art.crown(buddy)
		info("风灯节开始了！获得星冠，左下角可切换昼夜。",5.0)
		for i in 5: get_tree().create_timer(0.16*i).timeout.connect(chime.bind([523,659,784,988,1047][i]))
	elif k>=0 and k not in found:
		found.append(k)
		chime([659,784,988][found.size()-1])
		info("三枚风铃到齐了，去风车旁的星星路牌点灯吧！" if found.size()==3 else "拾起一枚风铃     %d / 3"%found.size(),2.6)
	else: return
	refresh_quest()
	save_game()


func nearest_cell(p):
	var origin=cell(p)
	if not grid.is_point_solid(origin): return origin
	var best=origin
	var nearest=INF
	for dx in range(-2,3):
		for dz in range(-2,3):
			var c=origin+Vector2i(dx,dz)
			if not grid.is_in_boundsv(c) or grid.is_point_solid(c): continue
			var test=Vector3(c.x,0,c.y)/5.0
			if p.distance_to(test)<nearest and clear_line(p,test):
				nearest=p.distance_to(test)
				best=c
	return best


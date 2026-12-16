extends RefCounted

const Pages=preload("res://ui/town_pages.gd")
const Rooms=preload("res://world/town_rooms.gd")
var journal=preload("res://core/town_journal.gd").new()
var pages=Pages.new()
var rooms=Rooms.new()
var g
var ui
var guests=[]
var homes=[]
var approach_id=-1
var nearby=-1
var action
var ledger_loaded=false
var social=[false,false,false,false]
var trail=[]
var trail_timer=0.
var hint_timer=0.
var props=[]
var celebration=-1
var play_left=0.

func restore(cfg):
	journal.restore(cfg)
	ledger_loaded=cfg.has_section_key("town","ledger")

func setup(game):
	g=game
	ui=g.ui
	if not ledger_loaded:
		for id in g.explore.collected_ids:
			if id in g.explore.nodes: journal.grant(g.explore.nodes[id].data.kind)
		ledger_loaded=true
	pages.setup(self)
	rooms.setup(self)
	action=ui.button(ui.world,"",995,572,254,55,interact,ui.GOLD,ui.INK,17)
	action.hide()
	for i in 4:
		var data=journal.VISITORS[i]
		var pet=g.art.pet(g.art.creatures,4+i)
		var origin=g.local_point(g.nearest_cell(data[3]))
		pet.position=origin
		pet.scale=Vector3.ONE*.92
		homes.append(origin)
		guests.append(pet)
		g.art.register_pet_lod(pet)
		var toy=g.art.joint(g.art.creatures)
		if i==0:
			g.art.orb(toy,Vector3.ZERO,Vector3.ONE*.135,"ff8c29",10)
			g.art.orb(toy,Vector3(.064,.119,0),Vector3(.097,.04,.047),"57c875",8)
		elif i==2:
			for j in 3: g.art.orb(toy,Vector3(.21*j,.21*sin(j),0),Vector3.ONE*(.121-.019*j),"89efff99",10)
		else: g.art.star(toy,Vector3.ZERO,.155,"!ffea94" if i==3 else "!ffacd3")
		toy.hide()
		props.append(toy)
		g.registry.register_entity("wb_guest_%d"%i,"visitor","windbell_plains",pet.global_position,{"pet_id":i+4})
		if i==3:
			var glow=OmniLight3D.new()
			pet.add_child(glow)
			glow.position=Vector3(0,.93,0)
			glow.light_color=Color("ffd59c")
			glow.omni_range=2.9
			glow.light_energy=1.2
	refresh()

func refresh():
	nearby=-1
	action.hide()
	for i in guests.size():
		guests[i].visible=journal.available(i,g.night) and i!=journal.companion
		if not guests[i].visible:
			props[i].hide()
			if social[i]: g.art.residents[journal.VISITORS[i][4]].get_child(1).rotation.z=0
			social[i]=false
		g.registry.set_entity_state("wb_guest_%d"%i,"befriended" if i in journal.pals else ("observed" if i in journal.seen else "active"))
	if approach_id>=0 and approach_id<4 and not guests[approach_id].visible:
		g.clear_intent()

func current_pet():
	return g.chosen if journal.companion<0 else journal.companion+4

func local_count():
	var count=0
	for id in g.explore.collected_ids:
		if id.begins_with("wb25_"): count+=1
	return count

func object_at(id):
	if id<4: return guests[id]
	return g.art.villagers[id-4]

func target_pos(id):
	if id>=13: return g.wb_world(g.art.STOPS[id-5][1])
	if id>=9: return g.wb_world(g.art.STOPS[id-8][1])
	return object_at(id).global_position

func caption(id):
	if id>=9: return ["进入研究所","进入爪印诊所","登上钟楼","果香集市 · 购买","和伙伴抛球","在花园休息"][id-9]
	if id<4: return ("玩耍 · " if id in journal.pals else "观察 · ")+journal.VISITORS[id][0]
	return ["栗安的委托","梅子的果摊","诺尔的夜曲","芙萝的茶会","巡游员的消息"][id-4]

func approach(id):
	if g.mode!="island": return
	if g.hero.position.distance_to(g.WINDBELL_ORIGIN)>43: g.teleport_to_region("windbell_plains",true)
	g.clear_intent()
	approach_id=id
	g.navigate(target_pos(id))
	if g.route.is_empty(): approach_id=-1
	else: g.info("正在前往  ·  "+caption(id))

func hit(pos):
	var best=-1
	var score=INF
	for i in 9:
		var obj=object_at(i)
		if not obj.visible: continue
		var pt=obj.global_position+Vector3.UP*(.79 if i>=4 else obj.get_child(1).position.y+.06)
		if pt.distance_to(g.hero.position)>17 or not g.unobstructed(pt): continue
		var q=g.camera.unproject_position(pt)
		var d=pos.distance_to(q)
		if d<score and d<maxf(21,q.distance_to(g.camera.unproject_position(pt+Vector3.UP*.56))):
			best=i
			score=d
	if best<0: return false
	approach(best)
	return true

func closest():
	if g.hero.position.distance_to(g.WINDBELL_ORIGIN)>39: return -1
	var id=-1
	var score=INF
	for i in 15:
		if i<4 and not guests[i].visible: continue
		var d=g.hero.position.distance_to(target_pos(i))
		if d<score and d<(2.35 if i>=9 else 2.12):
			score=d
			id=i
	return id

func interact():
	if g.mode!="island": return false
	var id=closest()
	if id<0: return false
	activate(id)
	return true

func activate(id):
	g.clear_intent()
	action.hide()
	g.touch_input.reset()
	ui.joystick.reset()
	if id>=13:
		g.leisure.start(id)
	elif id>=9 and id<=11:
		rooms.enter(id-8)
	elif id==12:
		pages.job(3)
	elif id==8:
		pages.rumor()
	elif id>=4:
		pages.job([0,3,2,1][id-4])
	else:
		if not guests[id].visible: return
		if id not in journal.seen:
			journal.seen.append(id)
			refresh()
			g.save_game()
		pages.pet(id)

func tick(dt):
	if approach_id>=0:
		if g.hero.position.distance_to(target_pos(approach_id))<1.55:
			activate(approach_id)
			return
		elif g.route.is_empty(): approach_id=-1
	nearby=closest()
	action.visible=nearby>=0 and not g.leisure.active
	if nearby>=0: action.text=caption(nearby)+("   E" if not ui.touch_ui_active else "")
	if not g.art.creatures.visible: return
	hint_timer-=dt
	play_left=maxf(0.,play_left-dt)
	for i in 4:
		var obj=guests[i]
		if not obj.visible: continue
		var pal=g.art.residents[journal.VISITORS[i][4]]
		var time=g.elapsed+i*.76
		var t=time*[1.23,1.58,.91,1.03][i]
		var together=play_left>0 and celebration==i and obj.global_position.distance_to(g.buddy.global_position)<5.
		var play=together or (fmod(time,14.)<5.0 and obj.position.distance_to(pal.position)<4.85 and approach_id!=i)
		props[i].visible=play
		if play:
			var u=.5+.5*sin(t*3.)
			var start=obj.global_position+Vector3.UP*.87
			var end=(g.buddy.global_position if together else pal.global_position)+Vector3.UP*.74
			props[i].global_position=start.lerp(end,u)+Vector3.UP*(sin(u*PI)*(.62 if i==0 else 1.08))
			props[i].rotation.y=t*2.8
		var goal=homes[i]+Vector3(cos(t)*1.04,0,sin(t*1.7)*.72)
		if play and not together:
			goal=pal.position+Vector3(cos(t),0,sin(t))*1.08
			if not social[i] and hint_timer<=0 and g.notice<=0 and obj.global_position.distance_to(g.hero.position)<6:
				g.info(["蜜柑狐把一颗橘子滚向铃羽雀。","绒光蝶正绕着豆芽团跳花舞。","荷露螈和泡泡鲸在比谁的水花更高。","星灯狸正在和铃羽雀对唱夜曲。"][i],3.)
				hint_timer=15.
			pal.get_child(1).rotation.z=.155*sin(time*6.)
		elif social[i]: pal.get_child(1).rotation.z=0
		social[i]=play
		var delta=goal-obj.position
		if together:
			delta=g.buddy.global_position-obj.global_position
		elif approach_id==i or nearby==i:
			delta=g.hero.position-obj.global_position
		else:
			var step=obj.position.move_toward(goal,dt*(1.69 if play else .94))
			if g.walkable_local(step): obj.position=step
		obj.rotation.y=lerp_angle(obj.rotation.y,atan2(delta.x,delta.z),1.-exp(-dt*5.))
		var body=obj.get_child(1)
		body.position.y=[.61+absf(sin(t*4))*.16,1.21+sin(t*2)*.28,.603+absf(sin(t*2.6))*.09,.62+absf(sin(t*2))*.19][i]
		body.rotation.z=sin(t*3.5)*(.19 if play else .064)
		if i==0: body.rotation.x=.064*sin(t*6.)

func follow(dt,moving):
	var buddy=g.buddy
	var diff=g.hero.position-buddy.position
	diff.y=0
	var local=g.hero.position-g.WINDBELL_ORIGIN
	var town=local.length()<42 and buddy.position.distance_to(g.WINDBELL_ORIGIN)<46
	trail_timer-=dt
	if not town: trail.clear()
	elif trail_timer<=0:
		trail_timer=.24
		var start=buddy.position-g.WINDBELL_ORIGIN
		trail=[] if g.clear_line_local(start,local) else g.town_path(start,local)
		if not trail.is_empty() and trail[0].distance_to(buddy.position)<.28: trail.pop_front()
	var active=diff.length()>1.48 or not trail.is_empty()
	if active:
		var goal=g.hero.position if trail.is_empty() else trail[0]
		goal.y=buddy.position.y
		var step=buddy.position.move_toward(goal,minf(dt*14.,maxf(0.,diff.length()-1.24)) if trail.is_empty() else dt*9.)
		if not town or g.walkable_local(step-g.WINDBELL_ORIGIN):
			step.y=g.sample_stand_y(step.x,step.z)
			buddy.position=step
		if not trail.is_empty() and step.distance_to(goal)<.14: trail.pop_front()
		buddy.rotation.y=lerp_angle(buddy.rotation.y,atan2(diff.x,diff.z),1-exp(-10*dt))
	else:
		var look=g.orbit+sin(g.elapsed*1.1)*.27
		buddy.rotation.y=lerp_angle(buddy.rotation.y,look,1-exp(-2*dt))
	var body=buddy.get_child(1)
	var floating=current_pet() in [2,3,5]
	body.position.y=(.96 if floating else .61)+absf(sin(g.elapsed*(6.4 if moving else 2.2)))*(.221 if active else .084)
	body.rotation.z=sin(g.elapsed*2.1)*(.107 if floating else .042)


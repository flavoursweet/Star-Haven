extends SceneTree
var g
var count=0
var failures=0
var dir=OS.get_environment("WINDBELL_QA_DIR").path_join("") if not OS.get_environment("WINDBELL_QA_DIR").is_empty() else ProjectSettings.globalize_path("user://")
func _initialize():
	dir=dir.trim_suffix("/")+"/"
	DirAccess.make_dir_recursive_absolute(dir)
	run.call_deferred()
func check(ok,tag):
	count+=1
	if not ok:
		failures+=1
		print("FAIL ",tag," at ",g.hero.position-g.WINDBELL_ORIGIN," ",g.mode)
func walk():
	for step in 1600:
		if g.route.is_empty() or g.mode!="island": break
		g.move_hero(.033)
func run():
	g=load("res://island.tscn").instantiate()
	g.save_path=dir+"test"+str(Time.get_ticks_usec())+".cfg"
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_process(false)
	g.sound_on=false
	for i in 8:
		g.guide()
		g.visit(i)
		walk()
		check(g.stop_id==-1 and g.hero.position.distance_to(g.wb_world(g.art.STOPS[i][1]))<.5,"stop "+str(i))
	for i in 7:
		g.greet(i)
		walk()
		check(g.visit_pet==-1,"greet "+str(i))
	for i in 4:
		g.open_quest()
		g.track(i)
		walk()
		check(i in g.found if i<3 else g.lit,"festival "+str(i))
	for id in g.explore.nodes:
		if not id.begins_with("wb25_"): continue
		g.clear_intent()
		g.explore_target_id=id
		var wp=g.explore.get_point_pos(id)
		check(g.walkable_local(wp-g.WINDBELL_ORIGIN),"walkable "+id)
		g.navigate(wp)
		walk()
		check(id in g.explore.collected_ids,id)
	for i in range(1,4):
		g.find_pet(i)
		walk()
		check(g.mode=="duel","duel "+str(i))
		if g.mode=="duel": g.return_home()
	g.teleport_to_region("stardew_town",true)
	check(g.current_region_id=="stardew_town","away")
	g.teleport_to_region("windbell_plains",true)
	check(g.current_region_id=="windbell_plains","home")
	g.navigate(g.wb_world(Vector3(0,0,-54)))
	walk()
	check((g.hero.position-g.WINDBELL_ORIGIN).z< -53,"leave town")
	g.visit(0)
	walk()
	check(g.stop_id==-1,"reentry")
	g.teleport_to_region("windbell_plains",true)
	for j in 36:
		g.orbit=j*TAU/36
		g.update_view(0)
		g.update_tags()
	g.reset_view()
	g.update_view(0)
	var mouse=g.camera.unproject_position(g.wild[1].position+Vector3.UP*.7)
	g.click_at(mouse)
	check(g.target_id==1,"world click wild")
	walk()
	if g.mode=="duel":
		for k in [0,1,0,-1,2,0]:
			if g.mode!="duel": break
			if k<0: g.end_turn()
			else: g.act(k)
			while g.busy: await process_frame
		check(g.mode=="result" and 1 not in g.friends and g.growth.captain().level==2,"win, XP and no automatic capture")
		g.return_home()
	g.found=[]
	g.lit=false
	g.friends=[0]
	g.restore()
	check(g.lit and g.found.size()==3 and g.saved_explore.size()==15 and g.growth.captain().level==2,"restore")
	g.teleport_to_region("windbell_plains",true)
	g.update_view(0.)
	g.clear_intent()
	var screen=g.camera.unproject_position(g.wb_world(Vector3(1,0,7.6)))
	for pressed in [true,false]:
		var event=InputEventScreenTouch.new()
		event.index=0
		event.pressed=pressed
		event.position=screen
		g._unhandled_input(event)
	walk()
	check(g.hero.position.distance_to(g.wb_world(Vector3(1,0,7.6)))<.46,"touch move")
	var original=g.zoom
	for idx in 2:
		var event=InputEventScreenTouch.new()
		event.pressed=true
		event.index=idx
		event.position=Vector2(310+idx*100,330)
		g._unhandled_input(event)
	var pinch=InputEventScreenDrag.new()
	pinch.index=1
	pinch.position=Vector2(487,330)
	g._unhandled_input(pinch)
	check(g.zoom<original and g.route.is_empty(),"pinch")
	g.touch_input.reset()
	var pos=Vector3(-17,0,14)
	for dark in [false,true]:
		var msg=g.art.pond_visit(pos,55,dark)
		check(msg!="" and g.art.pond_event.get_child_count()==18,"pond")
		g.art.pond_visit(pos,3,dark)
		g.art.pond_visit(pos,12,dark)
		await process_frame
		check(g.art.pond_event.get_child_count()==0,"cleanup")
	for k in 3:
		g.cycle_quality()
		g._sync_stream_chunks(false)
		check(g.chunks.view_radius==g.quality.get_preset()["chunk_radius"],"chunk radius")
	g.open_world_map()
	check(g.mode=="world_map","map")
	g.close_book()
	for k in 8:
		g.visit(k)
		walk()
		g.update_view(0)
		for j in 8:
			g.orbit=TAU*j/8.
			g.update_view(0)
			g.update_tags()
			check(g.unobstructed(g.hero.position+Vector3.UP*.68),"camera "+str(k))
	g.notes()
	check(g.mode=="notes" and g.ui.overlay.visible,"notes")
	g.close_book()
	g.teleport_to_region("windbell_plains",true)
	var pt=g.wb_world(Vector3(-9.4,3,-3))
	g.click_at(g.camera.unproject_position(pt))
	check(g.stop_id==1,"institute click")
	g.clear_intent()
	g.click_at(g.camera.unproject_position(g.art.residents[2].global_position+Vector3.UP*.54))
	check(g.visit_pet==2,"bird click")
	g.clear_intent()
	for i in 15:
		var id="wb25_%02d"%i
		var wp=g.explore.get_point_pos(id)
		g.explore.collected_ids.erase(id)
		var kind=g.explore.nodes[id]["data"]["kind"]
		var point_pos=wp+Vector3.UP*(2.05 if kind=="vista" else .6)
		g.camera.position=point_pos+Vector3(0,7.,.1)
		g.camera.look_at(point_pos)
		var hit=g.explore.pick_at_screen(g.camera,g.camera.unproject_position(point_pos),wp)
		check(hit==id,"pick "+id)
	g.teleport_to_region("windbell_plains",true)
	for i in 10:
		for k in 8:
			g.visit((i*5+k*3)%8)
			for step in 2500:
				if g.route.is_empty(): break
				g.move_hero([.016,.04,.08][i%3])
			check(g.stop_id==-1,"tour "+str(i)+"-"+str(k))
	g.teleport_to_region("windbell_plains",true)
	g.friends=[0]
	g.growth.reroll(1,0)
	g.chosen=0
	g.new_buddy()
	var travelled=[]
	var safe=[]
	for w in g.art.walks:
		travelled.append(0.)
		safe.append(true)
	for frame in 630:
		var before=g.art.walks.map(func(w): return w.node.global_position)
		g.art.promenade(g,.05)
		for i in g.art.walks.size():
			var loc=g.art.walks[i].node.global_position
			travelled[i]+=before[i].distance_to(loc)
			if not g.walkable_local(loc-g.WINDBELL_ORIGIN): safe[i]=false
	for i in travelled.size():
		check(travelled[i]>.9,"round "+str(i))
		check(safe[i],"clearance "+str(i))
	for i in 7:
		g.greet(i)
		var p=g.art.residents[i].position
		for step in 900:
			g.art.promenade(g,.04)
			g.move_hero(.04)
			if g.route.is_empty(): break
		check(g.visit_pet==-1 and g.art.residents[i].position.distance_to(p)<.03,"moving pal "+str(i))
	for i in range(1,4):
		g.approach(i)
		for step in 900:
			g.art.promenade(g,.04)
			g.move_hero(.04)
			if g.mode=="duel" or g.route.is_empty(): break
		check(g.mode=="duel" and g.opponent==i,"moving wild "+str(i))
		if g.mode=="duel": g.return_home()
	print("CHECKS ",count," FAILED ",failures)
	if FileAccess.file_exists(g.save_path): DirAccess.remove_absolute(g.save_path)
	quit(1 if failures else 0)

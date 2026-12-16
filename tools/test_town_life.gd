# Run with Godot --headless --path <project> --script res://tools/test_town_life.gd
extends SceneTree
var g
var count=0
var errors=0

func _initialize():
	run.call_deferred()

func check(ok,msg):
	count+=1
	if not ok:
		errors+=1
		print("FAILED ",msg,"  mode ",g.mode,"  local ",g.hero.position-g.WINDBELL_ORIGIN)

func travel(id,expected):
	g.life.pages.go(id)
	for step in 800:
		if g.mode!="island": break
		g.move_hero(.03)
		g.art.promenade(g,.03)
		g.life.tick(.03)
	check(g.mode==expected,"arrive "+str(id))

func counter(id):
	travel(8+id,"room")
	if g.mode!="room": return
	var room=g.life.rooms
	var event=InputEventScreenTouch.new()
	event.position=g.camera.unproject_position(room.actor.global_position+Vector3(-1,0,-1))
	event.pressed=true
	g._unhandled_input(event)
	for i in 14: room.tick(.04)
	check(room.actor.position.x<-.5,"indoor touch")
	room.visit()
	for step in 160:
		if g.mode!="room": break
		room.tick(.03)
	check(g.mode=="town_page","speak")

func leave():
	g.life.pages.close()
	g.life.rooms.leave()
	check(g.mode=="island" and g.ui.world.visible and g.ui.joystick.get_parent()==g.ui.world,"exit")

func run():
	var tmp=OS.get_environment("WINDBELL_QA_DIR")
	if tmp.is_empty(): tmp="user://"
	var file=tmp.path_join("town-life-%d.cfg"%Time.get_ticks_usec())
	var legacy=ConfigFile.new()
	legacy.set_value("world","explore_collected",["wb25_00","wb25_06","wb25_11"])
	legacy.set_value("island","friends",[0,1])
	legacy.set_value("island","active",1)
	legacy.save(file)
	g=load("res://island.tscn").instantiate()
	g.save_path=file
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_process(false)
	g.sound_on=false
	var l=g.life
	var j=l.journal
	var p=l.pages
	check(j.stock==[14,2,2] and g.chosen==1,"legacy credit")
	g._collect_explore_id("wb25_00")
	check(j.stock==[14,2,2],"no duplicates")
	g._collect_explore_id("wb25_01")
	check(j.stock==[22,2,2],"new chest")
	for id in range(4,9):
		travel(id,"town_page")
		if id<8: p.claim([0,3,2,1][id-4])
		p.close()
		await process_frame
	check(j.jobs==[1,1,1,1],"four jobs accepted")
	travel(12,"town_page")
	p.trade(3)
	check(j.stock==[19,2,3],"purchase")
	p.claim(3)
	p.claim(3)
	check(j.stock[0]==25,"no double payment")
	p.close()
	counter(2)
	p.trade(1)
	check(j.baked and j.stock==[25,1,5],"baking")
	p.claim(1)
	leave()
	await process_frame
	for i in [0,1]:
		travel(i,"town_page")
		check(i in j.seen,"observation")
		p.equip(i)
		check(j.companion==i and g.chosen==1 and g.buddy.get_meta("pet_kind")==i+4,"separate buddy")
		await process_frame
	counter(1)
	p.claim(0)
	p.research()
	leave()
	check(not l.guests[2].visible and not l.guests[3].visible,"day lock")
	g.found=[0,1,2]
	g.goal=3
	g.collect()
	check(l.guests[2].visible and not l.guests[3].visible,"dusk")
	travel(2,"town_page")
	p.equip(2)
	counter(3)
	p.ring(0)
	check(not j.melody and p.tune.is_empty(),"wrong melody")
	for i in [1,2,0]: p.ring(i)
	check(j.melody and l.guests[3].visible,"secret encounter")
	p.claim(2)
	leave()
	travel(3,"town_page")
	p.equip(3)
	check(j.jobs==[2,2,2,2] and j.pals==[0,1,2,3],"completed")
	g.start_duel(1)
	check(g.mode=="duel" and g.chosen==1,"combat unaffected")
	g.return_home()
	check(g.buddy.get_meta("pet_kind")==7,"return buddy")
	var snapshot=j.stock.duplicate()
	g.queue_free()
	await process_frame
	g=load("res://island.tscn").instantiate()
	g.save_path=file
	root.add_child(g)
	await process_frame
	j=g.life.journal
	check(j.stock==snapshot,"reload no double credit")
	check(j.jobs==[2,2,2,2] and j.melody and j.companion==3 and g.chosen==1,"reload quest and follower")
	j.stock=[0,0,0]
	check(not j.trade(false) and not j.trade(true) and j.stock==[0,0,0],"empty wallet")
	print("TOWN_LIFE ",count," FAILED ",errors)
	quit(1 if errors else 0)


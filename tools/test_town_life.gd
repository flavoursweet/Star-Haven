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
	legacy.set_value("world","explore_collected",["wb25_00","wb25_06"])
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
	check(j.gold==0 and j.star_coins==0,"default zero currency")
	check(g.ui.gold_lbl.text=="0" and g.ui.star_coin_lbl.text=="0","top currency UI 0/0")
	check(g.ui.town_signs.has(4) and g.ui.town_signs.has(7) and g.ui.town_signs.has(9),"overhead signs built")
	check(g.art.villagers.size()==4,"exactly 4 unique Blender NPCs")
	check(g.wild[1].visible and g.wild[2].visible and g.wild[3].visible,"repeat capture after migration")

	for id in [4,5,6,7,12]:
		travel(id,"town_page")
		p.close()
		await process_frame

	counter(1)
	leave()
	await process_frame

	for i in [0,1]:
		travel(i,"town_page")
		check(i in j.seen,"observation")
		p.equip(i)
		check(j.companion==i and g.chosen==1 and g.buddy.get_meta("pet_kind")==i+4,"separate buddy")
		await process_frame

	check(not l.guests[2].visible and not l.guests[3].visible,"day lock")
	g.goal=3
	g.collect()
	check(not g.lit and not g.festival_paid,"no early festival payout")
	var old_gold=j.gold
	var old_stars=j.star_coins
	g.found=[0,1,2]
	g.goal=3
	g.collect()
	check(j.gold==old_gold+100 and j.star_coins==old_stars+1 and g.festival_paid,"festival payout")
	g.goal=3
	g.collect()
	g.award_festival()
	check(j.gold==old_gold+100 and j.star_coins==old_stars+1,"festival once")
	check(l.guests[2].visible and l.guests[3].visible,"dusk")

	travel(2,"town_page")
	p.equip(2)
	counter(3)
	p.talk(2,3)
	check(g.mode=="town_page","clocktower clean talk")
	p.close()
	leave()

	travel(3,"town_page")
	p.equip(3)
	check(j.pals==[0,1,2,3],"all visitors befriended")

	# Winning awards XP and starts a temporary respawn timer.
	g.start_duel(2)
	check(g.mode=="duel" and g.chosen==1,"combat unaffected")
	g.battle_engine.enemy["hp"]=1
	g.battle_engine.enemy.dodge=0
	g.battle_engine.enemy.shield=0
	g.act(0)
	check(g.mode=="result" and 2 not in g.friends and g.growth.captain().level==2,"xp without auto capture")
	g.return_home()
	check(not g.wild[2].visible and not g.ui.tags[1].visible,"respawn cooldown")
	check(g.buddy.get_meta("pet_kind")==7,"return buddy")

	g.queue_free()
	await process_frame
	g=load("res://island.tscn").instantiate()
	g.save_path=file
	root.add_child(g)
	await process_frame
	j=g.life.journal
	check(g.festival_paid and j.gold==104 and j.star_coins==1 and j.companion==3,"reload state intact")
	check(g.wild[1].visible and not g.wild[2].visible and g.wild[3].visible,"reload respawn timers")
	check(legacy.load(file)==OK,"load festival save")
	legacy.erase_section_key("festival","paid")
	legacy.set_value("economy","gold",4)
	legacy.set_value("economy","star_coins",0)
	check(legacy.save(file)==OK,"make legacy save")
	g.queue_free()
	await process_frame
	g=load("res://island.tscn").instantiate()
	g.save_path=file
	root.add_child(g)
	await process_frame
	check(g.life.journal.gold==104 and g.life.journal.star_coins==1,"legacy festival payout")
	check(legacy.load(file)==OK and legacy.get_value("festival","paid",false) and legacy.get_value("economy","gold")==104,"persist migration")
	if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("TOWN_LIFE ",count," FAILED ",errors)
	quit(1 if errors else 0)

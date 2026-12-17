extends SceneTree
var g
var folder=OS.get_environment("WINDBELL_QA_DIR")
var checks=0
var failures=0
var gl=DisplayServer.get_name()!="headless"
func _initialize(): run.call_deferred()
func check(ok,title):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",title)
func ready_ui():
	for i in 900:
		if not g.busy and not g.fading: return
		await process_frame
	check(false,"timeout")
func snap(tag):
	if not gl: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("gate_"+tag+".png"))
	print(tag)
func press(label):
	for b in g.ui.overlay.get_child(-1).find_children("*","Button",true,false):
		if b.text==label and not b.disabled:
			b.pressed.emit()
			return true
	return false
func run():
	if folder.is_empty():
		quit(1)
		return
	var dir=folder.path_join("gate_%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(dir)
	g=load("res://island.tscn").instantiate()
	g.slots.root=dir
	root.add_child(g)
	var j=g.life.journal
	var r=g.growth
	var b=g.battle_engine
	var test=b.get_script().new()
	test.begin(r,15)
	check(test.enemy.level==30 and not test.gate and not test.can_item("ball1"),"intro")
	test.begin(r,15,true)
	test.enemy.hp=50
	test.execute_turn(0)
	check(not test.enemy.has("phase2_done") and test.enemy.level==30,"trial")
	test.begin(r,15,false,true)
	test.enemy.hp=test.enemy.max_hp/2+3
	test.enemy.statuses.burn=2
	test.intent=[]
	test.end_turn()
	check(test.enemy.hp==test.enemy.max_hp/2-1 and test.enemy.shield==test.enemy.def and test.enemy.statuses.get("strength",0)==2 and test.intent[0].key=="sword_plume","burn")
	test.begin(r,15,false,true)
	test.enemy.hp=1
	test.enemy.dodge=0
	test.execute_turn(0)
	check(test.won and not test.enemy.has("phase2_done"),"skip lethal")
	check(g.blocked_by_gate(Vector3.ZERO),"walk locked")
	g.teleport_to_region("starlight_castle")
	check(g.current_region_id=="windbell_plains","teleport locked")
	g.life.pages.xiaojian_talk()
	await snap("challenge")
	check(press("挑战小剑"),"no prerequisites")
	await ready_ui()
	check(b.gate and not b.preview and b.enemy.level==18 and b.enemy.hp==roundi(r.D.get_pet(15,18).hp*2.16) and b.enemy.atk==13 and b.enemy.def==7,"stats")
	check(not b.can_item("ball1") and not b.item_turn("ball1",1,true).ok,"no capture")
	b.player.hp=1
	b.player.dodge=0
	g.end_turn()
	await ready_ui()
	check(g.mode=="result" and not j.gate_pass and r.captain().hp==b.player.max_hp,"full recovery")
	await snap("failed")
	check(press("再次挑战"),"retry")
	await ready_ui()
	check(g.mode=="duel" and b.player.hp==b.player.max_hp and b.enemy.hp==b.enemy.max_hp,"fresh fight")
	b.player.hp=22
	g.retreat()
	await ready_ui()
	check(g.mode=="result" and r.captain().hp==22 and not j.gate_pass,"retreat")
	g.return_home()
	r.gain(r.captain(),480)
	g.challenge_xiaojian()
	await ready_ui()
	b.enemy.dodge=0
	b.player.crit=0
	b.enemy.hp=b.enemy.max_hp/2+b.damage(b.player,b.enemy,b.player.skills[0])
	b.intent=[r.D.skill("guard",b.enemy.type)]
	g.act(0)
	if gl:
		while g.busy and not g.battle_stage.rival_awakened: await process_frame
		await create_timer(.33).timeout
		await snap("awaken")
	await ready_ui()
	check(b.enemy.hp==b.enemy.max_hp/2 and b.enemy.shield==b.enemy.def and b.enemy.statuses.get("strength",0)==2 and b.blade_pending,"threshold")
	check(b.intent[0].key=="guard","preserve plan")
	g.end_turn()
	await ready_ui()
	check(b.intent.size()==1 and b.intent[0].key=="sword_plume" and not b.blade_pending,"next plan")
	await snap("intent")
	g.act(0)
	await ready_ui()
	check(b.enemy.statuses.get("strength",0)==2 and not b.blade_pending,"once")
	b.enemy.shield=0
	b.enemy.hp=1
	g.act(0)
	await ready_ui()
	if gl: await create_timer(.48).timeout
	await snap("victory_beat0")
	check(g.mode=="result" and j.gate_pass and j.star_coins==1 and j.gold==200 and r.stock.fruit3==2,"prize")
	g.settle()
	check(j.gold==200 and r.stock.fruit3==2 and j.star_coins==1,"no repeat")
	var db=g.slots
	var c=db.decode(db.encode(db.read(db.path(1))))
	check(c.get_value("town","gate_pass",false),"portable")
	check(press("继续  ▶"),"cg beat0 next")
	if gl: await create_timer(.32).timeout
	await snap("victory_beat1")
	check(press("继续  ▶"),"cg beat1 next")
	if gl: await create_timer(.32).timeout
	await snap("victory_end")
	check(press("返回主界面"),"return title")
	await process_frame
	await process_frame
	check(press("返回主界面"),"return title")
	await process_frame
	await process_frame
	check(current_scene and current_scene.scene_file_path=="res://title.tscn","at title")
	if current_scene:
		current_scene.db.root=dir
		current_scene.choose(1)
		if gl: await create_timer(.3).timeout
		await snap("title_cleared")
		check("第一章已通关" in current_scene.slot_lbl.text,"title clear badge")
		current_scene.queue_free()
	g.queue_free()
	await process_frame
	g=load("res://island.tscn").instantiate()
	g.slots.root=dir
	root.add_child(g)
	check(not g.castle_locked("starlight_castle"),"castle unlocked")
	g.teleport_to_region("starlight_castle")
	check(g.current_region_id=="starlight_castle","castle")
	g.challenge_xiaojian()
	check(g.mode=="island" and g.life.journal.gate_pass,"reload lock")
	g.life.pages.xiaojian_talk()
	check(not press("挑战小剑"),"disabled")
	g.life.pages.close()
	if not gl:
		g.life.journal.gate_pass=false
		g.challenge_xiaojian()
		g.battle_engine.won=true
		g.settle()
		check(g.life.journal.gate_pass and g.life.journal.gold==400 and g.life.journal.star_coins==1,"old star")
	print("GATE ",checks," FAILED ",failures)
	quit(1 if failures else 0)

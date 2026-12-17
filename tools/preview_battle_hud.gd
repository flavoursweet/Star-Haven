extends SceneTree

var folder=OS.get_environment("WINDBELL_QA_DIR")
var g
func _initialize(): run.call_deferred()

func snap(tag):
	while g.busy: await process_frame
	await create_timer(.56).timeout
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("hud_"+tag+".png"))
	print(tag)

func mouse(btn,down):
	var e=InputEventMouseButton.new()
	e.position=btn.get_global_rect().get_center()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	root.push_input(e,true)

func run():
	if folder.is_empty():
		quit(1)
		return
	g=load("res://island.tscn").instantiate()
	g.save_path=folder.path_join("hud_%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	g.sound_on=false
	var ui=g.ui
	var r=g.growth
	var a=r.captain()
	r.gain(a,36)
	a.slots=["bud","meteor"]
	a.known=a.slots.duplicate()
	g.battle_engine.rng.seed=10
	g.start_duel(1)
	await snap("four")
	assert(ui.skill_btns[4]==null)
	ui.skill_btns[2].mouse_entered.emit()
	assert(ui.tip.visible)
	ui.skill_btns[2].mouse_exited.emit()
	assert(not ui.tip.visible)
	ui.set_touch_mode(true)
	var btn=ui.skill_btns[1]
	mouse(btn,true)
	await snap("hold")
	assert(ui.tip.visible)
	mouse(btn,false)
	await process_frame
	assert(g.battle_engine.energy==3 and not ui.tip.visible)
	mouse(btn,true)
	mouse(btn,false)
	await snap("guard")
	assert(g.battle_engine.energy==2)
	ui.round_btn.pressed.emit()
	await snap("log")
	ui.overlay.hide()
	g.return_home()
	await process_frame
	r.gain(a,880)
	a.slots=["bud","flurry","focus","shell"]
	a.known=a.slots.duplicate()
	r.add(9,14,2)
	g.start_duel(13)
	await snap("six")
	assert(not ui.skill_btns[5].get_global_rect().intersects(ui.end_button.get_global_rect()))
	g.act(4)
	while g.busy: await process_frame
	g.act(3)
	await snap("spent")
	assert(g.battle_engine.energy==0)
	g.end_turn()
	await snap("refill")
	assert(g.battle_engine.energy==3)
	g.training.battle_menu("swap")
	g.switch_pet(2)
	await snap("swap")
	assert(g.battle_engine.active==2)
	ui.duel_menu()
	assert(ui.overlay.visible)
	g.return_home()
	print("BATTLE HUD OK")
	quit()

extends SceneTree
var folder=OS.get_environment("WINDBELL_QA_DIR")
var g
func _initialize(): run.call_deferred()
func snap(tag):
	while g.busy: await process_frame
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("p7_"+tag+".png"))
	print(tag)
func run():
	if folder.is_empty():
		quit(1)
		return
	g=load("res://island.tscn").instantiate()
	g.save_path=folder.path_join("preview7_%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	g.sound_on=false
	var r=g.growth
	var a=r.captain()
	r.gain(a,880)
	a.slots=["bud","flurry","focus","shell"]
	a.known=a.slots.duplicate()
	r.add(9,14,2)
	g.battle_engine.rng.seed=10
	g.start_duel(13)
	await snap("battle")
	g.act(4)
	await snap("buff")
	g.act(3)
	await snap("empty")
	g.end_turn()
	await snap("next")
	g.training.battle_menu("intent")
	await snap("intent")
	g.ui.overlay.hide()
	g.training.battle_menu("help")
	await snap("help")
	g.ui.overlay.hide()
	g.training.battle_menu("swap")
	g.switch_pet(2)
	await snap("swap")
	g.return_home()
	g.training.roster()
	g.training.select_pet(1)
	await snap("roster")
	g.ui.codex_detail(0)
	await snap("codex")
	quit()

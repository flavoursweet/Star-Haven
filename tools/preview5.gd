extends SceneTree
var folder=OS.get_environment("WINDBELL_QA_DIR")
var g
func _initialize(): run.call_deferred()
func snap(tag):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("p5_"+tag+".png"))
	print(tag)
func run():
	if folder.is_empty():
		quit(1)
		return
	g=load("res://island.tscn").instantiate()
	g.save_path=folder.path_join("preview5_%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	g.sound_on=false
	g.growth.rng.seed=222
	var t=g.training
	var r=g.growth
	await snap("town")
	g.book()
	await snap("book")
	t.roster()
	await snap("start")
	g.life.pages.close()
	g.start_duel(1)
	while g.busy: await process_frame
	await snap("battle")
	g.act(2)
	while g.busy: await process_frame
	g.act(0)
	while g.busy: await process_frame
	g.end_turn()
	while g.busy: await process_frame
	g.growth.rng.seed=123
	g.growth.stock.ball3=1
	t.battle_menu("ball")
	await snap("balls")
	g.use_item("ball3")
	while g.busy: await process_frame
	await snap("result")
	g.return_home()
	r.add(9,8,1)
	r.add(13,11,0)
	r.add(11,10,2)
	r.gain(r.captain(),810)
	r.journal.gold=640
	g.save_game()
	t.roster()
	await snap("team")
	t.select_pet(1)
	await snap("detail")
	t.shop(0)
	await snap("shop")
	g.life.pages.close()
	g.start_duel(12)
	while g.busy: await process_frame
	g.act(0)
	while g.busy: await process_frame
	t.battle_menu("swap")
	await snap("swap")
	g.switch_pet(r.team[1])
	await snap("swapped")
	g.return_home()
	if FileAccess.file_exists(g.save_path): DirAccess.remove_absolute(g.save_path)
	quit()

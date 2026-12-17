extends SceneTree
var folder=OS.get_environment("WINDBELL_QA_DIR")
var g
func _initialize(): run.call_deferred()
func snap(tag):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("fx_"+tag+".png"))
	print(tag)
func ticket(win):
	for i in 100:
		g.story.rng.seed=i
		var prize=g.story.prize(g.story.rng.randi_range(1,10000))
		if (win and prize<4) or (not win and prize==5):
			g.story.rng.seed=i
			break
	g.life.pages.buy_ticket(win)
func run():
	if folder.is_empty():
		quit(1)
		return
	g=load("res://island.tscn").instantiate()
	g.save_path=folder.path_join("fx_%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	var r=g.growth
	var p=g.life.pages
	var a=r.captain()
	await create_timer(.45).timeout
	r.stock.fruit3=2
	g.training.choose_item("fruit3")
	g.training.select_pet(a.uid)
	await create_timer(.65).timeout
	await snap("fruit")
	assert(a.level==5 and a.xp==26 and r.stock.fruit3==1)
	await create_timer(2.).timeout
	await snap("fed")
	p.close()
	g.life.rooms.enter(4)
	await create_timer(.55).timeout
	g.story.vouchers=1
	g.life.journal.gold=20
	p.lottery()
	ticket(true)
	await create_timer(.33).timeout
	await snap("ticket")
	await create_timer(.47).timeout
	await snap("prize")
	await create_timer(.40).timeout
	var total=20+g.story.PRIZES[g.story.last][1]
	assert(g.story.vouchers==0 and g.life.journal.gold==total)
	ticket(false)
	await create_timer(1.1).timeout
	await snap("lost")
	assert(g.life.journal.gold==total-5)
	p.close()
	g.life.rooms.leave()
	await create_timer(.6).timeout
	r.add(9,5,1)
	g.start_duel(1)
	while g.busy: await process_frame
	g.switch_pet(2)
	assert(g.busy)
	await create_timer(1.28).timeout
	await snap("swap")
	while g.busy: await process_frame
	assert(g.battle_engine.energy==2)
	for i in 100:
		r.rng.seed=i
		if r.rng.randi_range(1,100)>80:
			r.rng.seed=i
			break
	var balls=r.stock.ball1
	g.use_item("ball1")
	await create_timer(1.12).timeout
	await snap("escape")
	while g.busy: await process_frame
	assert(g.mode=="duel" and not g.battle_engine.captured and g.battle_engine.energy==0 and r.stock.ball1==balls-1)
	print("FX OK")
	quit()

extends SceneTree
var folder=OS.get_environment("WINDBELL_QA_DIR")
var g
func _initialize(): run.call_deferred()
func snap(tag):
	for i in 4: await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("task_"+tag+".png"))
	print(tag)

func run():
	if folder.is_empty():
		quit(1)
		return
	g=load("res://island.tscn").instantiate()
	g.save_path=folder.path_join("tasks_%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	g.sound_on=false
	var t=g.ui.tasks
	assert(t.events.is_empty())
	g.life.pages.complete(0,1)
	assert(g.mode=="island")
	await create_timer(.31).timeout
	await snap("new")
	assert(t.caption.text=="接到任务")
	t.tick(g,3.)
	g.battle_engine.rng.seed=10
	g.start_duel(1)
	while g.busy: await process_frame
	g.battle_engine.enemy.hp=1
	g.act(0)
	while g.busy: await process_frame
	assert(g.mode=="result" and g.battle_coins==3)
	assert(g.battle_rewards[0].level==1 and g.growth.captain().level==2)
	await create_timer(1.8).timeout
	await snap("victory")
	g.sound_on=true
	g.return_home()
	await create_timer(.31).timeout
	await snap("updated")
	assert(t.caption.text=="任务更新")
	await create_timer(.8).timeout
	if AudioServer.get_driver_name()!="Dummy": assert(g.audio_cache.has(1047))
	t.tick(g,3.)
	g.life.pages.complete(2,1)
	g.life.pages.close()
	await create_timer(.31).timeout
	await snap("done")
	assert(t.caption.text=="任务完成")
	g.life.pages.complete(3,0)
	g.life.pages.close()
	g.ui.set_touch_mode(true)
	g.life.journal.winter.phase=1
	g.save_game()
	t.tick(g,3.)
	t.tick(g,3.)
	await snap("touch")
	g.open_quest()
	await snap("index")
	assert(t.selected==2)
	var page=g.ui.overlay.get_child(-1)
	assert(not page.has_node("Task0") and page.has_node("Task2"))
	page.get_node("ArchiveToggle").pressed.emit()
	await snap("expanded")
	page=g.ui.overlay.get_child(-1)
	assert(page.has_node("Task0") and page.has_node("Task2"))
	page.get_node("ArchiveToggle").pressed.emit()
	await process_frame
	assert(not g.ui.overlay.get_child(-1).has_node("Task0"))
	t.focus(g,1)
	assert(t.selected==1 and g.mode=="island")
	g.growth.add(8,3,1)
	g.growth.add(10,5,1)
	g.start_duel(9)
	while g.busy: await process_frame
	var b=g.battle_engine
	b.won=true
	b.captured=true
	for uid in g.growth.team:
		if uid not in b.participants: b.participants.append(uid)
	g.settle()
	g.ui.result(true,false,true)
	await create_timer(1.8).timeout
	await snap("party")
	print("TASKS OK")
	quit()

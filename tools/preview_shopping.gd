extends SceneTree
var folder=OS.get_environment("WINDBELL_QA_DIR")
var g
func _initialize(): run.call_deferred()

func snap(tag):
	while g.busy: await process_frame
	await create_timer(.23).timeout
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("shop_"+tag+".png"))
	print(tag)

func click_text(parent,caption):
	for btn in parent.find_children("*","Button",true,false):
		if btn.is_visible_in_tree() and btn.text==caption:
			for down in [true,false]:
				var event=InputEventMouseButton.new()
				event.position=btn.get_global_rect().get_center()
				event.button_index=MOUSE_BUTTON_LEFT
				event.pressed=down
				root.push_input(event,true)
			return
	assert(false,"Missing button "+caption)

func check_result():
	assert(g.mode=="result" and g.retreated and not g.battle_engine.won)
	var labels=g.ui.overlay.find_children("*","Label",true,false)
	assert(labels.any(func(l): return l.is_visible_in_tree() and l.text=="战斗失败"))
	assert(labels.any(func(l): return l.is_visible_in_tree() and l.text.begins_with("主动撤退")))
	click_text(g.ui.overlay,"返回探索")
	assert(g.mode=="island")

func run():
	if folder.is_empty():
		quit(1)
		return
	g=load("res://island.tscn").instantiate()
	g.save_path=folder.path_join("shop_%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	var r=g.growth
	r.journal.gold=45
	g.training.shop(0)
	g.training.buy("fruit1",0)
	await snap("bought")
	assert(r.journal.gold==15 and r.stock.fruit1==1)
	g.training.buy("fruit1",0)
	await snap("short")
	assert(r.journal.gold==15 and r.stock.fruit1==1)
	g.life.pages.close()
	g.start_duel(1)
	while g.busy: await process_frame
	var p=r.captain()
	var xp=p.xp
	g.battle_engine.player.hp=1
	click_text(g.ui.battle,"•••")
	await process_frame
	click_text(g.ui.overlay,"撤退")
	await snap("retreat")
	assert(g.mode=="result" and g.retreated and not g.battle_engine.won)
	assert(r.journal.gold==15 and p.xp==xp and p.hp==1)
	assert(g.battle_rewards.is_empty() and r.wins==0)
	check_result()
	await process_frame
	g.life.pages.xiaojian_talk()
	await process_frame
	click_text(g.ui.overlay,"切磋 · 剑羽狼")
	while g.busy: await process_frame
	assert(g.battle_engine.preview and g.opponent==15)
	click_text(g.ui.battle,"•••")
	await process_frame
	click_text(g.ui.overlay,"撤退")
	await snap("sparring")
	check_result()
	await process_frame
	g.preview_duel(1)
	while g.busy: await process_frame
	var esc=InputEventKey.new()
	esc.keycode=KEY_ESCAPE
	esc.pressed=true
	root.push_input(esc,true)
	await snap("esc")
	check_result()
	assert(r.journal.gold==15 and p.xp==xp and p.hp==1 and r.wins==0)
	print("SHOP RETREAT OK")
	quit()

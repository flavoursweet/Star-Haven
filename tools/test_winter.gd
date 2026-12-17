extends SceneTree
const W=preload("res://core/winter.gd")
var folder=OS.get_environment("WINDBELL_QA_DIR")
var mobile="--mobile-preview" in OS.get_cmdline_user_args()
var g
var count=0
var failed=0
func _initialize(): run.call_deferred()
func check(ok,title):
	count+=1
	if not ok:
		failed+=1
		print("FAIL ",title)
func snap(tag):
	if DisplayServer.get_name()=="headless": return
	await create_timer(.45).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(("mobile_" if mobile else "winter_")+tag+".png"))
	print(tag)
func press(label):
	var box=g.ui.overlay.get_child(-1)
	for b in box.find_children("*","Button",true,false):
		if b.text==label and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit()
			return true
	return false
func through(action,answer=""):
	for i in 32:
		if press(action): return true
		if not press("继续对话  ›") and (answer=="" or not press(answer)): break
	return false
func run():
	if folder.is_empty():
		quit(1)
		return
	var dir=folder.path_join("winter_%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(dir)
	g=load("res://island.tscn").instantiate()
	g.slots.root=dir
	root.add_child(g)
	g.sound_on=false
	if mobile: g.ui.set_touch_mode(true)
	var j=g.life.journal
	var w=j.winter
	var p=g.life.pages
	var f=g.training.winter
	var r=g.growth
	var db=g.slots
	var old=db.read(db.path(1))
	old.erase_section_key("town","winter")
	old.set_value("growth","shift",5)
	old.set_value("growth","errands",4)
	check(db.write(2,old) and db.read(db.path(2))!=null,"legacy save")
	check(w.advance(r,g.story,0).is_empty() and j.star_coins==0,"locked")
	g.story.stage=g.story.LAB
	p.talk(2,3)
	check(press("继续对话  ›"),"clock tower access")
	p.close()
	p.talk(2)
	await snap("intro")
	check(through("接下委托","先说给多少钱。"),"accept")
	await snap("stars")
	check(j.star_coins==2 and w.phase==W.SHOP and g.ui.tasks.states[2]==1,"received")
	check(w.advance(r,g.story,0).is_empty() and j.star_coins==2,"no double")
	f.exchange_page()
	await snap("exchange")
	check(press("兑换 100 金币") and press("兑换 100 金币"),"exchange twice")
	check(j.gold==200 and j.star_coins==0 and not w.exchange(j),"free spending")
	p.talk(2)
	check(through("查看星币成就"),"cash out")
	check(not w.claim(r),"no wins")
	r.wins=5
	f.achievements()
	check(press("领 1 星币") and not w.claim(r) and j.star_coins==1,"one badge")
	p.talk(1)
	check(press("圣诞慰问礼") and through("挑选礼物","替小翔买的。"),"market")
	await snap("shop")
	var before=f.yaw
	var drag=InputEventScreenDrag.new() if mobile else InputEventMouseMotion.new()
	var touch=InputEventScreenTouch.new()
	touch.position=Vector2(300,345)
	if mobile:
		touch.pressed=true
		root.push_input(touch,true)
	else: drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	drag.position=Vector2(352,345)
	drag.relative=Vector2(52,0)
	root.push_input(drag,true)
	if mobile:
		touch.pressed=false
		root.push_input(touch,true)
	check(f.yaw!=before,"rotate preview")
	f.yaw=.26
	check(press("作为礼物购买") and w.gift==0 and w.owned.is_empty() and j.star_coins==0,"gift")
	j.star_coins=4
	check(not w.buy(j,1,true),"one gift")
	for i in 4:
		f.purchase(i,false)
		check(i in w.owned and not w.buy(j,i,false),"buy once")
		f.wear(i)
	check(j.star_coins==0 and w.worn.size()==4,"all worn")
	f.wear(1)
	check(g.hero.get_meta("ranger_rig").Straw.visible and 1 not in w.worn,"remove hat")
	f.wear(1)
	await snap("closet")
	p.close()
	await snap("town")
	p.talk(2)
	check(through("领取报酬") and j.gold==225 and r.stock.fruit1==2,"wages")
	check(press("继续对话") and through("答应帮忙","我这人嘴不太严。") and j.gold==230,"extra")
	p.talk(0)
	check(press("圣诞慰问礼"),"side quest parallel")
	for i in 3: press("继续对话  ›")
	await snap("present")
	check(through("交付礼物","采购的人眼光不错。") and w.phase==W.REPORT,"delivery")
	p.talk(2)
	check(through("完成委托") and w.phase==W.DONE and j.gold==245 and r.stock.fruit2==1,"ending")
	check(r.captain().level==2 and r.captain().xp==20 and g.ui.tasks.states[2]==6,"xp and archive")
	check(g.story.stage==g.story.LAB,"main intact")
	var spare=W.new()
	spare.phase=W.ASK
	spare.gift=2
	check(spare.advance(r,g.story,W.ASK).is_empty() and spare.phase==W.DELIVER and j.gold==245,"honest option")
	var copy=db.decode(db.encode(db.read(db.path(1))))
	var j2=load("res://core/town_journal.gd").new()
	j2.restore(copy)
	check(j2.winter.snapshot()==w.snapshot(),"export")
	var bad=w.snapshot().duplicate(true)
	bad.worn=[8]
	check(not W.valid(bad),"invalid outfit")
	p.close()
	g.preview_duel(15)
	g.battle_engine.won=true
	g.settle()
	check(not w.boss,"codex excluded")
	g.busy=false
	g.return_home()
	p.xiaojian_talk()
	check(press("挑战小剑") and g.gate_challenge and g.mode=="duel","actual rematch")
	g.battle_engine.won=true
	g.settle()
	g.settle()
	g.save_game()
	check(w.boss and j.star_coins==1,"boss once")
	g.queue_free()
	await process_frame
	g=load("res://island.tscn").instantiate()
	g.slots.root=dir
	root.add_child(g)
	check(g.life.journal.winter.snapshot()==w.snapshot() and g.hero.get_meta("ranger_rig").Santa.visible,"reload")
	check(g.art.villagers[0].get_child(1).has_node("WinterGift"),"outdoor gift")
	if DisplayServer.get_name()!="headless":
		var page=g.life.pages.page(1120,436)
		var old_actor=g.art.villagers[0]
		g.ui.label(page,"圣诞慰问礼  /  小莹试穿预览",44,15,650,54,24,"173854",true,0)
		for i in 4:
			g.life.pages.character(page,0)
			var panel=page.get_child(-1)
			panel.position=Vector2(48+262*i,88)
			var vp=panel.get_child(0).get_child(0)
			vp.get_camera_3d().size=2.2
			vp.get_camera_3d().position.y=1.26
			var actor=vp.get_child(0)
			g.art.villagers[0]=actor
			g.art.show_present(g.hero,i)
			g.art.villagers[0]=old_actor
		await snap("fittings")
	print("WINTER ",count," FAILED ",failed)
	quit(1 if failed else 0)

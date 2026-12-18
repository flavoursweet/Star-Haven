extends SceneTree
var folder=OS.get_environment("WINDBELL_QA_DIR")
var g
var checks=0
var errors=0
func _initialize(): run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		errors+=1
func snap(tag):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("album_"+tag+".png"))
func says(fragment):
	for l in g.ui.overlay.get_child(-1).find_children("*","Label",true,false):
		if fragment in l.text: return true
	return false
func press(label):
	for btn in g.ui.overlay.get_child(-1).find_children("*","Button",true,false):
		if btn.text==label:
			btn.pressed.emit()
			return true
	return false
func start(dir):
	g=load("res://island.tscn").instantiate()
	g.slots.root=dir
	root.add_child(g)
	g.sound_on=false
func capture(k):
	g.opponent=k
	var b=g.battle_engine
	b.begin(g.growth,k)
	b.item_turn("ball1",1,true)
	g.settle()
	check(g.save_game(),"save catch")
func run():
	if not folder: quit(2); return
	var dir=folder.path_join("album_%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(dir)
	start(dir)
	await process_frame
	var pages=g.life.pages
	var tasks=g.ui.tasks
	check(tasks.active(4) and tasks.selected==4 and g.album_count()==0,"automatic quest")
	g.open_quest()
	check(press("看图鉴") and g.mode=="book","journal shortcut")
	g.close_book()
	pages.talk(3)
	await snap("intro")
	check(not press("领取图鉴奖励") and not g.claim_album(),"no early prize")
	check(says("找工作吗") and press("我最近确实有点缺钱。"),"job opening")
	check(says("星灵收藏家") and press("继续对话  ›"),"collector")
	check(says("小莹") and press("继续对话  ›"),"research buyer")
	check(press("有多少？") and says("600金币") and press("老板好！"),"intro done")
	check(g.life.journal.collector_intro and not g.life.journal.album_paid,"intro persisted separately")
	pages.talk(0)
	check(says("白天上班"),"ying normal")
	pages.talk(0)
	check(says("他当初也是这么跟我说的"),"ying callback")
	pages.close()
	capture(1)
	pages.talk(3)
	check(press("你猜。") and says("还差8种"),"progress")
	pages.close()
	var seen=tasks.events.size()
	capture(1)
	check(g.album_count()==1 and tasks.events.size()==seen,"duplicate")
	for k in g.WILD_IDS.slice(1): capture(k)
	check(g.album_count()==9 and tasks.active(4),"complete")
	g.growth.release(g.caught_pet.uid)
	check(g.album_count()==9 and g.ui._is_species_captured(13),"released")
	var path=g.slots.path(1)
	var old=g.slots.read(path)
	old.erase_section_key("town","album_paid")
	old.set_value("island","friends",[0,1,3,8,9,10,11,12,13])
	check(g.slots.write(1,old),"legacy")
	g.queue_free()
	await process_frame
	start(dir)
	await process_frame
	pages=g.life.pages
	check(g.album_count()==9 and not g.life.journal.album_paid,"restore historical and roster")
	g.open_quest()
	await snap("tasks")
	press("看图鉴")
	await snap("full")
	g.close_book()
	pages.talk(3)
	check(press("奖金呢？") and says("少了你的"),"prize conversation")
	await snap("ready")
	var j=g.life.journal
	var gold=j.gold
	var stars=j.star_coins
	g.slots.blocked=true
	check(not g.claim_album() and not j.album_paid and gold==j.gold and stars==j.star_coins,"rollback")
	g.slots.blocked=false
	check(press("领取图鉴奖励"),"claim")
	await snap("reward")
	check(j.album_paid and j.gold==gold+600 and j.star_coins==stars+3,"correct payout")
	check(not g.claim_album() and not g.ui.tasks.active(4),"single reward and archive")
	var cfg=g.slots.decode(g.slots.encode(g.slots.read(path)))
	check(cfg.get_value("town","album_paid",false) and cfg.get_value("town","collector_intro",false),"portable")
	press("收下")
	pages.talk(3)
	check(says("没货") and not press("领取图鉴奖励"),"after reward")
	g.queue_free()
	await process_frame
	start(dir)
	await process_frame
	check(not g.claim_album() and g.life.journal.gold==gold+600 and g.life.journal.star_coins==stars+3,"reload")
	g.queue_free()
	await process_frame
	print("ALBUM ",checks," FAILED ",errors)
	quit(int(errors>0))

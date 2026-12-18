extends SceneTree
var folder=OS.get_environment("WINDBELL_QA_DIR")
var g
func _initialize(): run.call_deferred()
func snap(tag):
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("p6_"+tag+".png"))
	print(tag)
func run():
	if folder.is_empty():
		quit(1)
		return
	g=load("res://island.tscn").instantiate()
	g.save_path=folder.path_join("preview6_%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	g.sound_on=false
	var p=g.life.pages
	await snap("town")
	p.talk(1)
	await snap("talk")
	p.conversation(1,1)
	await snap("reply")
	g.growth.gain(g.growth.captain(),g.growth.D.reward(1,1))
	g.story.stage=2
	p.complete(2,1)
	await snap("reward")
	g.training.shop(0)
	await snap("items")
	g.training.shop(1)
	await snap("potions")
	g.training.shop(2)
	await snap("books")
	g.story.stage=5
	p.complete(5,0)
	await snap("voucher")
	g.story.stage=3
	p.talk(0)
	await snap("ying")
	p.close()
	g.life.rooms.enter(4)
	await snap("room")
	g.story.vouchers=1
	g.life.journal.gold=40
	p.talk(5,4)
	await snap("seller")
	p.talk(4,2)
	await snap("clinic")
	p.lottery()
	await snap("lottery")
	for i in g.story.BATCH-1:
		g.story.draw(g.life.journal,Time.get_date_string_from_system(),false,g.growth)
	p.buy_ticket(false)
	await create_timer(1.6).timeout
	await snap("target")
	p.close()
	g.life.rooms.leave()
	g.ui.town_guide()
	await snap("guide")
	g.opponent=g.story.target
	g.battle_engine.begin(g.growth,g.opponent)
	g.battle_engine.item_turn("ball1",1,true)
	g.settle()
	preload("res://ui/victory.gd").show(g.ui)
	await create_timer(.6).timeout
	await snap("unlock")
	quit()

extends SceneTree

const Rules=preload("res://core/dice.gd")
const Journal=preload("res://core/town_journal.gd")
var folder=OS.get_environment("WINDBELL_QA_DIR")
var checks=0
var errors=0
var g
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		errors+=1
func _initialize(): run.call_deferred()

func rules_test():
	for stake in Rules.STAKES:
		for a in range(1,7):
			for b in range(1,7):
				var total=a+b
				var paid=[2 if total<=6 else 0,6 if total==7 else 0,2 if total>=8 else 0,1 if a==b else (2 if a>b else 0)]
				for i in 4:
					check(Rules.payout(i,stake,a,b)==stake*paid[i],"payout")
	var j=Journal.new()
	var rules=Rules.new()
	rules.rng.seed=841
	var save=func(): return true
	j.gold=4
	check(rules.play(j,save,1,5).is_empty() and j.gold==4,"insufficient")
	j.gold=10000
	for bad in [-1,0,3,100]: check(rules.play(j,save,1,bad).is_empty(),"invalid")
	check(rules.play(j,save,9,5).is_empty(),"invalid choice")
	var fail=func(): return false
	for i in 25: rules.play(j,fail,3,20)
	check(j.gold==10000 and not j.dice_won,"rollback")
	var bonus=0
	var expected=10000
	for i in 100:
		var r=rules.play(j,save,i%4,5)
		bonus+=r.bonus
		expected+=r.paid-5
		check(j.dice_won==(bonus>0) and bonus<=50,"bonus once")
	check(bonus==50 and j.gold==expected+50,"shared reward")
	var cfg=ConfigFile.new()
	j.store_in(cfg)
	var loaded=Journal.new()
	loaded.restore(cfg)
	check(loaded.dice_won and loaded.gold==j.gold,"persistent")

func snap(tag):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("dice_"+tag+".png"))

func run():
	if folder.is_empty(): quit(2); return
	rules_test()
	g=load("res://island.tscn").instantiate()
	g.slots.root=folder.path_join("dice_%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(g.slots.root)
	root.add_child(g)
	await process_frame
	g.sound_on=false
	var p=g.life.pages
	var j=g.life.journal
	p.talk(2)
	check(not has_button("掷骰子"),"outside")
	p.close()
	g.life.rooms.enter(3)
	p.talk(2,3)
	check(has_button("掷骰子"),"indoor")
	g.story.stage=g.story.LAB
	p.talk(2,3)
	check(has_button("掷骰子") and has_button("继续对话  ›"),"winter")
	await snap("npc")
	j.gold=8
	p.open_dice()
	await process_frame
	var t=g.ui.overlay.get_child(-1).get_child(-1)
	check(t.stake==5 and t.bets[1].disabled and t.bets[2].disabled,"stakes")
	j.gold=150
	t.refresh()
	await snap("table")
	t.choose_stake(20)
	t.change_mode(1)
	t.rules.rng.seed=325
	t.play.pressed.emit()
	var gold=j.gold
	t.throw_dice()
	check(t.rolling and gold==j.gold,"busy")
	await create_timer(2.).timeout
	check(not t.rolling and not t.play.disabled,"reveal")
	await snap("duel")
	t.change_mode(0)
	t.choose_pick(1)
	t.throw_dice()
	await create_timer(1.6).timeout
	await snap("seven")
	check(not t.rolling and t.pick==1,"second round")
	var c=ConfigFile.new()
	check(c.load(g.save_path)==OK and c.get_value("economy","gold")==j.gold,"saved wallet")
	var decoded=g.slots.decode(g.slots.encode(c))
	check(decoded!=null and decoded.get_value("town","dice_won")==j.dice_won,"export")
	p.close()
	p.talk(2,3)
	p.open_dice()
	t=g.ui.overlay.get_child(-1).get_child(-1)
	check(t.stake==5,"reentry")
	j.gold=0
	t.refresh()
	check(t.play.disabled and t.bets[0].disabled,"broke")
	print("DICE ",checks," FAILED ",errors)
	quit(1 if errors else 0)

func has_button(title):
	for b in g.ui.overlay.get_child(-1).find_children("*","Button",true,false):
		if b.text==title: return true
	return false

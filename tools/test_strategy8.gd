extends SceneTree
const B=preload("res://core/battle_engine.gd")
const G=preload("res://core/growth.gd")
const D=G.D
var folder=OS.get_environment("WINDBELL_QA_DIR")
var g
var checks=0
var errors=0
func check(ok,title):
	checks+=1
	if not ok:
		errors+=1
		print("FAIL ",title)
func _initialize(): run.call_deferred()
func snap(tag):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("v8_"+tag+".png"))
func setup_battle(keys):
	var b=B.new()
	var r=G.new()
	r.setup(null)
	r.captain().slots=keys
	b.rng.seed=771
	b.begin(r,8)
	b.tutorial=true
	b.resonant=""
	b.intent=[]
	b.enemy.hp=500
	b.enemy.max_hp=500
	return b

func shield_loop():
	var r=G.new()
	r.setup(null)
	var starter=r.captain()
	starter.slots=["shatter"]
	var whale=r.add(2,10,1)
	whale.slots=["shell","shatter","mirror","wave"]
	r.lead(whale.uid)
	var b=B.new()
	b.begin(r,8)
	b.enemy.hp=500
	b.enemy.max_hp=500
	b.intent=[]
	b.tutorial=true
	b.resonant=""
	check(b.execute_turn(4).ok and b.execute_turn(1).ok,"mirror setup")
	b.end_turn()
	b.intent=[]
	var before=b.enemy.hp
	check(b.execute_turn(1).ok and b.enemy.hp==before-6,"mirror across rounds")
	var shell=b.player.skills[2]
	var preview=b.preview_text(b.player,b.enemy,shell)
	check(b.execute_turn(2).ok and preview=="格挡→%d"%b.player.shield,"shell preview")
	var shield=b.player.shield
	var amount=b.shatter_gain(shield)
	var sk=b.player.skills[3]
	b.action_forecast(b.player,b.enemy,sk)
	check(b.energy==0 and b.player.shield==shield and not b.shatter_used,"forecast safe")
	check(amount>=3 and b.execute_turn(3).ok and b.energy==amount and b.player.shield==0,"recycle")
	check(not b.can_cast(2),"shell once per round")
	check(b.switch_to(starter.uid),"swap")
	b.player.shield=40
	check(b.reason(b.player.skills[2])=="本轮已用","shared recycle")
	b.end_turn()
	b.intent=[]
	check(not b.shatter_used and b.switch_to(whale.uid) and b.can_cast(2),"shell next round")
	b.energy=0
	for i in 5:
		var threshold=[5,10,18,28,40][i]
		check(b.shatter_gain(threshold-1)==i and b.shatter_gain(threshold)==i+1,"tier "+str(i))
	b.player.shield=40
	b.energy=5
	check(not b.execute_turn(3).ok and b.player.shield==40,"full preserves block")
	b.energy=4
	check(b.execute_turn(3).ok and b.energy==5,"energy ceiling")

	b.end_turn()
	b.intent=[]
	b.player.shield=40
	b.energy=0
	b.turn_total_energy=5
	check(b.execute_turn(3).ok and b.energy==5,"recycle after ordinary budget exhausted")
	check(b.execute_turn(1).ok and b.execute_turn(2).ok and not b.can_cast(3),"rebuild without infinite recycle")

func rules():
	shield_loop()
	var union={}
	for k in D.ROSTER_IDS:
		if k==15: continue
		var all=D.pool(k)+[D.SPEC[k][5]]
		check(all.size()>=18 and all.size()<=24,"pool")
		for key in all:
			union[key]=true
			check(all.count(key)==1,"distinct "+key)
		var a=D.get_pet(k)
		var z=D.get_pet(k,16)
		var scale=(float(z.hp)/a.hp+float(z.atk)/a.atk+float(z.def)/a.def)/3
		check(scale>=1.35 and scale<=1.7,"slow growth "+str(k))
	check(union.size()==50,"50 available moves")
	for key in union:
		var b=setup_battle([key])
		b.player.hp=15
		b.player.shield=10
		b.enemy.statuses={"burn":3,"poison":3}
		var before=b.player.duplicate(true)
		var guess=b.action_forecast(b.player,b.enemy,b.player.skills[2])
		check(before==b.player and b.energy==3,"preview "+key)
		var cast=b.execute_turn(2)
		if cast.ok:
			check(not (guess.hp>=8 and b.player.shield>=15 and guess.self>=4),"triple benefit "+key)
			check(not b.can_cast(2),"once per turn "+key)
	var b=setup_battle(["echo","bud","gather","compress"])
	b.execute_turn(2)
	var repeated=b.execute_turn(3)
	check(repeated.beats.size()==2 and not b.player.echo and b.energy==0,"finite echo")
	b.execute_turn(4)
	check(not b.can_cast(4) and b.energy==1,"energy once")
	b.end_turn()
	check(not b.can_cast(4),"cooldown")
	b=setup_battle(["compress","gather","reset","wellspring"])
	b.execute_turn(3)
	b.execute_turn(4)
	check(not b.can_cast(3),"reset cannot reuse this turn")
	b.end_turn()
	check(b.can_cast(3) and not b.can_cast(4),"refresh")
	b.execute_turn(2)
	check(b.cost_of(b.player.skills[5])==1,"compression")
	b.execute_turn(5)
	check(not b.player.discount,"discount consumed")
	b=setup_battle(["circuit","pact","offering","blood_mana"])
	b.execute_turn(2)
	b.execute_turn(3)
	b.execute_turn(4)
	b.execute_turn(5)
	check(b.player.statuses.strength==2 and b.player.next_energy==1,"pact cap")
	b.end_turn()
	check(b.energy==4 and not b.can_cast(2),"persistent power")
	b=setup_battle(["mist","double_poison","sting","toxic"])
	b.execute_turn(5)
	b.execute_turn(2)
	check(b.enemy.statuses.poison==4,"toxic")
	b.end_turn()
	b.execute_turn(3)
	check(b.enemy.statuses.poison==7,"double plus passive")
	b=setup_battle(["evade","riposte","purify","transfer"])
	b.intent=[b.enemy_skill("hit","grass")]
	b.execute_turn(2)
	var hp=b.player.hp
	check(b.get_enemy_intent().hp==hp,"evade forecast")
	b.end_turn()
	check(b.player.hp==hp,"evade")
	for n in 60:
		var x=setup_battle(["gather","compress","echo","wellspring"])
		x.tutorial=false
		x.res_rng.seed=n+1
		x.roll_resonance()
		check(x.resonant!="" and not (x.blessing=="discount" and D.MOVES[x.resonant][2]==0),"legal resonance")
		for i in 6:
			if x.can_cast(i): x.execute_turn(i)
		check(x.energy>=0 and x.energy<=5,"energy bound")

func run():
	if folder.is_empty(): quit(2); return
	rules()
	var dir=folder.path_join("v8_%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(dir)
	g=load("res://island.tscn").instantiate()
	g.slots.root=dir
	root.add_child(g)
	await process_frame
	g.sound_on=false
	var r=g.growth
	var a=r.captain()
	r.rng.seed=321
	r.gain(a,880)
	check(a.choices.size()==5,"five choices")
	check(g.save_game(),"persist")
	var cfg=g.slots.read(g.slots.path(g.slots.active))
	var portable=g.slots.decode(g.slots.encode(cfg))
	check(portable!=null and portable.get_value("growth","pets")[1].choices==a.choices,"no reroll")
	g.training.roster()
	g.training.select_pet(1)
	await snap("choice")
	var cards=a.choices[0].cards.duplicate()
	g.training.confirm_skill(1,2,cards[0])
	g.training.confirm_skill(1,2,cards[1])
	check(a.known.size()==2 and a.choices.size()==4,"single pick")
	while r.pending(a): r.choose(a,a.choices[0].cards[0])
	g.training.detail(0)
	await snap("roster")
	g.life.pages.close()
	var gold=r.journal.gold
	var copies=r.stock.values().reduce(func(x,y): return x+y,0)
	g._collect_explore_id("wb25_00")
	g._collect_explore_id("wb25_00")
	check(r.journal.gold==gold+60 and r.stock.values().reduce(func(x,y): return x+y,0)==copies+1,"chest pays once")
	r.journal.gold=1000
	r.buy("compress")
	check(r.stock.get("compress",0)>=1,"book purchase")
	r.wins=3
	g.training.roster()
	g.training.elite_challenge()
	var b=g.battle_engine
	check(b.elite and not b.can_item("ball1"),"elite")
	for i in 500:
		if not g.busy: break
		await process_frame
	if DisplayServer.get_name()!="headless": await create_timer(.65).timeout
	await snap("combat")
	if DisplayServer.get_name()=="headless":
		b.enemy.hp=1
		b.enemy.dodge=0
		g.act(0)
		check(g.battle_book!="" and r.stock[g.battle_book]>=1,"elite loot")
		g.return_home()
	g.queue_free()
	await process_frame
	print("STRATEGY ",checks," FAILED ",errors)
	quit(int(errors>0))
